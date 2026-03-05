import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'core/tk_core.dart';
import 'data/supabase_service.dart';
import 'pages/departures_page.dart';
import 'pages/plan_trip_page.dart';
import 'pages/service_detail_page.dart';
import 'pages/service_map_page.dart';
import 'pages/favorites_page.dart';
import 'pages/station_search_page.dart';
import 'pages/info_page.dart';
import 'pages/alarm_page.dart';
import 'pages/active_trip_page.dart';
import 'pages/forum_page.dart';
import 'pages/auth_page.dart';
import 'package:app_links/app_links.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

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
  // Supabase opsional: kalau .env tak ada, aplikasi tetap jalan offline.
  await SupabaseService.instance.initialize();
  debugPrint('Supabase configured: ${SupabaseService.instance.isConfigured}');

  final dsn = SupabaseService.instance.config.sentryDsn;
  if (dsn.isNotEmpty && dsn.startsWith('https://')) {
    await SentryFlutter.init(
      (options) {
        options.dsn = dsn;
        options.tracesSampleRate = 0.2;
        options.sendDefaultPii = false;
      },
      appRunner: () => runApp(const SepurkuApp()),
    );
  } else {
    runApp(const SepurkuApp());
  }
}

class SepurkuApp extends StatelessWidget {
  const SepurkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sepurku',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF007A7C)),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _header = '';
  final _appLinks = AppLinks();
  String? _deepLink;

  @override
  void initState() {
    super.initState();
    final s = TkCore.instance().call('stats', {});
    _header = 'GAPEKA ${s['validFrom']} • ${s['stations']} stasiun • ${s['services']} layanan • ${s['runs']} KA';
    _initDeepLinks();
  }

  /// Deep link sepurku://app/... (mis. account/reset-password dari email).
  Future<void> _initDeepLinks() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null && mounted) {
        setState(() => _deepLink = initial.toString());
      }
      _appLinks.uriLinkStream.listen((uri) {
        if (mounted) setState(() => _deepLink = uri.toString());
      });
    } catch (_) {
      // Platform tanpa dukungan deep link: abaikan.
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 12,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Sepurku'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(32),
            child: Column(children: [
              Text(_header, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              const TabBar(isScrollable: true, tabs: [
                Tab(text: 'Cari Rute'),
                Tab(text: 'Rencana'),
                Tab(text: 'Keberangkatan'),
                Tab(text: 'Detail'),
                Tab(text: 'Peta'),
                Tab(text: 'Favorit'),
                Tab(text: 'Stasiun'),
                Tab(text: 'Alarm'),
                Tab(text: 'Info'),
                Tab(text: 'Aktif'),
                Tab(text: 'Forum'),
                Tab(text: 'Akun'),
              ]),
            ]),
          ),
        ),
        body: Column(children: [
          if (_deepLink != null)
            Material(
              color: Colors.amber.shade100,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.link, size: 18),
                title: Text('Tautan: $_deepLink', style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _deepLink = null)),
              ),
            ),
          Expanded(child: const TabBarView(children: [
            RouteSearchPage(),
            PlanTripPage(),
            DeparturesPage(),
            ServiceDetailPage(),
            ServiceMapPage(),
            FavoritesPage(),
            StationSearchPage(),
            AlarmPage(),
            InfoPage(),
            ActiveTripPage(),
            ForumPage(),
            AuthPage(),
          ])),
        ]),
      ),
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
  final _to = TextEditingController(text: 'BD');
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
      setState(() => _status = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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
    );
  }
}
