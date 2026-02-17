import 'package:flutter/material.dart';
import '../core/tk_core.dart';

/// Pencarian stasiun (nama/kode/kota) dengan detail terdekat.
class StationSearchPage extends StatefulWidget {
  const StationSearchPage({super.key});
  @override
  State<StationSearchPage> createState() => _StationSearchPageState();
}

class _StationSearchPageState extends State<StationSearchPage> {
  final _q = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _q.addListener(_search);
    _search();
  }

  void _search() {
    try {
      final res = TkCore.instance().call('searchStations', {
        'q': _q.text.trim(),
        'limit': 100,
      });
      setState(() {
        _items = (res['items'] as List).cast<Map<String, dynamic>>();
        _touched = true;
      });
    } on TkCoreError catch (_) {
      setState(() => _touched = true);
    }
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _q,
          decoration: const InputDecoration(
            labelText: 'Cari nama / kode / kota',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),
      ),
      if (_touched) Text('${_items.length} stasiun'),
      Expanded(child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final s = _items[i];
          return ListTile(
            leading: CircleAvatar(child: Text((s['code'] as String).substring(0, 2))),
            title: Text(s['name'] as String),
            subtitle: Text('${s['code']} • ${s['city']}, ${s['province']} • lat ${(s['lat'] as double).toStringAsFixed(3)}, lon ${(s['lon'] as double).toStringAsFixed(3)}'),
            trailing: s['status'] == 'verified'
                ? const Icon(Icons.verified, color: Colors.green)
                : const Icon(Icons.info_outline, color: Colors.grey),
          );
        },
      )),
    ]);
  }
}
