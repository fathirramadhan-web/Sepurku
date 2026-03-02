import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/supabase_service.dart';

/// Halaman forum komunitas: daftar thread, buat thread baru, detail balasan.
class ForumPage extends StatefulWidget {
  const ForumPage({super.key});
  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _replyCtrl = TextEditingController();
  final _service = SupabaseService.instance;
  bool _loading = false;
  bool _replying = false;
  String? _selectedThreadId;
  List<Map<String, dynamic>> _threads = [];
  List<Map<String, dynamic>> _replies = [];
  String? _status;

  @override
  void initState() {
    super.initState();
    _refreshThreads();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshThreads() async {
    setState(() => _loading = true);
    try {
      final threads = await _service.fetchThreads();
      setState(() {
        _threads = threads;
        _status = '${threads.length} thread';
      });
    } on SupabaseNotConfiguredException {
      setState(() => _status = 'Supabase belum dikonfigurasi.');
    } catch (e) {
      setState(() => _status = 'Gagal memuat: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createThread() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.length < 3 || body.length < 10) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Judul minimal 3 karakter, isi minimal 10.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await _service.createThread(title: title, body: body);
      _titleCtrl.clear();
      _bodyCtrl.clear();
      await _refreshThreads();
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Thread dibuat.')),
      );
    } on AuthException catch (e) {
      setState(() => _status = 'Auth error: ${e.message}');
    } on SupabaseNotConfiguredException {
      setState(() => _status = 'Supabase belum dikonfigurasi.');
    } catch (e) {
      setState(() => _status = 'Gagal membuat thread: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openThread(String threadId) async {
    setState(() {
      _selectedThreadId = threadId;
      _replies = [];
      _replying = true;
    });
    try {
      final replies = await _service.fetchReplies(threadId);
      if (mounted) setState(() => _replies = replies);
    } catch (e) {
      if (mounted) setState(() => _status = 'Gagal memuat balasan: $e');
    } finally {
      if (mounted) setState(() => _replying = false);
    }
  }

  Future<void> _postReply() async {
    final threadId = _selectedThreadId;
    final body = _replyCtrl.text.trim();
    if (threadId == null || body.isEmpty) return;
    try {
      await _service.createReply(threadId: threadId, body: body);
      _replyCtrl.clear();
      await _openThread(threadId);
      await _refreshThreads();
    } on AuthException catch (e) {
      if (mounted) setState(() => _status = 'Auth error: ${e.message}');
    } on SupabaseNotConfiguredException {
      if (mounted) setState(() => _status = 'Supabase belum dikonfigurasi.');
    } catch (e) {
      if (mounted) setState(() => _status = 'Gagal mengirim balasan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forum'),
        actions: [
          IconButton(
            onPressed: _refreshThreads,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _selectedThreadId != null
          ? _buildThreadDetail()
          : _buildThreadList(),
    );
  }

  Widget _buildThreadList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _bodyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Isi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _createThread,
                  icon: const Icon(Icons.post_add),
                  label: const Text('Buat Thread'),
                ),
              ),
            ],
          ),
        ),
        if (_status != null) Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(_status!),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _threads.isEmpty
                  ? const Center(child: Text('Belum ada thread.'))
                  : ListView.builder(
                      itemCount: _threads.length,
                      itemBuilder: (_, i) {
                        final t = _threads[i];
                        final pinned = t['is_pinned'] == true;
                        return ListTile(
                          leading: pinned
                              ? const Icon(Icons.push_pin, color: Colors.teal)
                              : const Icon(Icons.forum_outlined),
                          title: Text(t['title'] as String),
                          subtitle: Text(
                            '${t['reply_count'] ?? 0} balasan • ${t['created_at']?.toString().split('T').first ?? ''}',
                          ),
                          onTap: () => _openThread(t['id'] as String),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildThreadDetail() {
    final thread = _threads.firstWhere(
      (t) => t['id'] == _selectedThreadId,
      orElse: () => {},
    );
    return Column(
      children: [
        AppBar(
          title: Text(thread['title'] as String? ?? 'Thread'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => setState(() {
              _selectedThreadId = null;
              _replies = [];
            }),
          ),
        ),
        if (thread.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(thread['body'] as String? ?? ''),
          ),
        const Divider(),
        Expanded(
          child: _replying
              ? const Center(child: CircularProgressIndicator())
              : _replies.isEmpty
                  ? const Center(child: Text('Belum ada balasan.'))
                  : ListView.builder(
                      itemCount: _replies.length,
                      itemBuilder: (_, i) {
                        final r = _replies[i];
                        return ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(r['body'] as String? ?? ''),
                          subtitle: Text(r['created_at']?.toString() ?? ''),
                        );
                      },
                    ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _replyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Balas',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _postReply(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _postReply,
              icon: const Icon(Icons.send),
              label: const Text('Kirim'),
            ),
          ]),
        ),
      ],
    );
  }
}
