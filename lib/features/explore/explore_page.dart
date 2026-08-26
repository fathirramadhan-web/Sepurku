import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../core/widgets/station_picker_sheet.dart';
import '../../data/krl_data.dart';
import '../../state/app_state.dart';
import '../schedule/trip_search_page.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  Future<void> _openAddPlace(KrlStation st) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'Kuliner';
    String? photoPath;
    final latCtrl = TextEditingController(text: st.lat.toStringAsFixed(5));
    final lonCtrl = TextEditingController(text: st.lon.toStringAsFixed(5));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tambah tempat sekitar', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('Dekat Stasiun ${st.name}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama tempat',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Kuliner', child: Text('Kuliner')),
                    DropdownMenuItem(value: 'Kafe & Nongkrong', child: Text('Kafe & Nongkrong')),
                    DropdownMenuItem(value: 'Belanja & Oleh-oleh', child: Text('Belanja & Oleh-oleh')),
                    DropdownMenuItem(value: 'Taman & Ruang Publik', child: Text('Taman & Ruang Publik')),
                    DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
                  ],
                  onChanged: (v) => setDlg(() => category = v ?? 'Kuliner'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan singkat',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Foto (boleh dikosongkan)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (f != null) setDlg(() => photoPath = f.path);
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(photoPath == null ? 'Pilih foto' : 'Foto dipilih ✓'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        decoration: const InputDecoration(labelText: 'Lintang', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lonCtrl,
                        decoration: const InputDecoration(labelText: 'Bujur', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                final place = NearbyPlace(
                  id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
                  stationCode: st.code,
                  name: nameCtrl.text.trim(),
                  category: category,
                  description: descCtrl.text.trim().isEmpty
                      ? 'Rekomendasi dekat Stasiun ${st.name}'
                      : descCtrl.text.trim(),
                  lat: double.tryParse(latCtrl.text) ?? st.lat,
                  lon: double.tryParse(lonCtrl.text) ?? st.lon,
                  photoPath: photoPath,
                );
                AppStateScope.of(context).addNearbyPlace(place);
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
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
    final st = KrlNetwork.stations[state.exploreStationCode] ?? KrlNetwork.stations['SUD']!;
    final places = state.placesFor(st.code);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkHeroHeader(
              radius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jelajahi Sekitar Stasiun',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Temukan kuliner khas, kafe, dan titik menarik yang dapat dijangkau jalan kaki.',
                    style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SkCard(
              showBatikAccent: true,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.directions_railway_rounded, color: c.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Stasiun aktif', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                        Text(st.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        Text(st.lines.join(' • '), style: TextStyle(fontSize: 12, color: c.textSecondary)),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      final p = await showStationPickerSheet(context, title: 'Pilih stasiun untuk dijelajahi');
                      if (p != null) state.setExploreStation(p.code);
                    },
                    child: const Text('Ganti', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (places.isEmpty)
              SkEmptyState(
                icon: Icons.travel_explore_rounded,
                title: 'Belum ada data tempat di sekitar stasiun ini',
                subtitle:
                    'Daftar tempat untuk Stasiun ${st.name} belum ada. Kalau kamu tahu tempat yang layak dikunjungi, tambahkan.',
                actionLabel: 'Tambah tempat',
                onAction: () => _openAddPlace(st),
                secondaryLabel: 'Lihat detail stasiun',
                onSecondary: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => StationDetailPage(stationCode: st.code)),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text('${places.length} tempat terdekat',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _openAddPlace(st),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final p in places)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.photoPath != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(p.photoPath!),
                                height: 140,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(p.name,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                            ),
                            SkPillBadge(label: p.category, tone: SkBadgeTone.primary),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(p.description, style: TextStyle(fontSize: 13.5, color: c.textSecondary)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.directions_walk_rounded, size: 15, color: c.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text('${p.walkMinutes} menit jalan kaki',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: c.textSecondary)),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () async {
                                final uri = Uri.parse(
                                    'https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lon}');
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                                }
                              },
                              icon: const Icon(Icons.map_outlined, size: 16),
                              label: const Text('Peta'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => StationDetailPage(stationCode: st.code)),
                  ),
                  child: Text('Lihat detail Stasiun ${st.name}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StationDetailPage extends StatelessWidget {
  const StationDetailPage({super.key, required this.stationCode});
  final String stationCode;

  static const _facilityIcons = <IconData>[
    Icons.local_parking_rounded,
    Icons.confirmation_number_outlined,
    Icons.wc_rounded,
    Icons.mosque_outlined,
    Icons.accessible_rounded,
    Icons.atm_rounded,
    Icons.bolt_rounded,
    Icons.storefront_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final st = KrlNetwork.stations[stationCode] ?? KrlNetwork.stations['SUD']!;
    final deps = KrlNetwork.nextDepartures(st.code, count: 10);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail stasiun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkCard(
              showBatikAccent: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          st.code,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.primary),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Stasiun ${st.name}',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: st.lines
                        .map((l) => SkPillBadge(
                              label: l.toUpperCase(),
                              icon: Icons.directions_railway_rounded,
                              tone: SkBadgeTone.primary,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _facilityIcons
                          .map((ic) => Container(
                                width: 38,
                                height: 38,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: c.surfaceAlt,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(ic, size: 19, color: c.textSecondary),
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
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
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TripSearchPage(
                          initialFrom: PickedStation(
                            code: st.code,
                            name: st.name,
                            subtitle: st.code,
                            lat: st.lat,
                            lon: st.lon,
                          ),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.route_rounded, size: 18),
                    label: const Text('Cari rute', style: TextStyle(fontWeight: FontWeight.w700)),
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
                    onPressed: () {
                      AppStateScope.of(context).setExploreStation(st.code);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.explore_outlined, size: 18),
                    label: const Text('Jelajahi sekitar', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                    'https://www.google.com/maps/dir/?api=1&destination=${st.lat},${st.lon}');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              icon: Icon(Icons.directions_outlined, size: 18, color: c.primary),
              label: Text('Arah ke stasiun',
                  style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.groups_outlined, size: 18, color: c.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Ketepatan jadwal dari penumpang',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Belum ada laporan 45 menit terakhir. Laporan datang dari GPS penumpang yang sedang naik kereta dan menyalakan Deteksi Otomatis.',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text('Keberangkatan berikutnya',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SkPillBadge(
                    label: 'Berdasarkan jadwal',
                    icon: Icons.calendar_today_rounded,
                    tone: SkBadgeTone.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SkCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < deps.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 64,
                            child: Text(
                              deps[i].departureTime,
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(deps[i].destinationName,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                                Text(
                                  '${KrlNetwork.fmtMinutesUntil(deps[i].minutesUntil)} • ${deps[i].lineName}',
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
