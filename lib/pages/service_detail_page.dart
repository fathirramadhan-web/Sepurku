import 'package:flutter/material.dart';
import '../core/tk_core.dart';

/// Detail layanan: daftar perhentian, jadwal lengkap tiap KA, posisi saat ini.
class ServiceDetailPage extends StatefulWidget {
  const ServiceDetailPage({super.key});
  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  final _id = TextEditingController(text: 'gajayana');
  Map<String, dynamic> _detail = {};
  Map<String, dynamic>? _pos;
  String _status = '';

  void _load() {
    final now = DateTime.now();
    try {
      final tk = TkCore.instance();
      final res = tk.call('serviceDetail', {'id': _id.text.trim()});
      final p = tk.call('trainPosition', {
        'id': _id.text.trim(),
        'minuteOfDay': now.hour * 60 + now.minute,
      });
      setState(() {
        _detail = res;
        _pos = p;
        _status = '${(res['stops'] as List).length} perhentian • ${(res['runs'] as List).length} KA';
      });
    } on TkCoreError catch (e) {
      setState(() {
        _detail = {};
        _pos = null;
        _status = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(child: TextField(controller: _id, decoration: const InputDecoration(labelText: 'ID layanan', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(onPressed: _load, child: const Text('Muat')),
          ]),
        ),
        if (_status.isNotEmpty) Text(_status),
        if (_pos != null)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.train),
              title: Text(_pos!['state'] == 'berjalan'
                  ? 'Berjalan ${_pos!['from']} → ${_pos!['to']}'
                  : 'Tidak aktif sekarang'),
              subtitle: _pos!['state'] == 'berjalan'
                  ? () {
                      final prog = (_pos!['progress'] as num).toDouble() * 100;
                      final lat = _pos!['position']['lat'];
                      final lon = _pos!['position']['lon'];
                      final coord = lat == null
                          ? 'posisi tidak tersedia'
                          : 'lat ${lat.toStringAsFixed(3)}, lon ${lon?.toStringAsFixed(3)}';
                      return Text('Progress ${prog.toStringAsFixed(0)}% • $coord');
                    }()
                  : null,
            ),
          ),
        const TabBar(tabs: [Tab(text: 'Perhentian'), Tab(text: 'Jadwal KA')]),
        Expanded(child: _detail.isEmpty
            ? const Center(child: Text('Belum ada detail'))
            : TabBarView(children: [
                ListView.builder(
                  itemCount: (_detail['stops'] as List).length,
                  itemBuilder: (_, i) {
                    final s = (_detail['stops'] as List)[i] as Map<String, dynamic>;
                    return ListTile(
                      leading: Text('${i + 1}'),
                      title: Text(s['name'] as String? ?? ''),
                      subtitle: Text('${s['code']} • km ${s['km']} • tiba ${s['arrival']} • berangkat ${s['departure']}'),
                    );
                  },
                ),
                ListView.builder(
                  itemCount: (_detail['runs'] as List).length,
                  itemBuilder: (_, i) {
                    final r = (_detail['runs'] as List)[i] as Map<String, dynamic>;
                    final stops = (r['stops'] as List).cast<Map<String, dynamic>>();
                    return ExpansionTile(
                      title: Text('KA ${r['ka']}${r['fakultatif'] == true ? ' (fakultatif)' : ''}'),
                      subtitle: Text('${stops.length} pemberhentian'),
                      children: stops.map((s) => ListTile(
                        title: Text('${s['code']} • ${s['arrival']} / ${s['departure']}'),
                        subtitle: s['estimated'] == true ? const Text('estimasi') : null,
                      )).toList(),
                    );
                  },
                ),
              ])),
      ]),
    );
  }
}
