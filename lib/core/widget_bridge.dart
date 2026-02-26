import 'package:flutter/services.dart';

/// Jembatan ke native Android widget. Aman dipanggil di platform non-Android
/// (diam-diam diabaikan).
class WidgetBridge {
  WidgetBridge._();
  static final WidgetBridge instance = WidgetBridge._();
  static const MethodChannel _channel = MethodChannel('id.sepurku.sepurku/core');

  /// Tulis data widget lalu picu refresh.
  /// [widgetId]: next_departure | active_trip | daily_route | service_status.
  Future<void> update({
    required String widgetId,
    required String title,
    required String subtitle,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateWidget', {
        'widgetId': widgetId,
        'title': title,
        'subtitle': subtitle,
      });
    } on MissingPluginException {
      // Platform tanpa implementasi native: abaikan.
    } on PlatformException {
      // Native gagal menulis data: abaikan.
    }
  }
}
