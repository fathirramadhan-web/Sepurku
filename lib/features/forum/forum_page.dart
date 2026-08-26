import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../state/app_state.dart';
import '../profile/social_pages.dart';

class ForumPage extends StatefulWidget {
  const ForumPage({super.key});

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  bool _followingTab = false;
  String _selectedCorridor = 'Semua jalur';

  static const _corridors = [
    'Semua jalur',
    'Cirebon',
    'Bogor',
    'Cikarang',
    'Siliwangi',
    'Pandanwangi',
    'Kedungsepur',
  ];

  String _fmtTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${t.day}/${t.month}/${t.year}';
  }

  void _openCreatePost() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreatePostPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final allPosts = state.posts;
    final filtered = allPosts.where((p) {
      if (_followingTab && !state.followingIds.contains(p.authorId) && p.authorId != 'me') {
        return false;
      }
      if (_selectedCorridor != 'Semua jalur' && p.corridor != _selectedCorridor) {
        return false;
      }
      return true;
    }).toList();

    return SafeArea(
      bottom: false,
      child: Scaffold(
        backgroundColor: c.bg,
        floatingActionButton: FloatingActionButton(
          backgroundColor: c.primary,
          foregroundColor: Colors.white,
          onPressed: _openCreatePost,
          child: const Icon(Icons.edit_outlined),
        ),
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  // Header Cirebon Heritage Modern
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: SkHeroHeader(
                      radius: 22,
                      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Forum Penumpang',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                                Text(
                                  'Kabar kondisi jalur KRL & Antar Kota real-time',
                                  style: TextStyle(fontSize: 12, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.search_rounded, color: Colors.white),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const UserSearchPage()),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Terbaru | Mengikuti tabs
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _followingTab = false),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'Terbaru',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: !_followingTab ? c.textPrimary : c.textSecondary,
                                  ),
                                ),
                              ),
                              Container(
                                height: 2.5,
                                width: 48,
                                decoration: BoxDecoration(
                                  color: !_followingTab ? c.primary : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _followingTab = true),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'Mengikuti',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _followingTab ? c.textPrimary : c.textSecondary,
                                  ),
                                ),
                              ),
                              Container(
                                height: 2.5,
                                width: 48,
                                decoration: BoxDecoration(
                                  color: _followingTab ? c.primary : Colors.transparent,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 1),

                  // Corridor filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      children: _corridors.map((cor) {
                        final sel = cor == _selectedCorridor;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: sel,
                            onSelected: (_) => setState(() => _selectedCorridor = cor),
                            avatar: Icon(Icons.circle, size: 8, color: sel ? c.primary : c.textSecondary),
                            label: Text(cor),
                            selectedColor: c.primarySoft,
                            backgroundColor: c.surfaceAlt,
                            side: BorderSide(color: sel ? c.primary : c.border),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: sel ? c.primary : c.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Quick composer row
                  InkWell(
                    onTap: _openCreatePost,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border.symmetric(horizontal: BorderSide(color: c.border)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: c.primarySoft,
                            child: Text(
                              state.displayName.isEmpty ? 'S' : state.displayName[0].toUpperCase(),
                              style: TextStyle(fontWeight: FontWeight.w800, color: c.primary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Apa yang terjadi di jalurmu?',
                              style: TextStyle(fontSize: 14.5, color: c.textSecondary),
                            ),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: c.border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                            onPressed: _openCreatePost,
                            child: Text('Posting', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Feed
            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: SkEmptyState(
                  icon: Icons.people_outline_rounded,
                  title: _followingTab
                      ? 'Belum ada kabar dari yang kamu ikuti'
                      : 'Belum ada postingan di jalur ini',
                  subtitle: _followingTab
                      ? 'Ikuti pengguna lain supaya postingan mereka muncul di sini.'
                      : 'Jadilah yang pertama membagikan kondisi perjalananmu.',
                  actionLabel: _followingTab ? 'Cari pengguna' : 'Buat postingan',
                  onAction: _followingTab
                      ? () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const UserSearchPage()),
                          )
                      : _openCreatePost,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 84),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) => _postTile(context, c, state, filtered[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _postTile(BuildContext context, SkColors c, AppState state, ForumPostItem p) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PostDetailPage(postId: p.id)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            p.isOfficial
                ? const SkLogo(size: 40, borderRadius: 20)
                : CircleAvatar(
                    radius: 20,
                    backgroundColor: c.primarySoft,
                    child: Text(
                      p.authorName.isEmpty ? 'U' : p.authorName[0].toUpperCase(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: c.primary),
                    ),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: RichText(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                            children: [
                              TextSpan(
                                text: p.authorName,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              TextSpan(
                                text: ' @${p.authorHandle}',
                                style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                              ),
                              if (p.corridor != 'Semua jalur')
                                TextSpan(
                                  text: ' › ${p.corridor}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700, color: c.primary, fontSize: 12.5),
                                ),
                              TextSpan(
                                text: ' • ${_fmtTime(p.createdAt)}',
                                style: TextStyle(color: c.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_horiz_rounded, color: c.textSecondary, size: 20),
                        onSelected: (v) {
                          if (v == 'block' && p.authorId != 'me') {
                            state.blockUser(p.authorId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${p.authorName} diblokir.')),
                            );
                          } else if (v == 'follow' && p.authorId != 'me') {
                            state.toggleFollowUser(p.authorId);
                          }
                        },
                        itemBuilder: (_) => [
                          if (p.authorId != 'me')
                            PopupMenuItem(
                              value: 'follow',
                              child: Text(state.followingIds.contains(p.authorId)
                                  ? 'Batal ikuti'
                                  : 'Ikuti ${p.authorName}'),
                            ),
                          if (p.authorId != 'me')
                            const PopupMenuItem(value: 'block', child: Text('Blokir pengguna')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(p.body, style: TextStyle(fontSize: 14.5, color: c.textPrimary, height: 1.4)),
                  if (p.imagePath != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(p.imagePath!),
                        height: 170,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ],
                  if (p.shareFrom != null && p.shareTo != null) ...[
                    const SizedBox(height: 10),
                    _TripShareEmbed(
                      from: p.shareFrom!,
                      to: p.shareTo!,
                      duration: p.shareDuration ?? '-',
                      c: c,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => state.toggleLikePost(p.id),
                        child: Row(
                          children: [
                            Icon(
                              p.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 19,
                              color: p.likedByMe ? c.accent : c.textSecondary,
                            ),
                            if (p.likes > 0) ...[
                              const SizedBox(width: 4),
                              Text('${p.likes}',
                                  style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 22),
                      Row(
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded, size: 18, color: c.textSecondary),
                          if (p.replies.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            Text('${p.replies.length}',
                                style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                          ],
                        ],
                      ),
                      const SizedBox(width: 22),
                      InkWell(
                        onTap: () => Share.share('${p.authorName} di Sepurku: ${p.body}'),
                        child: Icon(Icons.ios_share_rounded, size: 18, color: c.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripShareEmbed extends StatelessWidget {
  const _TripShareEmbed({
    required this.from,
    required this.to,
    required this.duration,
    required this.c,
  });

  final String from;
  final String to;
  final String duration;
  final SkColors c;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(
        painter: MegaMendungAccentPainter(color: Colors.white, opacity: 0.1),
        child: Container(
          width: 260,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SkLogo(size: 26, borderRadius: 7),
                  const SizedBox(width: 8),
                  const Text('Sepurku',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  const Spacer(),
                  Text(
                    'PERJALANAN SELESAI',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 9.5,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const SkRouteDots(height: 22, topColor: Colors.white, bottomColor: Color(0xFFE53935)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DARI',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9.5)),
                        Text(from,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text('TUJUAN',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9.5)),
                        Text(to,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                duration,
                style: const TextStyle(
                    color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this.postId});
  final String postId;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _replyCtrl = TextEditingController();

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final idx = state.posts.indexWhere((p) => p.id == widget.postId);
    if (idx < 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Postingan')),
        body: const SkEmptyState(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Postingan tidak ditemukan',
          subtitle: 'Postingan ini mungkin sudah dihapus atau pengirimnya diblokir.',
        ),
      );
    }
    final post = state.posts[idx];
    final following = state.followingIds.contains(post.authorId);

    return Scaffold(
      appBar: AppBar(title: const Text('Postingan')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    post.isOfficial
                        ? const SkLogo(size: 42, borderRadius: 21)
                        : CircleAvatar(
                            radius: 21,
                            backgroundColor: c.primarySoft,
                            child: Text(
                                post.authorName.isEmpty ? 'U' : post.authorName[0].toUpperCase(),
                                style: TextStyle(fontWeight: FontWeight.w800, color: c.primary)),
                          ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(post.authorName,
                              style: TextStyle(fontWeight: FontWeight.w800, color: c.textPrimary)),
                          Text('@${post.authorHandle} • ${post.corridor}',
                              style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                        ],
                      ),
                    ),
                    if (post.authorId != 'me')
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: following ? c.surfaceAlt : c.primary,
                          foregroundColor: following
                              ? c.textPrimary
                              : (c.isDark ? Colors.black : Colors.white),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: () => state.toggleFollowUser(post.authorId),
                        child: Text(following ? 'Mengikuti' : 'Ikuti',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(post.body, style: TextStyle(fontSize: 15.5, color: c.textPrimary, height: 1.45)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: post.replies.isEmpty
                ? const SkEmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Belum ada balasan',
                    subtitle: 'Jadi yang pertama membalas.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: post.replies.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final r = post.replies[i];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: c.primarySoft,
                            child: Text(
                                r.authorName.isEmpty ? 'U' : r.authorName[0].toUpperCase(),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primary)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${r.authorName} @${r.authorHandle}',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: c.textPrimary)),
                                const SizedBox(height: 2),
                                Text(r.body, style: TextStyle(fontSize: 14, color: c.textPrimary)),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: c.primarySoft,
                  child: Text(
                    state.displayName.isEmpty ? 'S' : state.displayName[0].toUpperCase(),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.primary),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: TextField(
                      controller: _replyCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Balas postingan ini',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send_rounded, color: c.primary),
                  onPressed: () {
                    if (_replyCtrl.text.trim().isEmpty) return;
                    state.addReply(post.id, _replyCtrl.text);
                    _replyCtrl.clear();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _ctrl = TextEditingController();
  String _corridor = 'Cirebon';
  String? _imagePath;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final len = _ctrl.text.length;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 74,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
        ),
        title: const Text('Postingan baru'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: c.primarySoft,
                    child: Text(
                      state.displayName.isEmpty ? 'S' : state.displayName[0].toUpperCase(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: c.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(state.displayName,
                                style: TextStyle(fontWeight: FontWeight.w800, color: c.textPrimary)),
                            const SizedBox(width: 6),
                            PopupMenuButton<String>(
                              onSelected: (v) => setState(() => _corridor = v),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'Cirebon', child: Text('Cirebon')),
                                PopupMenuItem(value: 'Bogor', child: Text('Bogor')),
                                PopupMenuItem(value: 'Cikarang', child: Text('Cikarang')),
                                PopupMenuItem(value: 'Siliwangi', child: Text('Siliwangi')),
                                PopupMenuItem(value: 'Pandanwangi', child: Text('Pandanwangi')),
                                PopupMenuItem(value: 'Kedungsepur', child: Text('Kedungsepur')),
                              ],
                              child: Text(
                                '› $_corridor',
                                style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        TextField(
                          controller: _ctrl,
                          maxLines: 7,
                          maxLength: 2000,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Apa yang terjadi di jalurmu?',
                            border: InputBorder.none,
                            counterText: '',
                          ),
                        ),
                        if (_imagePath != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                File(_imagePath!),
                                height: 150,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.photo_library_outlined, color: c.textSecondary),
                              onPressed: () async {
                                try {
                                  final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                                  if (f != null) setState(() => _imagePath = f.path);
                                } catch (_) {}
                              },
                            ),
                            IconButton(
                              icon: Icon(Icons.alternate_email_rounded, color: c.textSecondary),
                              onPressed: () {
                                _ctrl.text = '${_ctrl.text}@sepurku_id ';
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                Text('$len / 2000', style: TextStyle(color: c.textSecondary, fontSize: 13)),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: len > 0 ? c.primary : c.surfaceAlt,
                    foregroundColor: len > 0
                        ? (c.isDark ? Colors.black : Colors.white)
                        : c.textSecondary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: len == 0
                      ? null
                      : () {
                          state.createForumPost(
                            corridor: _corridor,
                            body: _ctrl.text.trim(),
                            imagePath: _imagePath,
                          );
                          Navigator.pop(context);
                        },
                  child: const Text('Posting', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
