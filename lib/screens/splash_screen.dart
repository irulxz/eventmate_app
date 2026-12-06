import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/state_views.dart';
import 'admin/admin_shell_screen.dart';
import 'auth/login_screen.dart';
import 'user/user_shell_screen.dart';

/// Halaman Splash: mengecek token tersimpan dan memvalidasi sesi lewat GET /api/profile.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasNetworkError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAuth());
  }

  Future<void> _checkAuth() async {
    setState(() => _hasNetworkError = false);
    final auth = context.read<AuthProvider>();
    final result = await auth.checkSession();

    if (!mounted) return;

    switch (result) {
      case SplashCheckResult.authenticated:
        final user = auth.currentUser;
        if (user == null) {
          _goTo(const LoginScreen());
          return;
        }
        _goTo(
          user.isAdmin ? const AdminShellScreen() : const UserShellScreen(),
        );
        break;
      case SplashCheckResult.unauthenticated:
        _goTo(const LoginScreen());
        break;
      case SplashCheckResult.networkError:
        setState(() => _hasNetworkError = true);
        break;
    }
  }

  void _goTo(Widget screen) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();

    if (_hasNetworkError) {
      return Scaffold(
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ErrorView(
              message: auth.errorMessage ?? 'Gagal menghubungi server.',
              onRetry: _checkAuth,
            ),
            TextButton(
              onPressed: () => _goTo(const LoginScreen()),
              child: const Text('Masuk ke Halaman Login'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.event_available_rounded,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'EventMate',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pendaftaran & Manajemen Kegiatan Kampus',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 24),
              const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
