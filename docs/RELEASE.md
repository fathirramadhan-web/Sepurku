# Release

## Signing

APK/AAB release ditandatangani dengan keystore milik `android/sepurku-release.jks`
(di-ignore git). Kredensial dibaca Gradle dari `android/key.properties`:

```
storePassword=...
keyPassword=...
keyAlias=sepurku
storeFile=/absolute/path/to/sepurku-release.jks
```

Tanpa `key.properties`, build release jatuh ke debug key (hanya untuk uji lokal).

Keystore yang hilang berarti tidak bisa lagi memperbarui app di Play Store.
Simpan backup `sepurku-release.jks` dan passwordnya di tempat aman.

## GitHub Release

Workflow `.github/workflows/release.yml` jalan saat tag `v*` di-push:

```
git tag v0.1.0 && git push origin v0.1.0
```

Isi repository secret berikut agar signing di CI berhasil:

- `ANDROID_KEYSTORE_BASE64` — `base64 -w0 android/sepurku-release.jks`
- `ANDROID_STORE_PASSWORD` — password keystore (PKCS12: sama dengan key password)
- `ANDROID_KEY_ALIAS` — `sepurku`

Workflow mengunggah `app-release.apk` dan `app-release.aab` ke GitHub Release.
AAB dipakai untuk Play Store; APK untuk sideload.

## Play Store

1. Buat app di Play Console dengan package `id.sepurku.sepurku`.
2. Upload `app-release.aab`.
3. Naikkan `version:` di `pubspec.yaml` setiap rilis.
