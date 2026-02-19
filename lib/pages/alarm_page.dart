import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/tk_core.dart';

/// Reminder keberangkatan: simpan KA favorit + jam berangkat, hitung mundur.
class AlarmPage extends StatefulWidget {
  const AlarmPage({super.key});
  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> {
  final _ka = TextEditingController();
  final _station = TextEditingController(text: 'GMR');
  List<Map<String, String>> _alarms = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('tk_alarms') ?? [];
    setState(() {
      _alarms = raw.map((s) {
        final p = s.split('|');
        return {'ka': p[0], 'station': p[1], 'departure': p.length > 2 ? p[2] : ''};
      }).toList();
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'tk_alarms',
      _alarms.map((a) => '${a['ka']}|${a['station']}|${a['departure']}').toList(),
    );
  }

  void _add() {
    final ka = _ka.text.trim();
    if (ka.isEmpty) return;
    // cari jadwal KA dari core
    String dep = '';
    try {
      final res = TkCore.instance().call('departures', {
        'station': _station.text.trim().toUpperCase(),
        'fromMinuteOfDay': 0,
        'limit': 200,
      });
      final hit = (res['items'] as List).cast<Map<String, dynamic>>()
          .where((x) => (x['ka'] as String).toUpperCase() == ka.toUpperCase())
          .toList();
      if (hit.isNotEmpty) dep = hit.first['departure'] as String;
    } on TkCoreError catch (_) {}
    setState(() {
      _alarms.add({'ka': ka, 'station': _station.text.trim().toUpperCase(), 'departure': dep});
    });
    _save();
    _ka.clear();
  }

  void _remove(int i) {
    setState(() => _alarms.removeAt(i));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: TextField(controller: _ka, decoration: const InputDecoration(labelText: 'Nomor KA', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _station, decoration: const InputDecoration(labelText: 'Stasiun', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          FilledButton(onPressed: _add, child: const Icon(Icons.add)),
        ]),
      ),
      Expanded(child: _alarms.isEmpty
          ? const Center(child: Text('Belum ada alarm. Tambah nomor KA + stasiun.'))
          : ListView.builder(
              itemCount: _alarms.length,
              itemBuilder: (_, i) {
                final a = _alarms[i];
                return ListTile(
                  leading: const Icon(Icons.alarm, color: Colors.teal),
                  title: Text('KA ${a['ka']} • ${a['station']}'),
                  subtitle: a['departure']!.isNotEmpty
                      ? Text('Berangkat ${a['departure']}')
                      : const Text('Jadwal tidak ditemukan'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(i),
                  ),
                );
              },
            )),
    ]);
  }
}
