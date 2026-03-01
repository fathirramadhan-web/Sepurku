import 'dart:async';
import 'package:flutter/services.dart';

/// Posisi perjalanan dari ActiveTripLocationService.
class TripPosition {
  const TripPosition({required this.lat, required this.lon, required this.accuracy, required this.speed});
  final double lat;
  final double lon;
  final double accuracy;
  final double speed;
}

/// Transisi aktivitas dari ActivityTransitionReceiver.
class TripActivity {
  const TripActivity({required this.inVehicle, required this.isEnter, required this.confidence});
  final bool inVehicle;
  final bool isEnter;
  final double confidence;
}

/// Stream data sensor perjalanan dari native Android.
class SensorBridge {
  SensorBridge._();
  static final SensorBridge instance = SensorBridge._();

  static const _location = EventChannel('id.sepurku.sepurku/location');
  static const _activity = EventChannel('id.sepurku.sepurku/activity');

  /// Dengarkan perubahan posisi saat perjalanan aktif.
  Stream<TripPosition> positionStream() => _location
      .receiveBroadcastStream()
      .map((e) => TripPosition(
            lat: (e['lat'] as num).toDouble(),
            lon: (e['lon'] as num).toDouble(),
            accuracy: (e['accuracy'] as num).toDouble(),
            speed: (e['speed'] as num).toDouble(),
          ));

  /// Dengarkan transisi aktivitas (naik/turun kendaraan).
  Stream<TripActivity> activityStream() => _activity
      .receiveBroadcastStream()
      .map((e) => TripActivity(
            inVehicle: (e['type'] as num) == 0,
            isEnter: (e['enter'] as bool?) ?? false,
            confidence: (e['confidence'] as num).toDouble(),
          ));

  static const _core = MethodChannel('id.sepurku.sepurku/core');

  /// Mulai pelacakan lokasi + aktivitas (foreground service).
  Future<void> startTracking() async {
    try {
      await _core.invokeMethod<bool>('startTripTracking');
    } on PlatformException {
      // Abaikan di platform non-Android atau tanpa izin.
    }
  }

  /// Hentikan pelacakan.
  Future<void> stopTracking() async {
    try {
      await _core.invokeMethod<bool>('stopTripTracking');
    } on PlatformException {
      // Abaikan.
    }
  }
}
