import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';
import 'settings_pages.dart';
import 'social_pages.dart';
import 'support_pages.dart';
import 'trip_history_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _editDisplayName(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah nama', style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          maxLength: 20,
          decoration: const InputDecoration(
            labelText: 'Nama tampilan',
            helperText: 'Maksimal 20 karakter.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              state.setDisplayName(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _editUsername(BuildContext context, AppState state) {
    final ctrl = TextEditingController(text: state.username);
    String? errorText;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Atur username', style: TextStyle(fontWeight: FontWeight.w800)),
          content: TextField(
            controller: ctrl,
            maxLength: 10,
            onChanged: (_) {
              if (errorText != null) setDialogState(() => errorText = null);
            },
            decoration: InputDecoration(
              labelText: 'Username',
              prefixText: '@',
              helperText: '3–10 karakter: huruf kecil & angka.',
              errorText: errorText,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                final clean = ctrl.text.trim().replaceAll('@', '').toLowerCase();
                if (clean.length < 3) {
                  setDialogState(() => errorText = 'Username minimal 3 karakter.');
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    const SnackBar(content: Text('Username minimal 3 karakter.')),
                  );
                  return;
                }
                state.setUsername(clean);
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Kamu perlu masuk lagi untuk memakai Sepurku. Data di perangkat ini tidak dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              state.signOut();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus akun?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Seluruh data riwayat dan preferensi lokal di perangkat ini akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SkColors.of(context).accent),
            onPressed: () {
              Navigator.pop(ctx);
              state.deleteAccountLocal();
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Cirebon Heritage Profile Banner
            SkHeroHeader(
              radius: 24,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Profil Penumpang',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Sepurku ID',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Builder(
                        builder: (_) {
                          final avatarFile = state.avatarPath != null ? File(state.avatarPath!) : null;
                          final hasAvatar = avatarFile != null && avatarFile.existsSync();
                          return CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.white.withValues(alpha: 0.20),
                            backgroundImage: hasAvatar ? FileImage(avatarFile) : null,
                            child: !hasAvatar
                                ? Text(
                                    state.displayName.isEmpty ? 'S' : state.displayName[0].toUpperCase(),
                                    style: const TextStyle(
                                        fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white),
                                  )
                                : null,
                          );
                        },
                      ),
                      InkWell(
                        onTap: () async {
                          try {
                            final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                            if (f != null) await state.setAvatarPath(f.path);
                          } catch (_) {}
                        },
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.camera_alt_outlined, size: 15, color: c.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _editDisplayName(context, state),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            state.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.edit_outlined, size: 17, color: Colors.white.withValues(alpha: 0.85)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: () => _editUsername(context, state),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_outlined, size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              state.username.isEmpty ? 'Atur username' : '@${state.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.20)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const FollowersListPage()),
                          ),
                          child: Column(
                            children: [
                              const Text('0',
                                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                              Text('Pengikut',
                                  style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.82))),
                            ],
                          ),
                        ),
                      ),
                      Container(width: 1, height: 32, color: Colors.white.withValues(alpha: 0.25)),
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const FollowingListPage()),
                          ),
                          child: Column(
                            children: [
                              Text('${state.followingIds.length}',
                                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                              Text('Mengikuti',
                                  style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.82))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Sosial
            const SkSectionLabel('Sosial'),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: Icons.person_search_outlined,
                  title: 'Cari pengguna',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UserSearchPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.groups_outlined,
                  title: 'Pengikut',
                  trailingText: '0',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FollowersListPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.person_add_alt_outlined,
                  title: 'Mengikuti',
                  trailingText: '${state.followingIds.length}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FollowingListPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.block_rounded,
                  title: 'Pengguna diblokir',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BlockedUsersPage()),
                  ),
                ),
              ],
            ),

            // Pengaturan
            const SkSectionLabel('Pengaturan'),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: Icons.location_on_outlined,
                  title: 'Lokasi',
                  subtitle: state.locationPermissionGranted ? 'Diizinkan' : 'Izin belum diberikan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LocationSettingsPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.notifications_active_outlined,
                  title: 'Aktifkan notifikasi',
                  subtitle: state.notifPermissionGranted ? 'Diizinkan' : 'Belum diizinkan',
                  onTap: () async {
                    if (state.notifPermissionGranted) {
                      await state.setNotifGranted(false);
                      return;
                    }
                    final granted = await AlarmService.instance.requestNotificationsPermission();
                    await state.setNotifGranted(granted);
                  },
                ),
                SkMenuRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Pengaturan notifikasi',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NotificationSettingsPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Aksesibilitas',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccessibilitySettingsPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.volume_up_outlined,
                  title: 'Tes suara',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SoundTestPage()),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Mode tampilan & Warna aplikasi
            SkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mode tampilan',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text('Terang untuk siang hari, gelap untuk kereta malam.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _themeTile(context, state, c, ThemeMode.system, 'Sistem', false)),
                      const SizedBox(width: 8),
                      Expanded(child: _themeTile(context, state, c, ThemeMode.light, 'Terang', false)),
                      const SizedBox(width: 8),
                      Expanded(child: _themeTile(context, state, c, ThemeMode.dark, 'Gelap', true)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Warna aplikasi',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text('Berlaku di mode terang dan gelap.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  const SizedBox(height: 10),
                  _paletteRow(
                    state: state,
                    c: c,
                    id: SkPaletteId.navy,
                    title: 'Navy Sepurku',
                    subtitle: 'Navy dan merah khas kereta Cirebon',
                    colors: const [Color(0xFF142E5C), Color(0xFFC92A2A), Color(0xFFE7EFFA)],
                  ),
                  const Divider(height: 1),
                  _paletteRow(
                    state: state,
                    c: c,
                    id: SkPaletteId.classic,
                    title: 'Biru Klasik',
                    subtitle: 'Biru terang dan koral',
                    colors: const [Color(0xFF0E5AD8), Color(0xFFD9383A), Color(0xFFE6F0FF)],
                  ),
                  const Divider(height: 1),
                  _paletteRow(
                    state: state,
                    c: c,
                    id: SkPaletteId.cirebon,
                    title: 'Hijau Cirebon',
                    subtitle: 'Hijau tua dan oranye bata keraton',
                    colors: const [Color(0xFF0E5338), Color(0xFFB45309), Color(0xFFE5F3EC)],
                  ),
                ],
              ),
            ),

            // Perjalanan
            const SkSectionLabel('Perjalanan'),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: Icons.history_rounded,
                  title: 'Riwayat perjalanan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TripHistoryPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.insights_rounded,
                  title: 'Rekap perjalanan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TripRecapPage()),
                  ),
                ),
              ],
            ),

            // Bantuan
            const SkSectionLabel('Bantuan'),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Pusat bantuan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HelpCenterPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.flag_outlined,
                  title: 'Laporkan masalah',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReportProblemPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'Dukung Pengembang',
                  onTap: () => showSupportDevDialog(context),
                ),
                SkMenuRow(
                  icon: Icons.shield_outlined,
                  title: 'Kebijakan privasi',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrivacyPage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang & pembaruan',
                  subtitle: 'Versi Sepurku',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutUpdatePage()),
                  ),
                ),
                SkMenuRow(
                  icon: Icons.replay_rounded,
                  title: 'Ulangi pengenalan',
                  subtitle: 'Tidak menghapus favorit atau cache.',
                  onTap: state.restartOnboarding,
                ),
              ],
            ),

            // Akun
            const SkSectionLabel('Akun'),
            SkGroupedListCard(
              children: [
                SkMenuRow(
                  icon: Icons.logout_rounded,
                  title: 'Keluar',
                  iconColor: c.accent,
                  iconBg: c.badgeRoseBg,
                  titleColor: c.accent,
                  onTap: () => _confirmLogout(context, state),
                ),
                SkMenuRow(
                  icon: Icons.delete_outline_rounded,
                  title: 'Hapus akun',
                  subtitle: 'Menghapus akun dan datanya secara permanen.',
                  iconColor: c.accent,
                  iconBg: c.badgeRoseBg,
                  titleColor: c.accent,
                  onTap: () => _confirmDeleteAccount(context, state),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeTile(
    BuildContext context,
    AppState state,
    SkColors c,
    ThemeMode mode,
    String label,
    bool darkPreview,
  ) {
    final sel = state.themeMode == mode;
    final previewBg = darkPreview ? const Color(0xFF0E1729) : const Color(0xFFF3F6FB);
    final previewBar = darkPreview ? const Color(0xFF7CA7F2) : c.primary;

    return GestureDetector(
      onTap: () => state.setThemeMode(mode),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? c.primary : c.border, width: sel ? 2 : 1),
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                Container(
                  height: 46,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: previewBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 6,
                        decoration: BoxDecoration(
                          color: previewBar,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        height: 18,
                        decoration: BoxDecoration(
                          color: darkPreview ? const Color(0xFF17233A) : Colors.white,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        alignment: Alignment.bottomLeft,
                        padding: const EdgeInsets.all(4),
                        child: Container(
                          width: 14,
                          height: 3,
                          decoration: BoxDecoration(
                            color: c.accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (sel)
                  Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(Icons.check_circle_rounded, size: 16, color: c.primary),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _paletteRow({
    required AppState state,
    required SkColors c,
    required SkPaletteId id,
    required String title,
    required String subtitle,
    required List<Color> colors,
  }) {
    return InkWell(
      onTap: () => state.setPalette(id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 24,
              child: Stack(
                children: [
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left: i * 11.0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: colors[i],
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: c.textSecondary)),
                ],
              ),
            ),
            Radio<SkPaletteId>(
              value: id,
              groupValue: state.paletteId,
              onChanged: (v) {
                if (v != null) state.setPalette(v);
              },
            ),
          ],
        ),
      ),
    );
  }
}
