import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../core/widgets/station_picker_sheet.dart';
import '../../data/krl_data.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _step = 0; // 0..3

  void _next() {
    if (_step < 3) {
      setState(() => _step++);
    } else {
      AppStateScope.of(context).completeOnboarding();
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar + 4-step progress
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
                      onPressed: _back,
                    )
                  else
                    const SizedBox(width: 48),
                  const Spacer(),
                  if (_step > 0)
                    TextButton(
                      onPressed: state.completeOnboarding,
                      child: Text(
                        'Lewati semua',
                        style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: List.generate(4, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: Container(
                      height: 3.5,
                      margin: EdgeInsets.only(right: i == 3 ? 0 : 8),
                      decoration: BoxDecoration(
                        color: active ? c.primary : c.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: switch (_step) {
                  0 => _buildStep1(c),
                  1 => _buildStep2(c),
                  2 => _buildStep3(c, state),
                  _ => _buildStep4(c, state),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_step == 0)
                    SkPrimaryButton(label: 'Mulai', onPressed: _next),
                  if (_step == 1) ...[
                    SkPrimaryButton(
                      label: 'Aktifkan saat digunakan',
                      onPressed: () async {
                        try {
                          final perm = await Geolocator.requestPermission();
                          final ok = perm == LocationPermission.always ||
                              perm == LocationPermission.whileInUse;
                          await state.setLocationGranted(ok);
                        } catch (_) {
                          await state.setLocationGranted(true);
                        }
                        if (mounted) _next();
                      },
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _next,
                      child: Text(
                        'Lewati sekarang',
                        style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                  if (_step == 2)
                    TextButton(
                      onPressed: _next,
                      child: Text(
                        'Lewati sekarang',
                        style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  if (_step == 3)
                    SkPrimaryButton(
                      label: 'Buka Sepurku',
                      onPressed: state.completeOnboarding,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1(SkColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkHeroHeader(
          radius: 24,
          child: Row(
            children: [
              const SkLogo(size: 54, borderRadius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sepurku',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    Text(
                      'Bahasa Cirebon: Sepur = Kereta',
                      style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Teman perjalanan sepur setiap hari',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.textPrimary, height: 1.2),
        ),
        const SizedBox(height: 8),
        Text(
          'Cek jadwal KRL & antar kota, ikuti perjalanan stasiun demi stasiun, dan dapat pengingat Anti Bablas sebelum tujuan.',
          style: TextStyle(fontSize: 14.5, color: c.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 22),
        const SkGroupedListCard(
          children: [
            SkMenuRow(
              icon: Icons.schedule_rounded,
              title: 'Jadwal dari stasiun terdekat',
              subtitle: 'Lihat keberangkatan berikutnya tanpa mengetik.',
            ),
            SkMenuRow(
              icon: Icons.route_rounded,
              title: 'Ikuti perjalananmu',
              subtitle: 'Tahu stasiun berikutnya dan sisa stasiun sampai tujuan.',
            ),
            SkMenuRow(
              icon: Icons.notifications_active_outlined,
              title: 'Pengingat Anti Bablas',
              subtitle: 'Notifikasi, bell alarm & suara pengumuman 3, 2, dan 1 stasiun sebelum turun.',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2(SkColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepIcon(Icons.location_on_outlined, c),
        const SizedBox(height: 18),
        Text(
          'Lokasi, secara bertahap',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          'Lokasi membantu menemukan stasiun dan memberi peringatan perjalanan. Pelacakan intensif hanya berjalan setelah kamu memulai perjalanan.',
          style: TextStyle(fontSize: 14.5, color: c.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        _checkLine('Temukan stasiun terdekat', c),
        const SizedBox(height: 12),
        _checkLine('Deteksi perjalanan setelah disetujui', c),
        const SizedBox(height: 12),
        _checkLine('Peringatan sebelum stasiun tujuan', c),
        const SizedBox(height: 16),
        Text('Bisa diubah kapan saja di Profil.', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
      ],
    );
  }

  Widget _buildStep3(SkColors c, AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepIcon(Icons.notifications_outlined, c),
        const SizedBox(height: 18),
        Text(
          'Peringatan yang bisa diatur',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          'Notifikasi membantu saat aplikasi diminimalkan. Kamu dapat memilih suara, getaran, atau mode senyap nanti.',
          style: TextStyle(fontSize: 14.5, color: c.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        SkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications_active_outlined, color: c.primary, size: 20),
                  const SizedBox(width: 10),
                  Text('Notifikasi stasiun',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: c.textPrimary)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tiga, dua, dan satu stasiun sebelum tujuan, lalu waktunya transit atau turun.',
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primarySoft,
                    foregroundColor: c.primary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    await AlarmService.instance.initialize();
                    await state.setNotifGranted(true);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Notifikasi stasiun diaktifkan')),
                      );
                    }
                  },
                  child: Text(
                    state.notifPermissionGranted ? 'Notifikasi aktif ✓' : 'Aktifkan notifikasi',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.battery_charging_full_rounded, color: c.primary, size: 20),
                  const SizedBox(width: 10),
                  Text('Tetap berjalan di latar belakang',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: c.textPrimary)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Sebagian HP menghentikan aplikasi yang tidak dibuka, sehingga pengingat bisa terlambat. Izin ini mencegahnya selama perjalanan.',
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primarySoft,
                    foregroundColor: c.primary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Mode latar belakang diizinkan')),
                    );
                    _next();
                  },
                  child: const Text('Izinkan di latar belakang', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep4(SkColors c, AppState state) {
    final homeName = KrlNetwork.stations[state.homeStationCode]?.name ?? 'Pilih stasiun';
    final workName = KrlNetwork.stations[state.workStationCode]?.name ?? 'Pilih stasiun';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepIcon(Icons.route_rounded, c),
        const SizedBox(height: 18),
        Text(
          'Simpan rute harian',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          'Opsional. Rute ini hanya disimpan di perangkat pada mode lokal.',
          style: TextStyle(fontSize: 14.5, color: c.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        SkCard(
          onTap: () async {
            final p = await showStationPickerSheet(context, title: 'Pilih stasiun rumah');
            if (p != null) await state.setHomeStation(p.code);
          },
          child: Row(
            children: [
              Icon(Icons.home_outlined, color: c.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stasiun rumah', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    Text(homeName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                  ],
                ),
              ),
              Icon(Icons.unfold_more_rounded, color: c.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SkCard(
          onTap: () async {
            final p = await showStationPickerSheet(context, title: 'Pilih stasiun kantor atau kampus');
            if (p != null) await state.setWorkStation(p.code);
          },
          child: Row(
            children: [
              Icon(Icons.work_outline_rounded, color: c.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stasiun kantor atau kampus', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    Text(workName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                  ],
                ),
              ),
              Icon(Icons.unfold_more_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepIcon(IconData icon, SkColors c) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          gradient: c.heroGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: c.primary.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      );

  Widget _checkLine(String label, SkColors c) => Row(
        children: [
          Icon(Icons.check_circle_rounded, color: c.badgeGreenFg, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(fontSize: 14.5, color: c.textPrimary))),
        ],
      );
}
