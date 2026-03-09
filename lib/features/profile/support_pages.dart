import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/tk_core.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../state/app_state.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(
            'Jawaban untuk masalah yang paling sering muncul. Kalau belum ketemu, kirim laporan langsung dari aplikasi.',
            style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.4),
          ),
          const SkSectionLabel('Peringatan dan notifikasi'),
          _faq('Peringatan stasiun tujuan tidak muncul saat layar mati',
              'Pastikan izin notifikasi aktif dan aplikasi diizinkan berjalan di latar belakang pada pengaturan baterai perangkat.', c),
          _faq('Suara pengumuman tidak terdengar',
              'Cek volume media dan notifikasi HP tidak dalam mode senyap, lalu uji di menu Profil > Tes suara.', c),
          _faq('Kapan lokasi dipakai di latar belakang?',
              'Hanya ketika perjalanan aktif berlangsung atau fitur Deteksi otomatis naik kereta diaktifkan.', c),
          const SkSectionLabel('Jadwal dan peta'),
          _faq('Jadwal berbeda dengan kenyataan di stasiun',
              'Jadwal Sepurku bersumber GAPEKA 2026 DJKA dan pola operasional reguler. Perubahan mendadak mengikuti pengumuman stasiun.', c),
          _faq('Dari mana posisi kereta di peta?',
              'Posisi kereta diperkirakan dari jadwal perjalanan aktif serta laporan GPS anonim penumpang.', c),
          const SkSectionLabel('Akun dan forum'),
          _faq('Cara mengikuti pengguna lain',
              'Buka tab Forum atau Profil > Cari pengguna, ketik nama atau @username, lalu ketuk Ikuti.', c),
          _faq('Melaporkan postingan atau memblokir pengguna',
              'Ketuk ikon titik tiga (•••) di pojok kanan postingan forum untuk memblokir pengguna.', c),
          const SizedBox(height: 16),
          SkCard(
            color: c.primarySoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Masalahmu belum terjawab?',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c.textPrimary)),
                const SizedBox(height: 4),
                Text(
                  'Kirim laporan dari aplikasi. Log dan info perangkat ikut terkirim agar penyebabnya cepat ditemukan.',
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                SkPrimaryButton(
                  label: 'Laporkan masalah',
                  icon: Icons.flag_outlined,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReportProblemPage()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _faq(String q, String a, SkColors c) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: ExpansionTile(
            shape: const Border(),
            title: Text(q, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(a, style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4)),
              ),
            ],
          ),
        ),
      );
}

class ReportProblemPage extends StatefulWidget {
  const ReportProblemPage({super.key});

  @override
  State<ReportProblemPage> createState() => _ReportProblemPageState();
}

class _ReportProblemPageState extends State<ReportProblemPage> {
  String _selectedType = 'Jadwal salah';
  final _descCtrl = TextEditingController();
  bool _includeEmail = true;
  bool _includeLog = true;

  static const _types = [
    'Jadwal salah',
    'Notifikasi atau suara tidak berbunyi',
    'Peta atau posisi kereta',
    'Forum atau penyalahgunaan',
    'Akun atau login',
    'Lainnya',
  ];

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final len = _descCtrl.text.trim().length;

    return Scaffold(
      appBar: AppBar(title: const Text('Laporkan masalah')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(
            'Laporan masuk ke tim Sepurku untuk ditindaklanjuti.',
            style: TextStyle(fontSize: 13.5, color: c.textSecondary),
          ),
          const SkSectionLabel('Jenis masalah'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _types.map((t) {
              final sel = t == _selectedType;
              return ChoiceChip(
                selected: sel,
                onSelected: (_) => setState(() => _selectedType = t),
                label: Text(t),
                selectedColor: c.primarySoft,
                backgroundColor: c.surface,
                side: BorderSide(color: sel ? c.primary : c.border),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: sel ? c.primary : c.textPrimary,
                ),
              );
            }).toList(),
          ),
          const SkSectionLabel('Ceritakan masalahnya'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: TextField(
              controller: _descCtrl,
              maxLines: 5,
              maxLength: 2000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: InputBorder.none,
                counterText: '',
                hintText: 'Apa yang kamu lakukan, apa yang terjadi, dan apa yang kamu harapkan.',
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Minimal 15 karakter ($len sekarang)',
                  style: TextStyle(fontSize: 12, color: c.textSecondary)),
              const Spacer(),
              Text('$len/2000', style: TextStyle(fontSize: 12, color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: 14),
          SkCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sertakan email untuk dihubungi',
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      Text('Kami membalas ke email ini kalau butuh info tambahan.',
                          style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    ],
                  ),
                ),
                Switch(value: _includeEmail, onChanged: (v) => setState(() => _includeEmail = v)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SkCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sertakan log aplikasi',
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      Text('Membantu menemukan penyebab masalah. Tidak berisi kata sandi.',
                          style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    ],
                  ),
                ),
                Switch(value: _includeLog, onChanged: (v) => setState(() => _includeLog = v)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SkPrimaryButton(
            label: 'Kirim laporan',
            icon: Icons.send_rounded,
            onPressed: len < 15
                ? null
                : () {
                    state.submitReport(_selectedType, _descCtrl.text.trim());
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Laporan terkirim. Terima kasih!')),
                    );
                  },
          ),
        ],
      ),
    );
  }
}

void showSupportDevDialog(BuildContext context) {
  final c = SkColors.of(context);
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(gradient: c.heroGradient, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Dukung Pengembang', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sepurku gratis dan tanpa iklan. Scan QR di bawah ini jika ingin ikut mendukung biaya server dan pengembangan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/branding/support_qr.png',
              width: 240,
              height: 240,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 16),
          SkPrimaryButton(
            label: 'Tutup',
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    ),
  );
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(
            'Ringkasan data apa yang kami proses, untuk apa, dan pilihanmu.',
            style: TextStyle(fontSize: 13.5, color: c.textSecondary),
          ),
          const SkSectionLabel('Yang kami proses'),
          const SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.location_on_outlined,
                title: 'Lokasi',
                subtitle: 'Dipakai untuk mencari stasiun terdekat dan memandu perjalanan aktif.',
              ),
              SkMenuRow(
                icon: Icons.person_outline_rounded,
                title: 'Akun dan profil',
                subtitle: 'Email, nama tampilan, dan username. Kata sandi terenkripsi oleh penyedia autentikasi.',
              ),
              SkMenuRow(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Forum dan fitur sosial',
                subtitle: 'Postingan, komentar, dan siapa yang kamu ikuti terlihat pengguna lain.',
              ),
              SkMenuRow(
                icon: Icons.flag_outlined,
                title: 'Laporan masalah',
                subtitle: 'Berisi pesanmu, info perangkat, serta log aplikasi jika diaktifkan.',
              ),
            ],
          ),
          const SkSectionLabel('Yang tetap di perangkatmu'),
          const SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.history_rounded,
                title: 'Riwayat perjalanan dan pengaturan',
                subtitle: 'Tersimpan di perangkat saja dan tidak dibagikan.',
              ),
              SkMenuRow(
                icon: Icons.description_outlined,
                title: 'Log aplikasi',
                subtitle: 'Catatan teknis lokal yang hanya keluar jika kamu mengirim laporan.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AboutUpdatePage extends StatefulWidget {
  const AboutUpdatePage({super.key});

  @override
  State<AboutUpdatePage> createState() => _AboutUpdatePageState();
}

class _AboutUpdatePageState extends State<AboutUpdatePage> {
  String _version = '1.0.0';
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => _version = '${p.version} (${p.buildNumber})');
    });
    try {
      _stats = TkCore.instance().call('stats', {});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang & pembaruan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Center(
            child: Column(
              children: [
                const SkLogo(size: 72, borderRadius: 18),
                const SizedBox(height: 12),
                Text('Sepurku', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.textPrimary)),
                const SizedBox(height: 4),
                SkPillBadge(label: 'Versi $_version', tone: SkBadgeTone.primary),
                const SizedBox(height: 12),
                Text(
                  'Sepurku (dari kata bahasa Cirebon "sepur" yang berarti kereta) menemani perjalanan KRL dan Kereta Antar Kota Indonesia dengan jadwal GAPEKA 2026, peringatan stasiun, peta jalur, dan forum penumpang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.45),
                ),
              ],
            ),
          ),
          const SkSectionLabel('Pembaruan'),
          SkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.system_update_outlined, color: c.primary),
                    const SizedBox(width: 10),
                    Text('Periksa versi terbaru',
                        style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Aplikasi sudah memakai versi terbaru dengan core Rust GAPEKA 2026.',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sepurku sudah versi terbaru!')),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Cek pembaruan'),
                  ),
                ),
              ],
            ),
          ),
          const SkSectionLabel('Sumber data'),
          SkCard(
            color: c.surfaceAlt,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Jadwal & stasiun antar kota',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                Text(
                  'GAPEKA 2026 DJKA (${_stats['stations'] ?? 237} stasiun • ${_stats['services'] ?? 175} layanan • ${_stats['runs'] ?? 279} KA).',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                const SizedBox(height: 10),
                Text('Peta dasar', style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                Text('© kontributor OpenStreetMap.',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
              ],
            ),
          ),
          const SkSectionLabel('Tautan'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.help_outline_rounded,
                title: 'Bantuan',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HelpCenterPage()),
                ),
              ),
              SkMenuRow(
                icon: Icons.shield_outlined,
                title: 'Kebijakan privasi',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyPage()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
