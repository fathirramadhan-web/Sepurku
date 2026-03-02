import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/supabase_service.dart';

/// Halaman masuk/daftar. Kalau Supabase tak dikonfigurasi, tampilkan pesan.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _service = SupabaseService.instance;
  bool _isRegister = false;
  bool _loading = false;
  String? _status;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      if (_isRegister) {
        await _service.signUp(
          _email.text.trim(),
          _password.text,
          username: _username.text.trim().isEmpty ? null : _username.text.trim(),
        );
        if (mounted) {
          setState(() => _status = 'Akun dibuat. Cek email untuk verifikasi.');
        }
      } else {
        await _service.signIn(_email.text.trim(), _password.text);
        if (mounted) {
          setState(() => _status = 'Berhasil masuk.');
        }
      }
    } on SupabaseNotConfiguredException {
      if (mounted) {
        setState(() => _status = 'Supabase belum dikonfigurasi. Isi assets/env/.env.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _status = e.message);
    } catch (e) {
      if (mounted) setState(() => _status = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _service.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: user != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.account_circle, size: 64),
                  const SizedBox(height: 12),
                  Text('Masuk sebagai ${user.email ?? user.id}'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      await _service.signOut();
                      setState(() {});
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ToggleButtons(
                    isSelected: [!_isRegister, _isRegister],
                    onPressed: (i) => setState(() {
                      _isRegister = i == 1;
                      _status = null;
                    }),
                    children: const [
                      Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Masuk')),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Daftar')),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_isRegister)
                    TextField(
                      controller: _username,
                      decoration: const InputDecoration(
                        labelText: 'Nama pengguna',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  if (_isRegister) const SizedBox(height: 12),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata sandi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: Text(_isRegister ? 'Daftar' : 'Masuk'),
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 16),
                    Text(_status!, style: const TextStyle(color: Colors.orange)),
                  ],
                ],
              ),
      ),
    );
  }
}
