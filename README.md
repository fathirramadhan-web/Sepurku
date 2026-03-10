<p align="center">
  <img src="assets/branding/sk_icon.png" alt="Logo Sepurku" width="84" />
</p>

<h1 align="center">Sepurku</h1>

<p align="center">
  Asisten perjalanan kereta api Indonesia untuk jaringan <strong>KRL Commuter Line</strong> dan <strong>Kereta Antar Kota (GAPEKA 2026)</strong> dengan mesin perutean native Rust (FFI), tema <em>Cirebon Heritage Modern</em>, serta pengingat stasiun tujuan otomatis (<em>Anti Bablas</em>).
</p>

---

## Tangkapan Layar

<p align="center">
  <table>
    <tr>
      <td align="center">
        <img src="docs/screenshots/beranda.png" alt="Beranda Sepurku" width="200" /><br />
        <sub><b>Beranda & Mulai Perjalanan</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/jadwal.png" alt="Jadwal Keberangkatan" width="200" /><br />
        <sub><b>Papan Jadwal Stasiun</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/cari_kereta.png" alt="Cari Kereta Antar Kota" width="200" /><br />
        <sub><b>Cari Rute & Pilihan Terbaik</b></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/peta.png" alt="Peta Jaringan KRL" width="200" /><br />
        <sub><b>Peta Jaringan & Koridor</b></sub>
      </td>
    </tr>
  </table>
</p>

---

## Fitur Utama

1. **Pencarian Rute KRL Commuter Line**
   - Mencakup stasiun KRL listrik asli wilayah **Jabodetabek** (Lin Bogor, Nambo, Cikarang Loop, Rangkasbitung, Tangerang, Tanjung Priok) serta **Yogyakarta – Solo – Palur**.
   - Jadwal operasional harian deterministik lengkap dengan perhitungan tarif resmi KRL dan evaluasi seluruh *hub* transit (`MRI`, `THB`, `DU`, `KPB`, `JNG`, `CTA`) untuk menampilkan opsi perjalanan tercepat.
2. **Jadwal & Perutean Antar Kota (GAPEKA 2026 DJKA)**
   - Berjalan secara luring dari dataset [assets/intercity/intercity_v2.json](assets/intercity/intercity_v2.json) (**237 stasiun**, **175 layanan**, **279 perjalanan/`runs`**) yang diproses oleh pustaka native Rust.
   - Mendukung pencarian rute searah maupun balik pada layanan dua arah, pengurutan otomatis dari jam berangkat yang dipilih (**Sekarang** atau jam kustom), penanda jadwal esok hari (`Besok`) bila kereta hari ini sudah berangkat, serta pemilihan **Pilihan terbaik** berdasarkan estimasi tiba tercepat.
3. **Anti Bablas (Pengingat Stasiun Tujuan & Transit)**
   - Pelacakan perjalanan aktif melalui GPS (`geolocator`) maupun kontrol progres bertahap di halaman perjalanan aktif.
   - Peringatan bertingkat pada ambang `1`, `2`, `3`, atau `5` stasiun sebelum stasiun transit maupun tujuan akhir menggunakan notifikasi lokal, getaran, nada bel (`assets/alarm.mp3`), dan suara pengumuman luring + TTS (`audioplayers` & `flutter_tts`).
4. **Peta Jaringan & Eksplorasi Stasiun**
   - Visualisasi peta interaktif berbasis `flutter_map` dan `latlong2` untuk memantau jalur rel KRL per koridor/wilayah serta poliline layanan Antar Kota dan estimasi posisi kereta berjalan.
5. **Antarmuka Cirebon Heritage Modern**
   - Aksen grafis terinspirasi motif awan Mega Mendung dengan 3 pilihan palet tema (`Navy`, `Classic`, `Cirebon`), dukungan mode terang & gelap, serta pengaturan skala teks aksesibilitas.
6. **Autentikasi OTP Email & Sinkronisasi Opsional (Supabase)**
   - Alur pendaftaran akun dilengkapi verifikasi OTP email 6 digit (tanpa mode tamu).
   - Bila kredensial Supabase diisi pada `assets/env/.env`, forum komunitas, profil, favorit, dan riwayat perjalanan tersinkronisasi ke cloud; tanpa `.env`, aplikasi tetap beroperasi penuh dengan penyimpanan lokal (`SharedPreferences`).

---

## Arsitektur Sistem

Sepurku memisahkan lapisan presentasi Flutter, state aplikasi terpusat, mesin kalkulasi jadwal berkinerja tinggi di Rust, serta integrasi layanan perangkat dan backend opsional.

```mermaid
flowchart TB
    UI["Lapisan UI Flutter<br/>(Beranda, Jadwal, Peta, Jelajahi, Forum, Profil)"]
    State["AppState & ChangeNotifier<br/>(Sesi Trip, Favorit, Tema, Auth OTP)"]
    KRL["KrlNetwork<br/>(Dataset KRL & Rute Transit)"]
    FFI["Bridge FFI Dart: TkCore<br/>(tk_call / tk_free via JSON)"]
    Rust["Native Core Rust: sepurku_core<br/>(GAPEKA 2026 Parser, Router, Posisi)"]
    Services["Layanan Perangkat<br/>(AlarmService, TTS, Audio, GPS, Notifikasi)"]
    Cloud["Layanan Opsional<br/>(Supabase Auth/DB/Forum & Sentry)"]

    UI --> State
    UI --> KRL
    State --> FFI
    UI --> FFI
    FFI --> Rust
    State --> Services
    State --> Cloud
```

### Kontrak FFI Rust (`sepurku_core`)

Komunikasi Dart ↔ Rust pada [lib/core/tk_core.dart](lib/core/tk_core.dart) memakai dua fungsi C-ABI sederhana yaitu `tk_call(ptrJson)` dan `tk_free(ptr)` dengan seluruh muatan bertukar dalam format JSON. Operasi yang diekspos oleh [native/core/src/lib.rs](native/core/src/lib.rs):

| Operasi | Fungsi |
| :--- | :--- |
| `load` | Memuat dan mem-parse berkas JSON GAPEKA 2026 ke memori `OnceLock<Mutex<Timetable>>` |
| `stats` | Mengembalikan ringkasan versi data, masa berlaku, jumlah stasiun, layanan, dan `runs` |
| `searchStations` | Pencarian stasiun berdasarkan nama, kode, atau kota |
| `searchRoutes` | Mencari rute langsung Antar Kota, menghitung jarak/durasi, serta mengurutkan dari `fromMinuteOfDay` |
| `planTrip` | Perencanaan rute langsung maupun 1× sambungan antar-kereta dengan batas waktu transfer |
| `departures` | Papan keberangkatan per stasiun beserta hitungan waktu tunggu (`waitMin`) |
| `serviceDetail` | Detail perhentian master dan seluruh nomor KA (`runs`) per layanan |
| `servicePath` | Koordinat poliline lintasan dan stasiun perhentian untuk peta |
| `nearestStations` | Pencarian stasiun terdekat dari koordinat pengguna berbasis rumus *Haversine* |
| `trainPosition` | Estimasi posisi geografis kereta secara interpolasi linear pada `minuteOfDay` tertentu |

---

## Alur Kerja Aplikasi

### 1. Alur Inisialisasi & Autentikasi
1. Saat `main()` dijalankan, aplikasi menyalin `assets/intercity/intercity_v2.json` ke direktori dokumen lalu memanggil operasi FFI `load` ke `TkCore`.
2. Menginisialisasi `SupabaseService`, `AlarmService` (kanal notifikasi `anti_bablas_v2`, audio player, dan mesin TTS), `AppState` (`SharedPreferences`), serta `SentryFlutter` secara opsional jika `SENTRY_DSN` terkonfigurasi.
3. Router utama memeriksa status akun:
   - Belum masuk → `LoginPage` (pendaftaran mewajibkan verifikasi OTP email 6 digit sebelum masuk).
   - Sudah masuk, belum selesai pengenalan → `OnboardingPage` (penentuan stasiun asal/tujuan favorit).
   - Siap digunakan → `MainShell` dengan 6 tab utama (`Beranda`, `Jadwal`, `Peta`, `Jelajahi`, `Forum`, `Profil`).

### 2. Alur Pencarian Rute & Pemilihan Pilihan Terbaik
```mermaid
flowchart LR
    Input["Pilih Asal, Tujuan & Jam Berangkat"] --> Mode{"Mode Layanan?"}
    Mode -- "KRL" --> KrlSearch["KrlNetwork.searchKrlRoutes<br/>(Jadwal Harian & Transit Hub)"]
    Mode -- "Antar Kota" --> RustSearch["TkCore: searchRoutes<br/>(fromMinuteOfDay & GAPEKA 2026)"]
    KrlSearch --> Rank["Urutkan Berangkat Terdekat &<br/>Skor Tiba Tercepat"]
    RustSearch --> Rank
    Rank --> Best["Kartu 0: Pilihan Terbaik<br/>Kartu 1..N: Alternatif / Besok"]
    Best --> Detail["TripDetailPage<br/>(Perhentian, Moda Lanjutan, Mulai Trip)"]
```

### 3. Alur Perjalanan Aktif (*Anti Bablas*)
1. Pengguna memulai sesi perjalanan (`ActiveTripSession`) dari kartu **Mulai perjalanan** di Beranda atau dari **Detail perjalanan**.
2. Sesi menyimpan daftar kode/nama/koordinat stasiun yang dilewati serta indeks posisi saat ini.
3. Ketika `geolocator` mendeteksi pendekatan ke stasiun berikutnya (atau pengguna menekan kontrol progres manual), `AppState.advanceStationStep()` memperbarui indeks stasiun dan menghitung sisa pemberhentian.
4. Saat sisa stasiun mencapai ambang pilihan pengguna (`1`, `2`, `3`, atau `5` stasiun lagi), titik transit, atau stasiun tujuan akhir, `AlarmService` memicu notifikasi lokal, getar, pemutaran klip audio pengumuman luring / TTS, dan nada bel pengingat.
5. Ketika tiba di stasiun tujuan, perjalanan tercatat otomatis ke riwayat perjalanan pengguna.

---

## Struktur Direktori

```text
Sepurku/
├── android/                  # Konfigurasi Android, AndroidManifest, ikon & jniLibs (.so 4 ABI)
├── assets/
│   ├── audio/                # Klip suara pengumuman Bahasa Indonesia (luring)
│   ├── branding/             # Ikon aplikasi (sk_icon.png) & gambar QR dukungan
│   ├── env/                  # Templat konfigurasi .env.example (Supabase & Sentry opsional)
│   ├── fonts/                # Font PlusJakartaSans (Variable & Italic)
│   └── intercity/            # Dataset jadwal resmi GAPEKA 2026 (intercity_v2.json)
├── docs/
│   └── screenshots/          # Tangkapan layar aplikasi untuk dokumentasi
├── lib/
│   ├── app/                  # Shell navigasi 6 tab & sistem tema Cirebon Heritage (SkTheme)
│   ├── core/                 # FFI bridge (TkCore), sensor/widget bridge, komponen UI bersama
│   ├── data/                 # Dataset KRL (KrlNetwork), helper Antar Kota, & layanan Supabase
│   ├── features/             # Halaman fitur (auth, onboarding, home, schedule, map, explore, forum, profile, active_trip)
│   ├── services/             # AlarmService (notifikasi lokal, klip audio, TTS, getar)
│   └── state/                # AppState (manajemen sesi perjalanan, preferensi, kesehatan perangkat)
├── native/
│   └── core/                 # Crate Rust `sepurku_core` (cdylib + rlib & unit test)
├── supabase/                 # Skema SQL tabel, kebijakan RLS, & panduan integrasi Supabase
└── test/                     # Pengujian UI/state Flutter & integrasi FFI Rust
```

---

## Prasyarat & Cara Menjalankan

### Prasyarat Lingkungan
- **Flutter SDK** (Dart SDK `^3.14.0`)
- **Java JDK 21** & **Android SDK**
- **Rust Toolchain** (`cargo`) + **Android NDK 27** (hanya diperlukan bila memodifikasi kode di `native/core/`)

### 1. Build Native Core Rust (Opsional jika ada perubahan di `native/core`)
```bash
# Pengujian unit Rust & build pustaka host (Windows/Linux/macOS)
cd native/core
cargo test --release
cargo build --release
```
Untuk kompilasi silang Android `arm64-v8a`, jalankan skrip `build-android-arm64.bat` (Windows) atau `build-android-all.bat` untuk seluruh 4 ABI (`arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`) agar tersalin ke `android/app/src/main/jniLibs/`.

### 2. Konfigurasi Environment (Opsional)
Salin templat konfigurasi bila ingin mengaktifkan autentikasi awan dan forum Supabase:
```bash
cp assets/env/.env.example assets/env/.env
```
Isi `SUPABASE_URL`, `SUPABASE_ANON_KEY`, dan (opsional) `SENTRY_DSN` pada `assets/env/.env`. Berkas `.env` sudah dikecualikan di `.gitignore`.

### 3. Pengujian & Build APK
```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

---

## Kredit Data & Teknologi
- **Framework UI**: Flutter (`PlusJakartaSans`, `flutter_map`, `latlong2`, `audioplayers`, `flutter_tts`, `flutter_local_notifications`, `geolocator`)
- **Mesin Inti**: Rust (`serde`, `serde_json`, `once_cell`) via `dart:ffi`
- **Data Jadwal**: GAPEKA 2026 DJKA & jaringan operasional KRL Commuter Line Indonesia
