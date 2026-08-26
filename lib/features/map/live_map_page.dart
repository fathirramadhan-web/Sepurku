import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/tk_core.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../data/krl_data.dart';
import '../../state/app_state.dart';
import '../explore/explore_page.dart';

class LiveMapPage extends StatefulWidget {
  const LiveMapPage({super.key});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage> {
  final _mapCtrl = MapController();
  final _searchCtrl = TextEditingController();
  bool _intercity = false;
  String _selectedRegion = 'Jabodetabek';
  String _selectedCorridor = 'Semua';

  // Antar kota selection
  List<Map<String, dynamic>> _intercityServices = [];
  String? _selectedServiceId;
  String? _selectedServiceName;
  List<LatLng> _intercityPoints = [];
  List<Map<String, dynamic>> _intercityStops = [];
  LatLng? _intercityTrainPos;

  @override
  void initState() {
    super.initState();
    _loadIntercityList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadIntercityList() {
    try {
      final res = TkCore.instance().call('listServices', {'limit': 300});
      final items = (res['items'] as List).cast<Map<String, dynamic>>();
      items.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      _intercityServices = items;
    } catch (_) {}
  }

  void _selectIntercityService(String id, String name) {
    try {
      final geom = TkCore.instance().call('servicePath', {'id': id});
      final pts = (geom['points'] as List)
          .map((p) => LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()))
          .toList();
      final stops = (geom['stops'] as List).cast<Map<String, dynamic>>();
      final now = DateTime.now();
      final posRes = TkCore.instance().call('trainPosition', {
        'id': id,
        'minuteOfDay': now.hour * 60 + now.minute,
      });
      LatLng? trainLatLng;
      if (posRes['state'] == 'berjalan') {
        final p = posRes['position'] as Map<String, dynamic>;
        if (p['lat'] != null && p['lon'] != null) {
          trainLatLng = LatLng((p['lat'] as num).toDouble(), (p['lon'] as num).toDouble());
        }
      }
      setState(() {
        _selectedServiceId = id;
        _selectedServiceName = name;
        _intercityPoints = pts;
        _intercityStops = stops;
        _intercityTrainPos = trainLatLng;
      });
      if (pts.isNotEmpty) {
        _mapCtrl.move(pts[pts.length ~/ 2], 7.3);
      }
    } catch (_) {}
  }

  LatLng _regionCenter(String region) => switch (region) {
        'Yogyakarta - Solo' => const LatLng(-7.68, 110.60),
        _ => const LatLng(-6.27, 106.82),
      };

  void _jumpToSearchStation(String q) {
    final query = q.trim().toLowerCase();
    if (query.isEmpty) return;
    final hit = KrlNetwork.stations.values.where(
      (s) => s.name.toLowerCase().contains(query) || s.code.toLowerCase() == query,
    );
    if (hit.isNotEmpty) {
      final st = hit.first;
      _mapCtrl.move(LatLng(st.lat, st.lon), 13.5);
    }
  }

  void _openIntercityPicker(SkColors c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var q = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = _intercityServices
                .where((s) =>
                    q.isEmpty ||
                    (s['name'] as String).toLowerCase().contains(q) ||
                    (s['from'] as String).toLowerCase().contains(q) ||
                    (s['to'] as String).toLowerCase().contains(q))
                .toList();
            return Material(
              color: c.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.78,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Pilih kereta',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        onChanged: (v) => setModalState(() => q = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Cari nama kereta atau stasiun',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: c.surfaceAlt,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: c.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final s = filtered[i];
                          return ListTile(
                            leading: Icon(Icons.directions_railway_rounded, color: c.primary),
                            title: Text(s['name'] as String,
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                            subtitle: Text(
                              '${s['from']} – ${s['to']} • ${(s['km'] as num).round()} km',
                              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              _selectIntercityService(s['id'] as String, s['name'] as String);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final activeTrip = state.activeTrip;

    final regionLines = KrlNetwork.lines.where((l) => l.region == _selectedRegion).toList();
    final visibleLines = _selectedCorridor == 'Semua'
        ? regionLines
        : regionLines.where((l) => l.label == _selectedCorridor || l.id == _selectedCorridor).toList();

    final krlPolylines = visibleLines.map((line) {
      final pts = line.stationCodes
          .map((cd) => KrlNetwork.stations[cd])
          .whereType<KrlStation>()
          .map((st) => LatLng(st.lat, st.lon))
          .toList();
      return Polyline(points: pts, color: Color(line.colorHex), strokeWidth: 4.0);
    }).toList();

    final visibleCodes = visibleLines.expand((l) => l.stationCodes).toSet();
    final krlMarkers = visibleCodes
        .map((cd) => KrlNetwork.stations[cd])
        .whereType<KrlStation>()
        .map((st) => Marker(
              point: LatLng(st.lat, st.lon),
              width: 24,
              height: 24,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => StationDetailPage(stationCode: st.code)),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.primary, width: 2.5),
                  ),
                ),
              ),
            ))
        .toList();

    LatLng? activeMarkerPos;
    if (activeTrip != null && activeTrip.stationCodes.isNotEmpty) {
      final code = activeTrip.stationCodes[
          activeTrip.currentIndex.clamp(0, activeTrip.stationCodes.length - 1)];
      final ic = activeTrip.stationCoords?[code];
      if (ic != null) {
        activeMarkerPos = LatLng(ic.$1, ic.$2);
      } else {
        final krl = KrlNetwork.stations[code];
        if (krl != null) activeMarkerPos = LatLng(krl.lat, krl.lon);
      }
    }

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _intercity
                  ? const LatLng(-6.95, 108.55) // Cirebon & Koridor Jawa
                  : _regionCenter(_selectedRegion),
              initialZoom: _intercity ? 7.2 : 10.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'id.sepurku.sepurku',
              ),
              if (!_intercity) PolylineLayer(polylines: krlPolylines),
              if (!_intercity) MarkerLayer(markers: krlMarkers),
              if (_intercity && _intercityPoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(points: _intercityPoints, color: c.primary, strokeWidth: 4.5),
                  ],
                ),
              if (_intercity && _intercityStops.isNotEmpty)
                MarkerLayer(
                  markers: _intercityStops
                      .map((st) => Marker(
                            point: LatLng(
                                (st['lat'] as num).toDouble(), (st['lon'] as num).toDouble()),
                            width: 18,
                            height: 18,
                            child: GestureDetector(
                              onTap: () {
                                final stName = st['name'] ?? st['code'] ?? '';
                                final stCode = st['code'] ?? '';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Stasiun $stName ($stCode)'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ))
                      .toList(),
                ),
              if (_intercity && _intercityTrainPos != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _intercityTrainPos!,
                      width: 38,
                      height: 38,
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.directions_railway_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              if (activeMarkerPos != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: activeMarkerPos,
                      width: 42,
                      height: 42,
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: const Icon(Icons.train_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Top overlay controls
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SkSegmentedToggle(
                  leftLabel: 'KRL',
                  rightLabel: 'Antar Kota',
                  isRightSelected: _intercity,
                  onChanged: (v) {
                    setState(() => _intercity = v);
                    if (v) {
                      _mapCtrl.move(const LatLng(-6.95, 108.55), 7.2);
                    } else {
                      _mapCtrl.move(_regionCenter(_selectedRegion), 10.5);
                    }
                  },
                ),
                const SizedBox(height: 8),
                if (!_intercity) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.border),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: _jumpToSearchStation,
                      decoration: InputDecoration(
                        hintText: 'Cari stasiun',
                        prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Region chips
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.border),
                      boxShadow: c.cardShadow,
                    ),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      children: KrlNetwork.regions.map((r) {
                        final sel = r == _selectedRegion;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedRegion = r;
                              _selectedCorridor = 'Semua';
                            });
                            _mapCtrl.move(_regionCenter(r), 10.5);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: sel ? c.heroGradient : null,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              r,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: sel ? Colors.white : c.textPrimary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Corridor filter chips
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _corridorChip('Semua', null, c),
                        for (final l in regionLines)
                          _corridorChip(l.label, Color(l.colorHex), c),
                      ],
                    ),
                  ),
                ] else ...[
                  SkCard(
                    onTap: () => _openIntercityPicker(c),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    radius: 16,
                    child: Row(
                      children: [
                        Icon(Icons.directions_railway_rounded, color: c.primary, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _selectedServiceName ?? 'Pilih kereta',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: c.textPrimary),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded, color: c.textSecondary),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Zoom & Recenter buttons bottom-right
          Positioned(
            right: 14,
            bottom: _intercity && _selectedServiceId == null ? 94 : 24,
            child: Column(
              children: [
                _mapBtn(Icons.my_location_rounded, () {
                  final st = KrlNetwork.stations[state.homeStationCode] ?? KrlNetwork.stations['BOO']!;
                  _mapCtrl.move(LatLng(st.lat, st.lon), 12.8);
                }, c),
                const SizedBox(height: 8),
                _mapBtn(Icons.add_rounded, () {
                  _mapCtrl.move(_mapCtrl.camera.center, (_mapCtrl.camera.zoom + 1.0).clamp(4.0, 17.0));
                }, c),
                const SizedBox(height: 8),
                _mapBtn(Icons.remove_rounded, () {
                  _mapCtrl.move(_mapCtrl.camera.center, (_mapCtrl.camera.zoom - 1.0).clamp(4.0, 17.0));
                }, c),
              ],
            ),
          ),

          if (_intercity && _selectedServiceId == null)
            Positioned(
              left: 14,
              right: 14,
              bottom: 18,
              child: SkCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                radius: 18,
                child: Row(
                  children: [
                    Icon(Icons.route_rounded, color: c.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pilih nama kereta di atas untuk melihat jalur rel dan stasiun pemberhentiannya.',
                        style: TextStyle(fontSize: 13, color: c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _corridorChip(String label, Color? dotColor, SkColors c) {
    final sel = _selectedCorridor == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCorridor = label),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? c.primary : c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: sel ? c.primary : c.border),
          ),
          child: Row(
            children: [
              if (dotColor != null) ...[
                Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: sel ? (c.isDark ? Colors.black : Colors.white) : c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mapBtn(IconData icon, VoidCallback onTap, SkColors c) => Material(
        color: c.surface,
        elevation: 2,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: c.primary, size: 22),
          ),
        ),
      );
}
