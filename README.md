<p align="center">
  <img src="assets/branding/sk_icon.png" alt="Sepurku Logo" width="84" />
</p>

<h1 align="center">Sepurku</h1>

<p align="center">
  An Indonesian rail travel assistant for <strong>KRL Commuter Line</strong> and <strong>Intercity Trains (GAPEKA 2026)</strong>, powered by a native Rust routing engine via FFI, styled with a <em>Cirebon Heritage Modern</em> theme, and equipped with automated destination arrival alerts (<em>Anti Bablas</em>).
</p>

---

## About

**Sepurku** (derived from the Cirebonese word *"sepur"*, meaning train) helps commuters and intercity passengers navigate Indonesia's railway network offline and online. It combines deterministic commuter timetables, an offline GAPEKA 2026 DJKA schedule engine written in Rust (`dart:ffi`), interactive route maps, and multi-channel arrival reminders (local notifications, vibration, bell audio, and Indonesian voice announcements).

---

## Screenshots

<p align="center">
  <table>
    <tr>
      <td align="center">
        <img src="docs/screenshots/beranda.png" alt="Sepurku Home" width="200" /><br />
        <sub><b>Home & Quick Trip Start</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/jadwal.png" alt="Station Departures" width="200" /><br />
        <sub><b>Station Departure Board</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/cari_kereta.png" alt="Intercity Route Search" width="200" /><br />
        <sub><b>Route Search & Best Option</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/peta.png" alt="KRL Network Map" width="200" /><br />
        <sub><b>Network & Corridor Map</b></sub>
      </td>
    </tr>
  </table>
</p>

---

## Key Features

1. **KRL Commuter Line Routing**
   - Covers electric KRL stations across **Greater Jakarta (Jabodetabek)** (Bogor, Nambo, Cikarang Loop, Rangkasbitung, Tangerang, Tanjung Priok lines) and **Yogyakarta – Solo – Palur**.
   - Uses deterministic daily timetables with peak/off-peak headways, official KRL fare calculation, and full evaluation across transfer hubs (`MRI`, `THB`, `DU`, `KPB`, `JNG`, `CTA`) to recommend the fastest connection.
2. **Intercity Schedules & Routing (GAPEKA 2026 DJKA)**
   - Runs completely offline using [assets/intercity/intercity_v2.json](assets/intercity/intercity_v2.json) (**237 stations**, **175 services**, **279 train runs**) queried through the native Rust FFI core.
   - Supports forward and return directions on bidirectional services, automatic chronological sorting from the selected departure time (**Now** or custom time), `Next day` (`Besok`) wrapping for already-departed runs, and **Best Choice** ranking based on earliest arrival.
3. **Anti-Miss Destination Alerts (*Anti Bablas*)**
   - Tracks active trips via GPS (`geolocator`) or manual step-by-step progression.
   - Triggers configurable alerts (`1`, `2`, `3`, or `5` stations before transfer or final arrival) with local notifications, haptic/vibration feedback, alarm bell (`assets/alarm.mp3`), and offline Indonesian voice clips + TTS (`audioplayers` & `flutter_tts`).
4. **Interactive Rail Map & Station Explorer**
   - Powered by `flutter_map` and `latlong2` to render KRL corridor polylines, interactive station markers, intercity route geometry, and interpolated live train positions.
5. **Cirebon Heritage Modern UI**
   - Custom Mega Mendung-inspired header graphics with three selectable color palettes (`Navy`, `Classic`, `Cirebon`), light/dark theme modes, and accessibility text scaling.
6. **Email OTP Auth & Optional Cloud Sync (Supabase)**
   - Enforces 6-digit email OTP verification on sign-up (no guest mode).
   - When Supabase credentials are configured in `assets/env/.env`, community forum threads, profiles, favorites, and trip history sync to the cloud; without `.env`, all core timetable, routing, and alert features run offline via `SharedPreferences`.

---

## System Architecture

Sepurku separates the Flutter presentation layer, centralized reactive state, a high-performance Rust scheduling engine, and device/cloud integrations.

```mermaid
flowchart TB
    UI["Flutter UI Layer<br/>(Home, Schedule, Map, Explore, Forum, Profile)"]
    State["AppState & ChangeNotifier<br/>(Active Trip, Favorites, Theme, OTP Auth)"]
    KRL["KrlNetwork<br/>(KRL Dataset & Hub Transfer Engine)"]
    FFI["Dart FFI Bridge: TkCore<br/>(tk_call / tk_free over JSON)"]
    Rust["Rust Native Core: sepurku_core<br/>(GAPEKA 2026 Parser, Router, Position)"]
    Services["Device Services<br/>(AlarmService, TTS, Audio, GPS, Notifications)"]
    Cloud["Optional Cloud Services<br/>(Supabase Auth/DB/Forum & Sentry)"]

    UI --> State
    UI --> KRL
    State --> FFI
    UI --> FFI
    FFI --> Rust
    State --> Services
    State --> Cloud
```

### Rust FFI Contract (`sepurku_core`)

Communication between Dart and Rust in [lib/core/tk_core.dart](lib/core/tk_core.dart) uses two C-ABI entry points—`tk_call(ptrJson)` and `tk_free(ptr)`—exchanging JSON payloads. Exposed operations in [native/core/src/lib.rs](native/core/src/lib.rs):

| Operation | Description |
| :--- | :--- |
| `load` | Loads and parses the GAPEKA 2026 JSON timetable into `OnceLock<Mutex<Timetable>>` |
| `stats` | Returns dataset metadata (version, validity date, station/service/run counts) |
| `searchStations` | Searches stations by name, code, or city |
| `searchRoutes` | Finds direct intercity routes, computes distance/duration, and sorts from `fromMinuteOfDay` |
| `planTrip` | Plans direct trips or 1-transfer intercity connections within a transfer window |
| `departures` | Lists upcoming departures from a station with wait times (`waitMin`) |
| `serviceDetail` | Returns master stops and all scheduled train runs (`runs`) for a service |
| `servicePath` | Returns route polyline coordinates and stop metadata for map rendering |
| `nearestStations` | Finds nearest stations to user coordinates using the *Haversine* formula |
| `trainPosition` | Estimates a train's geographic position by linear interpolation at `minuteOfDay` |

---

## Application Workflows

### 1. Startup & Authentication Flow
1. On launch, `main()` copies `assets/intercity/intercity_v2.json` to the app documents directory and invokes the Rust FFI `load` operation via `TkCore`.
2. Initializes `SupabaseService`, `AlarmService` (notification channel `anti_bablas_v2`, audio player, and TTS engine), `AppState` (`SharedPreferences`), and optionally `SentryFlutter` when `SENTRY_DSN` is set.
3. The root router directs users based on session state:
   - Signed out → `LoginPage` (registration requires 6-digit email OTP verification).
   - Signed in, onboarding incomplete → `OnboardingPage` (home & destination station setup).
   - Ready → `MainShell` with 6 tabs (`Home`, `Schedule`, `Map`, `Explore`, `Forum`, `Profile`).

### 2. Route Search & Best Choice Ranking
```mermaid
flowchart LR
    Input["Select Origin, Destination & Departure Time"] --> Mode{"Service Mode?"}
    Mode -- "KRL" --> KrlSearch["KrlNetwork.searchKrlRoutes<br/>(Daily Schedule & Transfer Hubs)"]
    Mode -- "Intercity" --> RustSearch["TkCore: searchRoutes<br/>(fromMinuteOfDay & GAPEKA 2026)"]
    KrlSearch --> Rank["Sort by Upcoming Wait &<br/>Earliest Arrival Score"]
    RustSearch --> Rank
    Rank --> Best["Card 0: Best Choice<br/>Cards 1..N: Alternatives / Next Day"]
    Best --> Detail["TripDetailPage<br/>(Stops, Last-Mile Modes, Start Trip)"]
```

### 3. Active Trip & Destination Alert Flow (*Anti Bablas*)
1. Users start an `ActiveTripSession` from the **Start Trip** card on Home or from **Trip Detail**.
2. The session stores ordered stop codes, station names, coordinates, and the active stop index.
3. As `geolocator` detects proximity to upcoming stops (or the user steps manually), `AppState.advanceStationStep()` updates the current index and remaining stop count.
4. When remaining stops match the configured threshold (`1`, `2`, `3`, or `5` stops away), a transfer stop, or final arrival, `AlarmService` fires a local notification, vibration, Indonesian voice clip / TTS announcement, and alarm chime.
5. Upon arrival at the final destination, the completed journey is saved to trip history.

---

## Project Structure

```text
Sepurku/
├── android/                  # Android config, AndroidManifest, launcher icons & jniLibs (.so 4 ABIs)
├── assets/
│   ├── audio/                # Offline Indonesian announcement MP3 clips
│   ├── branding/             # App icon (sk_icon.png) & developer support QR image
│   ├── env/                  # .env.example template (optional Supabase & Sentry keys)
│   ├── fonts/                # PlusJakartaSans fonts (Variable & Italic)
│   └── intercity/            # GAPEKA 2026 intercity timetable dataset (intercity_v2.json)
├── docs/
│   └── screenshots/          # App screenshots displayed in README
├── lib/
│   ├── app/                  # 6-tab navigation shell & Cirebon Heritage theme (SkTheme)
│   ├── core/                 # Dart FFI bridge (TkCore), sensor/widget bridges & shared widgets
│   ├── data/                 # KRL network engine (KrlNetwork), intercity helper & Supabase service
│   ├── features/             # Feature screens (auth, onboarding, home, schedule, map, explore, forum, profile, active_trip)
│   ├── services/             # AlarmService (notifications, audio clips, TTS, vibration)
│   └── state/                # AppState (trip session, preferences, device health probe)
├── native/
│   └── core/                 # Rust crate `sepurku_core` (cdylib + rlib & unit tests)
├── supabase/                 # SQL schema, RLS policies & Supabase integration guide
└── test/                     # Flutter UI/state tests & Rust FFI integration tests
```

---

## Prerequisites & Getting Started

### Prerequisites
- **Flutter SDK** (Dart SDK `^3.14.0`)
- **Java JDK 21** & **Android SDK**
- **Rust Toolchain** (`cargo`) + **Android NDK 27** (only needed if modifying `native/core/`)

### 1. Build the Rust Native Core (Optional unless editing `native/core`)
```bash
# Run Rust unit tests and build the host shared library
cd native/core
cargo test --release
cargo build --release
```
To cross-compile for Android `arm64-v8a`, run `build-android-arm64.bat` (Windows), or `build-android-all.bat` to build all 4 ABIs (`arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`) into `android/app/src/main/jniLibs/`.

### 2. Environment Configuration (Optional)
Copy the template if you want cloud authentication and community forum features via Supabase:
```bash
cp assets/env/.env.example assets/env/.env
```
Fill in `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and optionally `SENTRY_DSN` inside `assets/env/.env`. `.env` is ignored by `.gitignore`.

### 3. Test & Build APK
```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

---

## Data & Tech Stack
- **UI Framework**: Flutter (`PlusJakartaSans`, `flutter_map`, `latlong2`, `audioplayers`, `flutter_tts`, `flutter_local_notifications`, `geolocator`)
- **Core Engine**: Rust (`serde`, `serde_json`, `once_cell`) via `dart:ffi`
- **Schedule Data**: GAPEKA 2026 DJKA & Indonesian KRL Commuter Line operational network
