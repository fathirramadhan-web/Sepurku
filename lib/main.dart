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
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1B3A6B),
        fontFamily: 'PlusJakartaSans',
      ),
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
  final _appLinks = AppLinks();
  String? _deepLink;

  @override
  void initState() {
    super.initState();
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
            child: TabBar(isScrollable: true, tabs: [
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
  final _from = TextEditingController(text: 'SBI');
  final _to = TextEditingController(text: 'PSE');
  List<Map<String, dynamic>> _routes = [];
  String _status = '';

  // Palet Teman Kereta asli: navy + aksen merah.
  static const _navy = Color(0xFF1B3A6B);
  static const _navyLight = Color(0xFFE8EFF7);
  static const _accent = Color(0xFFD32F2F);
  static const _pillGray = Color(0xFFEEF0F3);
  static const _badgeBg = Color(0xFFFBEFD4);
  static const _badgeFg = Color(0xFFB7791F);
  static const _textSub = Color(0xFF6B7280);

  /// Resolver nama → kode stasiun. Menerima kode (GMR) atau nama (Bogor).
  Future<String> _resolve(String input) async {
    final q = input.trim();
    if (q.isEmpty) return '';
    // Kalau sudah kode huruf besar pendek, pakai langsung.
    if (q.length <= 4 && q == q.toUpperCase()) return q;
    try {
      final res = TkCore.instance().call('searchStations', {'q': q, 'limit': 1});
      final items = (res['items'] as List).cast<Map<String, dynamic>>();
      if (items.isEmpty) return q;
      return items.first['code'] as String;
    } on TkCoreError {
      return q;
    }
  }

  Future<void> _search() async {
    final fromCode = await _resolve(_from.text);
    final toCode = await _resolve(_to.text);
    if (fromCode.isEmpty || toCode.isEmpty) {
      setState(() => _status = 'Isi stasiun asal dan tujuan.');
      return;
    }
    try {
      final res = TkCore.instance().call('searchRoutes', {
        'from': fromCode,
        'to': toCode,
        'limit': 30,
      });
      final items = (res['items'] as List).cast<Map<String, dynamic>>();
      setState(() {
        _routes = items;
        _status = items.isEmpty ? 'Tidak ada rute.' : '';
      });
    } on TkCoreError catch (e) {
      setState(() => _status = e.message);
    }
  }

  String _fmtTime(String raw) {
    // Rust kirim HH:MM (dari runs) atau HHMM (dari fallback).
    if (raw.length == 5 && raw[2] == ':') return raw.replaceAll(':', '.');
    if (raw.length == 4) return '${raw.substring(0, 2)}.${raw.substring(2)}';
    return raw;
  }

  void _swap() {
    final t = _from.text;
    setState(() {
      _from.text = _to.text;
      _to.text = t;
    });
  }

  @override
  Widget build(BuildContext context) {
    final best = _routes.isNotEmpty;
    // Kartu terbaik = item pertama; sisanya "alternatif".
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
        // Header judul ala TemanKereta.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Cari kereta',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
        ),
        // Kartu pencarian.
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12)],
          ),
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Column(children: [
                _stationPill('Dari', _from),
                const SizedBox(height: 8),
                _stationPill('Ke', _to),
                const SizedBox(height: 12),
                _departurePill(),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _navy,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                    label: const Text('Cari kereta', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
              // Tombol swap di kanan, sejajar antara pill Dari & Ke.
              Positioned(
                right: 8,
                top: 52,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: _navyLight,
                  child: IconButton(
                    icon: const Icon(Icons.swap_vert, color: _navy, size: 20),
                    onPressed: _swap,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_status.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(alignment: Alignment.centerLeft, child: Text(_status)),
          ),
        if (best)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(children: [
              Text('${_routes.length} alternatif',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const Spacer(),
              _estimasiBadge(),
            ]),
          ),
        if (_routes.isNotEmpty)
          ..._routes.asMap().entries.map(
                (e) => _routeCard(e.value, e.key == 0),
              ),
      ]),
    );
  }

  /// Pill input stasiun dengan label kecil + ikon panah.
  Widget _stationPill(String label, TextEditingController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _pillGray,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: _textSub)),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ],
          ),
        ),
        const Icon(Icons.unfold_more, color: _textSub),
      ]),
    );
  }

  String _departureTime = 'Sekarang';

  /// Buka time-picker untuk jam berangkat.
  Future<void> _pickTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: now,
      helpText: 'Jam berangkat',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: _navy),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) {
      setState(() => _departureTime = picked.format(context));
    }
  }

  /// Pill berangkat (Sekarang / jam terpilih), tappable.
  Widget _departurePill() {
    return InkWell(
      onTap: _pickTime,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _pillGray,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          const Icon(Icons.schedule, color: _textSub),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Berangkat', style: TextStyle(fontSize: 12, color: _textSub)),
                Text(_departureTime,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  /// Badge Estimasi (data tanpa jam nyata).
  Widget _estimasiBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: _badgeBg, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.event, size: 14, color: _badgeFg),
        const SizedBox(width: 4),
        Text('Estimasi', style: const TextStyle(color: _badgeFg, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  /// Kartu hasil rute.
  Widget _routeCard(Map<String, dynamic> r, bool isBest) {
    final dep = _fmtTime((r['departure'] as String?) ?? '--:--');
    final arr = _fmtTime((r['arrival'] as String?) ?? '--:--');
    final dur = (r['durationMin'] as int? ?? 0);
    final durH = dur ~/ 60;
    final durM = dur % 60;
    final durTxt = durH == 0
        ? '$durM menit'
        : (durM == 0 ? '${durH} jam' : '${durH}j ${durM}m');
    final sched = r['scheduleAvailable'] == true;
    final name = (r['name'] as String?) ?? '';
    final from = (r['from'] as String?) ?? '';
    final to = (r['to'] as String?) ?? '';
    final kmNum = (r['km'] as num?) ?? 0;
    final meta2 = kmNum > 0 ? '${kmNum.round()} km' : '';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isBest ? _navyLight : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isBest ? 0.06 : 0.03), blurRadius: 8)
        ],
      ),
      child: Column(children: [
        Row(children: [
          Text(isBest ? 'Pilihan terbaik' : 'Alternatif',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isBest ? _navy : _textSub,
                  fontSize: 13)),
          const Spacer(),
          Text(name, style: const TextStyle(color: _textSub, fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        // Timeline.
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(
                color: isBest ? _accent : Colors.grey.shade400, shape: BoxShape.circle)),
            Container(width: 2, height: 36, color: isBest ? _accent : Colors.grey.shade300),
            Container(width: 10, height: 10, decoration: BoxDecoration(
                color: isBest ? _accent : Colors.grey.shade400, shape: BoxShape.circle)),
          ]),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(dep, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text(from, style: const TextStyle(color: _textSub)),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Text(arr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text(to, style: const TextStyle(color: _textSub)),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Text(durTxt, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          Text(meta2, style: const TextStyle(color: _textSub)),
          const Spacer(),
          if (!sched) _estimasiBadge(),
        ]),
      ]),
    );
  }
}
