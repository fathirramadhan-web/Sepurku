import 'package:flutter/material.dart';
import '../core/tk_core.dart';

/// Peta sederhana: polyline dari koordinat servicePath (core Rust),
/// digambar dengan CustomPainter. Tanpa dependensi peta eksternal.
class ServiceMapPage extends StatefulWidget {
  const ServiceMapPage({super.key});
  @override
  State<ServiceMapPage> createState() => _ServiceMapPageState();
}

class _ServiceMapPageState extends State<ServiceMapPage> {
  final _id = TextEditingController(text: 'cakrabuana');
  Map<String, dynamic> _geom = {};
  String _status = '';

  void _load() {
    try {
      final res = TkCore.instance().call('servicePath', {'id': _id.text.trim()});
      setState(() {
        _geom = res;
        _status = '${(res['points'] as List).length} titik • ${(res['stops'] as List).length} stasiun';
      });
    } on TkCoreError catch (e) {
      setState(() {
        _geom = {};
        _status = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pts = (_geom['points'] as List?)?.cast<List<dynamic>>() ?? [];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: TextField(controller: _id, decoration: const InputDecoration(labelText: 'ID layanan', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          FilledButton(onPressed: _load, child: const Text('Gambar')),
        ]),
      ),
      if (_status.isNotEmpty) Text(_status),
      Expanded(child: pts.isEmpty
          ? const Center(child: Text('Belum ada jalur'))
          : FlutterMapLite(points: pts, stops: (_geom['stops'] as List).cast<Map<String, dynamic>>())),
    ]);
  }
}

class FlutterMapLite extends StatelessWidget {
  const FlutterMapLite({super.key, required this.points, required this.stops});
  final List<List<dynamic>> points;
  final List<Map<String, dynamic>> stops;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: CustomPaint(painter: _RoutePainter(points: points, stops: stops), child: const SizedBox.expand()),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.points, required this.stops});
  final List<List<dynamic>> points;
  final List<Map<String, dynamic>> stops;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final lats = points.map((p) => (p[0] as num).toDouble()).toList();
    const lonFirst = 1;
    final lons = points.map((p) => (p[lonFirst] as num).toDouble()).toList();
    final minLat = lats.reduce((a, b) => a < b ? a : b);
    final maxLat = lats.reduce((a, b) => a > b ? a : b);
    final minLon = lons.reduce((a, b) => a < b ? a : b);
    final maxLon = lons.reduce((a, b) => a > b ? a : b);
    const pad = 20.0;
    double x(double lon) => pad + (lon - minLon) / (maxLon - minLon == 0 ? 1 : maxLon - minLon) * (size.width - 2 * pad);
    // latitude makin ke bawah di layar
    double y(double lat) => pad + (maxLat - lat) / (maxLat - minLat == 0 ? 1 : maxLat - minLat) * (size.height - 2 * pad);

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final px = x((points[i][lonFirst] as num).toDouble());
      final py = y((points[i][0] as num).toDouble());
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFF007A7C)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke);

    final dot = Paint()..color = Colors.deepOrange;
    for (final s in stops) {
      final la = (s['lat'] as num).toDouble();
      final lo = (s['lon'] as num).toDouble();
      if (la < minLat || la > maxLat || lo < minLon || lo > maxLon) continue;
      canvas.drawCircle(Offset(x(lo), y(la)), 4, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _RoutePainter old) => old.points != points || old.stops != stops;
}
