import 'package:flutter/material.dart';
import '../core/tk_core.dart';
import '../core/widget_bridge.dart';

/// Papan keberangkatan satu stasiun.
class DeparturesPage extends StatefulWidget {
  const DeparturesPage({super.key});
  @override
  State<DeparturesPage> createState() => _DeparturesPageState();
}

class _DeparturesPageState extends State<DeparturesPage> {
  final _station = TextEditingController(text: 'GMR');
  List<Map<String, dynamic>> _items = [];
  String _status = '';

  void _load() {
    final now = DateTime.now();
    final minute = now.hour * 60 + now.minute;
    try {
      final res = TkCore.instance().call('departures', {
        'station': _station.text.trim(),
        'fromMinuteOfDay': minute,
        'limit': 50,
      });
      setState(() {
        _items = (res['items'] as List).cast<Map<String, dynamic>>();
        _status = '${res['total']} keberangkatan dari ${res['station']}';
      });
    } on TkCoreError catch (e) {
      setState(() => _status = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: TextField(controller: _station, decoration: const InputDecoration(labelText: 'Kode stasiun', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          FilledButton(onPressed: _load, child: const Text('Muat')),
        ]),
      ),
      if (_status.isNotEmpty) Text(_status),
      Expanded(child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final x = _items[i];
          return ListTile(
            leading: Text(x['departure'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
            title: Text('KA ${x['ka']} • ${x['name']}'),
            subtitle: Text('ke ${x['destinationName']} • tiba ${x['arrival']} • ${x['durationMin']} menit'),
            trailing: IconButton(
              icon: const Icon(Icons.widgets_outlined, size: 20),
              tooltip: 'Kirim ke widget',
              onPressed: () => _sendToWidget(x),
            ),
          );
        },
      )),
    ]);
  }

  /// Tulis keberangkatan pertama ke widget berikutnya.
  void _sendToWidget(Map<String, dynamic> x) {
    final departure = x['departure'] as String? ?? '--:--';
    final ka = x['ka'] ?? '';
    final name = x['name'] ?? '';
    WidgetBridge.instance.update(
      widgetId: 'next_departure',
      title: 'KA $ka • $name',
      subtitle: '$departure dari ${_station.text.trim().toUpperCase()}',
    );
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Kirim ke widget keberangkatan')),
    );
  }
}
