import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'core/tk_core.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tk = TkCore.instance();
  final assetStr = await rootBundle.loadString('assets/intercity/intercity_v2.json');
  final dir = await getApplicationDocumentsDirectory();
  final tablePath = '${dir.path}/intercity_v2.json';
  final f = File(tablePath);
  if (!await f.exists() || await f.length() != assetStr.length) {
    await f.writeAsString(assetStr, flush: true);
  }
  final load = tk.call('load', {'path': tablePath});
  debugPrint('GAPEKA load: $load');
  runApp(const SepurkuApp());
}

class SepurkuApp extends StatelessWidget {
  const SepurkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sepurku',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF007A7C)),
      home: const RouteSearchPage(),
    );
  }
}

class RouteSearchPage extends StatefulWidget {
  const RouteSearchPage({super.key});
  @override
  State<RouteSearchPage> createState() => _RouteSearchPageState();
}

class _RouteSearchPageState extends State<RouteSearchPage> {
  final _from = TextEditingController(text: 'GMR');
  final _to = TextEditingController(text: 'PWT');
  List<Map<String, dynamic>> _routes = [];
  String _status = '';

  void _search() {
    try {
      final res = TkCore.instance().call('searchRoutes', {
        'from': _from.text.trim(),
        'to': _to.text.trim(),
        'limit': 30,
      });
      setState(() {
        _routes = (res['items'] as List).cast<Map<String, dynamic>>();
        _status = '${res['total']} rute ditemukan';
      });
    } on TkCoreError catch (e) {
      setState(() => _status = 'Gagal: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sepurku')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(child: TextField(controller: _from, decoration: const InputDecoration(labelText: 'Dari', border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _to, decoration: const InputDecoration(labelText: 'Ke', border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              FilledButton(onPressed: _search, child: const Text('Cari')),
            ]),
          ),
          if (_status.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(alignment: Alignment.centerLeft, child: Text(_status)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _routes.length,
              itemBuilder: (_, i) {
                final r = _routes[i];
                final dep = r['departure'] as String? ?? '--:--';
                final arr = r['arrival'] as String? ?? '--:--';
                final dur = r['durationMin'] as int;
                final sched = r['scheduleAvailable'] == true;
                return ListTile(
                  title: Text('${r['name']}'),
                  subtitle: Text('$dep → $arr • ${dur ~/ 60}j ${dur % 60}m${sched ? '' : ' (tanpa jam)'}'),
                  trailing: Text(r['tier']?.toString() ?? ''),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
