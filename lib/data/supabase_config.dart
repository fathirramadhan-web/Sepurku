/// Konfigurasi Supabase yang dibaca dari `assets/env/.env`.
/// Kalau file tidak ada atau kosong, [isConfigured] = false dan aplikasi
/// otomatis memakai data offline (aset GAPEKA + SharedPreferences).
class SupabaseConfig {
  const SupabaseConfig._({required this.url, required this.anonKey, this.sentryDsn = ''});

  final String url;
  final String anonKey;
  final String sentryDsn;

  bool get hasSentryDsn => sentryDsn.isNotEmpty && sentryDsn.startsWith('https://');

  /// Konfigurasi valid hanya kalau bukan placeholder dan key berbentuk JWT.
  bool get isConfigured =>
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      !url.contains('your-project-ref') &&
      !anonKey.contains('your-anon-key') &&
      anonKey.split('.').length == 3;

  static const empty = SupabaseConfig._(url: '', anonKey: '', sentryDsn: '');

  /// Parse isi file .env sederhana (KEY=VALUE, baris # diabaikan).
  static SupabaseConfig parse(String content) {
    final map = <String, String>{};
    for (final line in content.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final idx = trimmed.indexOf('=');
      if (idx <= 0) continue;
      final key = trimmed.substring(0, idx).trim();
      var value = trimmed.substring(idx + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      map[key] = value;
    }
    return SupabaseConfig._(
      url: map['SUPABASE_URL'] ?? '',
      anonKey: map['SUPABASE_ANON_KEY'] ?? '',
      sentryDsn: map['SENTRY_DSN'] ?? '',
    );
  }
}
