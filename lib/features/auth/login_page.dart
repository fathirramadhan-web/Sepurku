import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/sk_theme.dart';
import '../../core/widgets/sk_widgets.dart';
import '../../data/supabase_service.dart';
import '../../state/app_state.dart';
import '../profile/support_pages.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  bool _isRegister = false;
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _loading = false;
  String? _error;
  int _resendSec = 0;
  Timer? _resendTimer;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSec = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSec <= 1) {
        t.cancel();
        setState(() => _resendSec = 0);
      } else {
        setState(() => _resendSec--);
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = AppStateScope.of(context);
    String? err;
    if (_isRegister) {
      if (_passCtrl.text != _confirmCtrl.text) {
        err = 'Konfirmasi kata sandi tidak cocok.';
      } else {
        err = await state.signUp(
          fullName: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
        if (err == null && mounted) {
          _otpCtrl.clear();
          _startResendCooldown();
        }
      }
    } else {
      err = await state.signIn(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  Future<void> _submitOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = AppStateScope.of(context);
    final err = await state.verifyEmailOtp(_otpCtrl.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  Future<void> _resendOtp() async {
    if (_resendSec > 0 || _loading) return;
    final state = AppStateScope.of(context);
    final err = await state.resendVerificationOtp();
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
    } else {
      _startResendCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kode baru dikirim ke ${state.pendingVerifyEmail}')),
      );
    }
  }

  void _openForgotPassword() {
    final c = SkColors.of(context);
    final resetCtrl = TextEditingController(text: _emailCtrl.text);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lupa kata sandi?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan email akunmu. Kami akan mengirimkan tautan atur ulang kata sandi.',
              style: TextStyle(fontSize: 13.5, color: c.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'nama@email.com',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final mail = resetCtrl.text.trim();
              if (SupabaseService.instance.isConfigured && mail.isNotEmpty) {
                try {
                  await SupabaseService.instance.sendPasswordReset(mail);
                } catch (_) {}
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Instruksi reset dikirim ke $mail')),
              );
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final state = AppStateScope.of(context);
    final pendingEmail = state.pendingVerifyEmail;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: pendingEmail != null
                  ? _buildOtpView(c, state, pendingEmail)
                  : _buildAuthView(c),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthView(SkColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkHeroHeader(
          radius: 26,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Row(
            children: [
              const SkLogo(size: 60, borderRadius: 16),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Sepurku',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Cirebon Rail',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isRegister
                          ? 'Daftar akun & verifikasi email 6 digit.'
                          : 'Teman sepur KRL & Antar Kota GAPEKA 2026.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SkCard(
          radius: 24,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isRegister ? 'Buat akun Sepurku' : 'Selamat datang kembali',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isRegister
                    ? 'Kami kirim kode 6 digit ke emailmu untuk memastikan akun ini milikmu.'
                    : 'Masuk untuk lanjut ke jadwal, forum, dan pengingat Anti Bablas.',
                style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 18),
              SkSegmentedToggle(
                leftLabel: 'Masuk',
                rightLabel: 'Daftar',
                isRightSelected: _isRegister,
                onChanged: (v) => setState(() {
                  _isRegister = v;
                  _error = null;
                }),
              ),
              const SizedBox(height: 18),
              if (_isRegister) ...[
                _fieldLabel('Nama lengkap', c),
                const SizedBox(height: 6),
                _inputBox(
                  c: c,
                  controller: _nameCtrl,
                  icon: Icons.person_outline_rounded,
                  hint: 'Nama yang tampil di profilmu',
                ),
                const SizedBox(height: 14),
              ],
              _fieldLabel('Email', c),
              const SizedBox(height: 6),
              _inputBox(
                c: c,
                controller: _emailCtrl,
                icon: Icons.mail_outline_rounded,
                hint: 'nama@email.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              _fieldLabel('Kata sandi', c),
              const SizedBox(height: 6),
              _inputBox(
                c: c,
                controller: _passCtrl,
                icon: Icons.lock_outline_rounded,
                hint: _isRegister ? 'Minimal 8 karakter' : 'Kata sandimu',
                obscure: _obscure1,
                suffix: IconButton(
                  icon: Icon(
                    _obscure1 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: c.textSecondary,
                  ),
                  onPressed: () => setState(() => _obscure1 = !_obscure1),
                ),
              ),
              if (_isRegister) ...[
                const SizedBox(height: 14),
                _fieldLabel('Ulangi kata sandi', c),
                const SizedBox(height: 6),
                _inputBox(
                  c: c,
                  controller: _confirmCtrl,
                  icon: Icons.lock_outline_rounded,
                  hint: 'Ketik ulang kata sandi',
                  obscure: _obscure2,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure2 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: c.textSecondary,
                    ),
                    onPressed: () => setState(() => _obscure2 = !_obscure2),
                  ),
                ),
              ] else ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _openForgotPassword,
                    child: Text(
                      'Lupa kata sandi?',
                      style: TextStyle(fontWeight: FontWeight.w700, color: c.primary, fontSize: 13.5),
                    ),
                  ),
                ),
              ],
              if (_error != null) _errorBanner(c, _error!),
              const SizedBox(height: 8),
              SkPrimaryButton(
                label: _loading ? 'Memproses...' : (_isRegister ? 'Daftar & Kirim Kode' : 'Masuk'),
                onPressed: _loading ? null : _submit,
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Dengan melanjutkan, kamu menyetujui ',
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PrivacyPage()),
                    ),
                    child: Text(
                      'Kebijakan Privasi',
                      style: TextStyle(
                        fontSize: 12,
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOtpView(SkColors c, AppState state, String email) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkHeroHeader(
          radius: 26,
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.mark_email_read_outlined, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verifikasi Email',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Kode 6 digit dikirim ke $email',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SkCard(
          radius: 24,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masukkan kode verifikasi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Buka kotak masuk atau folder spam emailmu lalu ketik 6 angka kode OTP di bawah ini.',
                style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: TextField(
                  controller: _otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 10,
                    color: c.textPrimary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••••',
                    hintStyle: TextStyle(color: c.textSecondary, letterSpacing: 10),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _errorBanner(c, _error!),
              ],
              const SizedBox(height: 16),
              SkPrimaryButton(
                label: _loading ? 'Memverifikasi...' : 'Verifikasi & Lanjutkan',
                icon: Icons.verified_user_outlined,
                onPressed: _loading ? null : _submitOtp,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _loading ? null : state.cancelPendingVerification,
                    child: Text('Ganti email', style: TextStyle(color: c.textSecondary)),
                  ),
                  TextButton(
                    onPressed: (_resendSec > 0 || _loading) ? null : _resendOtp,
                    child: Text(
                      _resendSec > 0 ? 'Kirim ulang (${_resendSec}d)' : 'Kirim ulang kode',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _resendSec > 0 ? c.textSecondary : c.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _errorBanner(SkColors c, String msg) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.badgeRoseBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: c.badgeRoseFg, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(color: c.badgeRoseFg, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      );

  Widget _fieldLabel(String label, SkColors c) => Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.textPrimary),
        ),
      );

  Widget _inputBox({
    required SkColors c,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: TextStyle(color: c.textPrimary, fontSize: 14.5),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.textSecondary),
          prefixIcon: Icon(icon, color: c.primaryTeal, size: 20),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
      ),
    );
  }
}
