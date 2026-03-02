# Integrasi Supabase Sepurku

Proyek ini bisa jalan **offline** (data jadwal dari aset GAPEKA + SharedPreferences).
Supabase opsional — aktif kalau file `.env` berisi kredensial yang valid.

## 1. Buat project di Supabase
- Buka https://supabase.com/dashboard → New project (gratis).
- Simpan **Project URL** dan **anon public key** (Project Settings → API).
- Jangan pakai `service_role` key di aplikasi.

## 2. Jalankan schema SQL
- Dashboard → SQL Editor → New query.
- Salankan seluruh isi `supabase/schema.sql`, lalu Run.
- Ini membuat tabel: profiles, favorites, trip_history, forum_threads, forum_replies,
  reports, schedules + RLS policies + storage buckets.

## 3. Isi kredensial lokal
```
cp assets/env/.env.example assets/env/.env
```
Lalu edit `assets/env/.env`:
```
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<anon public key>
```
File `.env` sudah masuk `.gitignore` — tidak akan ter-commit.

## 4. Build / jalankan
```
flutter pub get
flutter run
```
Saat start, aplikasi memuat `.env` dari aset. Kalau gagal/kosong,
`SupabaseService.isConfigured = false` dan semua halaman otomatis pakai mode offline.

## 5. Fitur yang tersambung ke Supabase
- **Akun** (tab): masuk/daftar/keluar via Supabase Auth.
- **Forum** (tab): buat thread, lihat thread, kirim balasan (butuh login).
- **Favorit**: tersimpan lokal; `SupabaseService.addFavorite/removeFavorite`
  siap dipanggil saat online.
- **Laporan**: `SupabaseService.createReport()` siap dipakai halaman lapor.
- **Riwayat pencarian**: `logSearch()` otomatis dipanggil setelah pencarian.

## 6. Mode offline
Tanpa `.env`, tab Forum/Akun menampilkan pesan "Supabase belum dikonfigurasi".
Data GAPEKA, favorit, alarm, dan widget tetap berfungsi normal.

## Catatan keamanan
- anon key memang publik, tapi akses diatur oleh Row Level Security (RLS).
- Jangan pernah menaruh service_role key di `.env` aplikasi.
- Untuk upload gambar laporan, gunakan bucket `reports` (sudah dibuat di schema).
