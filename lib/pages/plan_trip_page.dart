import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/tk_core.dart';

class PlanTripPage extends StatefulWidget {
  const PlanTripPage({super.key});
  @override
  State<PlanTripPage> createState() => _PlanTripPageState();
}

class _PlanTripPageState extends State<PlanTripPage> {
  final _from = TextEditingController(text: 'GMR');
  final _to = TextEditingController(text: 'BD');
  Map<String, dynamic> _result = {};
  String _status = '';

  @override
  void initState() {
    super.initState();
    _plan();
  }

  void _plan() {
    final now = DateTime.now();
    try {
      final res = TkCore.instance().call('planTrip', {
        'from': _from.text.trim(),
        'to': _to.text.trim(),
        'afterMinuteOfDay': now.hour * 60 + now.minute,
        'limit': 20,
      });
      setState(() {
        _result = res;
        _status = '${res['total']} opsi • ${res['type']}';
      });
    } on TkCoreError catch (e) {
      setState(() {
        _result = {};
        _status = e.message;
      });
    }
  }

  /// Bagikan ringkasan opsi perjalanan sebagai teks.
  void _share(int index) {
    final items = (_result['items'] as List).cast<Map<String, dynamic>>();
    if (index >= items.length) return;
    final x = items[index];
    final buf = StringBuffer('Sepurku — ${_from.text.trim()} → ${_to.text.trim()}\n');
    if (_result['type'] == 'langsung') {
      buf.writeln('${x['name']} (KA ${x['ka']})');
      buf.writeln('Berangkat ${x['departure']}, tiba ${x['arrival']}');
      buf.writeln('Durasi ${x['durationMin']} menit • ${(x['classes'] as List).join(', ')}');
    } else {
      buf.writeln('Sambungan via ${x['hubName']}, tunggu ${x['transferWaitMin']} menit');
      for (final l in (x['legs'] as List).cast<Map<String, dynamic>>()) {
        buf.writeln('- ${l['name']} (KA ${l['ka']}): ${l['departure']} → ${l['arrival']} (${l['from']}→${l['to']})');
      }
      buf.writeln('Total ${x['totalMin']} menit');
    }
    Share.share(buf.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: TextField(controller: _from, decoration: const InputDecoration(labelText: 'Dari', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _to, decoration: const InputDecoration(labelText: 'Ke', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          FilledButton(onPressed: _plan, child: const Text('Rencana')),
        ]),
      ),
      if (_status.isNotEmpty) Text(_status),
      Expanded(child: _result.isEmpty
          ? const Center(child: Text('Belum ada rencana'))
          : ListView.builder(
              itemCount: (_result['items'] as List).length,
              itemBuilder: (_, i) {
                final x = (_result['items'] as List)[i] as Map<String, dynamic>;
                if (_result['type'] == 'langsung') {
                  return ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text('${x['departure']} → ${x['arrival']} • ${x['name']}'),
                    subtitle: Text('KA ${x['ka']} • ${x['durationMin']} menit • ${(x['classes'] as List).join(', ')}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.share_outlined, size: 20),
                      onPressed: () => _share(i),
                    ),
                  );
                }
                final legs = (x['legs'] as List).cast<Map<String, dynamic>>();
                return ExpansionTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text('Via ${x['hubName']} (${x['hub']}) • ${x['totalMin']} menit'),
                  subtitle: Text('Tunggu ${x['transferWaitMin']} menit'),
                  trailing: IconButton(
                    icon: const Icon(Icons.share_outlined, size: 20),
                    onPressed: () => _share(i),
                  ),
                  children: legs.map((l) => ListTile(
                    title: Text('${l['departure']} → ${l['arrival']} ${l['name']}'),
                    subtitle: Text('${l['from']} → ${l['to']} • KA ${l['ka']}'),
                  )).toList(),
                );
              },
            )),
    ]);
  }
}
