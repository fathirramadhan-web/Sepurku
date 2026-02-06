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
- `serviceDetail` — args `{id}`. Berisi perhentian + jadwal tiap run.
- `nearestStations` — args `{lat, lon, limit, maxMeters}` (Haversine).
- `trainPosition` — args `{id, minuteOfDay}`. Posisi antar stasiun berbasis run.

## Cross-compile Android (belum dilakukan)
Butuh Android NDK 27+. Setelah NDK tersedia:
```
rustup target add aarch64-linux-android
# set ANDROID_NDK_HOME / CC_aarch64_linux_android / AR_aarch64_linux_android
cargo build --release --target aarch64-linux-android
cp target/aarch64-linux-android/release/libsepurku_core.so \
   android/app/src/main/jniLibs/arm64-v8a/libsepurku_core.so
flutter build apk --release
```

## Fitur asli yang masih perlu di-rekonstruksi (UI Flutter)
Dari string pool APK: TripSearch, TripRailTimeline, IntercityMap, TripRecap, TripComplete,
StationDetail, Favorite, Forum, Report, Alarm, Profile, Auth (Supabase), deep link
`sepurku://`, plus native Android: 4 AppWidget + ActiveTripLocationService +
ActivityTransitionReceiver (MethodChannel ke Dart).

Status: core Rust jalan & terverifikasi dengan data nyata. UI masih scaffold pencarian rute.
