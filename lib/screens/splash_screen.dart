import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/soundcloud_api.dart';
import '../theme.dart';
import 'onboarding_screen.dart';
import 'root_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _boot();
  }

  Future<void> _boot() async {
    final AppScope scope = AppScope.of(context);
    // Warm the catalogue while the logo shows; the app must open without a
    // network too, so this never blocks the route.
    _warm(scope.api);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    final Widget next =
        scope.library.hasName ? const RootShell() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => next,
      transitionsBuilder: (_, Animation<double> animation, __, Widget child) =>
          FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  Future<void> _warm(SoundCloudApi api) async {
    try {
      await api.charts(limit: 12);
    } catch (_) {
      // Opening without a network is fine; every screen has its own error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.graphic_eq, size: 76, color: AppColors.accent),
            SizedBox(height: 14),
            Text(
              'Spotify',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.4,
              ),
            ),
            SizedBox(height: 40),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}
