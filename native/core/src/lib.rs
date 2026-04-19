//! Core jadwal kereta api (GAPEKA). FFI: satu fungsi `tk_call` menerima
//! JSON {"op": ..., "args": {...}} dan mengembalikan JSON string.
//!
//! FFI String-in/String-out dipilih supaya tidak perlu codegen; Flutter cukup
//! memanggil `tk_call` lewat ffi dan membebaskan buffer lewat `tk_free`.

use once_cell::sync::OnceCell;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::ffi::{c_char, CStr, CString};
use std::sync::Mutex;

#[derive(Debug, Clone, Deserialize, Serialize)]
struct Station {
    n: String,
    la: f64,
    lo: f64,
    r: String,
    #[serde(default)]
    s: String,
    #[serde(default)]
    c: String,
    #[serde(default)]
    p: String,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
struct Stop {
    c: String,
    #[serde(default)]
    km: f64,
    #[serde(default)]
    m: i64, // menit keberangkatan sejak tengah malam
    #[serde(default)]
    d: i64, // dwell menit
    #[serde(default)]
    q: String, // catatan ("arah Jakarta", dll)
    #[serde(default)]
    est: bool,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
struct RunStop {
    c: String,
    #[serde(default)]
    arr: i64,
    #[serde(default)]
    dep: i64,
    #[serde(default)]
    est: bool,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
struct Run {
    #[serde(default)]
    id: String,
    #[serde(default)]
    ka: String,
    #[serde(default)]
    fakultatif: bool,
    #[serde(default)]
    days: Vec<u32>,
    #[serde(default)]
    stops: Vec<RunStop>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
struct Service {
    id: String,
    name: String,
    #[serde(default)]
    classes: Vec<String>,
    #[serde(default)]
    tier: String,
    #[serde(default)]
    from: String,
    #[serde(default)]
    to: String,
    #[serde(default)]
    km: f64,
    #[serde(default)]
    region: String,
    #[serde(default)]
    status: String,
    #[serde(default)]
    issues: Vec<Value>,
    #[serde(default)]
    stops: Vec<Stop>,
    #[serde(default)]
    runs: Vec<Run>,
    #[serde(default)]
    path: Vec<[f64; 2]>,
    #[serde(default)]
    track: Option<String>,
    #[serde(default)]
    until: String,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
struct Timetable {
    version: u32,
    #[serde(default)]
    valid_from: String,
    stations: std::collections::HashMap<String, Station>,
    services: Vec<Service>,
}

fn rename_keys(v: &mut Value) {
    if let Value::Object(map) = v {
        if let Some(x) = map.remove("validFrom") {
            map.insert("valid_from".to_string(), x);
        }
        for x in map.values_mut() {
            rename_keys(x);
        }
    } else if let Value::Array(a) = v {
        for x in a {
            rename_keys(x);
        }
    }
}

static TABLE: OnceCell<Mutex<Timetable>> = OnceCell::new();

fn table() -> Result<std::sync::MutexGuard<'static, Timetable>, String> {
    TABLE
        .get()
        .ok_or_else(|| "timetable belum dimuat ( panggil op=load dulu )".to_string())
        .and_then(|m| m.lock().map_err(|e| e.to_string()))
}

fn hhmm(menit: i64) -> String {
    let m = ((menit % 1440) + 1440) % 1440;
    format!("{:02}:{:02}", m / 60, m % 60)
}

/// jarak Haversine meter.
fn haversine(a: (f64, f64), b: (f64, f64)) -> f64 {
    let r = 6_371_000.0_f64;
    let (la1, lo1) = (a.0.to_radians(), a.1.to_radians());
    let (la2, lo2) = (b.0.to_radians(), b.1.to_radians());
    let dla = la2 - la1;
    let dlo = lo2 - lo1;
    let h = (dla / 2.0).sin().powi(2) + la1.cos() * la2.cos() * (dlo / 2.0).sin().powi(2);
    2.0 * r * h.sqrt().asin()
}

fn load(args: &Value) -> Result<Value, String> {
    let path = args["path"]
        .as_str()
        .ok_or("args.path wajib: path ke intercity_v2.json")?;
    let raw = std::fs::read_to_string(path).map_err(|e| format!("baca file gagal: {e}"))?;
    let mut v: Value = serde_json::from_str(&raw).map_err(|e| format!("JSON invalid: {e}"))?;
    rename_keys(&mut v);
    let t: Timetable = serde_json::from_value(v).map_err(|e| format!("skema GAPEKA: {e}"))?;
    let st = t.stations.len();
    let sv = t.services.len();
    let runs: usize = t.services.iter().map(|s| s.runs.len()).sum();
    match TABLE.get() {
        Some(m) => {
            *m.lock().map_err(|e| e.to_string())? = t;
        }
        None => {
            TABLE.set(Mutex::new(t)).map_err(|_| "timetable sudah diset".to_string())?;
        }
    }
    Ok(json!({"stations": st, "services": sv, "runs": runs, "version": 2}))
}

fn stats(_args: &Value) -> Result<Value, String> {
    let t = table()?;
    Ok(json!({
        "version": t.version,
        "validFrom": t.valid_from,
        "stations": t.stations.len(),
        "services": t.services.len(),
        "runs": t.services.iter().map(|s| s.runs.len()).sum::<usize>(),
        "regions": {
            "jawa": t.services.iter().filter(|s| s.region == "jawa").count(),
            "sumatra": t.services.iter().filter(|s| s.region == "sumatra").count()
        }
    }))
}

fn search_stations(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let q = args["q"].as_str().unwrap_or("").trim().to_lowercase();
    let limit = args["limit"].as_u64().unwrap_or(20) as usize;
    let mut hits: Vec<(u8, String, &str, &Station)> = t
        .stations
        .iter()
        .filter_map(|(code, s)| {
            let code_lc = code.to_lowercase();
            let name_lc = s.n.to_lowercase();
            let city_lc = s.c.to_lowercase();
            let prov_lc = s.p.to_lowercase();
            if q.is_empty() {
                return Some((4, s.n.clone(), code.as_str(), s));
            }
            let rank = if code_lc == q {
                0
            } else if name_lc == q {
                1
            } else if code_lc.starts_with(&q) {
                2
            } else if name_lc.starts_with(&q) {
                3
            } else if name_lc.contains(&q)
                || code_lc.contains(&q)
                || city_lc.contains(&q)
                || prov_lc.contains(&q)
            {
                4
            } else {
                return None;
            };
            Some((rank, s.n.clone(), code.as_str(), s))
        })
        .collect();
    hits.sort_by(|a, b| a.0.cmp(&b.0).then_with(|| a.1.cmp(&b.1)).then_with(|| a.2.cmp(b.2)));
    hits.truncate(limit);
    let items: Vec<Value> = hits
        .into_iter()
        .map(|(_, _, code, s)| {
            json!({
                "code": code, "name": s.n, "lat": s.la, "lon": s.lo,
                "region": s.r, "city": s.c, "province": s.p, "status": s.s
            })
        })
        .collect();
    Ok(json!({"items": items, "total": items.len()}))
}

fn station_info(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let code = args["code"]
        .as_str()
        .ok_or("args.code wajib")?
        .trim()
        .to_uppercase();
    let s = t
        .stations
        .get(&code)
        .ok_or_else(|| format!("stasiun '{code}' tidak ditemukan"))?;
    Ok(json!({
        "code": code, "name": s.n, "lat": s.la, "lon": s.lo,
        "region": s.r, "city": s.c, "province": s.p, "status": s.s
    }))
}

fn list_services(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let q = args["q"].as_str().unwrap_or("").trim().to_lowercase();
    let region_filter = args["region"].as_str().map(|s| s.to_lowercase());
    let limit = args["limit"].as_u64().unwrap_or(300) as usize;

    let scheduled_names: std::collections::HashSet<String> = t
        .services
        .iter()
        .filter(|s| !s.runs.is_empty())
        .map(|s| s.name.trim().to_lowercase())
        .collect();

    let mut items: Vec<Value> = t
        .services
        .iter()
        .filter(|s| {
            if s.runs.is_empty() && scheduled_names.contains(&s.name.trim().to_lowercase()) {
                return false;
            }
            if let Some(ref rf) = region_filter {
                if s.region.to_lowercase() != *rf {
                    return false;
                }
            }
            if q.is_empty() {
                return true;
            }
            s.name.to_lowercase().contains(&q)
                || s.id.to_lowercase().contains(&q)
                || s.from.to_lowercase().contains(&q)
                || s.to.to_lowercase().contains(&q)
        })
        .map(|s| {
            json!({
                "id": s.id,
                "name": s.name,
                "tier": s.tier,
                "classes": s.classes,
                "from": s.from,
                "to": s.to,
                "km": s.km,
                "region": s.region,
                "status": s.status,
                "scheduleAvailable": !s.runs.is_empty(),
                "runCount": s.runs.len()
            })
        })
        .collect();

    items.sort_by(|a, b| {
        let sa = a["scheduleAvailable"].as_bool().unwrap_or(false);
        let sb = b["scheduleAvailable"].as_bool().unwrap_or(false);
        sb.cmp(&sa)
            .then_with(|| a["name"].as_str().unwrap_or("").cmp(b["name"].as_str().unwrap_or("")))
    });
    let total = items.len();
    items.truncate(limit);
    Ok(json!({"items": items, "total": total}))
}

fn search_routes(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let from = args["from"].as_str().unwrap_or("").to_uppercase();
    let to = args["to"].as_str().unwrap_or("").to_uppercase();
    let limit = args["limit"].as_u64().unwrap_or(20) as usize;
    let from_min = args["fromMinuteOfDay"].as_i64().map(|m| m.rem_euclid(1440));
    let mut out = Vec::new();
    let mut scheduled_names = std::collections::HashSet::<String>::new();
    let mut unscheduled = Vec::<(String, Value)>::new();

    for s in &t.services {
        let fi = s.stops.iter().position(|x| x.c == from);
        let ti = s.stops.iter().position(|x| x.c == to);
        let norm_name = s.name.trim().to_lowercase();

        // Waktu nyata tersedia lewat runs[]. Jangan tolak runs[] hanya karena urutan
        // master `s.stops` berlawanan arah (mis. rute pulang PWT -> CN pada g26-*).
        if s.runs.is_empty() {
            let (Some(a), Some(b)) = (fi, ti) else { continue };
            if a >= b { continue; }
            let km = (s.stops[b].km - s.stops[a].km).abs();
            let nstops = b - a + 1;
            let dep_rel = s.stops[a].m;
            let arr_rel = s.stops[b].m;
            let dur = if arr_rel >= dep_rel { arr_rel - dep_rel } else { arr_rel + 1440 - dep_rel };
            unscheduled.push((
                norm_name,
                json!({
                    "id": s.id, "name": s.name, "tier": s.tier,
                    "classes": s.classes, "region": s.region,
                    "from": from, "to": to,
                    "scheduleAvailable": false,
                    "durationMin": dur, "km": km, "stops": nstops,
                    "runs": []
                }),
            ));
            continue;
        }

        let km_master = match (fi, ti) {
            (Some(a), Some(b)) => (s.stops[b].km - s.stops[a].km).abs(),
            _ => 0.0,
        };

        for r in &s.runs {
            let ra = r.stops.iter().position(|x| x.c == from);
            let rb = r.stops.iter().position(|x| x.c == to);
            let (Some(ra), Some(rb)) = (ra, rb) else { continue };
            if ra >= rb { continue; }
            let dep = r.stops[ra].dep;
            let arr = r.stops[rb].arr;
            let dur = if arr >= dep { arr - dep } else { arr + 1440 - dep };
            let nstops = rb - ra + 1;
            let dep_day = dep.rem_euclid(1440);
            let (wait_min, is_next_day) = match from_min {
                Some(fm) if dep_day >= fm => (dep_day - fm, false),
                Some(fm) => (dep_day + 1440 - fm, true),
                None => (dep_day, false),
            };
            scheduled_names.insert(norm_name.clone());
            out.push(json!({
                "id": s.id, "name": s.name, "tier": s.tier,
                "classes": s.classes, "region": s.region,
                "from": from, "to": to,
                "scheduleAvailable": true, "runId": r.ka,
                "fakultatif": r.fakultatif,
                "depMin": dep_day, "arrMin": arr.rem_euclid(1440),
                "waitMin": wait_min, "isNextDay": is_next_day,
                "departure": hhmm(dep), "arrival": hhmm(arr),
                "durationMin": dur, "km": km_master, "stops": nstops
            }));
        }
    }

    for (norm_name, item) in unscheduled {
        if !scheduled_names.contains(&norm_name) {
            out.push(item);
        }
    }

    out.sort_by(|a, b| {
        let sa = a["scheduleAvailable"].as_bool().unwrap_or(false);
        let sb = b["scheduleAvailable"].as_bool().unwrap_or(false);
        match (sa, sb) {
            (true, false) => return std::cmp::Ordering::Less,
            (false, true) => return std::cmp::Ordering::Greater,
            (false, false) => return a["durationMin"].as_i64().unwrap_or(9999).cmp(&b["durationMin"].as_i64().unwrap_or(9999)),
            (true, true) => {}
        }
        if from_min.is_some() {
            let wa = a["waitMin"].as_i64().unwrap_or(i64::MAX);
            let wb = b["waitMin"].as_i64().unwrap_or(i64::MAX);
            wa.cmp(&wb)
                .then_with(|| a["durationMin"].as_i64().unwrap_or(9999).cmp(&b["durationMin"].as_i64().unwrap_or(9999)))
                .then_with(|| a["fakultatif"].as_bool().unwrap_or(false).cmp(&b["fakultatif"].as_bool().unwrap_or(false)))
        } else {
            let aa = a["departure"].as_str().unwrap_or("");
            let bb = b["departure"].as_str().unwrap_or("");
            aa.cmp(bb)
        }
    });
    let total = out.len();
    out.truncate(limit);
    Ok(json!({"items": out, "total": total}))
}

fn service_detail(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let id = args["id"].as_str().ok_or("args.id wajib")?;
    let s = t
        .services
        .iter()
        .find(|x| x.id == id)
        .ok_or_else(|| format!("layanan '{id}' tidak ditemukan"))?;
    let stops: Vec<Value> = s
        .stops
        .iter()
        .map(|p| {
            let n = t.stations.get(&p.c).map(|x| x.n.as_str()).unwrap_or("");
            json!({
                "code": p.c, "name": n, "km": p.km,
                "arrival": hhmm(p.m), "departure": hhmm(p.m + p.d),
                "dwellMin": p.d, "note": p.q, "estimated": p.est
            })
        })
        .collect();
    Ok(json!({
        "id": s.id, "name": s.name, "classes": s.classes, "tier": s.tier,
        "from": s.from, "to": s.to, "km": s.km, "status": s.status,
        "region": s.region, "until": s.until, "issues": s.issues,
        "pathPoints": s.path.len(), "stops": stops,
        "runs": s.runs.iter().map(|r| json!({
            "id": r.id, "ka": r.ka, "fakultatif": r.fakultatif, "days": r.days,
            "stops": r.stops.iter().map(|p| json!({
                "code": p.c, "arrival": hhmm(p.arr),
                "departure": hhmm(p.dep), "estimated": p.est
            })).collect::<Vec<_>>()
        })).collect::<Vec<_>>()
    }))
}

fn nearest_stations(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let la = args["lat"].as_f64().ok_or("args.lat wajib")?;
    let lo = args["lon"].as_f64().ok_or("args.lon wajib")?;
    let limit = args["limit"].as_u64().unwrap_or(5) as usize;
    let max = args["maxMeters"].as_f64().unwrap_or(50_000.0);
    let mut hits: Vec<(f64, &str, &Station)> = t
        .stations
        .iter()
        .filter_map(|(code, s)| {
            let d = haversine((la, lo), (s.la, s.lo));
            if d <= max { Some((d, code.as_str(), s)) } else { None }
        })
        .collect();
    hits.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
    hits.truncate(limit);
    Ok(json!({"items": hits.iter().map(|(d, code, s)| json!({
        "code": code, "name": s.n, "distanceM": (d.round() as i64),
        "lat": s.la, "lon": s.lo, "region": s.r
    })).collect::<Vec<_>>()}))
}

/// Posisi kereta pada menit `now` berdasarkan run terdekat (mendukung perjalanan lintas tengah malam >= 1440).
fn train_position(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let id = args["id"].as_str().ok_or("args.id wajib")?;
    let raw_now = args["minuteOfDay"].as_i64().ok_or("args.minuteOfDay wajib")?;
    let now = raw_now.rem_euclid(1440);
    let candidates = [now, now + 1440];
    let s = t
        .services
        .iter()
        .find(|x| x.id == id)
        .ok_or_else(|| format!("layanan '{id}' tidak ditemukan"))?;
    // Bentuk netral: (kode asal, kode tujuan, menit asal, menit tujuan, menit efektif)
    let mut leg: Option<(String, String, i64, i64, i64)> = None;
    'outer: for &t_cand in &candidates {
        for r in &s.runs {
            if r.stops.len() < 2 { continue; }
            for w in r.stops.windows(2) {
                // Sedang berhenti (dwell) di stasiun w[0]
                if w[0].arr <= t_cand && t_cand < w[0].dep {
                    leg = Some((w[0].c.clone(), w[1].c.clone(), w[0].arr, w[0].arr + 1, w[0].arr));
                    break 'outer;
                }
                let a = w[0].arr.max(w[0].dep);
                let b = w[1].arr.min(w[1].dep);
                if a <= t_cand && t_cand < b && b > a {
                    leg = Some((w[0].c.clone(), w[1].c.clone(), a, b, t_cand));
                    break 'outer;
                }
            }
            if let Some(last) = r.stops.last() {
                if last.arr <= t_cand && t_cand <= last.dep {
                    leg = Some((last.c.clone(), last.c.clone(), last.arr, last.arr + 1, last.arr));
                    break 'outer;
                }
            }
        }
    }
    if leg.is_none() {
        'master: for &t_cand in &candidates {
            for w in s.stops.windows(2) {
                if w[0].m <= t_cand && t_cand < w[1].m && w[1].m > w[0].m {
                    leg = Some((w[0].c.clone(), w[1].c.clone(), w[0].m, w[1].m, t_cand));
                    break 'master;
                }
            }
        }
    }
    match leg {
        None => Ok(json!({"state": "tidak_aktif", "service": s.id})),
        Some((a_code, b_code, a_min, b_min, eff_now)) => {
            let prog = ((eff_now - a_min) as f64 / (b_min - a_min).max(1) as f64).clamp(0.0, 1.0);
            let na = t.stations.get(&a_code);
            let nb = t.stations.get(&b_code);
            let pos = match (na, nb) {
                (Some(x), Some(y)) => json!({
                    "lat": x.la + (y.la - x.la) * prog,
                    "lon": x.lo + (y.lo - x.lo) * prog
                }),
                _ => json!({"lat": null, "lon": null}),
            };
            Ok(json!({
                "state": "berjalan", "service": s.id,
                "from": a_code, "to": b_code, "progress": prog,
                "position": pos
            }))
        }
    }
}

/// Papan keberangkatan dari satu stasiun setelah menit tertentu.
/// Menggabungkan semua run yang berhenti di stasiun itu dan mengurutkan berdasarkan waitMin.
fn departures(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let code = args["station"].as_str().ok_or("args.station wajib")?.trim().to_uppercase();
    let from_min = args["fromMinuteOfDay"].as_i64().unwrap_or(0).rem_euclid(1440);
    let limit = args["limit"].as_u64().unwrap_or(20) as usize;
    let station_name = t.stations.get(&code).map(|x| x.n.clone()).unwrap_or_default();
    let mut out = Vec::new();
    for s in &t.services {
        for r in &s.runs {
            let Some(idx) = r.stops.iter().position(|x| x.c == code) else { continue };
            if idx + 1 >= r.stops.len() {
                continue; // terminus, tidak ada keberangkatan lanjutan
            }
            let dep = r.stops[idx].dep;
            let dep_day = dep.rem_euclid(1440);
            let (wait_min, is_next_day) = if dep_day >= from_min {
                (dep_day - from_min, false)
            } else if dep >= 1440 && dep >= from_min {
                (dep - from_min, true)
            } else {
                continue;
            };
            let dest = r.stops.last().map(|x| x.c.clone()).unwrap_or_default();
            let dest_name = t.stations.get(&dest).map(|x| x.n.clone()).unwrap_or_default();
            let arr = r.stops.last().map(|x| x.arr).unwrap_or(dep);
            let dur = if arr >= dep { arr - dep } else { arr + 1440 - dep };
            out.push(json!({
                "service": s.id, "name": s.name, "ka": r.ka,
                "tier": s.tier, "classes": s.classes,
                "region": s.region, "fakultatif": r.fakultatif,
                "departure": hhmm(dep), "waitMin": wait_min,
                "isNextDay": is_next_day,
                "destination": dest,
                "destinationName": dest_name,
                "arrival": hhmm(arr), "durationMin": dur
            }));
        }
    }
    out.sort_by(|a, b| {
        let wa = a["waitMin"].as_i64().unwrap_or(i64::MAX);
        let wb = b["waitMin"].as_i64().unwrap_or(i64::MAX);
        wa.cmp(&wb)
            .then_with(|| a["departure"].as_str().unwrap_or("").cmp(b["departure"].as_str().unwrap_or("")))
            .then_with(|| a["ka"].as_str().unwrap_or("").cmp(b["ka"].as_str().unwrap_or("")))
    });
    let total = out.len();
    out.truncate(limit);
    Ok(json!({"station": code, "stationName": station_name, "items": out, "total": total}))
}

/// Rencana perjalanan: satu kereta langsung, atau satu sambungan (2 leg).
fn plan_trip(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let from = args["from"].as_str().ok_or("args.from wajib")?.trim().to_uppercase();
    let to = args["to"].as_str().ok_or("args.to wajib")?.trim().to_uppercase();
    let after = args["afterMinuteOfDay"].as_i64().unwrap_or(0).rem_euclid(1440);
    let max_wait = args["maxTransferMin"].as_i64().unwrap_or(180);
    let limit = args["limit"].as_u64().unwrap_or(10) as usize;
    if from == to {
        return Err("stasiun asal dan tujuan sama".to_string());
    }

    // leg(dari, ke, setelah) -> daftar kandidat berangkat dengan waktu relatif yang konsisten
    let legs = |a: &str, b: &str, after_min: i64, allow_wrap: bool| -> Vec<Value> {
        let mut v = Vec::new();
        for s in &t.services {
            for r in &s.runs {
                let Some(i) = r.stops.iter().position(|x| x.c == a) else { continue };
                let Some(j) = r.stops.iter().position(|x| x.c == b) else { continue };
                if i >= j { continue; }
                let dep = r.stops[i].dep;
                let arr = r.stops[j].arr;
                let dur = if arr >= dep { arr - dep } else { arr + 1440 - dep };
                let dep_day = dep.rem_euclid(1440);
                let wait = if dep_day >= after_min {
                    dep_day - after_min
                } else if dep >= 1440 && dep >= after_min {
                    dep - after_min
                } else if allow_wrap {
                    dep_day + 1440 - after_min
                } else {
                    continue;
                };
                let eff_dep = after_min + wait;
                let eff_arr = eff_dep + dur;
                v.push(json!({
                    "service": s.id, "name": s.name, "ka": r.ka,
                    "classes": s.classes, "tier": s.tier,
                    "from": a, "to": b,
                    "depMin": eff_dep, "arrMin": eff_arr,
                    "waitMin": wait,
                    "departure": hhmm(dep), "arrival": hhmm(arr),
                    "durationMin": dur
                }));
            }
        }
        v.sort_by_key(|x| x["waitMin"].as_i64().unwrap_or(i64::MAX));
        v
    };

    let direct = legs(&from, &to, after, false);
    if !direct.is_empty() {
        let total = direct.len();
        let mut items = direct;
        items.truncate(limit);
        return Ok(json!({"type": "langsung", "items": items, "total": total}));
    }

    // satu sambungan: from -> X -> to
    let mut transfers: Vec<Value> = Vec::new();
    // kumpulkan semua stasiun yang bisa dicapai langsung dari `from` (calon hub)
    let mut reachable: Vec<String> = Vec::new();
    for s in &t.services {
        for r in &s.runs {
            let Some(i) = r.stops.iter().position(|x| x.c == from) else { continue };
            for st in r.stops.iter().skip(i + 1) {
                reachable.push(st.c.clone());
            }
        }
    }
    let mut seen = std::collections::HashSet::new();
    for hub in reachable {
        if !seen.insert(hub.clone()) { continue; }
        if hub == to || hub == from { continue; }
        let firsts = legs(&from, &hub, after, false);
        if firsts.is_empty() { continue; }
        for f in &firsts {
            let arrive = f["arrMin"].as_i64().unwrap_or(0);
            let arrive_day = arrive.rem_euclid(1440);
            let dur1 = f["durationMin"].as_i64().unwrap_or(0);
            let seconds = legs(&hub, &to, arrive_day, true);
            for sc in &seconds {
                let wait = sc["waitMin"].as_i64().unwrap_or(i64::MAX);
                if wait > max_wait { continue; }
                let dur2 = sc["durationMin"].as_i64().unwrap_or(0);
                transfers.push(json!({
                    "type": "sambungan",
                    "hub": hub,
                    "hubName": t.stations.get(&hub).map(|x| x.n.clone()).unwrap_or_default(),
                    "transferWaitMin": wait,
                    "totalMin": dur1 + wait + dur2,
                    "legs": [f, sc]
                }));
            }
        }
        if transfers.len() > 200 { break; }
    }
    transfers.sort_by_key(|x| x["totalMin"].as_i64().unwrap_or(i64::MAX));
    let total = transfers.len();
    transfers.truncate(limit);
    Ok(json!({"type": "sambungan", "items": transfers, "total": total}))
}

/// Geometri jalur layanan untuk digambar di peta.
fn service_geometry(args: &Value) -> Result<Value, String> {
    let t = table()?;
    let id = args["id"].as_str().ok_or("args.id wajib")?;
    let s = t.services.iter().find(|x| x.id == id)
        .ok_or_else(|| format!("layanan '{id}' tidak ditemukan"))?;
    let pts: Vec<Value> = s.path.iter().map(|p| json!([p[0], p[1]])).collect();
    let stops: Vec<Value> = s.stops.iter().filter_map(|st| {
        t.stations.get(&st.c).map(|x| json!({
            "code": st.c, "name": x.n, "lat": x.la, "lon": x.lo, "km": st.km
        }))
    }).collect();
    Ok(json!({
        "id": s.id, "name": s.name, "region": s.region,
        "track": s.track, "points": pts, "stops": stops
    }))
}

fn dispatch(op: &str, args: &Value) -> Result<Value, String> {
    match op {
        "load" => load(args),
        "stats" => stats(args),
        "searchStations" => search_stations(args),
        "stationInfo" => station_info(args),
        "listServices" => list_services(args),
        "searchRoutes" => search_routes(args),
        "serviceDetail" => service_detail(args),
        "nearestStations" => nearest_stations(args),
        "trainPosition" => train_position(args),
        "departures" => departures(args),
        "planTrip" => plan_trip(args),
        "servicePath" => service_geometry(args),
        _ => Err(format!("operasi '{op}' tidak dikenal")),
    }
}

/// Entry point FFI. Input/output adalah C string UTF-8 yang dialokasikan Rust.
/// Rust membebaskan memory lama lewat CString::from_raw di `tk_free`.
///
/// # Safety
/// `input` harus pointer valid ke C string UTF-8; panggil `tk_free` pada hasil.
#[no_mangle]
pub unsafe extern "C" fn tk_call(input: *const c_char) -> *mut c_char {
    let result = (|| -> Result<Value, String> {
        if input.is_null() {
            return Err("input null".to_string());
        }
        let s = CStr::from_ptr(input)
            .to_str()
            .map_err(|e| format!("input bukan UTF-8: {e}"))?;
        let req: Value = serde_json::from_str(s).map_err(|e| format!("request JSON invalid: {e}"))?;
        let op = req["op"].as_str().ok_or("field 'op' wajib")?;
        let args = &req["args"];
        dispatch(op, args)
    })();
    let out = match result {
        Ok(v) => json!({"ok": true, "data": v}).to_string(),
        Err(e) => json!({"ok": false, "error": e}).to_string(),
    };
    CString::new(out).unwrap_or_default().into_raw()
}

/// # Safety
/// `p` harus pointer yang sebelumnya dikembalikan `tk_call`.
#[no_mangle]
pub unsafe extern "C" fn tk_free(p: *mut c_char) {
    if !p.is_null() {
        drop(CString::from_raw(p));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fixture() -> Timetable {
        let j = json!({
            "version": 2,
            "stations": {
                "GMR": {"n":"Gambir","la":-6.1767,"lo":106.8307,"r":"jawa","s":"verified","c":"Jakarta","p":"DKI"},
                "CN": {"n":"Cirebon","la":-6.705,"lo":108.555,"r":"jawa","s":"verified","c":"Cirebon","p":"Jabar"},
                "PWT": {"n":"Purwokerto","la":-7.4323,"lo":109.2341,"r":"jawa","s":"verified","c":"Purwokerto","p":"Jateng"},
                "BD": {"n":"Bandung","la":-6.9125,"lo":107.6024,"r":"jawa","s":"verified","c":"Bandung","p":"Jabar"},
                "BDT": {"n":"Bandar Tinggi","la":3.2554,"lo":99.3834,"r":"sumatra","s":"verified","c":"Batu Bara","p":"Sumut"}
            },
            "services": [{
                "id":"cakrabuana","name":"Cakrabuana","classes":["Ekonomi"],
                "tier":"B","from":"GMR","to":"PWT","km":343.7,
                "region":"jawa","status":"ok","issues":[],
                "stops":[
                    {"c":"GMR","km":0.0,"m":0,"d":0},
                    {"c":"PWT","km":343.7,"m":230,"d":0}
                ],
                "runs":[{"ka":"42","fakultatif":false,"stops":[
                    {"c":"GMR","arr":480,"dep":480,"est":false},
                    {"c":"PWT","arr":710,"dep":710,"est":false}
                ]}]
            }, {
                "id":"taksaka-legacy","name":"Taksaka","classes":["Eksekutif"],
                "tier":"A","from":"CN","to":"PWT","km":131.0,
                "region":"jawa","status":"ok","issues":[],
                "stops":[
                    {"c":"CN","km":0.0,"m":0,"d":0},
                    {"c":"PWT","km":131.0,"m":106,"d":0}
                ],
                "runs":[]
            }, {
                "id":"g26-taksaka","name":"Taksaka","classes":["Eksekutif"],
                "tier":"A","from":"PWT","to":"CN","km":131.0,
                "region":"jawa","status":"ok","issues":[],
                "stops":[
                    {"c":"PWT","km":0.0,"m":0,"d":0},
                    {"c":"CN","km":131.0,"m":106,"d":0}
                ],
                "runs":[{"ka":"46","fakultatif":false,"stops":[
                    {"c":"CN","arr":540,"dep":545,"est":false},
                    {"c":"PWT","arr":651,"dep":655,"est":false}
                ]}]
            }, {
                "id":"g26-malam","name":"Malam Ekspres","classes":["Eksekutif"],
                "tier":"A","from":"BD","to":"PWT","km":280.0,
                "region":"jawa","status":"ok","issues":[],
                "stops":[
                    {"c":"BD","km":0.0,"m":0,"d":0},
                    {"c":"CN","km":150.0,"m":120,"d":0},
                    {"c":"PWT","km":280.0,"m":240,"d":0}
                ],
                "runs":[{"ka":"99","fakultatif":false,"stops":[
                    {"c":"BD","arr":1380,"dep":1380,"est":false},
                    {"c":"CN","arr":1500,"dep":1505,"est":false},
                    {"c":"PWT","arr":1620,"dep":1620,"est":false}
                ]}]
            }]
        });
        serde_json::from_value(j).unwrap()
    }

    #[test]
    fn routes_and_detail() {
        TABLE.set(Mutex::new(fixture())).ok();
        let r = search_routes(&json!({"from":"gmr","to":"pwt"})).unwrap();
        assert_eq!(r["total"], 1);
        assert_eq!(r["items"][0]["departure"], "08:00");
        assert_eq!(r["items"][0]["durationMin"], 230);
        let rev = search_routes(&json!({"from":"cn","to":"pwt"})).unwrap();
        assert_eq!(rev["total"], 2);
        assert_eq!(rev["items"][0]["scheduleAvailable"], true);
        assert_eq!(rev["items"][0]["runId"], "99");
        assert_eq!(rev["items"][0]["departure"], "01:05");
        assert_eq!(rev["items"][1]["runId"], "46");
        assert_eq!(rev["items"][1]["departure"], "09:05");
        assert_eq!(rev["items"][1]["arrival"], "10:51");
        assert_eq!(rev["items"][1]["km"], 131.0);
        let upcoming = search_routes(&json!({"from":"cn","to":"pwt","fromMinuteOfDay":500})).unwrap();
        assert_eq!(upcoming["items"][0]["runId"], "46");
        assert_eq!(upcoming["items"][0]["isNextDay"], false);
        assert_eq!(upcoming["items"][0]["waitMin"], 45);
        let wrapped = search_routes(&json!({"from":"cn","to":"pwt","fromMinuteOfDay":600})).unwrap();
        assert_eq!(wrapped["items"][0]["runId"], "99");
        assert_eq!(wrapped["items"][0]["isNextDay"], true);
        assert_eq!(wrapped["items"][0]["waitMin"], 905);
        let d = service_detail(&json!({"id":"cakrabuana"})).unwrap();
        assert_eq!(d["stops"][1]["name"], "Purwokerto");
    }

    #[test]
    fn station_ranking_info_and_services() {
        TABLE.set(Mutex::new(fixture())).ok();
        let sr = search_stations(&json!({"q":"bd","limit":1})).unwrap();
        assert_eq!(sr["items"][0]["code"], "BD");
        assert_eq!(sr["items"][0]["name"], "Bandung");
        let info = station_info(&json!({"code":"bd"})).unwrap();
        assert_eq!(info["name"], "Bandung");
        let svcs = list_services(&json!({})).unwrap();
        // taksaka-legacy harus terdeduplikasi karena g26-taksaka punya jadwal
        let ids: Vec<&str> = svcs["items"].as_array().unwrap().iter().map(|x| x["id"].as_str().unwrap()).collect();
        assert!(ids.contains(&"g26-taksaka"));
        assert!(!ids.contains(&"taksaka-legacy"));
        assert!(ids.contains(&"g26-malam"));
    }

    #[test]
    fn nearest_and_position() {
        TABLE.set(Mutex::new(fixture())).ok();
        let n = nearest_stations(&json!({"lat":-6.177,"lon":106.831,"limit":1})).unwrap();
        assert_eq!(n["items"][0]["code"], "GMR");
        let p = train_position(&json!({"id":"cakrabuana","minuteOfDay":595})).unwrap();
        assert_eq!(p["state"], "berjalan");
        assert!((p["progress"].as_f64().unwrap() - 0.5).abs() < 0.01);
        // Kereta malam lintas tengah malam (dep CN 1505 -> PWT 1620 = 01:05..03:00) pada 02:02 (122)
        let night = train_position(&json!({"id":"g26-malam","minuteOfDay":122})).unwrap();
        assert_eq!(night["state"], "berjalan");
        assert_eq!(night["from"], "CN");
        assert_eq!(night["to"], "PWT");
        // Dwell di CN (1500..1505 = 01:00..01:05) pada 01:02 (62)
        let dwell = train_position(&json!({"id":"g26-malam","minuteOfDay":62})).unwrap();
        assert_eq!(dwell["state"], "berjalan");
        assert_eq!(dwell["from"], "CN");
    }

    #[test]
    fn departures_and_plan() {
        TABLE.set(Mutex::new(fixture())).ok();
        let d = departures(&json!({"station":"gmr","fromMinuteOfDay":0,"limit":10})).unwrap();
        assert_eq!(d["total"], 1);
        assert_eq!(d["stationName"], "Gambir");
        assert_eq!(d["items"][0]["departure"], "08:00");
        assert_eq!(d["items"][0]["destination"], "PWT");
        // Keberangkatan di CN pada pukul 00:30 (30): g26-malam 01:05 harus waitMin = 35, bukan 1475!
        let d_cn_night = departures(&json!({"station":"cn","fromMinuteOfDay":30,"limit":10})).unwrap();
        assert_eq!(d_cn_night["stationName"], "Cirebon");
        assert_eq!(d_cn_night["items"][0]["ka"], "99");
        assert_eq!(d_cn_night["items"][0]["waitMin"], 35);
        assert_eq!(d_cn_night["items"][1]["ka"], "46");
        // Keberangkatan di CN pada pukul 22:00 (1320): g26-malam 01:05 masih tampil dg waitMin = 185
        let d_cn_late = departures(&json!({"station":"cn","fromMinuteOfDay":1320,"limit":10})).unwrap();
        assert_eq!(d_cn_late["total"], 1);
        assert_eq!(d_cn_late["items"][0]["ka"], "99");
        assert_eq!(d_cn_late["items"][0]["waitMin"], 185);
        // langsung
        let p = plan_trip(&json!({"from":"GMR","to":"PWT","afterMinuteOfDay":0})).unwrap();
        assert_eq!(p["type"], "langsung");
        assert_eq!(p["total"], 1);
        // sambungan ke stasiun tanpa rute langsung -> error sama
        let same = plan_trip(&json!({"from":"GMR","to":"GMR"}));
        assert!(same.is_err());
    }

    #[test]
    fn service_path() {
        TABLE.set(Mutex::new(fixture())).ok();
        let sp = service_geometry(&json!({"id":"cakrabuana"})).unwrap();
        assert_eq!(sp["id"], "cakrabuana");
        assert_eq!(sp["stops"].as_array().unwrap().len(), 2);
    }
}
