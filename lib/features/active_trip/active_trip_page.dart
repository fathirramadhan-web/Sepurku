import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../state/app_state.dart';
import '../profile/support_pages.dart';
import '../profile/trip_history_page.dart';

class ActiveTripScreen extends StatelessWidget {
  const ActiveTripScreen({super.key});

  String _fmtElapsed(DateTime start) {
    final diff = DateTime.now().difference(start);
    if (diff.inSeconds < 60) return '${diff.inSeconds} detik';
    final m = diff.inMinutes;
    if (m < 60) return '$m menit';
    return '${m ~/ 60}j ${m % 60}m';
  }

  void _confirmArrival(BuildContext context, AppState state, SkColors c) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Sudah turun di tujuan?',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: c.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Perjalanan ditutup dan dicatat di riwayat. Notifikasi stasiun dihentikan.',
              style: TextStyle(fontSize: 13.5, color: c.textSecondary),
            ),
            const SizedBox(height: 18),
            SkPrimaryButton(
              label: 'Ya, aku sudah turun',
              onPressed: () async {
                final nav = Navigator.of(context);
                final rec = await state.finishActiveTrip();
                if (ctx.mounted) Navigator.pop(ctx);
                if (rec == null || !nav.mounted) return;
                nav.pushReplacement(
                  MaterialPageRoute(builder: (_) => TripCompleteScreen(record: rec)),
                );
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Belum, lanjutkan',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final trip = state.activeTrip;

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Perjalanan aktif')),
        body: const SkEmptyState(
          icon: Icons.directions_railway_outlined,
          title: 'Tidak ada perjalanan aktif',
          subtitle: 'Mulai perjalanan dari Beranda atau Cari Kereta untuk melacak rute.',
        ),
      );
    }

    final totalStops = trip.stationNames.length;
    final progress = totalStops <= 1
        ? 0.0
        : (trip.currentIndex / (totalStops - 1)).clamp(0.0, 1.0);
    final speedText = state.livePosition != null
        ? '${(state.livePosition!.speed * 3.6).toStringAsFixed(0)} km/j'
        : '-';
    final distMeter = (trip.totalKm * 1000 * progress).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Perjalanan aktif')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero card Cirebon Heritage Modern dengan sentuhan Mega Mendung
                  SkHeroHeader(
                    radius: 24,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Stasiun berikutnya',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 13),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: trip.antiBablasTriggered
                                    ? c.accent
                                    : Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                trip.antiBablasTriggered ? 'Anti Bablas Berbunyi!' : 'Anti Bablas Siaga',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                            const SizedBox(height: 2),
                            Text(
                              trip.nextStationName,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 27, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  '${trip.stationsLeft}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, height: 1.0),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('stasiun lagi',
                                        style: TextStyle(
                                            color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                                    Text('ke ${trip.toName}',
                                        style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.82), fontSize: 13)),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text('Estimasi tiba • jadwal',
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
                                const Spacer(),
                                Text(trip.etaText,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Progress bar
                            Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: progress == 0 ? 0.06 : progress,
                                  child: Container(
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment(-1 + 2 * progress, 0),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                        color: Colors.white, shape: BoxShape.circle),
                                    child: Icon(Icons.directions_railway_rounded,
                                        size: 16, color: c.primary),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              trip.stationsLeft == 0
                                  ? 'Tiba di stasiun tujuan: ${trip.toName}'
                                  : 'Stasiun saat ini: ${trip.currentStationName}',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.86), fontSize: 13),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                _heroStat('Waktu perjalanan', _fmtElapsed(trip.startedAt)),
                                _heroStat('Jarak tempuh', '$distMeter m'),
                                _heroStat('Kecepatan', speedText),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Icon(Icons.my_location_rounded, color: Colors.white, size: 16),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text('Melacak lokasi otomatis',
                                      style: TextStyle(color: Colors.white, fontSize: 12.5)),
                                ),
                                InkWell(
                                  onTap: trip.stationsLeft > 0 ? state.advanceStationStep : null,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: trip.stationsLeft > 0 ? 0.16 : 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                        trip.stationsLeft > 0 ? 'Stasiun +1' : 'Sudah tiba',
                                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ],
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kartu Status & Pengaturan Pengingat Anti Bablas
                  SkCard(
                    color: trip.antiBablasTriggered ? c.badgeRoseBg : c.primarySoft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.notifications_active_rounded,
                              size: 19,
                              color: trip.antiBablasTriggered ? c.badgeRoseFg : c.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pengingat Anti Bablas (${state.stationsBeforeAlert} stasiun)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: trip.antiBablasTriggered ? c.badgeRoseFg : c.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          trip.lastAlertMessage ??
                              'Bell alarm.mp3 + suara pengumuman otomatis aktif saat sisa ${state.stationsBeforeAlert} stasiun sebelum ${trip.toName}.',
                          style: TextStyle(fontSize: 12.5, color: c.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Simulasi laju otomatis (8d/stasiun)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Untuk uji Anti Bablas tanpa menunggu GPS bergerak.',
                                    style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: trip.autoProgress,
                              onChanged: state.toggleAutoProgress,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  SkCard(
                    onTap: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      state.setTab(2);
                    },
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.map_outlined, size: 19, color: c.textPrimary),
                        const SizedBox(width: 8),
                        Text('Lihat keretaku di peta',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text('Urutan stasiun',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SizedBox(height: 10),
                  SkCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < trip.stationNames.length; i++)
                          _timelineItem(trip, i, c),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  SkCard(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              color: c.primarySoft, borderRadius: BorderRadius.circular(11)),
                          child: Icon(Icons.battery_saver_rounded, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hemat baterai',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                              Text('Kurangi animasi dan pembaruan saat baterai tipis.',
                                  style: TextStyle(fontSize: 12, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Switch(
                          value: trip.batterySaver,
                          onChanged: state.toggleBatterySaver,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                TextButton(
                  onPressed: () async {
                    await state.cancelActiveTrip();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text('Batalkan',
                      style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 14.5)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.primarySoft,
                      foregroundColor: c.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => _confirmArrival(context, state, c),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Aku sudah turun', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5)),
          ],
        ),
      );

  Widget _timelineItem(ActiveTripSession trip, int i, SkColors c) {
    final isCurrent = i == trip.currentIndex;
    final isNext = i == trip.currentIndex + 1;
    final isLast = i == trip.stationNames.length - 1;
    final isTransit = trip.transitIndex == i;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isCurrent
                  ? c.primary
                  : (isLast ? c.accent : (isTransit ? c.badgeAmberFg : Colors.transparent)),
              border: Border.all(
                color: isCurrent
                    ? c.primary
                    : (isLast ? c.accent : (isTransit ? c.badgeAmberFg : c.border)),
                width: 2,
              ),
              shape: BoxShape.circle,
            ),
            child: isCurrent
                ? const Icon(Icons.directions_railway_rounded, size: 13, color: Colors.white)
                : (isLast
                    ? const Icon(Icons.flag_rounded, size: 12, color: Colors.white)
                    : (isTransit
                        ? const Icon(Icons.compare_arrows_rounded, size: 12, color: Colors.white)
                        : null)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trip.stationNames[i],
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                if (isTransit && trip.transitNote != null)
                  Text(trip.transitNote!,
                      style: TextStyle(fontSize: 12, color: c.badgeAmberFg, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (isCurrent)
            const SkPillBadge(label: 'Sekarang', tone: SkBadgeTone.primary)
          else if (isNext)
            const SkPillBadge(label: 'Berikutnya', tone: SkBadgeTone.neutral)
          else if (isTransit)
            const SkPillBadge(label: 'Transit', tone: SkBadgeTone.amber)
          else if (isLast)
            const SkPillBadge(label: 'Tujuan', tone: SkBadgeTone.rose),
        ],
      ),
    );
  }
}

class TripCompleteScreen extends StatelessWidget {
  const TripCompleteScreen({super.key, required this.record});
  final TripRecord record;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.badgeGreenBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.check_rounded, color: c.badgeGreenFg, size: 26),
              ),
              const SizedBox(height: 16),
              Text(
                'Kamu sudah tiba di ${record.toName}',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: c.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Perjalanan sudah ditutup dan tercatat di riwayat.',
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
              const SizedBox(height: 20),
              SkCard(
                showBatikAccent: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SkRouteDots(height: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(record.fromName,
                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                              const SizedBox(height: 6),
                              Text(record.toName,
                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1)),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Waktu tempuh', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                              Text('${record.durationMin} menit',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Jarak', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                              Text('${record.distanceKm} km',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Stasiun', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                              Text('${record.stationCount}',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('${record.stationCount} stasiun • ${record.lineName}',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SkPrimaryButton(
                label: 'Selesai',
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.textPrimary,
                    side: BorderSide(color: c.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    state.createForumPost(
                      corridor: 'Semua jalur',
                      body: 'Perjalanan selesai naik ${record.lineName}!',
                      shareFrom: record.fromName,
                      shareTo: record.toName,
                      shareDuration: '${record.durationMin} mnt',
                    );
                    Share.share(
                        'Baru saja tiba di ${record.toName} dari ${record.fromName} dalam ${record.durationMin} menit dengan Sepurku!');
                  },
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Bagikan perjalanan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TripHistoryPage()),
                  ),
                  child: Text('Lihat riwayat',
                      style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
                ),
              ),
              const SizedBox(height: 12),
              SkCard(
                color: c.primarySoft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.volunteer_activism_outlined, color: c.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sepurku gratis dan tanpa iklan',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kalau aplikasi ini membantu, kamu bisa ikut patungan untuk biaya server dan pengembangan.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => showSupportDevDialog(context),
                      icon: Icon(Icons.qr_code_rounded, size: 18, color: c.primary),
                      label: Text('Dukung Pengembang',
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
