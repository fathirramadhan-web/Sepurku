import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../core/widgets/station_picker_sheet.dart';
import '../../data/intercity_helper.dart';
import '../../data/krl_data.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';
import '../active_trip/active_trip_page.dart';
import '../schedule/trip_search_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _intercityMode = false;
  PickedStation? _fromSt;
  PickedStation? _toSt;

  String _greetingText() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  String _dateText() {
    final now = DateTime.now();
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  Future<void> _openMapsDirection(String stationName, double lat, double lon) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lon');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Arah ke Stasiun $stationName ($lat, $lon)')),
      );
    }
  }

  void _swapStations() {
    setState(() {
      final tmp = _fromSt;
      _fromSt = _toSt;
      _toSt = tmp;
    });
  }

  void _quickStartTrip(AppState state) {
    if (_fromSt == null || _toSt == null) return;
    if (_fromSt!.code == _toSt!.code) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stasiun awal dan akhir harus berbeda.')),
      );
      return;
    }

    if (!_intercityMode) {
      final opts = KrlNetwork.searchKrlRoutes(_fromSt!.code, _toSt!.code);
      if (opts.isNotEmpty) {
        final first = opts.first;
        final codes = first.legs.expand((l) => l.stationCodes).toList();
        final names = codes.map((cd) => KrlNetwork.stations[cd]?.name ?? cd).toList();
        final session = ActiveTripSession(
          fromCode: _fromSt!.code,
          fromName: _fromSt!.name,
          toCode: _toSt!.code,
          toName: _toSt!.name,
          lineName: first.legs.first.lineName,
          etaText: first.arrivalTime,
          stationCodes: codes,
          stationNames: names,
          transitIndex: first.transitCount > 0 ? first.legs.first.stationCodes.length - 1 : null,
          transitNote: first.transitStationName != null ? 'Transit di ${first.transitStationName}.' : null,
          startedAt: DateTime.now(),
          totalKm: first.km,
        );
        state.startActiveTrip(session);
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActiveTripScreen()));
        return;
      }
    }

    // Mode Antar Kota (ambil semua stasiun perhentian dari GAPEKA TkCore)
    final resolved = resolveIntercityRoute(
      fromCode: _fromSt!.code,
      toCode: _toSt!.code,
    );
    final session = ActiveTripSession(
      fromCode: _fromSt!.code,
      fromName: _fromSt!.name,
      toCode: _toSt!.code,
      toName: _toSt!.name,
      lineName: resolved?.lineName ?? (_intercityMode ? 'Kereta Antar Kota' : 'Commuter Line'),
      etaText: resolved?.arrivalTime ?? KrlNetwork.fmtDotTime(DateTime.now().add(const Duration(minutes: 45))),
      stationCodes: resolved?.stationCodes ?? [_fromSt!.code, _toSt!.code],
      stationNames: resolved?.stationNames ?? [_fromSt!.name, _toSt!.name],
      stationCoords: resolved?.stationCoords,
      transitIndex: null,
      transitNote: null,
      startedAt: DateTime.now(),
      totalKm: resolved?.km ?? 28.0,
    );
    state.startActiveTrip(session);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActiveTripScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final homeSt = KrlNetwork.stations[state.homeStationCode] ?? KrlNetwork.stations['BOO']!;
    final deps = KrlNetwork.nextDepartures(homeSt.code, count: 3);
    final firstDep = deps.isNotEmpty ? deps.first : null;
    final activeTrip = state.activeTrip;
    final readyRoute = _fromSt != null && _toSt != null;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Cirebon Heritage Banner: Salam + Logo Sepurku + Lonceng Notifikasi
            SkHeroHeader(
              radius: 24,
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
              child: Row(
                children: [
                  const SkLogo(size: 48, borderRadius: 13),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _dateText(),
                          style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8)),
                        ),
                        Text(
                          '${_greetingText()}, ${state.displayName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  state.checkingNetwork
                                      ? 'Mengecek jaringan...'
                                      : (state.networkOnline
                                          ? 'Online • ${state.networkLatencyMs ?? 0} ms'
                                          : 'Mode Lokal • GAPEKA Siap'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const NotificationCenterPage()),
                        );
                      },
                      icon: Badge(
                        isLabelVisible: state.notifications.any((n) => !n.read),
                        child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kartu Perjalanan berlangsung (kalau aktif)
            if (activeTrip != null) ...[
              SkCard(
                color: c.primarySoft,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ActiveTripScreen()),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.directions_railway_filled_rounded, size: 17, color: c.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Perjalanan berlangsung',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.primary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Baru melewati ${activeTrip.currentStationName}',
                            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                          ),
                          Text(
                            'Berikutnya: ${activeTrip.nextStationName}',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${activeTrip.stationsLeft} stasiun lagi menuju ${activeTrip.toName}',
                            style: TextStyle(fontSize: 13, color: c.textSecondary),
                          ),
                          if (activeTrip.transitNote != null)
                            Text(
                              activeTrip.transitNote!,
                              style: TextStyle(fontSize: 12, color: c.textSecondary),
                            ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.primary),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Hero Card Stasiun Bawaan + Kereta Berikutnya (dengan ornamen Mega Mendung halus)
            SkCard(
              showBatikAccent: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.directions_railway_rounded, size: 16, color: c.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Stasiun bawaan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stasiun ${homeSt.name}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.locationPermissionGranted
                        ? 'Lokasi aktif • menampilkan jadwal stasiun pilihanmu.'
                        : 'Nyalakan lokasi atau atur stasiun rumah di Profil.',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text('Kereta berikutnya',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textSecondary)),
                        const SkPillBadge(
                          label: 'Berdasarkan jadwal',
                          icon: Icons.calendar_today_rounded,
                          tone: SkBadgeTone.primary,
                        ),
                      ],
                    ),
                  ),
                  if (firstDep != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: SkRouteDots(height: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(homeSt.name,
                                  style: TextStyle(fontSize: 14, color: c.textSecondary)),
                              Text(
                                firstDep.destinationName,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(firstDep.lineName,
                                  style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              firstDep.departureTime,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: c.primary,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              KrlNetwork.fmtMinutesUntil(firstDep.minutesUntil),
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textPrimary),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 15, color: c.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Posisi kereta belum tersedia, waktu mengikuti jadwal.',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1),
                    ),
                    for (final d in deps.skip(1)) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 58,
                              child: Text(
                                d.departureTime,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d.destinationName,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    KrlNetwork.fmtMinutesUntil(d.minutesUntil),
                                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.primary,
                            foregroundColor: c.isDark ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () {
                            state.setScheduleStation(homeSt.code);
                            state.setTab(1);
                          },
                          icon: const Icon(Icons.schedule_rounded, size: 18),
                          label: const Text('Lihat jadwal', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.textPrimary,
                            side: BorderSide(color: c.border),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => _openMapsDirection(homeSt.name, homeSt.lat, homeSt.lon),
                          icon: const Icon(Icons.directions_outlined, size: 18),
                          label: const Text('Arah ke stasiun', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 2 Quick Action Cards: Cari kereta | Jelajahi sekitar
            Row(
              children: [
                Expanded(
                  child: SkCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TripSearchPage()),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.search_rounded, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Cari kereta',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SkCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    onTap: () => state.setTab(3),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.explore_outlined, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Jelajahi sekitar',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Section Mulai perjalanan + Diingatkan, anti bablas (interaktif)
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    'Mulai perjalanan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                  SkPillBadge(
                    label: 'Anti Bablas • ${state.stationsBeforeAlert} stasiun',
                    icon: Icons.notifications_active_rounded,
                    tone: SkBadgeTone.rose,
                    onTap: () => _showAntiBablasSheet(context, state, c),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SkSegmentedToggle(
              leftLabel: 'KRL',
              rightLabel: 'Antar Kota',
              isRightSelected: _intercityMode,
              onChanged: (v) => setState(() {
                _intercityMode = v;
                _fromSt = null;
                _toSt = null;
              }),
            ),
            const SizedBox(height: 12),
            SkCard(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.centerRight,
                    children: [
                      Column(
                        children: [
                          _stationField(
                            c: c,
                            icon: Icons.radio_button_checked_rounded,
                            label: _intercityMode ? 'Naik dari' : 'Stasiun awal',
                            value: _fromSt?.name ?? 'Pilih stasiun',
                            hasValue: _fromSt != null,
                            onTap: () async {
                              final p = await showStationPickerSheet(
                                context,
                                title: _intercityMode ? 'Naik dari stasiun' : 'Pilih stasiun awal',
                                intercityMode: _intercityMode,
                              );
                              if (p != null) setState(() => _fromSt = p);
                            },
                          ),
                          const SizedBox(height: 8),
                          _stationField(
                            c: c,
                            icon: Icons.location_on_outlined,
                            label: _intercityMode ? 'Turun di' : 'Stasiun akhir',
                            value: _toSt?.name ?? 'Pilih stasiun',
                            hasValue: _toSt != null,
                            onTap: () async {
                              final p = await showStationPickerSheet(
                                context,
                                title: _intercityMode ? 'Turun di stasiun' : 'Pilih stasiun akhir',
                                intercityMode: _intercityMode,
                              );
                              if (p != null) setState(() => _toSt = p);
                            },
                          ),
                        ],
                      ),
                      Positioned(
                        right: 4,
                        child: Material(
                          color: c.surfaceAlt,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _swapStations,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.swap_vert_rounded, color: c.textSecondary, size: 20),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_intercityMode) ...[
                    SkPrimaryButton(
                      label: 'Mulai perjalanan',
                      icon: Icons.near_me_rounded,
                      onPressed: readyRoute ? () => _quickStartTrip(state) : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.notifications_none_rounded, size: 16, color: c.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kamu diingatkan saat sisa 30, 15 dan 10 km menuju tujuan, dihitung sepanjang rel. Jadwal resmi tersedia untuk kereta bertanda.',
                            style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: readyRoute ? c.primary : c.surfaceAlt,
                                foregroundColor: readyRoute
                                    ? (c.isDark ? Colors.black : Colors.white)
                                    : c.textSecondary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: readyRoute ? () => _quickStartTrip(state) : null,
                              icon: const Icon(Icons.near_me_rounded, size: 17),
                              label: const Text('Langsung mulai', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: readyRoute ? c.primary : c.textSecondary,
                                side: BorderSide(color: c.border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: readyRoute
                                  ? () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => TripSearchPage(
                                            initialFrom: _fromSt,
                                            initialTo: _toSt,
                                          ),
                                        ),
                                      )
                                  : null,
                              icon: const Icon(Icons.route_rounded, size: 17),
                              label: const Text('Lihat rute', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // Status perangkat & jaringan (live check nyata)
            Row(
              children: [
                const Expanded(child: SkSectionLabel('Status perangkat')),
                TextButton.icon(
                  onPressed: state.checkingNetwork ? null : state.checkDeviceHealth,
                  icon: state.checkingNetwork
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.refresh_rounded, size: 16, color: c.primary),
                  label: Text(
                    state.checkingNetwork ? 'Mengecek...' : 'Cek ulang',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.primary),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _statusChip(
                  icon: state.checkingNetwork
                      ? Icons.sync_rounded
                      : (state.networkOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded),
                  iconColor: state.networkOnline ? c.badgeGreenFg : c.badgeAmberFg,
                  label: 'Jaringan',
                  value: state.checkingNetwork
                      ? 'Mengecek...'
                      : (state.networkOnline
                          ? 'Online${state.networkLatencyMs != null ? ' (${state.networkLatencyMs}ms)' : ''}'
                          : 'Offline'),
                  valueColor: state.networkOnline ? c.badgeGreenFg : c.badgeAmberFg,
                  textColor: c.textPrimary,
                  onTap: () => _showDeviceStatusSheet(context, state, c),
                ),
                _statusChip(
                  icon: Icons.storage_rounded,
                  iconColor: c.primaryTeal,
                  label: 'GAPEKA 2026',
                  value: state.gapekaStations > 0 ? '${state.gapekaStations} stasiun' : 'Siap',
                  valueColor: c.primaryTeal,
                  textColor: c.textPrimary,
                  onTap: () => _showDeviceStatusSheet(context, state, c),
                ),
                _statusChip(
                  icon: state.locationPermissionGranted ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                  iconColor: state.locationPermissionGranted ? c.badgeGreenFg : c.badgeAmberFg,
                  label: state.locationPermissionGranted ? 'GPS aktif' : 'GPS tanpa izin',
                  value: state.locationPermissionGranted ? '' : 'Izinkan lokasi',
                  valueColor: c.primary,
                  textColor: c.textPrimary,
                  underlineValue: !state.locationPermissionGranted,
                  onTap: () async {
                    try {
                      final perm = await Geolocator.requestPermission();
                      final ok = perm == LocationPermission.always || perm == LocationPermission.whileInUse;
                      await state.setLocationGranted(ok);
                    } catch (_) {
                      await state.setLocationGranted(!state.locationPermissionGranted);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
    required Color textColor,
    bool underlineValue = false,
    VoidCallback? onTap,
  }) {
    return SkCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      radius: 14,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: textColor),
                  ),
                  if (value.isNotEmpty)
                    TextSpan(
                      text: '  $value',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: valueColor,
                        decoration: underlineValue ? TextDecoration.underline : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAntiBablasSheet(BuildContext context, AppState state, SkColors c) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final nAlert = state.stationsBeforeAlert;
          final clip = switch (nAlert) {
            1 => 'announce_1.mp3',
            2 => 'announce_2.mp3',
            3 => 'announce_3.mp3',
            4 => 'announce_4.mp3',
            _ => 'announce_5.mp3',
          };
          return Container(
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: c.badgeRoseBg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.notifications_active_rounded, color: c.badgeRoseFg),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Apa itu Diingatkan, Anti Bablas?',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary)),
                          Text('Pengingat otomatis agar tidak kelewatan stasiun turun.',
                              style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Saat perjalanan dimulai, Sepurku memantau posisi GPS & progres stasiunmu. Setiap kali sisa stasiun berkurang mulai dari ambang pilihanmu sampai tiba di tujuan, HP memutar pengumuman suara & bell.',
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.45),
                ),
                const SizedBox(height: 14),
                Text('Ingatkan berturut-turut mulai dari:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [1, 2, 3, 5].map((n) {
                    final sel = nAlert == n;
                    return ChoiceChip(
                      selected: sel,
                      label: Text('$n stasiun lagi'),
                      selectedColor: c.primarySoft,
                      onSelected: (_) async {
                        await state.setStationsBeforeAlert(n);
                        setSheet(() {});
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SkPrimaryButton(
                  label: 'Tes peringatan $nAlert stasiun lagi',
                  icon: Icons.volume_up_rounded,
                  onPressed: () {
                    AlarmService.instance.playAnnouncementThenBell(
                      '$nAlert stasiun lagi menuju stasiun tujuan.',
                      assetClip: clip,
                      playVoice: true,
                      playBell: true,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDeviceStatusSheet(BuildContext context, AppState state, SkColors c) {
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
            const SizedBox(height: 16),
            Text('Diagnostik Jaringan & Perangkat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary)),
            const SizedBox(height: 12),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: state.networkOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  title: 'Koneksi Internet',
                  subtitle: state.networkOnline
                      ? 'Terhubung (${state.networkLatencyMs ?? 0} ms)'
                      : 'Tidak ada koneksi internet',
                  trailing: SkPillBadge(
                    label: state.networkOnline ? 'Online' : 'Offline',
                    tone: state.networkOnline ? SkBadgeTone.green : SkBadgeTone.amber,
                  ),
                ),
                SkMenuRow(
                  icon: Icons.map_outlined,
                  title: 'Tile Peta OpenStreetMap',
                  subtitle: state.osmReachable ? 'Server peta merespons normal' : 'Menggunakan cache / offline',
                  trailing: SkPillBadge(
                    label: state.osmReachable ? 'Siap' : 'Terbatas',
                    tone: state.osmReachable ? SkBadgeTone.green : SkBadgeTone.neutral,
                  ),
                ),
                SkMenuRow(
                  icon: Icons.cloud_done_outlined,
                  title: 'Server Komunitas Sepurku',
                  subtitle: state.supabaseReachable ? 'Autentikasi & sinkronisasi aktif' : 'Belum terhubung ke server',
                  trailing: SkPillBadge(
                    label: state.supabaseReachable ? 'Terhubung' : 'Offline',
                    tone: state.supabaseReachable ? SkBadgeTone.green : SkBadgeTone.neutral,
                  ),
                ),
                SkMenuRow(
                  icon: Icons.storage_rounded,
                  title: 'Database GAPEKA 2026',
                  subtitle: '${state.gapekaStations} stasiun • ${state.gapekaServices} layanan KA lokal',
                  trailing: const SkPillBadge(label: 'Tersedia', tone: SkBadgeTone.green),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SkPrimaryButton(
              label: state.checkingNetwork ? 'Sedang memeriksa...' : 'Periksa Ulang Sekarang',
              icon: Icons.refresh_rounded,
              loading: state.checkingNetwork,
              onPressed: () async {
                await state.checkDeviceHealth();
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _stationField({
    required SkColors c,
    required IconData icon,
    required String label,
    required String value,
    required bool hasValue,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(right: 36),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: c.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: hasValue ? c.textPrimary : c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Halaman Pusat Notifikasi (ikon lonceng di Beranda).
class NotificationCenterPage extends StatelessWidget {
  const NotificationCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final items = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pusat notifikasi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () {
              Navigator.of(context).pop();
              state.setTab(5);
            },
          ),
        ],
      ),
      body: items.isEmpty
          ? const SkEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Belum ada notifikasi',
              subtitle: 'Pengingat perjalanan dan deteksi naik kereta tercatat di sini.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = items[i];
                return SkCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.notifications_active_outlined, color: c.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.title, style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                            const SizedBox(height: 2),
                            Text(n.body, style: TextStyle(fontSize: 13, color: c.textSecondary)),
                          ],
                        ),
                      ),
                      Text(
                        KrlNetwork.fmtDotTime(n.time),
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
