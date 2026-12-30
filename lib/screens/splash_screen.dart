import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import '../theme/gridpop_theme.dart';
import '../widgets/gridpop_logo.dart';
import 'home_screen.dart';

/// Fast splash screen (< 1s) that warms local Hive storage, profile, consent,
/// audio, and checks for a resumable unfinished run before entering Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    final start = DateTime.now();
    await ref.read(storageServiceProvider).init();
    await ref.read(audioServiceProvider).init();
    await ref.read(profileProvider.notifier).load();
    await ref.read(consentProvider.notifier).load();
    await ref.read(gameControllerProvider.notifier).checkSavedRun();

    final elapsed = DateTime.now().difference(start);
    const minDisplay = Duration(milliseconds: 650);
    if (elapsed < minDisplay) {
      await Future<void>.delayed(minDisplay - elapsed);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GridPopColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GridPopLogo(size: 96),
                SizedBox(height: 22),
                Text(
                  'GridPop',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                    color: GridPopColors.ink,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Light. Fair. Offline.',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: GridPopColors.inkMuted,
                    letterSpacing: 0.3,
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
