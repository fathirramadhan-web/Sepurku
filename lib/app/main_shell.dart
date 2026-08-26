import 'package:flutter/material.dart';
import '../app/theme/sk_theme.dart';
import '../state/app_state.dart';
import '../features/active_trip/active_trip_page.dart';
import '../features/explore/explore_page.dart';
import '../features/forum/forum_page.dart';
import '../features/home/home_page.dart';
import '../features/map/live_map_page.dart';
import '../features/profile/profile_page.dart';
import '../features/schedule/schedule_page.dart';

/// Shell utama Cirebon Heritage Modern dengan Navigation Bar Pill rapi
/// (tanpa extendBody/clipping sehingga konten halaman tidak pernah tertutup navbar)
/// + banner sticky Perjalanan Aktif & Pengingat Anti Bablas.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.schedule_outlined, Icons.schedule_rounded, 'Jadwal'),
    (Icons.map_outlined, Icons.map_rounded, 'Peta'),
    (Icons.explore_outlined, Icons.explore_rounded, 'Jelajahi'),
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Forum'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final activeTrip = state.activeTrip;

    const pages = <Widget>[
      HomePage(),
      SchedulePage(),
      LiveMapPage(),
      ExplorePage(),
      ForumPage(),
      ProfilePage(),
    ];

    return Scaffold(
      backgroundColor: c.bg,
      body: IndexedStack(
        index: state.tabIndex,
        children: pages,
      ),
      bottomNavigationBar: ColoredBox(
        color: c.bg,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (activeTrip != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ActiveTripScreen()),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: c.heroGradient,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: c.primary.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  activeTrip.antiBablasTriggered
                                      ? Icons.notifications_active_rounded
                                      : Icons.directions_railway_filled_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${activeTrip.stationsLeft} stasiun lagi • Anti Bablas Aktif',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    Text(
                                      'Berikutnya ${activeTrip.nextStationName} → ${activeTrip.toName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.86),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: c.border.withValues(alpha: 0.9)),
                    boxShadow: c.cardShadow,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        Expanded(
                          child: _NavPillItem(
                            icon: _tabs[i].$1,
                            selectedIcon: _tabs[i].$2,
                            label: _tabs[i].$3,
                            selected: state.tabIndex == i,
                            colors: c,
                            onTap: () => state.setTab(i),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final SkColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 21,
                color: selected ? colors.primary : colors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? colors.primary : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
