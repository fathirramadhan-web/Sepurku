# Pertahankan kelas Kotlin aplikasi (Activity, Service, BroadcastReceiver, Widget).
-keep class id.sepurku.sepurku.** { *; }

# Flutter & plugin memakai consumer ProGuard rules masing-masing dari AAR.
-dontwarn io.flutter.embedding.**
-dontwarn io.sentry.**
-dontwarn org.slf4j.**
