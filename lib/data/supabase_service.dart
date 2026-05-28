import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

/// Klien Supabase untuk Sepurku.
/// Aman dipakai tanpa kredensial: [isConfigured] = false dan semua operasi
/// [SupabaseNotConfiguredException] dilempar agar UI bisa fallback ke offline.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  static const _envAsset = 'assets/env/.env';
  bool _initialized = false;
  SupabaseConfig _config = SupabaseConfig.empty;

  bool get isConfigured => _initialized && _config.isConfigured;
  SupabaseConfig get config => _config;

  /// Muat konfigurasi lalu inisialisasi Supabase.
  /// Aman dipanggil di platform non-Android.
  Future<void> initialize() async {
    if (_initialized) return;
    final config = await _loadConfig();
    if (!config.isConfigured) {
      _config = SupabaseConfig.empty;
      return;
    }
    await Supabase.initialize(
      url: config.url,
      anonKey: config.anonKey,
    );
    _config = config;
    _initialized = true;
  }

  /// Coba muat dari asset; kalau tidak ada, coba file dokumen (opsional).
  Future<SupabaseConfig> _loadConfig() async {
    try {
      final content = await rootBundle.loadString(_envAsset);
      return SupabaseConfig.parse(content);
    } on PlatformException {
      return SupabaseConfig.empty;
    } catch (_) {
      // File tak ditemukan atau aset rusak: perlakukan sebagai offline.
      return SupabaseConfig.empty;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  // ==========================================================
  // AUTH
  // ==========================================================
  User? get currentUser => isConfigured ? _client.auth.currentUser : null;

  Stream<AuthState> get authStateChanges =>
      isConfigured ? _client.auth.onAuthStateChange : const Stream.empty();

  Future<AuthResponse> signIn(String email, String password) async {
    _check();
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<AuthResponse> signUp(
    String email,
    String password, {
    String? username,
    String? displayName,
  }) async {
    _check();
    final hasMeta = username != null || displayName != null;
    return _client.auth.signUp(
      email: email,
      password: password,
      data: hasMeta
          ? {
              'username': ?username,
              'display_name': ?displayName,
            }
          : null,
    );
  }

  /// Verifikasi kode OTP 6 digit dari email saat pendaftaran.
  Future<AuthResponse> verifySignupOtp({
    required String email,
    required String token,
  }) async {
    _check();
    try {
      return await _client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: token,
      );
    } catch (_) {
      return await _client.auth.verifyOTP(
        type: OtpType.email,
        email: email,
        token: token,
      );
    }
  }

  /// Kirim ulang kode OTP verifikasi email pendaftaran.
  Future<void> resendSignupOtp(String email) async {
    _check();
    try {
      await _client.auth.resend(type: OtpType.signup, email: email);
    } catch (_) {
      await _client.auth.signInWithOtp(email: email, shouldCreateUser: false);
    }
  }

  Future<void> signOut() async {
    if (!isConfigured) return;
    await _client.auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    _check();
    await _client.auth.resetPasswordForEmail(email);
  }

  // ==========================================================
  // FAVORITES
  // ==========================================================
  Future<List<Map<String, dynamic>>> fetchFavorites() async {
    _check();
    final res = await _client
        .from('favorites')
        .select('station_code, station_name, region')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addFavorite(String stationCode, String stationName, String region) async {
    _check();
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Harus login untuk menyimpan favorit');
    await _client.from('favorites').upsert(
      {
        'user_id': user.id,
        'station_code': stationCode,
        'station_name': stationName,
        'region': region,
      },
      onConflict: 'user_id,station_code',
    );
  }

  Future<void> removeFavorite(String stationCode) async {
    _check();
    await _client.from('favorites').delete().eq('station_code', stationCode);
  }

  // ==========================================================
  // FORUM
  // ==========================================================
  Future<List<Map<String, dynamic>>> fetchThreads({int limit = 30}) async {
    _check();
    final res = await _client
        .from('forum_threads')
        .select('id, title, body, author_id, station_code, reply_count, created_at')
        .order('is_pinned', ascending: false)
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchReplies(String threadId) async {
    _check();
    final res = await _client
        .from('forum_replies')
        .select('id, body, author_id, created_at')
        .eq('thread_id', threadId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<Map<String, dynamic>> createThread({
    required String title,
    required String body,
    String? stationCode,
  }) async {
    _check();
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Harus login untuk membuat thread');
    final res = await _client.from('forum_threads').insert({
      'author_id': user.id,
      'title': title,
      'body': body,
      'station_code': ?stationCode,
    }).select().single();
    return res;
  }

  Future<Map<String, dynamic>> createReply({
    required String threadId,
    required String body,
  }) async {
    _check();
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Harus login untuk membalas');
    final res = await _client.from('forum_replies').insert({
      'thread_id': threadId,
      'author_id': user.id,
      'body': body,
    }).select().single();
    return res;
  }

  // ==========================================================
  // REPORTS
  // ==========================================================
  Future<Map<String, dynamic>> createReport({
    required String category,
    required String severity,
    required String description,
    String? stationCode,
    String? trainServiceId,
  }) async {
    _check();
    final user = _client.auth.currentUser;
    final res = await _client.from('reports').insert({
      'category': category,
      'severity': severity,
      'description': description,
      'station_code': ?stationCode,
      'train_service_id': ?trainServiceId,
      if (user != null) 'reporter_id': user.id,
    }).select().single();
    return res;
  }

  Future<List<Map<String, dynamic>>> fetchMyReports() async {
    _check();
    final user = _client.auth.currentUser;
    if (user == null) return [];
    final res = await _client
        .from('reports')
        .select('id, station_code, train_service_id, category, severity, description, status, created_at')
        .eq('reporter_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  // ==========================================================
  // TRIP HISTORY
  // ==========================================================
  Future<void> logSearch({
    required String fromStation,
    required String toStation,
    String? serviceId,
    String? departureTime,
    String? arrivalTime,
  }) async {
    if (!isConfigured) return;
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      await _client.from('trip_history').insert({
        'user_id': user.id,
        'from_station': fromStation,
        'to_station': toStation,
        'service_id': ?serviceId,
        'departure_time': ?departureTime,
        'arrival_time': ?arrivalTime,
      });
    } catch (_) {
      // Gagal log search: abaikan (tidak kritis).
    }
  }

  void _check() {
    if (!isConfigured) {
      throw SupabaseNotConfiguredException();
    }
  }
}

/// Dilempar saat operasi Supabase dipanggil tapi service belum dikonfigurasi.
class SupabaseNotConfiguredException implements Exception {
  const SupabaseNotConfiguredException();
  @override
  String toString() => 'Supabase belum dikonfigurasi. Jalankan skrip setup & isi .env.';
}
