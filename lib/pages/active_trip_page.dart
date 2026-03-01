import 'dart:async';
import 'package:flutter/material.dart';
import '../core/sensor_bridge.dart';
import '../core/widget_bridge.dart';

/// Halaman perjalanan aktif: start/stop tracking, posisi live, deteksi naik/turun.
class ActiveTripPage extends StatefulWidget {
  const ActiveTripPage({super.key});
  @override
  State<ActiveTripPage> createState() => _ActiveTripPageState();
}

class _ActiveTripPageState extends State<ActiveTripPage> {
  bool _tracking = false;
  TripPosition? _pos;
  TripActivity? _act;
  StreamSubscription<TripPosition>? _posSub;
  StreamSubscription<TripActivity>? _actSub;

  @override
  void dispose() {
    _posSub?.cancel();
    _actSub?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final bridge = SensorBridge.instance;
    if (_tracking) {
      await bridge.stopTracking();
      await _posSub?.cancel();
      await _actSub?.cancel();
      _posSub = null;
      _actSub = null;
      setState(() {
        _tracking = false;
        _pos = null;
      });
      WidgetBridge.instance.update(
        widgetId: 'active_trip',
        title: 'Tidak ada perjalanan',
        subtitle: 'Pelacakan dimatikan',
      );
    } else {
      _posSub = bridge.positionStream().listen((p) {
        if (!mounted) return;
        setState(() => _pos = p);
        WidgetBridge.instance.update(
          widgetId: 'active_trip',
          title: 'Perjalanan aktif',
          subtitle: '${p.lat.toStringAsFixed(4)}, ${p.lon.toStringAsFixed(4)}',
        );
      });
      _actSub = bridge.activityStream().listen((a) {
        if (!mounted) return;
        setState(() => _act = a);
        WidgetBridge.instance.update(
          widgetId: 'service_status',
          title: a.inVehicle ? 'Dalam kereta' : 'Di stasiun',
          subtitle: a.isEnter ? 'Baru saja masuk' : 'Baru saja keluar',
        );
      });
      await bridge.startTracking();
      setState(() => _tracking = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perjalanan Aktif')),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggle,
        tooltip: _tracking ? 'Hentikan pelacakan' : 'Mulai pelacakan',
        child: Icon(_tracking ? Icons.stop : Icons.play_arrow),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _tracking ? 'Pelacakan aktif' : 'Pelacakan mati',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_on),
                title: const Text('Posisi terkini'),
                subtitle: _pos == null
                    ? const Text('Belum ada data')
                    : Text('lat ${_pos!.lat.toStringAsFixed(5)} • lon ${_pos!.lon.toStringAsFixed(5)} '
                        '• akurasi ${_pos!.accuracy.toStringAsFixed(0)} m '
                        '• ${_pos!.speed.toStringAsFixed(1)} m/s'),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.directions_bus),
                title: const Text('Aktivitas'),
                subtitle: _act == null
                    ? const Text('Belum ada data')
                    : Text('${_act!.inVehicle ? 'Dalam kendaraan' : 'Di luar kendaraan'} '
                        '• ${_act!.isEnter ? 'masuk' : 'keluar'} '
                        '• keyakinan ${_act!.confidence.toStringAsFixed(0)}%'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
