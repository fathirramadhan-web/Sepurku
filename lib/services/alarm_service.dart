import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Service notifikasi lokal untuk reminder keberangkatan kereta.
class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    // Inisialisasi timezone untuk zonedSchedule.
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    const androidSettings = AndroidInitializationSettings('ic_stat_notify');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _plugin.initialize(settings);
    _initialized = true;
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
    // Jika sudah lewat, jadwalkan untuk besok.
    if (base.isBefore(now)) {
      base = base.add(const Duration(days: 1));
    }
    final scheduled = tz.TZDateTime.from(base, tz.getLocation('Asia/Jakarta'));

    await _plugin.zonedSchedule(
      id,
      'Reminder KA $kaNumber',
      'Kereta KA $kaNumber berangkat dari $station dalam $minutesBefore menit ($departureTime)',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'alarms',
          'Reminder keberangkatan',
          channelDescription: 'Notifikasi pengingat keberangkatan kereta',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: '$kaNumber|$station|$departureTime',
    );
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
