import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/tk_core.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../core/widgets/station_picker_sheet.dart';
import '../../data/intercity_helper.dart';
import '../../data/krl_data.dart';
import '../../state/app_state.dart';
import '../active_trip/active_trip_page.dart';

class TripSearchPage extends StatefulWidget {
  const TripSearchPage({
    super.key,
    this.initialFrom,
    this.initialTo,
    this.initialIntercity = false,
  });

  final PickedStation? initialFrom;
  final PickedStation? initialTo;
  final bool initialIntercity;

  @override
  State<TripSearchPage> createState() => _TripSearchPageState();
}

class _TripSearchPageState extends State<TripSearchPage> {
  late bool _intercity;
  late PickedStation _from;
  late PickedStation _to;
  TimeOfDay? _pickedTime;
  List<KrlRouteOption> _krlResults = [];
  List<Map<String, dynamic>> _intercityResults = [];
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    _intercity = widget.initialIntercity;
    if (_intercity) {
      _from = widget.initialFrom ??
          const PickedStation(code: 'GMR', name: 'Gambir', subtitle: 'GMR', lat: -6.1767, lon: 106.8306);
      _to = widget.initialTo ??
          const PickedStation(code: 'CN', name: 'Cirebon', subtitle: 'CN', lat: -6.7054, lon: 108.5554);
    } else {
      _from = widget.initialFrom ??
          const PickedStation(code: 'BOO', name: 'Bogor', subtitle: 'BOO', lat: -6.5957, lon: 106.7905);
      _to = widget.initialTo ??
          const PickedStation(code: 'SUD', name: 'Sudirman', subtitle: 'SUD', lat: -6.2024, lon: 106.8235);
    }
    if (widget.initialFrom != null && widget.initialTo != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  void _swap() {
    setState(() {
      final t = _from;
      _from = _to;
      _to = t;
    });
    if (_searched) _search();
  }

  Future<void> _pickDepartureTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _pickedTime ?? TimeOfDay.now(),
    );
    if (t != null) {
      setState(() => _pickedTime = t);
      if (_searched) _search();
    }
  }

  void _search() {
    if (_from.code == _to.code) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stasiun asal dan tujuan tidak boleh sama.')),
      );
      return;
    }

    final now = DateTime.now();
    final base = _pickedTime != null
        ? DateTime(now.year, now.month, now.day, _pickedTime!.hour, _pickedTime!.minute)
        : now;
    final targetMin = base.hour * 60 + base.minute;

    if (!_intercity) {
      setState(() {
        _krlResults = KrlNetwork.searchKrlRoutes(_from.code, _to.code, baseTime: base);
        _intercityResults = [];
        _searched = true;
      });
    } else {
      try {
        final res = TkCore.instance().call('searchRoutes', {
          'from': _from.code,
          'to': _to.code,
          'limit': 80,
          'fromMinuteOfDay': targetMin,
        });
        final rawItems = (res['items'] as List).cast<Map<String, dynamic>>();
        final scheduledNames = <String>{
          for (final item in rawItems)
            if (item['scheduleAvailable'] == true && item['name'] != null)
              (item['name'] as String).trim().toLowerCase(),
        };
        final filtered = rawItems.where((item) {
          if (item['scheduleAvailable'] == true) return true;
          final name = ((item['name'] as String?) ?? '').trim().toLowerCase();
          return !scheduledNames.contains(name);
        }).toList();

        // Pilih kereta terbaik dari waktu acuan: mengutamakan kereta hari ini yang
        // belum berangkat dan paling cepat tiba di tujuan (waitMin + durationMin).
        final scheduledIdx = <int>[
          for (var i = 0; i < filtered.length; i++)
            if (filtered[i]['scheduleAvailable'] == true) i,
        ];
        if (scheduledIdx.length > 1) {
          final todayIdx = scheduledIdx
              .where((i) => filtered[i]['isNextDay'] != true)
              .toList();
          final pool = todayIdx.isNotEmpty ? todayIdx : scheduledIdx;
          int bestIdx = pool.first;
          int scoreOf(Map<String, dynamic> m) {
            final wait = (m['waitMin'] as int?) ?? 0;
            final dur = (m['durationMin'] as int?) ?? 9999;
            final fakPenalty = (m['fakultatif'] == true) ? 20 : 0;
            return wait + dur + fakPenalty;
          }

          var bestScore = scoreOf(filtered[bestIdx]);
          for (final idx in pool.skip(1)) {
            final s = scoreOf(filtered[idx]);
            if (s < bestScore) {
              bestScore = s;
              bestIdx = idx;
            }
          }
          if (bestIdx != 0) {
            final bestItem = filtered.removeAt(bestIdx);
            filtered.insert(0, bestItem);
          }
        }

        setState(() {
          _intercityResults = filtered;
          _krlResults = [];
          _searched = true;
        });
      } catch (e) {
        setState(() {
          _intercityResults = [];
          _searched = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final timeLabel = _pickedTime == null
        ? 'Sekarang'
        : '${_pickedTime!.hour.toString().padLeft(2, '0')}.${_pickedTime!.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('Cari kereta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkSegmentedToggle(
              leftLabel: 'KRL',
              rightLabel: 'Antar Kota',
              isRightSelected: _intercity,
              onChanged: (v) {
                setState(() {
                  _intercity = v;
                  _searched = false;
                  _krlResults = [];
                  _intercityResults = [];
                  if (v) {
                    _from = const PickedStation(
                        code: 'GMR', name: 'Gambir', subtitle: 'GMR', lat: -6.1767, lon: 106.8306);
                    _to = const PickedStation(
                        code: 'CN', name: 'Cirebon', subtitle: 'CN', lat: -6.7054, lon: 108.5554);
                  } else {
                    _from = const PickedStation(
                        code: 'BOO', name: 'Bogor', subtitle: 'BOO', lat: -6.5957, lon: 106.7905);
                    _to = const PickedStation(
                        code: 'SUD', name: 'Sudirman', subtitle: 'SUD', lat: -6.2024, lon: 106.8235);
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            SkCard(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.centerRight,
                    children: [
                      Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: SkRouteDots(height: 46, active: false),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                _stationRow(c, 'Dari', _from.name, () async {
                                  final p = await showStationPickerSheet(
                                    context,
                                    title: 'Pilih stasiun asal',
                                    intercityMode: _intercity,
                                  );
                                  if (p != null) {
                                    setState(() => _from = p);
                                    if (_searched) {
                                      if (_from.code != _to.code) {
                                        _search();
                                      } else {
                                        setState(() => _searched = false);
                                      }
                                    }
                                  }
                                }),
                                const SizedBox(height: 8),
                                _stationRow(c, 'Ke', _to.name, () async {
                                  final p = await showStationPickerSheet(
                                    context,
                                    title: 'Pilih stasiun tujuan',
                                    intercityMode: _intercity,
                                  );
                                  if (p != null) {
                                    setState(() => _to = p);
                                    if (_searched) {
                                      if (_from.code != _to.code) {
                                        _search();
                                      } else {
                                        setState(() => _searched = false);
                                      }
                                    }
                                  }
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        right: 0,
                        child: Material(
                          color: c.primarySoft,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _swap,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.swap_vert_rounded, color: c.primary, size: 20),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _pickDepartureTime,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.schedule_rounded, color: c.textSecondary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Berangkat', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                                Text(
                                  timeLabel,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          if (_pickedTime != null)
                            TextButton(
                              onPressed: () {
                                setState(() => _pickedTime = null);
                                if (_searched) _search();
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Sekarang'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SkPrimaryButton(label: 'Cari kereta', icon: Icons.search_rounded, onPressed: _search),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!_searched)
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 17, color: c.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pilih stasiun awal dan tujuan. Hasil pencarian diberi label sesuai sumber datanya.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ),
                ],
              )
            else if (!_intercity) ...[
              Row(
                children: [
                  Text(
                    '${_krlResults.length} alternatif',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const Spacer(),
                  const SkPillBadge(
                    label: 'Jadwal KRL',
                    icon: Icons.schedule_rounded,
                    tone: SkBadgeTone.primary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_krlResults.isEmpty)
                const SkEmptyState(
                  icon: Icons.train_outlined,
                  title: 'Tidak ada koneksi KRL langsung/transit',
                  subtitle: 'Rute ini berada di wilayah berbeda. Gunakan tab Antar Kota di atas untuk mencari jadwal GAPEKA.',
                )
              else
                for (var i = 0; i < _krlResults.length; i++)
                  _krlOptionCard(context, c, _krlResults[i], i == 0),
            ] else ...[
              Row(
                children: [
                  Text(
                    '${_intercityResults.length} layanan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const Spacer(),
                  const SkPillBadge(
                    label: 'GAPEKA 2026',
                    icon: Icons.verified_outlined,
                    tone: SkBadgeTone.primary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_intercityResults.isEmpty)
                const SkEmptyState(
                  icon: Icons.train_outlined,
                  title: 'Tidak ada rute langsung',
                  subtitle: 'Coba ubah stasiun asal/tujuan, misal Gambir (GMR) ke Cirebon (CN) atau Bandung (BD).',
                )
              else
                for (var i = 0; i < _intercityResults.length; i++)
                  _intercityOptionCard(context, c, _intercityResults[i], i == 0),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stationRow(SkColors c, String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(right: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                  Text(value,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                ],
              ),
            ),
            Icon(Icons.unfold_more_rounded, color: c.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _krlOptionCard(BuildContext context, SkColors c, KrlRouteOption opt, bool isBest) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkCard(
        color: isBest ? c.primarySoft : c.surface,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TripDetailPage(
              fromCode: _from.code,
              fromName: _from.name,
              toCode: _to.code,
              toName: _to.name,
              option: opt,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  isBest ? 'Pilihan terbaik' : 'Alternatif',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isBest ? c.primary : c.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  'Berangkat ${KrlNetwork.fmtMinutesUntil(opt.minutesUntil)}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SkRouteDots(height: 22, active: isBest),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(opt.departureTime,
                              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: c.textPrimary)),
                          const SizedBox(width: 10),
                          Text(_from.name, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(opt.arrivalTime,
                              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: c.textPrimary)),
                          const SizedBox(width: 10),
                          Text(_to.name, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('${opt.durationMin} mnt',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                const SizedBox(width: 10),
                Text(
                  opt.transitCount == 0 ? 'Langsung' : '${opt.transitCount} transit',
                  style: TextStyle(color: c.textSecondary, fontSize: 13),
                ),
                const SizedBox(width: 10),
                const SkPillBadge(
                  label: 'Estimasi',
                  icon: Icons.calculate_outlined,
                  tone: SkBadgeTone.amber,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _intercityOptionCard(
      BuildContext context, SkColors c, Map<String, dynamic> r, bool isBest) {
    final hasSchedule = r['scheduleAvailable'] as bool? ?? (r['departure'] != null);
    final isNextDay = r['isNextDay'] == true;
    final waitMin = (r['waitMin'] as int?) ?? 0;
    final isFakultatif = r['fakultatif'] == true;
    final dep = ((r['departure'] as String?) ?? '--:--').replaceAll(':', '.');
    final arr = ((r['arrival'] as String?) ?? '--:--').replaceAll(':', '.');
    final dur = r['durationMin'] as int? ?? 0;
    final km = (r['km'] as num?)?.toDouble() ?? 0;
    final name = r['name'] as String? ?? '';
    final ka = r['runId'] as String? ?? '';
    final svcId = r['id'] as String?;

    final opt = KrlRouteOption(
      departureTime: dep,
      arrivalTime: arr,
      durationMin: dur,
      minutesUntil: waitMin,
      transitCount: 0,
      transitStationName: null,
      km: double.parse(km.toStringAsFixed(1)),
      fareRp: 0,
      legs: [
        KrlRouteLeg(
          lineName: ka.isEmpty ? name : 'KA $ka • $name',
          direction: 'arah ${_to.name}',
          colorHex: 0xFF142E5C,
          fromCode: _from.code,
          fromName: _from.name,
          toCode: _to.code,
          toName: _to.name,
          departureTime: dep,
          arrivalTime: arr,
          stationCodes: [_from.code, _to.code],
          km: double.parse(km.toStringAsFixed(1)),
        ),
      ],
    );

    final countdownLabel = !hasSchedule
        ? 'Estimasi'
        : (isNextDay
            ? 'Besok • ${KrlNetwork.fmtMinutesUntil(waitMin)}'
            : (waitMin == 0 ? 'Berangkat sekarang' : 'Berangkat ${KrlNetwork.fmtMinutesUntil(waitMin)}'));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkCard(
        color: isBest ? c.primarySoft : c.surface,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TripDetailPage(
              fromCode: _from.code,
              fromName: _from.name,
              toCode: _to.code,
              toName: _to.name,
              option: opt,
              isIntercity: true,
              serviceId: svcId,
              runId: ka,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  !hasSchedule
                      ? 'Estimasi durasi'
                      : (isBest ? 'Pilihan terbaik' : 'Alternatif'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: !hasSchedule
                        ? c.badgeAmberFg
                        : (isBest ? c.primary : c.textSecondary),
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    ka.isEmpty ? name : '$name (KA $ka)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SkRouteDots(height: 22, active: isBest),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$dep   ${_from.name}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      Text('$arr   ${_to.name}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${dur ~/ 60}j ${dur % 60}m • ${km.toStringAsFixed(0)} km • ${(r['classes'] as List?)?.join(', ') ?? 'KA'}${isFakultatif ? ' • Fakultatif' : ''}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
                SkPillBadge(
                  label: countdownLabel,
                  icon: isNextDay ? Icons.event_repeat_rounded : Icons.schedule_rounded,
                  tone: isNextDay
                      ? SkBadgeTone.amber
                      : (isBest ? SkBadgeTone.primary : SkBadgeTone.green),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TripDetailPage extends StatefulWidget {
  const TripDetailPage({
    super.key,
    required this.fromCode,
    required this.fromName,
    required this.toCode,
    required this.toName,
    required this.option,
    this.isIntercity = false,
    this.serviceId,
    this.runId,
  });

  final String fromCode;
  final String fromName;
  final String toCode;
  final String toName;
  final KrlRouteOption option;
  final bool isIntercity;
  final String? serviceId;
  final String? runId;

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  bool _expandedStops = false;
  final _finalDestCtrl = TextEditingController();
  IntercityResolvedRoute? _resolvedIntercity;

  @override
  void initState() {
    super.initState();
    if (widget.isIntercity) {
      _resolvedIntercity = resolveIntercityRoute(
        fromCode: widget.fromCode,
        toCode: widget.toCode,
        serviceId: widget.serviceId,
        runId: widget.runId,
        fallbackLineName: widget.option.legs.first.lineName,
        fallbackDep: widget.option.departureTime,
        fallbackArr: widget.option.arrivalTime,
        fallbackKm: widget.option.km,
      );
    }
  }

  @override
  void dispose() {
    _finalDestCtrl.dispose();
    super.dispose();
  }

  String _formatRp(int amount) {
    final s = amount.toString();
    final buf = StringBuffer('Rp');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final isFav = state.isRouteFavorite(widget.fromCode, widget.toCode);
    final opt = widget.option;
    final allCodes = widget.isIntercity && _resolvedIntercity != null
        ? _resolvedIntercity!.stationCodes
        : opt.legs.expand((l) => l.stationCodes).toList();
    final uniqueCodes = <String>[];
    final transitIndices = <int>{};
    if (widget.isIntercity && _resolvedIntercity != null) {
      for (final cd in allCodes) {
        if (uniqueCodes.isEmpty || uniqueCodes.last != cd) uniqueCodes.add(cd);
      }
    } else {
      for (var legIdx = 0; legIdx < opt.legs.length; legIdx++) {
        final leg = opt.legs[legIdx];
        for (final cd in leg.stationCodes) {
          if (uniqueCodes.isEmpty || uniqueCodes.last != cd) uniqueCodes.add(cd);
        }
        if (legIdx < opt.legs.length - 1 && uniqueCodes.length > 1) {
          transitIndices.add(uniqueCodes.length - 1);
        }
      }
    }
    final transitIdx = transitIndices.isNotEmpty ? transitIndices.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail perjalanan'),
        actions: [
          IconButton(
            icon: Icon(isFav ? Icons.star_rounded : Icons.star_border_rounded,
                color: isFav ? Colors.amber : c.textPrimary),
            onPressed: () => state.toggleFavoriteRoute(widget.fromCode, widget.toCode),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${opt.departureTime} – ${opt.arrivalTime}',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: c.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const SkRouteDots(height: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.fromName,
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                                  const SizedBox(height: 6),
                                  Text(widget.toName,
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1)),
                        Row(
                          children: [
                            _metric('Durasi', '${opt.durationMin} menit', c),
                            _metric('Transit', '${opt.transitCount}x', c),
                            _metric('Jarak', '${opt.km} km', c),
                            if (!widget.isIntercity) _metric('Tarif', _formatRp(opt.fareRp), c),
                          ],
                        ),
                        if (!widget.isIntercity) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Tarif resmi KRL: Rp3.000 untuk 25 km pertama, lalu +Rp1.000 tiap 10 km berikutnya. Transit di dalam sistem KRL tidak menambah tarif.',
                            style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.4),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            SkPillBadge(
                              label: (widget.isIntercity && opt.departureTime != '--.--') ? 'Terjadwal' : 'Estimasi',
                              icon: (widget.isIntercity && opt.departureTime != '--.--')
                                  ? Icons.verified_outlined
                                  : Icons.calculate_outlined,
                              tone: (widget.isIntercity && opt.departureTime != '--.--')
                                  ? SkBadgeTone.primary
                                  : SkBadgeTone.amber,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.isIntercity
                                    ? 'GAPEKA 2026 DJKA • ${opt.departureTime == '--.--' ? 'Estimasi durasi' : 'Berangkat ${KrlNetwork.fmtMinutesUntil(opt.minutesUntil)}'}'
                                    : 'Jadwal KRL • Berangkat ${KrlNetwork.fmtMinutesUntil(opt.minutesUntil)}',
                                style: TextStyle(fontSize: 12, color: c.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Langkah perjalanan',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SizedBox(height: 12),

                  for (var i = 0; i < opt.legs.length; i++) ...[
                    _legBlock(opt.legs[i], c),
                    if (i < opt.legs.length - 1)
                      Container(
                        margin: const EdgeInsets.only(left: 48, top: 8, bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: c.badgeAmberBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.compare_arrows_rounded, size: 17, color: c.badgeAmberFg),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Transit di ${opt.legs[i].toName}.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],

                  const SizedBox(height: 18),
                  Text('Stasiun yang dilewati',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SizedBox(height: 10),
                  SkCard(
                    child: Column(
                      children: [
                        if (_expandedStops)
                          for (var i = 0; i < uniqueCodes.length; i++)
                            _stopLine(
                              uniqueCodes[i],
                              i == 0,
                              i == uniqueCodes.length - 1,
                              transitIndices.contains(i),
                              c,
                            )
                        else ...[
                          _stopLine(uniqueCodes.first, true, false, false, c),
                          if (uniqueCodes.length > 2)
                            InkWell(
                              onTap: () => setState(() => _expandedStops = true),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  children: [
                                    const SizedBox(width: 28),
                                    Expanded(
                                      child: Text(
                                        '${uniqueCodes.length - 2} stasiun di antara',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: c.primary,
                                        ),
                                      ),
                                    ),
                                    Icon(Icons.keyboard_arrow_down_rounded, color: c.primary),
                                  ],
                                ),
                              ),
                            ),
                          for (final tIdx in transitIndices)
                            if (tIdx > 0 && tIdx < uniqueCodes.length - 1)
                              _stopLine(uniqueCodes[tIdx], false, false, true, c),
                          _stopLine(uniqueCodes.last, false, true, false, c),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Lanjutkan dengan moda lain
                  SkCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MultimodalRoutePage(
                          toName: widget.toName,
                          option: opt,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(11)),
                          child: Icon(Icons.alt_route_rounded, color: c.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Lanjutkan dengan moda lain',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                              Text('Gojek atau Grab dari stasiun tujuan',
                                  style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 18, color: c.textSecondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Waktu mengikuti jadwal operasional. Perubahan peron dan layanan diumumkan di stasiun.',
                            style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.border),
                    ),
                    child: TextField(
                      controller: _finalDestCtrl,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.location_on_outlined, color: c.textSecondary),
                        hintText: 'Tujuan akhir (opsional)',
                      ),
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
            child: SkPrimaryButton(
              label: 'Mulai perjalanan',
              icon: Icons.near_me_rounded,
              onPressed: () {
                final names = (widget.isIntercity && _resolvedIntercity != null)
                    ? _resolvedIntercity!.stationNames
                    : resolveStationNames(uniqueCodes);
                final resolvedCoords = widget.isIntercity ? _resolvedIntercity?.stationCoords : null;
                final session = ActiveTripSession(
                  fromCode: widget.fromCode,
                  fromName: widget.fromName,
                  toCode: widget.toCode,
                  toName: widget.toName,
                  lineName: opt.legs.first.lineName,
                  etaText: opt.arrivalTime,
                  stationCodes: uniqueCodes,
                  stationNames: names,
                  stationCoords: resolvedCoords,
                  transitIndex: transitIdx,
                  transitNote: opt.transitStationName != null
                      ? 'Transit di ${opt.transitStationName}.'
                      : null,
                  startedAt: DateTime.now(),
                  totalKm: opt.km,
                );
                state.startActiveTrip(session);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const ActiveTripScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, SkColors c) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
          ],
        ),
      );

  Widget _legBlock(KrlRouteLeg leg, SkColors c) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.directions_railway_rounded, color: Colors.white, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Naik ${leg.lineName.split(' ').take(2).join(' ')}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary, fontSize: 14.5)),
              Text('${leg.departureTime} – ${leg.arrivalTime}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.primary, fontSize: 13)),
              Text('${leg.fromName} → ${leg.toName}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.textPrimary, fontSize: 13.5)),
              Text('${leg.lineName} • ${leg.direction}',
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
              Text('${leg.stationCodes.length} stasiun',
                  style: TextStyle(fontSize: 12, color: c.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stopLine(String code, bool isFirst, bool isLast, bool isTransit, SkColors c) {
    final name = KrlNetwork.stations[code]?.name ?? resolveStationNames([code]).first;
    final dotColor = isTransit ? c.badgeAmberFg : (isLast ? c.accent : c.primary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: isFirst ? Colors.transparent : dotColor,
              border: Border.all(color: dotColor, width: 2.5),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                if (isTransit)
                  Text('Transit di $name.',
                      style: TextStyle(fontSize: 12, color: c.badgeAmberFg, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MultimodalRoutePage extends StatelessWidget {
  const MultimodalRoutePage({super.key, required this.toName, required this.option});

  final String toName;
  final KrlRouteOption option;

  Future<void> _launchApp(BuildContext context, String url, String name) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Membuka $name...')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Rute multimoda')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SkSectionLabel('Seluruh tahap perjalanan', padding: const EdgeInsets.only(bottom: 10)),
          SkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < option.legs.length; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.directions_railway_rounded, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Naik Kereta (${option.legs[i].departureTime} – ${option.legs[i].arrivalTime})',
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                            Text('${option.legs[i].fromName} → ${option.legs[i].toName}',
                                style: TextStyle(color: c.textPrimary)),
                            Text('${option.legs[i].lineName} • ${option.legs[i].direction}',
                                style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (i == 0 && option.transitStationName != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      margin: const EdgeInsets.only(left: 46, bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: c.badgeAmberBg, borderRadius: BorderRadius.circular(10)),
                      child: Text('Transit di ${option.transitStationName}.',
                          style: TextStyle(fontWeight: FontWeight.w600, color: c.textPrimary, fontSize: 13)),
                    ),
                  ],
                ],
              ],
            ),
          ),
          SkSectionLabel('Lanjutkan dari $toName'),
          SkGroupedListCard(
            children: [
              SkMenuRow(
                icon: Icons.two_wheeler_rounded,
                title: 'Gojek',
                subtitle: 'Buka aplikasi Gojek',
                onTap: () => _launchApp(
                    context, 'https://play.google.com/store/apps/details?id=com.gojek.app', 'Gojek'),
              ),
              SkMenuRow(
                icon: Icons.local_taxi_rounded,
                title: 'Grab',
                subtitle: 'Buka aplikasi Grab',
                onTap: () => _launchApp(
                    context, 'https://play.google.com/store/apps/details?id=com.grabtaxi.passenger', 'Grab'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Sepurku hanya membuka aplikasinya. Tujuan dan tarif tidak diisi otomatis, kamu isi sendiri di aplikasi tersebut.',
            style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}
