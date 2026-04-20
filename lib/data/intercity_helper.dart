import '../core/tk_core.dart';
import 'krl_data.dart';

class IntercityResolvedRoute {
  const IntercityResolvedRoute({
    required this.lineName,
    required this.departureTime,
    required this.arrivalTime,
    required this.durationMin,
    required this.km,
    required this.stationCodes,
    required this.stationNames,
    required this.stationCoords,
  });

  final String lineName;
  final String departureTime;
  final String arrivalTime;
  final int durationMin;
  final double km;
  final List<String> stationCodes;
  final List<String> stationNames;
  final Map<String, (double, double)> stationCoords;
}

/// Mengambil seluruh daftar stasiun perhentian beserta nama & koordinat dari TkCore GAPEKA 2026.
IntercityResolvedRoute? resolveIntercityRoute({
  required String fromCode,
  required String toCode,
  String? serviceId,
  String? runId,
  String? fallbackLineName,
  String? fallbackDep,
  String? fallbackArr,
  double fallbackKm = 28.0,
}) {
  try {
    final tk = TkCore.instance();
    String? svcId = serviceId;
    String lineName = fallbackLineName ?? 'Kereta Antar Kota';
    String dep = fallbackDep ?? KrlNetwork.fmtDotTime(DateTime.now());
    String arr = fallbackArr ?? KrlNetwork.fmtDotTime(DateTime.now().add(const Duration(minutes: 45)));
    double km = fallbackKm;
    int dur = 45;

    if (svcId == null) {
      final now = DateTime.now();
      final res = tk.call('searchRoutes', {
        'from': fromCode,
        'to': toCode,
        'limit': 10,
        'fromMinuteOfDay': now.hour * 60 + now.minute,
      });
      final items = (res['items'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      if (items.isNotEmpty) {
        final first = items.first;
        svcId = first['id'] as String?;
        final ka = first['runId'] as String? ?? '';
        final nm = first['name'] as String? ?? lineName;
        lineName = ka.isEmpty ? nm : 'KA $ka • $nm';
        dep = (first['departure'] as String?) ?? dep;
        arr = (first['arrival'] as String?) ?? arr;
        km = (first['km'] as num?)?.toDouble() ?? km;
        dur = (first['durationMin'] as int?) ?? dur;
      }
    }

    if (svcId == null) return null;
    final detail = tk.call('serviceDetail', {'id': svcId});
    final masterStops = (detail['stops'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final runs = (detail['runs'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

    final codeToName = <String, String>{};
    for (final st in masterStops) {
      final c = (st['code'] as String?) ?? '';
      final n = (st['name'] as String?) ?? '';
      if (c.isNotEmpty && n.isNotEmpty) codeToName[c] = n;
    }

    // Pilih run yang benar-benar melayani arah fromCode -> toCode terlebih dahulu.
    List<String> fullCodes = [];
    if (runs.isNotEmpty) {
      Map<String, dynamic>? chosen;
      if (runId != null && runId.isNotEmpty) {
        for (final r in runs) {
          if (r['ka'] == runId) {
            final codes = ((r['stops'] as List?)?.cast<Map<String, dynamic>>() ?? const [])
                .map((e) => (e['code'] as String?) ?? '')
                .toList();
            final a = codes.indexOf(fromCode);
            final b = codes.indexOf(toCode);
            if (a >= 0 && b > a) {
              chosen = r;
              break;
            }
          }
        }
      }
      if (chosen == null) {
        for (final r in runs) {
          final codes = ((r['stops'] as List?)?.cast<Map<String, dynamic>>() ?? const [])
              .map((e) => (e['code'] as String?) ?? '')
              .toList();
          final a = codes.indexOf(fromCode);
          final b = codes.indexOf(toCode);
          if (a >= 0 && b > a) {
            chosen = r;
            break;
          }
        }
      }
      if (chosen == null && runId != null && runId.isNotEmpty) {
        for (final r in runs) {
          if (r['ka'] == runId) {
            chosen = r;
            break;
          }
        }
      }
      chosen ??= runs.first;
      final rStops = (chosen['stops'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      fullCodes = rStops.map((e) => (e['code'] as String?) ?? '').where((c) => c.isNotEmpty).toList();
    }
    if (fullCodes.isEmpty) {
      fullCodes = masterStops.map((e) => (e['code'] as String?) ?? '').where((c) => c.isNotEmpty).toList();
    }

    final i0 = fullCodes.indexOf(fromCode);
    final i1 = fullCodes.indexOf(toCode);
    List<String> sliced;
    if (i0 >= 0 && i1 >= 0 && i0 != i1) {
      sliced = i0 < i1
          ? fullCodes.sublist(i0, i1 + 1)
          : fullCodes.sublist(i1, i0 + 1).reversed.toList();
    } else {
      sliced = [fromCode, toCode];
    }

    final names = <String>[];
    final coords = <String, (double, double)>{};
    for (final c in sliced) {
      var name = codeToName[c] ?? KrlNetwork.stations[c]?.name;
      final krlSt = KrlNetwork.stations[c];
      if (krlSt != null) {
        coords[c] = (krlSt.lat, krlSt.lon);
      } else {
        try {
          final st = tk.call('stationInfo', {'code': c});
          name ??= st['name'] as String?;
          final la = (st['lat'] as num?)?.toDouble();
          final lo = (st['lon'] as num?)?.toDouble();
          if (la != null && lo != null) coords[c] = (la, lo);
        } catch (_) {}
      }
      names.add(name ?? c);
    }

    return IntercityResolvedRoute(
      lineName: lineName,
      departureTime: dep.replaceAll(':', '.'),
      arrivalTime: arr.replaceAll(':', '.'),
      durationMin: dur,
      km: km,
      stationCodes: sliced,
      stationNames: names,
      stationCoords: coords,
    );
  } catch (_) {
    return null;
  }
}

/// Mengubah daftar kode stasiun menjadi nama lengkap menggunakan KRL atau TkCore exact lookup.
List<String> resolveStationNames(List<String> codes) {
  return codes.map((cd) {
    final krl = KrlNetwork.stations[cd];
    if (krl != null) return krl.name;
    try {
      final tk = TkCore.instance();
      final st = tk.call('stationInfo', {'code': cd});
      return (st['name'] as String?) ?? cd;
    } catch (_) {}
    return cd;
  }).toList();
}
