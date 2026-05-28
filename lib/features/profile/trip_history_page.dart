import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../state/app_state.dart';

class TripHistoryPage extends StatelessWidget {
  const TripHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final items = state.history;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat perjalanan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TripRecapPage()),
            ),
          ),
          if (items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: state.clearHistory,
            ),
        ],
      ),
      body: items.isEmpty
          ? const SkEmptyState(
              icon: Icons.history_rounded,
              title: 'Belum ada riwayat perjalanan',
              subtitle: 'Selesaikan perjalanan pertamamu untuk melihat catatan dan rekapnya di sini.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Text('Riwayat', style: TextStyle(fontWeight: FontWeight.w700, color: c.textSecondary)),
                    const Spacer(),
                    Text('${items.length} perjalanan',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  ],
                ),
                const SizedBox(height: 10),
                for (final r in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SkCard(
                      child: Row(
                        children: [
                          const SkRouteDots(height: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.fromName,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                                const SizedBox(height: 4),
                                Text(r.toName,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(r.departureTime,
                                  style: TextStyle(fontWeight: FontWeight.w800, color: c.textPrimary)),
                              Text('${r.durationMin} menit',
                                  style: TextStyle(fontSize: 12, color: c.textSecondary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class TripRecapPage extends StatefulWidget {
  const TripRecapPage({super.key});

  @override
  State<TripRecapPage> createState() => _TripRecapPageState();
}

class _TripRecapPageState extends State<TripRecapPage> {
  int _period = 1; // 0: Minggu ini, 1: Bulan ini, 2: Semua

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final now = DateTime.now();

    final filtered = state.history.where((r) {
      if (_period == 0) return now.difference(r.completedAt).inDays < 7;
      if (_period == 1) {
        return r.completedAt.year == now.year && r.completedAt.month == now.month;
      }
      return true;
    }).toList();

    final totalMin = filtered.fold<int>(0, (s, e) => s + e.durationMin);
    final activeDays = filtered.map((e) => '${e.completedAt.year}-${e.completedAt.month}-${e.completedAt.day}').toSet().length;

    // Hitung frekuensi rute, stasiun, dan hari
    final routeCounts = <String, int>{};
    final stationCounts = <String, int>{};
    final weekdayCounts = List<int>.filled(7, 0);
    TripRecord? longest;

    for (final r in filtered) {
      final rk = '${r.fromName} → ${r.toName}';
      routeCounts[rk] = (routeCounts[rk] ?? 0) + 1;
      stationCounts[r.fromName] = (stationCounts[r.fromName] ?? 0) + 1;
      weekdayCounts[r.completedAt.weekday - 1]++;
      if (longest == null || r.durationMin > longest.durationMin) longest = r;
    }

    String topRoute = '-';
    var topRouteCount = 0;
    routeCounts.forEach((k, v) {
      if (v > topRouteCount) {
        topRoute = k;
        topRouteCount = v;
      }
    });

    String topStation = '-';
    var topStationCount = 0;
    stationCounts.forEach((k, v) {
      if (v > topStationCount) {
        topStation = k;
        topStationCount = v;
      }
    });

    final maxWeekday = weekdayCounts.fold<int>(1, math.max);
    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const fullDayLabels = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    var bestDayIdx = 0;
    for (var i = 0; i < 7; i++) {
      if (weekdayCounts[i] > weekdayCounts[bestDayIdx]) bestDayIdx = i;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap perjalanan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => Share.share(
                'Rekap Sepurku: ${filtered.length} perjalanan, total $totalMin menit di kereta!'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // Tabs Minggu ini | Bulan ini | Semua
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                _periodTab('Minggu ini', 0, c),
                _periodTab('Bulan ini', 1, c),
                _periodTab('Semua', 2, c),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Navy hero card
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(
              painter: MegaMendungAccentPainter(color: Colors.white, opacity: 0.08),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _period == 0
                          ? 'Perjalanan minggu ini'
                          : (_period == 1 ? 'Perjalanan bulan ini' : 'Total seluruh perjalanan'),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${filtered.length}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 10),
                        const Text('perjalanan',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Di kereta',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                              Text('$totalMin menit',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hari aktif',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                              Text('$activeDays',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SkSectionLabel('Kebiasaan'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.route_rounded,
                title: topRoute,
                subtitle: 'Rute tersering, $topRouteCount×',
              ),
              SkMenuRow(
                icon: Icons.location_on_rounded,
                title: topStation,
                subtitle: 'Stasiun tersering, $topStationCount×',
              ),
              SkMenuRow(
                icon: Icons.timelapse_rounded,
                title: longest == null ? '-' : '${longest.fromName} → ${longest.toName}',
                subtitle: longest == null
                    ? 'Belum ada perjalanan'
                    : 'Perjalanan terlama, ${longest.durationMin} menit',
              ),
              SkMenuRow(
                icon: Icons.flag_rounded,
                title: filtered.isEmpty
                    ? '-'
                    : '${filtered.last.completedAt.day}/${filtered.last.completedAt.month}/${filtered.last.completedAt.year}',
                subtitle: 'Perjalanan pertama',
              ),
            ],
          ),

          const SkSectionLabel('Hari naik kereta'),
          SkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  filtered.isEmpty
                      ? 'Belum ada perjalanan tercatat'
                      : '${fullDayLabels[bestDayIdx]} paling sering: ${weekdayCounts[bestDayIdx]} dari ${filtered.length} perjalanan',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 110,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (i) {
                      final val = weekdayCounts[i];
                      final h = val == 0 ? 4.0 : 18.0 + (val / maxWeekday) * 62.0;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (val > 0)
                              Text('$val',
                                  style: TextStyle(
                                      fontSize: 11.5, fontWeight: FontWeight.w700, color: c.primary)),
                            const SizedBox(height: 4),
                            Container(
                              height: h,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: val > 0 ? c.primary : c.surfaceAlt,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(dayLabels[i], style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SkPrimaryButton(
            label: 'Bagikan rekap',
            icon: Icons.ios_share_rounded,
            onPressed: () => Share.share(
                'Rekap Sepurku: ${filtered.length} perjalanan ($totalMin menit di kereta).'),
          ),
          const SizedBox(height: 10),
          Text(
            'Rekap dihitung dari riwayat di perangkat ini saja. Menghapus riwayat juga mengosongkan rekap.',
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _periodTab(String label, int idx, SkColors c) {
    final sel = _period == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _period = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? c.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: sel ? c.primary : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
