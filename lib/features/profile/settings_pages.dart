import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';

class LocationSettingsPage extends StatelessWidget {
  const LocationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final locOn = state.locationPermissionGranted;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan lokasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(
            'Sepurku hanya membaca lokasi saat kamu membuka stasiun terdekat, mengaktifkan deteksi otomatis naik kereta, atau memulai perjalanan aktif.',
            style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.45),
          ),
          const SkSectionLabel('Izin'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.my_location_rounded,
                title: 'Lokasi saat digunakan',
                trailing: SkPillBadge(
                  label: locOn ? '✓ Aktif' : '✕ Belum',
                  tone: locOn ? SkBadgeTone.green : SkBadgeTone.amber,
                ),
              ),
              SkMenuRow(
                icon: Icons.person_pin_circle_outlined,
                title: 'Lokasi latar belakang',
                trailing: SkPillBadge(
                  label: locOn ? '✓ Aktif' : '✕ Belum',
                  tone: locOn ? SkBadgeTone.green : SkBadgeTone.amber,
                ),
              ),
              SkMenuRow(
                icon: Icons.directions_walk_rounded,
                title: 'Pengenalan aktivitas',
                subtitle: 'Dipakai untuk mendeteksi naik kereta',
                trailing: SkPillBadge(
                  label: state.autoDetectKrl ? '✓ Aktif' : '✕ Belum',
                  tone: state.autoDetectKrl ? SkBadgeTone.green : SkBadgeTone.amber,
                ),
              ),
              const SkMenuRow(
                icon: Icons.battery_saver_rounded,
                title: 'Bebas optimisasi baterai',
                trailing: SkPillBadge(label: 'Opsional', tone: SkBadgeTone.neutral),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SkPrimaryButton(
            label: 'Buka pengaturan lokasi perangkat',
            icon: Icons.settings_outlined,
            onPressed: () async {
              try {
                await Geolocator.openLocationSettings();
              } catch (_) {}
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                side: BorderSide(color: c.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () async {
                try {
                  await Geolocator.openAppSettings();
                } catch (_) {}
              },
              icon: const Icon(Icons.app_settings_alt_outlined, size: 18),
              label: const Text('Buka pengaturan izin aplikasi', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: () async {
                try {
                  final perm = await Geolocator.requestPermission();
                  await state.setLocationGranted(
                      perm == LocationPermission.always || perm == LocationPermission.whileInUse);
                } catch (_) {
                  await state.setLocationGranted(!locOn);
                }
              },
              icon: Icon(Icons.refresh_rounded, size: 18, color: c.primary),
              label: Text('Segarkan status', style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
            ),
          ),
          const SkSectionLabel('Deteksi otomatis'),
          SkCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.directions_railway_rounded, color: c.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Deteksi otomatis naik kereta',
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      const SizedBox(height: 4),
                      Text(
                        'Meminta izin sensor gerak dan memakai GPS untuk mendeteksi saat kamu meninggalkan stasiun rumah atau kantor sambil bergerak.',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
                Switch(value: state.autoDetectKrl, onChanged: state.setAutoDetectKrl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan notifikasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const SkSectionLabel('Bentuk peringatan'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.vibration_rounded,
                title: 'Getaran',
                trailing: Switch(value: state.notifVibration, onChanged: state.setNotifVibration),
              ),
              SkMenuRow(
                icon: Icons.volume_up_outlined,
                title: 'Suara',
                trailing: Switch(value: state.notifSound, onChanged: state.setNotifSound),
              ),
              SkMenuRow(
                icon: Icons.play_circle_outline_rounded,
                title: 'Tes suara peringatan',
                subtitle: 'Dengarkan nada tiap peringatan sebelum jalan.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SoundTestPage()),
                ),
              ),
            ],
          ),
          const SkSectionLabel('Mulai peringatan dari'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Notifikasi dikirim berturut-turut mulai dari jumlah stasiun yang kamu pilih sampai tiba di tujuan.',
              style: TextStyle(fontSize: 13, color: SkColors.of(context).textSecondary),
            ),
          ),
          SkGroupedListCard(
            children: [
              for (final count in [5, 3, 2, 1])
                SkMenuRow(
                  icon: Icons.notifications_none_rounded,
                  title: '$count stasiun sebelum tujuan',
                  trailing: Radio<int>(
                    value: count,
                    groupValue: state.stationsBeforeAlert,
                    onChanged: (v) {
                      if (v != null) state.setStationsBeforeAlert(v);
                    },
                  ),
                  onTap: () => state.setStationsBeforeAlert(count),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class AccessibilitySettingsPage extends StatelessWidget {
  const AccessibilitySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan aksesibilitas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const SkSectionLabel('Ukuran teks'),
          SkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Berlaku di atas ukuran teks perangkat.',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                    const Spacer(),
                    Text('${(state.textScale * 100).round()}%',
                        style: TextStyle(fontWeight: FontWeight.w800, color: c.textPrimary)),
                  ],
                ),
                Slider(
                  value: state.textScale,
                  min: 0.85,
                  max: 1.45,
                  divisions: 12,
                  onChanged: state.setTextScale,
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                  child: Text('Contoh teks pada ukuran ini',
                      style: TextStyle(fontSize: 15, color: c.textPrimary)),
                ),
              ],
            ),
          ),
          const SkSectionLabel('Gerak'),
          SkCard(
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.motion_photos_off_outlined, color: c.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kurangi animasi', style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      Text('Mengurangi transisi untuk kenyamanan dan aksesibilitas.',
                          style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    ],
                  ),
                ),
                Switch(value: state.reduceMotion, onChanged: state.setReduceMotion),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.record_voice_over_outlined, color: c.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sepurku dirancang agar bisa dipakai dengan TalkBack: setiap ikon penting punya label, dan status perjalanan tidak hanya mengandalkan warna.',
                    style: TextStyle(fontSize: 13, color: c.textPrimary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SoundTestPage extends StatefulWidget {
  const SoundTestPage({super.key});

  @override
  State<SoundTestPage> createState() => _SoundTestPageState();
}

class _SoundTestPageState extends State<SoundTestPage> {
  String _statusLabel = 'Siap mengetes nada & pengumuman';
  String? _diagnostic;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    AlarmService.instance.probeAudioEngine().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    AlarmService.instance.stopPlayback();
    super.dispose();
  }

  Future<void> _runTest(String label, Future<String?> Function() action) async {
    setState(() {
      _playing = true;
      _statusLabel = 'Memutar: $label...';
      _diagnostic = null;
    });
    final err = await action();
    if (!mounted) return;
    setState(() {
      _playing = false;
      _statusLabel = err == null ? 'Selesai memutar: $label' : 'Kendala pemutaran';
      _diagnostic = err;
    });
  }

  Future<void> _stopAll() async {
    await AlarmService.instance.stopPlayback();
    if (!mounted) return;
    setState(() {
      _playing = false;
      _statusLabel = 'Pemutaran dihentikan';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tes suara peringatan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SkHeroHeader(
            radius: 20,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _playing ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _statusLabel,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      Text(
                        'Bahasa TTS: ${AlarmService.instance.activeTtsLanguage} • Sumber: alarm.mp3',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                if (_playing)
                  IconButton(
                    icon: const Icon(Icons.stop_circle_rounded, color: Colors.white),
                    onPressed: _stopAll,
                  ),
              ],
            ),
          ),
          if (_diagnostic != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.badgeAmberBg, borderRadius: BorderRadius.circular(14)),
              child: Text(_diagnostic!, style: TextStyle(fontSize: 12.5, color: c.badgeAmberFg)),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Ketuk salah satu untuk memainkan peringatan aslinya (bell alarm.mp3, getaran, dan suara pengumuman TTS).',
            style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.4),
          ),
          const SkSectionLabel('Suara dan bell'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.record_voice_over_outlined,
                title: 'Suara pengumuman saja',
                subtitle: '"Satu stasiun lagi", tanpa bell.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  'Pengumuman tujuan',
                  () => AlarmService.instance.speakOnly(
                    'Satu stasiun lagi menuju stasiun tujuan Anda.',
                    assetClip: 'announce_goal.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.compare_arrows_rounded,
                title: 'Suara pengumuman transit',
                subtitle: '"Satu stasiun lagi menuju transit", tanpa bell.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  'Pengumuman transit',
                  () => AlarmService.instance.speakOnly(
                    'Satu stasiun lagi menuju stasiun transit.',
                    assetClip: 'announce_transit.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.notifications_active_outlined,
                title: 'Bell saja',
                subtitle: 'Nada bell alarm.mp3 yang menyusul pengumuman.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest('Bell alarm.mp3', () => AlarmService.instance.playBellOnly()),
              ),
              SkMenuRow(
                icon: Icons.queue_music_rounded,
                title: 'Pengumuman lalu bell',
                subtitle: 'Bell mulai setelah pengumuman selesai penuh.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  'Pengumuman + Bell',
                  () => AlarmService.instance.playAnnouncementThenBell(
                    'Perhatian, stasiun tujuan berikutnya.',
                    assetClip: 'announce_combo.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.stop_circle_outlined,
                title: 'Hentikan suara',
                subtitle: 'Hentikan pemutaran nada dan pengumuman.',
                onTap: _stopAll,
              ),
            ],
          ),
          const SkSectionLabel('Pilih peringatan'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.filter_3_rounded,
                title: '3 stasiun lagi menuju tujuan',
                subtitle: 'Nada hitung mundur pertama.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  '3 stasiun lagi',
                  () => AlarmService.instance.speakOnly(
                    'Tiga stasiun lagi menuju tujuan.',
                    assetClip: 'announce_3.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.filter_2_rounded,
                title: '2 stasiun lagi menuju tujuan',
                subtitle: 'Nada hitung mundur kedua.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  '2 stasiun lagi',
                  () => AlarmService.instance.speakOnly(
                    'Dua stasiun lagi menuju tujuan.',
                    assetClip: 'announce_2.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.filter_1_rounded,
                title: '1 stasiun lagi menuju tujuan',
                subtitle: 'Peringatan terakhir sebelum bersiap turun.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  '1 stasiun lagi + bell',
                  () => AlarmService.instance.playAnnouncementThenBell(
                    'Satu stasiun lagi menuju tujuan. Bersiap turun.',
                    assetClip: 'announce_1.mp3',
                  ),
                ),
              ),
              SkMenuRow(
                icon: Icons.flag_outlined,
                title: 'Tiba di tujuan',
                subtitle: 'Nada saat kereta sampai di stasiun tujuanmu.',
                trailing: Icon(Icons.play_circle_outline_rounded, color: c.primary),
                onTap: () => _runTest(
                  'Tiba di tujuan',
                  () => AlarmService.instance.playAnnouncementThenBell(
                    'Anda telah tiba di stasiun tujuan.',
                    assetClip: 'announce_arrived.mp3',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
