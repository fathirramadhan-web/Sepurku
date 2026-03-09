import 'package:flutter/material.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/tk_core.dart';
import '../../data/krl_data.dart';

class PickedStation {
  const PickedStation({
    required this.code,
    required this.name,
    required this.subtitle,
    required this.lat,
    required this.lon,
  });

  final String code;
  final String name;
  final String subtitle;
  final double lat;
  final double lon;
}

/// Bottom sheet pemilih stasiun (mendukung KRL maupun Antar Kota GAPEKA).
Future<PickedStation?> showStationPickerSheet(
  BuildContext context, {
  required String title,
  bool intercityMode = false,
}) {
  return showModalBottomSheet<PickedStation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _StationPickerSheet(
      title: title,
      intercityMode: intercityMode,
    ),
  );
}

class _StationPickerSheet extends StatefulWidget {
  const _StationPickerSheet({required this.title, required this.intercityMode});
  final String title;
  final bool intercityMode;

  @override
  State<_StationPickerSheet> createState() => _StationPickerSheetState();
}

class _StationPickerSheetState extends State<_StationPickerSheet> {
  final _ctrl = TextEditingController();
  List<PickedStation> _items = [];

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_filter);
    _filter();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _filter() {
    final q = _ctrl.text.trim().toLowerCase();
    if (widget.intercityMode) {
      try {
        final res = TkCore.instance().call('searchStations', {'q': q, 'limit': 120});
        final list = (res['items'] as List).cast<Map<String, dynamic>>();
        setState(() {
          _items = list
              .map((m) => PickedStation(
                    code: m['code'] as String,
                    name: m['name'] as String,
                    subtitle: '${m['code']} • ${m['city'] ?? m['region'] ?? ''}',
                    lat: (m['lat'] as num).toDouble(),
                    lon: (m['lon'] as num).toDouble(),
                  ))
              .toList();
        });
        return;
      } catch (_) {}
    }

    final all = KrlNetwork.stations.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    setState(() {
      _items = all
          .where((s) =>
              q.isEmpty ||
              s.name.toLowerCase().contains(q) ||
              s.code.toLowerCase().contains(q) ||
              s.region.toLowerCase().contains(q))
          .map((s) => PickedStation(
                code: s.code,
                name: s.name,
                subtitle: '${s.code} • ${s.lines.join(", ")}',
                lat: s.lat,
                lon: s.lon,
              ))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _ctrl,
                autofocus: false,
                decoration: InputDecoration(
                  hintText: 'Cari nama stasiun',
                  prefixIcon: Icon(Icons.search, color: c.textSecondary),
                  filled: true,
                  fillColor: c.surfaceAlt,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.primary, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.primary, width: 1.8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _items.isEmpty
                  ? Center(
                      child: Text('Stasiun tidak ditemukan', style: TextStyle(color: c.textSecondary)),
                    )
                  : ListView.builder(
                      controller: scrollCtrl,
                      itemCount: _items.length,
                      itemBuilder: (_, i) {
                        final st = _items[i];
                        return ListTile(
                          leading: Icon(Icons.directions_railway_outlined, color: c.textSecondary),
                          title: Text(
                            st.name,
                            style: TextStyle(fontWeight: FontWeight.w600, color: c.textPrimary),
                          ),
                          subtitle: Text(
                            st.subtitle,
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                          trailing: Text(
                            st.code,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.textSecondary,
                            ),
                          ),
                          onTap: () => Navigator.of(context).pop(st),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
