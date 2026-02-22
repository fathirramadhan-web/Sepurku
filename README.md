# Sepurku

Pencarian rute antar kota & papan keberangkatan kereta Indonesia (KAI/KA),
dikendalikan oleh core Rust via FFI.

## Fitur (UI Flutter)
- Cari Rute — langsung atau 1 sambungan via hub, diurutkan waktu berangkat
- Rencana — kartu perjalanan, bagikan via share sheet
- Keberangkatan — papan keberangkatan per stasiun
- Detail — perhentian + jadwal tiap KA + posisi kereta langsung
- Peta — jalur layanan (polyline dari core Rust)
- Favorit / Stasiun / Alarm / Info — tersimpan lokal (SharedPreferences)

## Data
Jadwal bersumber GAPEKA 2026 DJKA. Waktu absolut tersedia pada layanan yang punya
`runs`; sisanya hanya durasi relatif.

## Core Rust
Native core di `native/core` (crate `sepurku_core`), diekspor cdylib + rlib,
dipakai via FFI. Operasi: load, stats, searchStations, searchRoutes, planTrip,
departures, serviceDetail, servicePath, nearestStations, trainPosition.
Cross-compile Android arm64-v8a via `build-android-arm64.bat` (NDK 27).

## Getting Started (Flutter)
- https://docs.flutter.dev/get-started/learn-flutter
- https://docs.flutter.dev/get-started/codelab
- https://docs.flutter.dev/cookbook
