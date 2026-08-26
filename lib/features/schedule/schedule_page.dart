import 'package:flutter/material.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/tk_core.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../core/widgets/station_picker_sheet.dart';
import '../../data/krl_data.dart';
import '../../state/app_state.dart';
import 'trip_search_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  bool _intercity = false;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final stCode = state.scheduleStationCode;
    final krlSt = KrlNetwork.stations[stCode] ?? KrlNetwork.stations['BKS']!;

    List<KrlDeparture> krlDeps = [];
    List<Map<String, dynamic>> intercityDeps = [];
    String stationTitle = krlSt.name;
    double originLat = krlSt.lat;
    double originLon = krlSt.lon;

    if (!_intercity) {
      krlDeps = KrlNetwork.nextDepartures(krlSt.code, count: 14);
    } else {
      try {
        final now = DateTime.now();
        final res = TkCore.instance().call('departures', {
          'station': stCode,
          'fromMinuteOfDay': now.hour * 60 + now.minute,
          'limit': 30,
        });
        intercityDeps = (res['items'] as List).cast<Map<String, dynamic>>();
        final stInfo = TkCore.instance().call('stationInfo', {'code': stCode});
        stationTitle = (stInfo['name'] as String?) ?? stationTitle;
        originLat = (stInfo['lat'] as num?)?.toDouble() ?? originLat;
        originLon = (stInfo['lon'] as num?)?.toDouble() ?? originLon;
      } catch (_) {
        stationTitle = stCode;
      }
    }

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkHeroHeader(
              radius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Jadwal Kereta',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _intercity ? 'GAPEKA 2026' : 'KRL Commuter',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SkSegmentedToggle(
                    leftLabel: 'KRL',
                    rightLabel: 'Antar Kota',
                    isRightSelected: _intercity,
                    onChanged: (v) {
                      setState(() => _intercity = v);
                      if (v) {
                        var hasGapeka = false;
                        try {
                          TkCore.instance().call('stationInfo', {'code': stCode});
                          hasGapeka = true;
                        } catch (_) {}
                        if (!hasGapeka || stCode == 'BKS') {
                          state.setScheduleStation('CN');
                        }
                      } else if (!KrlNetwork.stations.containsKey(stCode)) {
                        state.setScheduleStation('BKS');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Cari kereta card
            SkCard(
              color: c.primarySoft,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TripSearchPage(initialIntercity: _intercity),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.search_rounded,
                      color: c.isDark ? Colors.black : Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cari kereta',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: c.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pilih stasiun asal dan tujuan, lihat jam berangkat dan tiba.',
                          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Stasiun terdekat / pilihan
            SkCard(
              onTap: () async {
                final picked = await showStationPickerSheet(
                  context,
                  title: 'Pilih stasiun jadwal',
                  intercityMode: _intercity,
                );
                if (picked != null) state.setScheduleStation(picked.code);
              },
              child: Row(
                children: [
                  Icon(Icons.directions_railway_outlined, color: c.primary, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _intercity ? 'Stasiun antar kota' : 'Stasiun terdekat',
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                        Text(
                          stationTitle,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.unfold_more_rounded, color: c.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Header Keberangkatan berikutnya
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    'Keberangkatan berikutnya',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const SkPillBadge(
                    label: 'Berdasarkan jadwal',
                    icon: Icons.calendar_today_rounded,
                    tone: SkBadgeTone.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (!_intercity) ...[
              for (var i = 0; i < krlDeps.length; i++)
                _krlDepartureCard(context, c, krlDeps[i], i == 0, krlSt),
            ] else if (intercityDeps.isEmpty) ...[
              SkEmptyState(
                icon: Icons.train_outlined,
                title: 'Belum ada keberangkatan tersisa hari ini',
                subtitle: 'Coba pilih stasiun GAPEKA lain seperti Gambir (GMR), Cirebon (CN), atau Bandung (BD).',
                actionLabel: 'Pilih Cirebon (CN)',
                onAction: () => state.setScheduleStation('CN'),
              ),
            ] else ...[
              for (var i = 0; i < intercityDeps.length; i++)
                _intercityDepartureCard(
                  context,
                  c,
                  intercityDeps[i],
                  i == 0,
                  stCode,
                  stationTitle,
                  originLat,
                  originLon,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _krlDepartureCard(
    BuildContext context,
    SkColors c,
    KrlDeparture d,
    bool isNext,
    KrlStation origin,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkCard(
        color: isNext ? c.primarySoft : c.surface,
        onTap: () {
          final destEntry = KrlNetwork.stations.values
              .where((s) => s.name == d.destinationName)
              .toList();
          if (destEntry.isEmpty) return;
          final to = destEntry.first;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TripSearchPage(
                initialFrom: PickedStation(
                  code: origin.code,
                  name: origin.name,
                  subtitle: origin.code,
                  lat: origin.lat,
                  lon: origin.lon,
                ),
                initialTo: PickedStation(
                  code: to.code,
                  name: to.name,
                  subtitle: to.code,
                  lat: to.lat,
                  lon: to.lon,
                ),
              ),
            ),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.departureTime,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  Text(
                    KrlNetwork.fmtMinutesUntil(d.minutesUntil).replaceAll(' lagi', ''),
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SkRouteDots(height: 22, active: isNext),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.originName, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  Text(
                    'Tujuan ${d.destinationName}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(d.lineName, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  if (isNext) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Berikutnya',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intercityDepartureCard(
    BuildContext context,
    SkColors c,
    Map<String, dynamic> item,
    bool isNext,
    String originCode,
    String originName,
    double originLat,
    double originLon,
  ) {
    final dep = (item['departure'] as String? ?? '--:--').replaceAll(':', '.');
    final destCode = item['destination'] as String? ?? '';
    final dest = item['destinationName'] as String? ?? '';
    final ka = item['ka'] as String? ?? '';
    final name = item['name'] as String? ?? '';
    final dur = item['durationMin'] as int? ?? 0;
    final waitMin = item['waitMin'] as int?;
    final waitLabel = waitMin != null
        ? KrlNetwork.fmtMinutesUntil(waitMin).replaceAll(' lagi', '')
        : '${dur ~/ 60}j ${dur % 60}m';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkCard(
        color: isNext ? c.primarySoft : c.surface,
        onTap: destCode.isEmpty
            ? null
            : () {
                var destLat = originLat;
                var destLon = originLon;
                try {
                  final st = TkCore.instance().call('stationInfo', {'code': destCode});
                  destLat = (st['lat'] as num?)?.toDouble() ?? destLat;
                  destLon = (st['lon'] as num?)?.toDouble() ?? destLon;
                } catch (_) {}
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TripSearchPage(
                      initialIntercity: true,
                      initialFrom: PickedStation(
                        code: originCode,
                        name: originName,
                        subtitle: originCode,
                        lat: originLat,
                        lon: originLon,
                      ),
                      initialTo: PickedStation(
                        code: destCode,
                        name: dest.isEmpty ? destCode : dest,
                        subtitle: destCode,
                        lat: destLat,
                        lon: destLon,
                      ),
                    ),
                  ),
                );
              },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dep, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  Text(waitLabel, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SkRouteDots(height: 22, active: isNext),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(originName, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  Text(
                    'Tujuan $dest',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                  Text('KA $ka • $name • ${dur ~/ 60}j ${dur % 60}m',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
