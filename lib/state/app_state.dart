import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/theme/sk_theme.dart';
import '../core/sensor_bridge.dart';
import '../core/tk_core.dart';
import '../core/widget_bridge.dart';
import '../data/krl_data.dart';
import '../data/supabase_service.dart';
import '../services/alarm_service.dart';

class NearbyPlace {
  const NearbyPlace({
    required this.id,
    required this.stationCode,
    required this.name,
    required this.category,
    required this.description,
    required this.lat,
    required this.lon,
    this.walkMinutes = 5,
    this.photoPath,
  });

  final String id;
  final String stationCode;
  final String name;
  final String category;
  final String description;
  final double lat;
  final double lon;
  final int walkMinutes;
  final String? photoPath;

  Map<String, dynamic> toJson() => {
        'id': id,
        'stationCode': stationCode,
        'name': name,
        'category': category,
        'description': description,
        'lat': lat,
        'lon': lon,
        'walkMinutes': walkMinutes,
        'photoPath': photoPath,
      };

  factory NearbyPlace.fromJson(Map<String, dynamic> j) => NearbyPlace(
        id: j['id'] as String,
        stationCode: j['stationCode'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        description: j['description'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        walkMinutes: (j['walkMinutes'] as int?) ?? 5,
        photoPath: j['photoPath'] as String?,
      );
}

class ForumReplyItem {
  const ForumReplyItem({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String authorName;
  final String authorHandle;
  final String body;
  final DateTime createdAt;
}

class ForumPostItem {
  const ForumPostItem({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorHandle,
    required this.corridor,
    required this.body,
    required this.createdAt,
    this.likes = 0,
    this.likedByMe = false,
    this.replies = const [],
    this.shareFrom,
    this.shareTo,
    this.shareDuration,
    this.imagePath,
    this.isOfficial = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String authorHandle;
  final String corridor;
  final String body;
  final DateTime createdAt;
  final int likes;
  final bool likedByMe;
  final List<ForumReplyItem> replies;
  final String? shareFrom;
  final String? shareTo;
  final String? shareDuration;
  final String? imagePath;
  final bool isOfficial;

  ForumPostItem copyWith({
    int? likes,
    bool? likedByMe,
    List<ForumReplyItem>? replies,
  }) =>
      ForumPostItem(
        id: id,
        authorId: authorId,
        authorName: authorName,
        authorHandle: authorHandle,
        corridor: corridor,
        body: body,
        createdAt: createdAt,
        likes: likes ?? this.likes,
        likedByMe: likedByMe ?? this.likedByMe,
        replies: replies ?? this.replies,
        shareFrom: shareFrom,
        shareTo: shareTo,
        shareDuration: shareDuration,
        imagePath: imagePath,
        isOfficial: isOfficial,
      );
}

class TripRecord {
  const TripRecord({
    required this.id,
    required this.fromName,
    required this.toName,
    required this.lineName,
    required this.departureTime,
    required this.durationMin,
    required this.distanceKm,
    required this.completedAt,
    required this.stationCount,
  });

  final String id;
  final String fromName;
  final String toName;
  final String lineName;
  final String departureTime;
  final int durationMin;
  final double distanceKm;
  final DateTime completedAt;
  final int stationCount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromName': fromName,
        'toName': toName,
        'lineName': lineName,
        'departureTime': departureTime,
        'durationMin': durationMin,
        'distanceKm': distanceKm,
        'completedAt': completedAt.toIso8601String(),
        'stationCount': stationCount,
      };

  factory TripRecord.fromJson(Map<String, dynamic> j) => TripRecord(
        id: j['id'] as String,
        fromName: j['fromName'] as String,
        toName: j['toName'] as String,
        lineName: j['lineName'] as String,
        departureTime: j['departureTime'] as String,
        durationMin: j['durationMin'] as int,
        distanceKm: (j['distanceKm'] as num).toDouble(),
        completedAt: DateTime.parse(j['completedAt'] as String),
        stationCount: j['stationCount'] as int,
      );
}

class ActiveTripSession {
  ActiveTripSession({
    required this.fromCode,
    required this.fromName,
    required this.toCode,
    required this.toName,
    required this.lineName,
    required this.etaText,
    required this.stationCodes,
    required this.stationNames,
    required this.transitIndex,
    required this.transitNote,
    required this.startedAt,
    required this.totalKm,
    this.stationCoords,
    this.currentIndex = 0,
    this.batterySaver = false,
    this.autoProgress = false,
  });

  final String fromCode;
  final String fromName;
  final String toCode;
  final String toName;
  final String lineName;
  final String etaText;
  final List<String> stationCodes;
  final List<String> stationNames;
  final Map<String, (double, double)>? stationCoords;
  final int? transitIndex;
  final String? transitNote;
  final DateTime startedAt;
  final double totalKm;
  int currentIndex;
  bool batterySaver;
  bool autoProgress;
  final Set<int> alertedThresholds = {};
  bool transitAlerted = false;
  String? lastAlertMessage;
  double? gpsNearestMeters;

  bool get antiBablasTriggered => alertedThresholds.isNotEmpty || transitAlerted;
  int get stationsLeft => (stationNames.length - 1 - currentIndex).clamp(0, 999);
  String get currentStationName =>
      stationNames.isEmpty ? fromName : stationNames[currentIndex.clamp(0, stationNames.length - 1)];
  String get nextStationName {
    if (currentIndex + 1 < stationNames.length) return stationNames[currentIndex + 1];
    return toName;
  }
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime time;
  final bool read;
}

class CommunityUser {
  const CommunityUser({
    required this.id,
    required this.name,
    required this.handle,
    required this.homeLine,
  });

  final String id;
  final String name;
  final String handle;
  final String homeLine;
}

/// State global Sepurku (auth, onboarding, tema, perjalanan aktif, forum, sosial, pengaturan).
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  // Auth & Profil
  bool _loggedIn = false;
  bool _onboardingDone = false;
  String _email = '';
  String _displayName = 'Penumpang Sepurku';
  String _username = '';
  String? _avatarPath;
  String? _pendingVerifyEmail;
  String _pendingFullName = '';

  // Status jaringan & perangkat nyata
  bool _checkingNetwork = false;
  bool _networkOnline = false;
  bool _supabaseReachable = false;
  bool _osmReachable = false;
  int? _networkLatencyMs;
  DateTime? _networkLastChecked;
  int _gapekaStations = 0;
  int _gapekaServices = 0;
  int _simTickCounter = 0;

  // Shell tab index (0..5)
  int _tabIndex = 0;

  // Tema & Aksesibilitas
  ThemeMode _themeMode = ThemeMode.light;
  SkPaletteId _paletteId = SkPaletteId.navy;
  double _textScale = 1.0;
  bool _reduceMotion = false;

  // Pengaturan Lokasi & Notifikasi
  bool _locationPermissionGranted = false;
  bool _notifPermissionGranted = true;
  bool _autoDetectKrl = true;
  bool _notifVibration = true;
  bool _notifSound = true;
  int _stationsBeforeAlert = 3;

  // Stasiun bawaan & jelajahi
  String _homeStationCode = 'BOO';
  String _workStationCode = 'SUD';
  String _exploreStationCode = 'SUD';
  String _scheduleStationCode = 'BKS';

  // Perjalanan aktif
  ActiveTripSession? _activeTrip;
  Timer? _tripTicker;
  StreamSubscription<TripPosition>? _posSub;
  TripPosition? _livePosition;

  // Data pengguna & komunitas
  final Set<String> _favoriteRoutes = {};
  List<TripRecord> _history = [];
  Map<String, List<NearbyPlace>> _nearbyPlaces = {};
  List<ForumPostItem> _posts = [];
  final Set<String> _followingIds = {};
  final Set<String> _blockedIds = {};
  final List<AppNotificationItem> _notifications = [];
  final List<Map<String, String>> _submittedReports = [];

  static const List<CommunityUser> directoryUsers = [
    CommunityUser(id: 'u_official', name: 'Sepurku Official', handle: 'sepurku_id', homeLine: 'Cirebon & KRL'),
    CommunityUser(id: 'u_rangga', name: 'Rangga Dwi Permana', handle: 'ranggadwi', homeLine: 'Cikarang Loop'),
    CommunityUser(id: 'u_naopal', name: 'Naopal Najib', handle: 'naopal', homeLine: 'Bogor / Nambo'),
    CommunityUser(id: 'u_sari', name: 'Sari Cirebon', handle: 'sari_cirebon', homeLine: 'KA Cakrabuana'),
  ];

  // Getters
  bool get loggedIn => _loggedIn || SupabaseService.instance.currentUser != null;
  bool get onboardingDone => _onboardingDone;
  String? get pendingVerifyEmail => _pendingVerifyEmail;
  bool get checkingNetwork => _checkingNetwork;
  bool get networkOnline => _networkOnline;
  bool get supabaseReachable => _supabaseReachable;
  bool get osmReachable => _osmReachable;
  int? get networkLatencyMs => _networkLatencyMs;
  DateTime? get networkLastChecked => _networkLastChecked;
  int get gapekaStations => _gapekaStations;
  int get gapekaServices => _gapekaServices;
  String get email => SupabaseService.instance.currentUser?.email ?? _email;
  String get displayName => _displayName;
  String get username => _username;
  String? get avatarPath => _avatarPath;
  int get tabIndex => _tabIndex;
  ThemeMode get themeMode => _themeMode;
  SkPaletteId get paletteId => _paletteId;
  double get textScale => _textScale;
  bool get reduceMotion => _reduceMotion;
  bool get locationPermissionGranted => _locationPermissionGranted;
  bool get notifPermissionGranted => _notifPermissionGranted;
  bool get autoDetectKrl => _autoDetectKrl;
  bool get notifVibration => _notifVibration;
  bool get notifSound => _notifSound;
  int get stationsBeforeAlert => _stationsBeforeAlert;
  String get homeStationCode => _homeStationCode;
  String get workStationCode => _workStationCode;
  String get exploreStationCode => _exploreStationCode;
  String get scheduleStationCode => _scheduleStationCode;
  ActiveTripSession? get activeTrip => _activeTrip;
  TripPosition? get livePosition => _livePosition;
  Set<String> get favoriteRoutes => _favoriteRoutes;
  List<TripRecord> get history => List.unmodifiable(_history);
  List<AppNotificationItem> get notifications => List.unmodifiable(_notifications);
  List<ForumPostItem> get posts =>
      _posts.where((p) => !_blockedIds.contains(p.authorId)).toList(growable: false);
  Set<String> get followingIds => _followingIds;
  Set<String> get blockedIds => _blockedIds;
  List<Map<String, String>> get submittedReports => List.unmodifiable(_submittedReports);

  List<NearbyPlace> placesFor(String stationCode) =>
      List.unmodifiable(_nearbyPlaces[stationCode] ?? const []);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _loggedIn = prefs.getBool('sk_logged_in') ?? false;
    _onboardingDone = prefs.getBool('sk_onboarding_done') ?? false;
    _pendingVerifyEmail = null;
    _pendingFullName = '';
    _activeTrip = null;
    _livePosition = null;
    _notifications.clear();
    _submittedReports.clear();
    _email = prefs.getString('sk_email') ?? '';
    _displayName = prefs.getString('sk_display_name') ?? 'Penumpang Sepurku';
    _username = prefs.getString('sk_username') ?? '';
    _avatarPath = prefs.getString('sk_avatar_path');

    final tm = prefs.getInt('sk_theme_mode') ?? 1;
    _themeMode = ThemeMode.values[tm.clamp(0, 2)];
    final pid = prefs.getInt('sk_palette_id') ?? 0;
    _paletteId = SkPaletteId.values[pid.clamp(0, 2)];
    _textScale = prefs.getDouble('sk_text_scale') ?? 1.0;
    _reduceMotion = prefs.getBool('sk_reduce_motion') ?? false;

    _locationPermissionGranted = prefs.getBool('sk_loc_granted') ?? false;
    _notifPermissionGranted = prefs.getBool('sk_notif_granted') ?? true;
    _autoDetectKrl = prefs.getBool('sk_auto_krl') ?? true;
    _notifVibration = prefs.getBool('sk_notif_vib') ?? true;
    _notifSound = prefs.getBool('sk_notif_snd') ?? true;
    _stationsBeforeAlert = prefs.getInt('sk_stations_before') ?? 3;

    _homeStationCode = prefs.getString('sk_home_st') ?? 'BOO';
    _workStationCode = prefs.getString('sk_work_st') ?? 'SUD';
    _exploreStationCode = prefs.getString('sk_explore_st') ?? 'SUD';
    _scheduleStationCode = prefs.getString('sk_sched_st') ?? 'BKS';

    _favoriteRoutes
      ..clear()
      ..addAll(prefs.getStringList('sk_fav_routes') ?? []);
    _followingIds
      ..clear()
      ..addAll(prefs.getStringList('sk_following') ?? []);
    _blockedIds
      ..clear()
      ..addAll(prefs.getStringList('sk_blocked') ?? []);

    final histRaw = prefs.getString('sk_trip_history');
    if (histRaw != null) {
      try {
        final list = (jsonDecode(histRaw) as List).cast<Map<String, dynamic>>();
        _history = list.map(TripRecord.fromJson).toList();
      } catch (_) {
        _history = [];
      }
    } else {
      _history = [];
    }

    _seedNearbyPlaces();
    final placesRaw = prefs.getString('sk_custom_places');
    if (placesRaw != null) {
      try {
        final list = (jsonDecode(placesRaw) as List).cast<Map<String, dynamic>>();
        for (final j in list) {
          final p = NearbyPlace.fromJson(j);
          _nearbyPlaces.putIfAbsent(p.stationCode, () => []).add(p);
        }
      } catch (_) {}
    }

    _seedForumPosts();
    notifyListeners();
    unawaited(_syncHomeWidgets());
    unawaited(checkDeviceHealth());
  }

  Future<void> _syncHomeWidgets() async {
    try {
      final home = KrlNetwork.stations[_homeStationCode] ?? KrlNetwork.stations['BOO']!;
      final work = KrlNetwork.stations[_workStationCode] ?? KrlNetwork.stations['SUD']!;
      final deps = KrlNetwork.nextDepartures(home.code, count: 1);
      final depLabel = deps.isEmpty
          ? 'Lihat jadwal stasiun'
          : '${deps.first.departureTime} → ${deps.first.destinationName}';
      await WidgetBridge.instance.update(
        widgetId: 'next_departure',
        title: 'Stasiun ${home.name}',
        subtitle: depLabel,
      );
      await WidgetBridge.instance.update(
        widgetId: 'daily_route',
        title: '${home.name} → ${work.name}',
        subtitle: 'Rute harian Sepurku',
      );
    } catch (_) {}
  }

  /// Cek status jaringan internet nyata (DNS/HTTP probe), server komunitas, Peta OSM, GAPEKA, & izin GPS.
  Future<void> checkDeviceHealth() async {
    if (_checkingNetwork) return;
    _checkingNetwork = true;
    notifyListeners();

    final sw = Stopwatch()..start();
    bool online = false;
    bool osmOk = false;
    bool supaOk = false;
    int? latency;

    try {
      final addrs = await InternetAddress.lookup('tile.openstreetmap.org')
          .timeout(const Duration(seconds: 3));
      if (addrs.isNotEmpty) {
        online = true;
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
        try {
          final req = await client
              .headUrl(Uri.parse('https://tile.openstreetmap.org/0/0/0.png'))
              .timeout(const Duration(seconds: 3));
          final res = await req.close().timeout(const Duration(seconds: 3));
          await res.drain<void>();
          osmOk = res.statusCode < 500;
          latency = sw.elapsedMilliseconds;
        } catch (_) {
          // DNS resolved but tile probe blocked/timed out
        } finally {
          client.close(force: true);
        }
      }
    } catch (_) {
      online = false;
    }

    if (online && SupabaseService.instance.isConfigured) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      try {
        final cfg = SupabaseService.instance.config;
        if (cfg.url.isNotEmpty) {
          final req = await client
              .getUrl(Uri.parse('${cfg.url}/auth/v1/health'))
              .timeout(const Duration(seconds: 3));
          if (cfg.anonKey.isNotEmpty) {
            req.headers.set('apikey', cfg.anonKey);
          }
          final res = await req.close().timeout(const Duration(seconds: 3));
          await res.drain<void>();
          supaOk = res.statusCode < 500;
          latency ??= sw.elapsedMilliseconds;
        }
      } catch (_) {
        supaOk = false;
      } finally {
        client.close(force: true);
      }
    }

    try {
      final st = TkCore.instance().call('stats', {});
      _gapekaStations = (st['stations'] as int?) ?? 0;
      _gapekaServices = (st['services'] as int?) ?? 0;
    } catch (_) {}

    try {
      final perm = await Geolocator.checkPermission();
      _locationPermissionGranted =
          perm == LocationPermission.always || perm == LocationPermission.whileInUse;
    } catch (_) {}

    _networkOnline = online;
    _osmReachable = osmOk;
    _supabaseReachable = supaOk;
    _networkLatencyMs = latency ?? (online ? sw.elapsedMilliseconds : null);
    _networkLastChecked = DateTime.now();
    _checkingNetwork = false;
    unawaited(WidgetBridge.instance.update(
      widgetId: 'service_status',
      title: online ? 'Sepurku Online' : 'Sepurku Offline',
      subtitle: _gapekaStations > 0
          ? 'GAPEKA $_gapekaStations stasiun siap'
          : 'Jadwal lokal siap',
    ));
    notifyListeners();
  }

  void _seedNearbyPlaces() {
    _nearbyPlaces = {
      'CN': [
        const NearbyPlace(
          id: 'p_cn_1',
          stationCode: 'CN',
          name: 'Empal Gentong H. Apud',
          category: 'Kuliner',
          description: 'Kuliner khas Cirebon dekat Stasiun Kejaksan (Cirebon).',
          lat: -6.7062,
          lon: 108.5521,
          walkMinutes: 8,
        ),
        const NearbyPlace(
          id: 'p_cn_2',
          stationCode: 'CN',
          name: 'Alun-Alun Kejaksan Cirebon',
          category: 'Taman & Ruang Publik',
          description: 'Area santai dan Masjid Raya At-Taqwa di depan kawasan stasiun.',
          lat: -6.7105,
          lon: 108.5582,
          walkMinutes: 6,
        ),
      ],
      'BOO': [
        const NearbyPlace(
          id: 'p_boo_1',
          stationCode: 'BOO',
          name: 'Alun-Alun Kota Bogor',
          category: 'Taman & Ruang Publik',
          description: 'Terhubung langsung di depan pintu keluar Stasiun Bogor.',
          lat: -6.5952,
          lon: 106.7916,
          walkMinutes: 2,
        ),
      ],
    };
  }

  void _seedForumPosts() {
    final now = DateTime.now();
    _posts = [
      ForumPostItem(
        id: 'fp_1',
        authorId: 'u_official',
        authorName: 'Sepurku Official',
        authorHandle: 'sepurku_id',
        corridor: 'Cirebon',
        body: 'Sugeng rawuh di Sepurku! Pantau jadwal KRL & Kereta Antar Kota GAPEKA 2026 langsung dari genggamanmu.',
        createdAt: now.subtract(const Duration(hours: 3)),
        likes: 12,
        isOfficial: true,
        replies: [
          ForumReplyItem(
            id: 'r_1',
            authorName: 'Sari Cirebon',
            authorHandle: 'sari_cirebon',
            body: 'Mantap! Rute Cakrabuana ke Cirebon langsung muncul lengkap.',
            createdAt: now.subtract(const Duration(hours: 2)),
          ),
        ],
      ),
      ForumPostItem(
        id: 'fp_2',
        authorId: 'u_rangga',
        authorName: 'Rangga Dwi Permana',
        authorHandle: 'ranggadwi',
        corridor: 'Cikarang',
        body: 'Lintas Manggarai – Sudirman pagi ini ramai lancar, peron 6 arah Kampung Bandan aman.',
        createdAt: now.subtract(const Duration(hours: 6)),
        likes: 4,
      ),
      ForumPostItem(
        id: 'fp_3',
        authorId: 'u_naopal',
        authorName: 'Naopal Najib',
        authorHandle: 'naopal',
        corridor: 'Bogor',
        body: 'Berbagi ringkasan perjalanan pagi tadi pakai kartu Sepurku ✨ #DailyCommutingAssistant',
        createdAt: now.subtract(const Duration(days: 1)),
        likes: 9,
        shareFrom: 'Bojonggede',
        shareTo: 'Sudirman',
        shareDuration: '1j 06m',
      ),
    ];
  }

  // Navigation
  void setTab(int idx) {
    _tabIndex = idx.clamp(0, 5);
    notifyListeners();
  }

  // Auth actions
  Future<String?> signIn({required String email, required String password}) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) return 'Masukkan email yang valid.';
    if (password.length < 6) return 'Kata sandi minimal 6 karakter.';

    if (SupabaseService.instance.isConfigured) {
      try {
        final res = await SupabaseService.instance.signIn(cleanEmail, password);
        _email = res.user?.email ?? cleanEmail;
        final metaName = res.user?.userMetadata?['display_name'] as String?;
        if (metaName != null && metaName.isNotEmpty) _displayName = metaName;
      } catch (e) {
        return 'Email atau kata sandi salah. Coba lagi.';
      }
    } else {
      _email = cleanEmail;
      if (_displayName == 'Penumpang Sepurku') {
        _displayName = cleanEmail.split('@').first;
      }
    }
    _loggedIn = true;
    await _saveAuth();
    notifyListeners();
    return null;
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim();
    if (cleanName.length < 2) return 'Nama lengkap minimal 2 karakter.';
    if (!cleanEmail.contains('@')) return 'Masukkan email yang valid.';
    if (password.length < 8) return 'Kata sandi minimal 8 karakter.';

    if (SupabaseService.instance.isConfigured) {
      try {
        final res = await SupabaseService.instance.signUp(
          cleanEmail,
          password,
          username: cleanName.toLowerCase().replaceAll(' ', '_'),
          displayName: cleanName,
        );
        // Jika project Supabase masih auto-confirm session, paksa alur OTP email tetap berjalan.
        if (res.session != null) {
          await SupabaseService.instance.signOut();
          await SupabaseService.instance.resendSignupOtp(cleanEmail);
        }
      } catch (e) {
        return 'Gagal mendaftar: $e';
      }
    }
    _pendingFullName = cleanName;
    _pendingVerifyEmail = cleanEmail;
    _displayName = cleanName;
    _email = cleanEmail;
    notifyListeners();
    return null;
  }

  /// Verifikasi kode OTP 6 digit untuk menyelesaikan pendaftaran akun.
  Future<String?> verifyEmailOtp(String code) async {
    final cleanCode = code.trim();
    final targetEmail = _pendingVerifyEmail ?? _email;
    if (cleanCode.length != 6 || int.tryParse(cleanCode) == null) {
      return 'Masukkan kode verifikasi 6 digit angka.';
    }
    if (SupabaseService.instance.isConfigured) {
      try {
        await SupabaseService.instance.verifySignupOtp(
          email: targetEmail,
          token: cleanCode,
        );
      } catch (e) {
        return 'Kode verifikasi salah atau kedaluwarsa. Coba lagi atau kirim ulang kode.';
      }
    }
    _displayName = _pendingFullName.isNotEmpty ? _pendingFullName : targetEmail.split('@').first;
    _email = targetEmail;
    _pendingVerifyEmail = null;
    _loggedIn = true;
    await _saveAuth();
    notifyListeners();
    return null;
  }

  Future<String?> resendVerificationOtp() async {
    final targetEmail = _pendingVerifyEmail;
    if (targetEmail == null || targetEmail.isEmpty) return 'Email tidak ditemukan.';
    if (!SupabaseService.instance.isConfigured) return null;
    try {
      await SupabaseService.instance.resendSignupOtp(targetEmail);
      return null;
    } catch (e) {
      return 'Gagal mengirim ulang kode: $e';
    }
  }

  void cancelPendingVerification() {
    _pendingVerifyEmail = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (_activeTrip != null) {
      await cancelActiveTrip();
    }
    await SupabaseService.instance.signOut();
    _loggedIn = false;
    await _saveAuth();
    notifyListeners();
  }

  Future<void> deleteAccountLocal() async {
    await signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _email = '';
    _displayName = 'Penumpang Sepurku';
    _username = '';
    _avatarPath = null;
    _pendingVerifyEmail = null;
    _pendingFullName = '';
    _history = [];
    _favoriteRoutes.clear();
    _followingIds.clear();
    _blockedIds.clear();
    _notifications.clear();
    _submittedReports.clear();
    _homeStationCode = 'BOO';
    _workStationCode = 'SUD';
    _exploreStationCode = 'SUD';
    _scheduleStationCode = 'BKS';
    _tabIndex = 0;
    _onboardingDone = false;
    _seedNearbyPlaces();
    _seedForumPosts();
    notifyListeners();
  }

  Future<void> _saveAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_logged_in', _loggedIn);
    await prefs.setString('sk_email', _email);
    await prefs.setString('sk_display_name', _displayName);
    await prefs.setString('sk_username', _username);
    if (_avatarPath != null) await prefs.setString('sk_avatar_path', _avatarPath!);
  }

  Future<void> setDisplayName(String name) async {
    if (name.trim().isEmpty) return;
    _displayName = name.trim();
    await _saveAuth();
    notifyListeners();
  }

  Future<void> setUsername(String handle) async {
    final clean = handle.trim().replaceAll('@', '').toLowerCase();
    if (clean.length < 3) return;
    _username = clean;
    await _saveAuth();
    notifyListeners();
  }

  Future<void> setAvatarPath(String path) async {
    _avatarPath = path;
    await _saveAuth();
    notifyListeners();
  }

  // Onboarding
  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_onboarding_done', true);
    notifyListeners();
  }

  Future<void> restartOnboarding() async {
    _onboardingDone = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_onboarding_done', false);
    notifyListeners();
  }

  Future<void> setHomeStation(String code) async {
    _homeStationCode = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sk_home_st', code);
    unawaited(_syncHomeWidgets());
    notifyListeners();
  }

  Future<void> setWorkStation(String code) async {
    _workStationCode = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sk_work_st', code);
    unawaited(_syncHomeWidgets());
    notifyListeners();
  }

  void setExploreStation(String code) {
    _exploreStationCode = code;
    SharedPreferences.getInstance().then((p) => p.setString('sk_explore_st', code));
    notifyListeners();
  }

  void setScheduleStation(String code) {
    _scheduleStationCode = code;
    SharedPreferences.getInstance().then((p) => p.setString('sk_sched_st', code));
    notifyListeners();
  }

  // Theme & Accessibility
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sk_theme_mode', mode.index);
    notifyListeners();
  }

  Future<void> setPalette(SkPaletteId id) async {
    _paletteId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sk_palette_id', id.index);
    notifyListeners();
  }

  Future<void> setTextScale(double scale) async {
    _textScale = scale.clamp(0.85, 1.45);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sk_text_scale', _textScale);
    notifyListeners();
  }

  Future<void> setReduceMotion(bool v) async {
    _reduceMotion = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_reduce_motion', v);
    notifyListeners();
  }

  // Permissions & Notifications
  Future<void> setLocationGranted(bool v) async {
    _locationPermissionGranted = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_loc_granted', v);
    notifyListeners();
  }

  Future<void> setNotifGranted(bool v) async {
    _notifPermissionGranted = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_notif_granted', v);
    notifyListeners();
  }

  Future<void> setAutoDetectKrl(bool v) async {
    _autoDetectKrl = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_auto_krl', v);
    notifyListeners();
  }

  Future<void> setNotifVibration(bool v) async {
    _notifVibration = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_notif_vib', v);
    notifyListeners();
  }

  Future<void> setNotifSound(bool v) async {
    _notifSound = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sk_notif_snd', v);
    notifyListeners();
  }

  Future<void> setStationsBeforeAlert(int n) async {
    _stationsBeforeAlert = n;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sk_stations_before', n);
    notifyListeners();
  }

  // Favorites
  bool isRouteFavorite(String from, String to) => _favoriteRoutes.contains('$from->$to');

  Future<void> toggleFavoriteRoute(String from, String to) async {
    final key = '$from->$to';
    if (_favoriteRoutes.contains(key)) {
      _favoriteRoutes.remove(key);
    } else {
      _favoriteRoutes.add(key);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sk_fav_routes', _favoriteRoutes.toList());
    notifyListeners();
  }

  // Active Trip & Pengingat Anti Bablas
  Future<void> startActiveTrip(ActiveTripSession session) async {
    _tripTicker?.cancel();
    _posSub?.cancel();
    _simTickCounter = 0;
    _activeTrip = session;
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Perjalanan dimulai: ${session.fromName} → ${session.toName}',
        body: 'Pengingat Anti Bablas aktif $_stationsBeforeAlert stasiun sebelum tujuan.',
        time: DateTime.now(),
      ),
    );
    try {
      await SensorBridge.instance.startTracking();
      _posSub = SensorBridge.instance.positionStream().listen((pos) {
        _livePosition = pos;
        _updateStationFromGps(pos);
        notifyListeners();
      });
    } catch (_) {}

    _tripTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final trip = _activeTrip;
      if (trip != null && trip.autoProgress && trip.stationsLeft > 0) {
        _simTickCounter++;
        if (_simTickCounter >= 8) {
          _simTickCounter = 0;
          advanceStationStep();
          return;
        }
      }
      notifyListeners();
    });

    await _evaluateAntiBablas(initialStart: true);
    notifyListeners();
  }

  double _haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  void _updateStationFromGps(TripPosition pos) {
    final trip = _activeTrip;
    if (trip == null) return;
    double bestDist = double.infinity;
    int bestIdx = trip.currentIndex;
    for (var i = trip.currentIndex; i < trip.stationCodes.length; i++) {
      final code = trip.stationCodes[i];
      double? lat;
      double? lon;
      final ic = trip.stationCoords?[code];
      if (ic != null) {
        lat = ic.$1;
        lon = ic.$2;
      } else {
        final krl = KrlNetwork.stations[code];
        if (krl != null) {
          lat = krl.lat;
          lon = krl.lon;
        }
      }
      if (lat == null || lon == null) continue;
      final d = _haversineMeters(pos.lat, pos.lon, lat, lon);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    if (bestDist.isFinite) {
      trip.gpsNearestMeters = bestDist;
    }
    if (bestDist < 380 && bestIdx > trip.currentIndex) {
      trip.currentIndex = bestIdx;
      unawaited(_evaluateAntiBablas());
    }
  }

  void advanceStationStep() {
    final trip = _activeTrip;
    if (trip == null) return;
    if (trip.currentIndex + 1 < trip.stationNames.length) {
      trip.currentIndex++;
      unawaited(_evaluateAntiBablas());
      notifyListeners();
    }
  }

  void toggleAutoProgress(bool v) {
    final trip = _activeTrip;
    if (trip == null) return;
    trip.autoProgress = v;
    _simTickCounter = 0;
    notifyListeners();
  }

  Future<void> _evaluateAntiBablas({bool initialStart = false}) async {
    final trip = _activeTrip;
    if (trip == null) return;
    final left = trip.stationsLeft;

    if (!initialStart || left <= _stationsBeforeAlert) {
      // Cek stasiun transit sebelum/saat titik transit (independen agar tidak terlewati bila GPS melompat).
      if (trip.transitIndex != null &&
          !trip.transitAlerted &&
          trip.currentIndex >= trip.transitIndex! - 1 &&
          trip.currentIndex <= trip.transitIndex!) {
        trip.transitAlerted = true;
        final trName = trip.stationNames[trip.transitIndex!];
        final atTransit = trip.currentIndex == trip.transitIndex!;
        final msg = atTransit
            ? 'Saatnya transit di Stasiun $trName (${trip.transitNote ?? "Pindah jalur"})'
            : 'Transit di depan: Stasiun $trName (${trip.transitNote ?? "Pindah jalur"})';
        trip.lastAlertMessage = msg;
        await _dispatchAntiBablasCue(
          title: atTransit ? 'Transit Sekarang di $trName' : 'Siap Transit di $trName',
          body: msg,
          speech: atTransit
              ? 'Perhatian, Anda tiba di stasiun transit $trName. Silakan pindah kereta.'
              : 'Perhatian, satu stasiun lagi transit di Stasiun $trName. Bersiap pindah kereta.',
          assetClip: 'announce_transit.mp3',
          playBell: _notifSound,
        );
        notifyListeners();
      }
      if (left <= _stationsBeforeAlert && !trip.alertedThresholds.contains(left)) {
        trip.alertedThresholds.add(left);
        final isArrival = left == 0;
        final title = isArrival
            ? 'Tiba di ${trip.toName}!'
            : 'Anti Bablas: $left stasiun menuju ${trip.toName}';
        final speech = isArrival
            ? 'Perhatian, Anda telah tiba di stasiun tujuan ${trip.toName}. Pastikan barang bawaan Anda tidak tertinggal.'
            : (left == 1
                ? 'Satu stasiun lagi menuju stasiun tujuan ${trip.toName}. Bersiap untuk turun.'
                : '$left stasiun lagi menuju stasiun tujuan ${trip.toName}.');
        final body = isArrival
            ? 'Kereta sampai di ${trip.toName}. Segera turun di peron tujuan.'
            : 'Berikutnya ${trip.nextStationName} • Sisa $left stasiun sebelum ${trip.toName}.';
        trip.lastAlertMessage = body;
        await _dispatchAntiBablasCue(
          title: title,
          body: body,
          speech: speech,
          assetClip: isArrival
              ? 'announce_arrived.mp3'
              : switch (left) {
                  1 => 'announce_1.mp3',
                  2 => 'announce_2.mp3',
                  3 => 'announce_3.mp3',
                  4 => 'announce_4.mp3',
                  _ => 'announce_5.mp3',
                },
          playBell: _notifSound && (isArrival || left == 1),
        );
        notifyListeners();
      }
    }

    try {
      await WidgetBridge.instance.update(
        widgetId: 'active_trip',
        title: left == 0 ? 'Tiba di ${trip.toName}' : '$left stasiun lagi',
        subtitle: 'Tujuan ${trip.toName}',
      );
    } catch (_) {}
  }

  Future<void> _dispatchAntiBablasCue({
    required String title,
    required String body,
    required String speech,
    String assetClip = 'announce_goal.mp3',
    required bool playBell,
  }) async {
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'ab_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        body: body,
        time: DateTime.now(),
      ),
    );
    if (_notifPermissionGranted) {
      await AlarmService.instance.showTripAlertNotification(
        id: 700 + (_activeTrip?.stationsLeft ?? 0),
        title: title,
        body: body,
        vibrate: _notifVibration,
      );
    }
    if (_notifSound) {
      await AlarmService.instance.playAnnouncementThenBell(
        speech,
        assetClip: assetClip,
        playVoice: true,
        playBell: playBell,
        vibrate: _notifVibration,
      );
    }
  }

  void toggleBatterySaver(bool v) {
    if (_activeTrip == null) return;
    _activeTrip!.batterySaver = v;
    notifyListeners();
  }

  Future<void> cancelActiveTrip() async {
    _tripTicker?.cancel();
    _tripTicker = null;
    final sub = _posSub;
    _posSub = null;
    if (sub != null) {
      try {
        await sub.cancel().timeout(const Duration(milliseconds: 300));
      } catch (_) {}
    }
    _activeTrip = null;
    _livePosition = null;
    await AlarmService.instance.stopPlayback();
    try {
      await SensorBridge.instance.stopTracking();
      await WidgetBridge.instance.update(
        widgetId: 'active_trip',
        title: 'Tidak ada perjalanan',
        subtitle: 'Siap menemani rute berikutnya',
      );
    } catch (_) {}
    notifyListeners();
  }

  Future<TripRecord?> finishActiveTrip() async {
    final trip = _activeTrip;
    if (trip == null) return null;
    final elapsedMin = DateTime.now().difference(trip.startedAt).inMinutes.clamp(1, 999);
    final rec = TripRecord(
      id: 'tr_${DateTime.now().millisecondsSinceEpoch}',
      fromName: trip.fromName,
      toName: trip.toName,
      lineName: trip.lineName,
      departureTime: KrlNetwork.fmtDotTime(trip.startedAt),
      durationMin: elapsedMin,
      distanceKm: trip.totalKm,
      completedAt: DateTime.now(),
      stationCount: trip.stationNames.length,
    );
    _history.insert(0, rec);
    await _saveHistory();
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'n_done_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Tiba di ${trip.toName}',
        body: 'Perjalanan ${trip.fromName} → ${trip.toName} tercatat di riwayat.',
        time: DateTime.now(),
      ),
    );
    await cancelActiveTrip();
    return rec;
  }

  Future<void> clearHistory() async {
    _history = [];
    await _saveHistory();
    notifyListeners();
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'sk_trip_history',
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    );
  }

  // Nearby Places
  Future<void> addNearbyPlace(NearbyPlace place) async {
    _nearbyPlaces.putIfAbsent(place.stationCode, () => []).insert(0, place);
    final custom = _nearbyPlaces.values.expand((e) => e).where((p) => p.id.startsWith('usr_')).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sk_custom_places', jsonEncode(custom.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  // Forum & Social
  void createForumPost({
    required String corridor,
    required String body,
    String? shareFrom,
    String? shareTo,
    String? shareDuration,
    String? imagePath,
  }) {
    _posts.insert(
      0,
      ForumPostItem(
        id: 'fp_${DateTime.now().millisecondsSinceEpoch}',
        authorId: 'me',
        authorName: _displayName,
        authorHandle: _username.isEmpty ? 'sepurku_user' : _username,
        corridor: corridor,
        body: body,
        createdAt: DateTime.now(),
        shareFrom: shareFrom,
        shareTo: shareTo,
        shareDuration: shareDuration,
        imagePath: imagePath,
      ),
    );
    if (SupabaseService.instance.isConfigured && SupabaseService.instance.currentUser != null) {
      SupabaseService.instance
          .createThread(title: corridor, body: body)
          .catchError((_) => <String, dynamic>{});
    }
    notifyListeners();
  }

  void toggleLikePost(String postId) {
    _posts = _posts.map((p) {
      if (p.id != postId) return p;
      final liked = !p.likedByMe;
      return p.copyWith(likedByMe: liked, likes: (p.likes + (liked ? 1 : -1)).clamp(0, 99999));
    }).toList();
    notifyListeners();
  }

  void addReply(String postId, String body) {
    if (body.trim().isEmpty) return;
    _posts = _posts.map((p) {
      if (p.id != postId) return p;
      return p.copyWith(
        replies: [
          ...p.replies,
          ForumReplyItem(
            id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
            authorName: _displayName,
            authorHandle: _username.isEmpty ? 'sepurku_user' : _username,
            body: body.trim(),
            createdAt: DateTime.now(),
          ),
        ],
      );
    }).toList();
    notifyListeners();
  }

  Future<void> toggleFollowUser(String userId) async {
    if (_followingIds.contains(userId)) {
      _followingIds.remove(userId);
    } else {
      _followingIds.add(userId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sk_following', _followingIds.toList());
    notifyListeners();
  }

  Future<void> blockUser(String userId) async {
    _blockedIds.add(userId);
    _followingIds.remove(userId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sk_blocked', _blockedIds.toList());
    await prefs.setStringList('sk_following', _followingIds.toList());
    notifyListeners();
  }

  Future<void> unblockUser(String userId) async {
    _blockedIds.remove(userId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sk_blocked', _blockedIds.toList());
    notifyListeners();
  }

  void submitReport(String type, String description) {
    _submittedReports.insert(0, {
      'type': type,
      'description': description,
      'time': DateTime.now().toIso8601String(),
    });
    if (SupabaseService.instance.isConfigured) {
      SupabaseService.instance
          .createReport(category: 'other', severity: 'medium', description: '[$type] $description')
          .catchError((_) => <String, dynamic>{});
    }
    notifyListeners();
  }

  void markNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      _notifications[i] = AppNotificationItem(
        id: n.id,
        title: n.title,
        body: n.body,
        time: n.time,
        read: true,
      );
    }
    notifyListeners();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in widget tree');
    return scope!.notifier!;
  }
}
