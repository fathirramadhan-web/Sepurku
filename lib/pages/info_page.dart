import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../core/tk_core.dart';

/// Status layanan + info/privasi (dari metadata APK asli).
class InfoPage extends StatefulWidget {
  const InfoPage({super.key});
  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  Map<String, dynamic> _stats = {};
  String _version = '';

  @override
  void initState() {
    super.initState();
    _stats = TkCore.instance().call('stats', {});
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => _version = p.version);
    });
  }

  @override
  Widget build(BuildContext context) {
    final regions = _stats['regions'] as Map<String, dynamic>? ?? {};
    return ListView(children: [
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Sepurku', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ),
      ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text('Versi $_version'),
        subtitle: const Text('id.sepurku.sepurku'),
      ),
      ListTile(
        leading: const Icon(Icons.travel_explore),
        title: const Text('Data GAPEKA'),
        subtitle: Text('${_stats['validFrom'] ?? '-'} • ${_stats['stations'] ?? '-'} stasiun • '
            '${_stats['services'] ?? '-'} layanan • ${_stats['runs'] ?? '-'} KA'),
      ),
      ListTile(
        leading: const Icon(Icons.train),
        title: const Text('Layanan Jawa / Sumatera'),
        subtitle: Text('${regions['jawa'] ?? '-'} / ${regions['sumatra'] ?? '-'}'),
      ),
      const Divider(),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Jadwal bersumber GAPEKA 2026 DJKA. Waktu absolut tersedia pada layanan yang punya runs; '
            'sisanya hanya durasi relatif.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ),
    ]);
  }
}
