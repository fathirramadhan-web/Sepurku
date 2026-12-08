import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/timezone.dart' as tz;

/// Service terpusat untuk notifikasi pengingat, pengumuman suara (TTS + audio bawaan id-ID),
/// dan bell alarm.mp3 (digunakan bersama oleh fitur Anti Bablas & halaman Tes Suara).
class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  AudioPlayer? _player;
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool _audioReady = false;
  bool _audioPluginAvailable = true;
  bool _ttsEngineAvailable = false;
  String _ttsLang = 'id-ID';
  String _ttsEngineName = '';
  String lastAudioError = '';

  Future<AudioPlayer?> _probeAndCreatePlayer() async {
    if (!_audioPluginAvailable) return null;
    if (_player != null) return _player;
    try {
      await const MethodChannel('xyz.luan/audioplayers.global').invokeMethod<void>('init');
      runZonedGuarded(() {
        _player = AudioPlayer();
      }, (err, _) {
        _audioPluginAvailable = false;
        _player = null;
        debugPrint('AudioPlayer zone warn: $err');
      });
      return _player;
    } catch (e) {
      _audioPluginAvailable = false;
      debugPrint('AudioPlayer unavailable: $e');
      return null;
    }
  }

  Future<void> _stopPlayerSafely() async {
    final p = _player;
    if (p == null || !_audioPluginAvailable) return;
    try {
      await p.stop().timeout(const Duration(milliseconds: 400));
    } catch (_) {
      _audioPluginAvailable = false;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      if (!tz.timeZoneDatabase.isInitialized) {
        // Daftarkan 3 zona waktu Indonesia tanpa mengemas basis data global timezone.
        for (final zone in const [
          ('Asia/Jakarta', 25200000, 'WIB'),
          ('Asia/Makassar', 28800000, 'WITA'),
          ('Asia/Jayapura', 32400000, 'WIT'),
        ]) {
          tz.timeZoneDatabase.add(
            tz.Location(
              zone.$1,
              [tz.minTime],
              [0],
              [tz.TimeZone(zone.$2, isDst: false, abbreviation: zone.$3)],
            ),
          );
        }
      }
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidSettings = AndroidInitializationSettings('ic_stat_notify');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    try {
      await _plugin.initialize(settings);
    } catch (_) {}
    _initialized = true;
  }

  Future<void> _ensureAudioReady() async {
    if (_audioReady) return;
    _audioReady = true;
    final player = await _probeAndCreatePlayer();
    if (player != null) {
      try {
        await player.setReleaseMode(ReleaseMode.stop).timeout(const Duration(milliseconds: 400));
        await player.setVolume(1.0).timeout(const Duration(milliseconds: 400));
      } catch (e) {
        _audioPluginAvailable = false;
        _player = null;
        debugPrint('AudioPlayer init warn: $e');
      }
    }
    try {
      final engines = await _tts.getEngines;
      final list = engines is List ? engines : const [];
      if (list.isEmpty) {
        _ttsEngineAvailable = false;
      } else {
        _ttsEngineAvailable = true;
        try {
          final def = await _tts.getDefaultEngine;
          if (def is String && def.isNotEmpty) {
            _ttsEngineName = def;
          } else {
            _ttsEngineName = list.first.toString();
            await _tts.setEngine(_ttsEngineName);
          }
        } catch (_) {}
      }

      if (_ttsEngineAvailable) {
        await _tts.awaitSpeakCompletion(true);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);
        await _tts.setSpeechRate(0.47);
        final idOk = await _tts.isLanguageAvailable('id-ID');
        if (idOk == true) {
          _ttsLang = 'id-ID';
        } else {
          final enOk = await _tts.isLanguageAvailable('en-US');
          _ttsLang = enOk == true ? 'en-US' : 'id-ID';
        }
        await _tts.setLanguage(_ttsLang);
      }
    } catch (e) {
      debugPrint('FlutterTts init warn: $e');
      _ttsEngineAvailable = false;
    }
  }

  String get activeTtsLanguage =>
      _ttsEngineAvailable ? 'TTS Sistem ($_ttsLang)' : 'Suara Bawaan (id-ID)';
  bool get isTtsEngineAvailable => _ttsEngineAvailable;

  Future<void> probeAudioEngine() async {
    await _ensureAudioReady();
  }

  Future<String?> _playBundledClip(String filename, {bool awaitCompletion = true}) async {
    final player = await _probeAndCreatePlayer();
    if (player == null || !_audioPluginAvailable) return null;
    try {
      await _stopPlayerSafely();
      await player.play(AssetSource('audio/$filename'));
      if (awaitCompletion) {
        await Future.any<void>([
          player.onPlayerComplete.first.then<void>((_) {}),
          Future<void>.delayed(const Duration(seconds: 6)),
        ]);
      }
      return null;
    } catch (e) {
      _audioPluginAvailable = false;
      return 'Gagal memutar klip suara: $e';
    }
  }

  Future<bool> requestNotificationsPermission() async {
    await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Jadwalkan notifikasi reminder N menit sebelum keberangkatan.
  Future<void> scheduleAlarm({
    required int id,
    required String kaNumber,
    required String station,
    required String departureTime, // HH:MM
    int minutesBefore = 10,
  }) async {
    await initialize();
    final now = DateTime.now();
    final parts = departureTime.split(':');
    if (parts.length != 2) return;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    var base = DateTime(now.year, now.month, now.day, hour, minute)
        .subtract(Duration(minutes: minutesBefore));
    if (base.isBefore(now)) {
      base = base.add(const Duration(days: 1));
    }
    final scheduled = tz.TZDateTime.from(base, tz.getLocation('Asia/Jakarta'));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'alarms',
        'Reminder keberangkatan',
        channelDescription: 'Notifikasi pengingat keberangkatan kereta',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        id,
        'Reminder KA $kaNumber',
        'Kereta KA $kaNumber berangkat dari $station dalam $minutesBefore menit ($departureTime)',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: '$kaNumber|$station|$departureTime',
      );
    } on PlatformException {
      // Android 14+ tanpa izin SCHEDULE_EXACT_ALARM: fallback ke jadwal inexact.
      await _plugin.zonedSchedule(
        id,
        'Reminder KA $kaNumber',
        'Kereta KA $kaNumber berangkat dari $station dalam $minutesBefore menit ($departureTime)',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$kaNumber|$station|$departureTime',
      );
    }
  }

  /// Tampilkan notifikasi langsung di perangkat untuk Anti Bablas.
  Future<void> showTripAlertNotification({
    required int id,
    required String title,
    required String body,
    bool vibrate = true,
  }) async {
    await initialize();
    try {
      await _plugin.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'anti_bablas_v2',
            'Pengingat Anti Bablas',
            channelDescription: 'Pengingat stasiun sebelum turun agar tidak kelewatan',
            importance: Importance.max,
            priority: Priority.high,
            enableVibration: vibrate,
            playSound: false,
          ),
          iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
        ),
      );
    } catch (e) {
      debugPrint('Notification show warn: $e');
    }
  }

  /// Mainkan bell peringatan (`assets/alarm.mp3`). Mengembalikan null jika berhasil.
  Future<String?> playBellOnly({bool vibrate = true}) async {
    await _ensureAudioReady();
    lastAudioError = '';
    if (vibrate) {
      await HapticFeedback.heavyImpact();
    }
    try {
      await _tts.stop();
    } catch (_) {}
    final player = await _probeAndCreatePlayer();
    if (player == null || !_audioPluginAvailable) return null;
    try {
      await _stopPlayerSafely();
      await player.play(AssetSource('alarm.mp3'));
      return null;
    } catch (e) {
      _audioPluginAvailable = false;
      lastAudioError = '$e';
      return 'Gagal memutar bell: $e';
    }
  }

  /// Ucapkan teks pengumuman dengan TTS sistem (bila ada & id-ID),
  /// atau putar suara bawaan id-ID (`assets/audio/announce_*.mp3`) agar selalu terdengar di semua perangkat.
  Future<String?> speakOnly(
    String text, {
    String? assetClip,
    bool vibrate = true,
    bool awaitClip = false,
  }) async {
    await _ensureAudioReady();
    lastAudioError = '';
    if (vibrate) {
      await HapticFeedback.mediumImpact();
    }
    await _stopPlayerSafely();

    if (_ttsEngineAvailable && _ttsLang.startsWith('id')) {
      try {
        await _tts.stop();
        final res = await _tts.speak(text).timeout(const Duration(seconds: 8), onTimeout: () => 0);
        if (res == 1) return null;
      } catch (_) {}
    }

    final clip = assetClip ?? 'announce_goal.mp3';
    final err = await _playBundledClip(clip, awaitCompletion: awaitClip);
    if (err != null) lastAudioError = err;
    return err;
  }

  /// Putar pengumuman suara penuh terlebih dahulu lalu sambung bell `alarm.mp3`.
  Future<String?> playAnnouncementThenBell(
    String speechText, {
    String? assetClip,
    bool playVoice = true,
    bool playBell = true,
    bool vibrate = true,
  }) async {
    await _ensureAudioReady();
    lastAudioError = '';
    if (vibrate) {
      await HapticFeedback.heavyImpact();
    }
    String? err;
    if (playVoice) {
      err = await speakOnly(
        speechText,
        assetClip: assetClip ?? 'announce_combo.mp3',
        vibrate: false,
        awaitClip: playBell,
      );
    }
    if (playBell) {
      final player = await _probeAndCreatePlayer();
      if (player != null && _audioPluginAvailable) {
        try {
          await _stopPlayerSafely();
          await player.play(AssetSource('alarm.mp3'));
        } catch (e) {
          _audioPluginAvailable = false;
          err = err == null ? 'Bell: $e' : '$err | Bell: $e';
        }
      }
    }
    if (err != null) lastAudioError = err;
    return err;
  }

  /// Hentikan semua pemutaran suara & pengumuman.
  Future<void> stopPlayback() async {
    await _stopPlayerSafely();
    if (!_ttsEngineAvailable) return;
    try {
      await _tts.stop().timeout(const Duration(milliseconds: 300));
    } catch (_) {}
  }

  /// Batalkan reminder yang sudah dijadwalkan.
  Future<void> cancelAlarm(int id) async {
    await initialize();
    await _plugin.cancel(id);
  }

  /// Batalkan semua reminder.
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }
}
