import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;
  String? _message;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmailAuth() async {
    if (!AppConfig.isSupabaseConfigured) {
      setState(() {
        _message =
            'Supabase belum dikonfigurasi (--dart-define SUPABASE_URL & SUPABASE_ANON_KEY). Anda dapat langsung menggunakan Mode Local-Only.';
      });
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    if (email.isEmpty || password.length < 6) {
      setState(() {
        _message = 'Masukkan email valid dan kata sandi minimal 6 karakter.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_isSignUp) {
        await auth.signUp(email: email, password: password);
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
      await ref.read(appActionsProvider).switchToSupabase();
      if (mounted) context.go('/');
    } on AuthException catch (e) {
      setState(() => _message = e.message);
    } catch (e) {
      setState(() => _message = 'Gagal masuk: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _continueLocalOnly() {
    ref.read(appActionsProvider).switchToLocalOnly();
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final wide = MediaQuery.sizeOf(context).width >= 840;

    final heroPanel = Container(
      padding: EdgeInsets.all(wide ? 40 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.heroStart, p.heroEnd],
        ),
        borderRadius: BorderRadius.circular(wide ? 24 : 20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            wide ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'OFFLINE-FIRST • ANDROID & WINDOWS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Perpustakaan Pribadi, Selalu Tersinkron.',
            style: AppTheme.coverTitle(
              fontSize: wide ? 30 : 22,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Catat buku, komik, manga, lacak volume bolong, dan pantau diskon Gramedia. Tetap jalan 100% tanpa akun lewat SQLite lokal.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );

    final formPanel = Container(
      padding: EdgeInsets.all(wide ? 32 : 20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.brand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.auto_stories_rounded, color: p.onBrand),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isSignUp ? 'Daftar Akun Sync' : 'Masuk ke My-Lib',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    AppConfig.isSupabaseConfigured
                        ? 'Supabase Cloud Sync siap digunakan'
                        : 'Mode lokal aktif (Supabase belum dikonfigurasi)',
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'kamu@contoh.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata Sandi',
              hintText: 'Minimal 6 karakter',
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.discountSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.discount.withValues(alpha: 0.4)),
              ),
              child: Text(
                _message!,
                style: TextStyle(fontSize: 12, color: p.textPrimary),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _submitEmailAuth,
            child: _loading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isSignUp ? 'Buat Akun & Sinkronkan' : 'Masuk & Sync'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Google Sign-In memerlukan konfigurasi OAuth Supabase provider.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
            label: const Text('Lanjut dengan Google'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'atau',
                  style: TextStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.brand),
              foregroundColor: p.brand,
            ),
            onPressed: _continueLocalOnly,
            icon: const Icon(Icons.storage_rounded, size: 18),
            label: const Text('Lanjut Mode Local-Only (Tanpa Akun)'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _isSignUp = !_isSignUp),
            child: Text(
              _isSignUp
                  ? 'Sudah punya akun? Masuk di sini'
                  : 'Belum punya akun? Daftar gratis',
              style: TextStyle(fontSize: 12.5, color: p.textMuted),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 5,
                          child: SizedBox(height: 460, child: heroPanel),
                        ),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: formPanel),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heroPanel,
                        const SizedBox(height: 16),
                        formPanel,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
