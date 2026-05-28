import 'package:flutter/material.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../state/app_state.dart';

class UserSearchPage extends StatefulWidget {
  const UserSearchPage({super.key});

  @override
  State<UserSearchPage> createState() => _UserSearchPageState();
}

class _UserSearchPageState extends State<UserSearchPage> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final q = _ctrl.text.trim().toLowerCase();
    final users = AppState.directoryUsers
        .where((u) =>
            !state.blockedIds.contains(u.id) &&
            (q.isEmpty ||
                u.name.toLowerCase().contains(q) ||
                u.handle.toLowerCase().contains(q) ||
                u.homeLine.toLowerCase().contains(q)))
        .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              icon: Icon(Icons.search_rounded, color: c.textSecondary, size: 20),
              hintText: 'Cari nama atau @username',
              border: InputBorder.none,
            ),
          ),
        ),
      ),
      body: q.isEmpty
          ? const SkEmptyState(
              icon: Icons.person_search_outlined,
              title: 'Cari teman satu jalur',
              subtitle: 'Ketik nama atau username untuk menemukan pengguna.',
            )
          : users.isEmpty
              ? const SkEmptyState(
                  icon: Icons.person_off_outlined,
                  title: 'Pengguna tidak ditemukan',
                  subtitle: 'Coba kata kunci lain atau nama jalur.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final u = users[i];
                    final following = state.followingIds.contains(u.id);
                    return SkCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: c.primarySoft,
                            child: Text(u.name.isEmpty ? 'U' : u.name[0].toUpperCase(),
                                style: TextStyle(fontWeight: FontWeight.w800, color: c.primary)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                                Text('@${u.handle} • ${u.homeLine}',
                                    style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: following ? c.surfaceAlt : c.primary,
                              foregroundColor: following
                                  ? c.textPrimary
                                  : (c.isDark ? Colors.black : Colors.white),
                            ),
                            onPressed: () => state.toggleFollowUser(u.id),
                            child: Text(following ? 'Mengikuti' : 'Ikuti'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

class FollowersListPage extends StatelessWidget {
  const FollowersListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengikut')),
      body: SkEmptyState(
        icon: Icons.groups_outlined,
        title: 'Belum ada pengikut',
        subtitle: 'Akun yang mengikuti akan muncul di sini.',
        actionLabel: 'Cari pengguna',
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const UserSearchPage()),
        ),
      ),
    );
  }
}

class FollowingListPage extends StatelessWidget {
  const FollowingListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final items = AppState.directoryUsers
        .where((u) => state.followingIds.contains(u.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mengikuti')),
      body: items.isEmpty
          ? SkEmptyState(
              icon: Icons.groups_outlined,
              title: 'Belum mengikuti siapa pun',
              subtitle: 'Cari pengguna lain untuk mulai mengikuti.',
              actionLabel: 'Cari pengguna',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const UserSearchPage()),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final u = items[i];
                return SkCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: c.primarySoft,
                        child: Text(u.name.isEmpty ? 'U' : u.name[0].toUpperCase(),
                            style: TextStyle(fontWeight: FontWeight.w800, color: c.primary)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u.name,
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                            Text('@${u.handle} • ${u.homeLine}',
                                style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => state.toggleFollowUser(u.id),
                        child: const Text('Batal ikuti'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class BlockedUsersPage extends StatelessWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final items = AppState.directoryUsers
        .where((u) => state.blockedIds.contains(u.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengguna yang diblokir')),
      body: items.isEmpty
          ? const SkEmptyState(
              icon: Icons.block_rounded,
              title: 'Belum ada yang diblokir',
              subtitle: 'Pengguna yang kamu blokir dari forum akan muncul di sini.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final u = items[i];
                return SkCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${u.name} (@${u.handle})',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
                      ),
                      TextButton(
                        onPressed: () => state.unblockUser(u.id),
                        child: const Text('Buka blokir'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
