# Sepurku — core Rust + Flutter

Migrasi bertahap (opsi 1b): UI tetap Flutter, logika jadwal/GTFS/geo pindah ke Rust via Dart FFI.

## Struktur
- `native/core/` — crate Rust `sepurku_core`. FFI: `tk_call(json) -> json`, `tk_free(ptr)`.
- `lib/core/tk_core.dart` — bridge Dart FFI (String-in/String-out, tanpa codegen).
- `assets/intercity/intercity_v2.json` — GAPEKA 2026 dari APK asli (237 stasiun, 175 layanan, 279 run).
- `assets/branding/` — logo dari APK asli.
- `lib/main.dart` — halaman pencarian rute yang memanggil core Rust.

## Build & test (host Windows)
```
cd native/core
cargo test
cargo build --release
cd ../..
flutter pub get
flutter test test/tk_core_test.dart
flutter analyze
```

## Operasi core
- `load` — muat `intercity_v2.json` dari path. Args: `{path}`.
- `stats` — ringkasan data.
- `searchStations` — args `{q, limit}`.
- `searchRoutes` — args `{from, to, limit}`. Mengembalikan `scheduleAvailable`: true jika ada jam absolut dari `runs[]`; false jika hanya durasi relatif dari `stops[].m`.
- `planTrip` — args `{from, to, afterMinuteOfDay, maxTransferMin, limit}`. Langsung atau 1 sambungan via hub.
- `departures` — args `{station, fromMinuteOfDay, limit}`. Papan keberangkatan.
- `serviceDetail` — args `{id}`. Berisi perhentian + jadwal tiap run.
- `servicePath` — args `{id}`. Polyline + perhentian untuk peta.
- `nearestStations` — args `{lat, lon, limit, maxMeters}` (Haversine).
- `trainPosition` — args `{id, minuteOfDay}`. Posisi antar stasiun berbasis run.

## UI Flutter (sudah dibangun)
5 tab di `lib/`:
1. Cari Rute — `searchRoutes`
2. Rencana — `planTrip` (langsung + sambungan)
3. Keberangkatan — `departures`
4. Detail — `serviceDetail` + `trainPosition`
5. Peta — `servicePath` (CustomPainter, tanpa dependensi peta eksternal)

## Cross-compile Android (skrip siap)
Setelah NDK 27 terpasang di `ANDROID_NDK_HOME`:
```
rustup target add aarch64-linux-android
build-android-arm64.bat     # dari root repo
flutter build apk --release
```
