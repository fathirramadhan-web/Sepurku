import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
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

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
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
      ListTile(
        leading: const Icon(Icons.privacy_tip_outlined),
        title: const Text('Kebijakan privasi'),
        onTap: () => _open('https://sepurku.web.id/privacy'),
      ),
      ListTile(
        leading: const Icon(Icons.delete_outline),
        title: const Text('Hapus akun'),
        subtitle: const Text('Buka sepurku.web.id/delete-account'),
        onTap: () => _open('https://sepurku.web.id/delete-account'),
      ),
      ListTile(
        leading: const Icon(Icons.support_agent),
        title: const Text('Lapor / dukungan'),
        subtitle: const Text('support@sepurku.web.id'),
      ),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Jadwal bersumber GAPEKA 2026 DJKA. Waktu absolut tersedia pada layanan yang punya runs; '
            'sisanya hanya durasi relatif.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ),
    ]);
  }
}
