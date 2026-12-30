import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio_service.dart';
import '../state/providers.dart';
import '../theme/gridpop_theme.dart';
import '../widgets/fairness_dialog.dart';
import '../widgets/gridpop_logo.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

/// Home screen displaying Play / Resume Run CTA, Best Score, Settings,
/// Remove Ads badge, and the published Fairness Rule link.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final session = ref.watch(gameControllerProvider);
    final purchases = ref.watch(purchasesServiceProvider);

    void click() {
      unawaited(
        ref
            .read(audioServiceProvider)
            .play(SoundEffect.button, enabled: profile.settings.soundEnabled),
      );
      ref
          .read(hapticsServiceProvider)
          .selection(enabled: profile.settings.hapticsEnabled);
    }

    Future<void> openGame({required bool resume}) async {
      click();
      final controller = ref.read(gameControllerProvider.notifier);
      if (resume) {
        await controller.resumeSavedRun();
      } else {
        await controller.startNewRun();
      }
      if (!context.mounted) return;
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen()));
      if (!context.mounted) return;
      await controller.checkSavedRun();
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      // Top bar: Fairness pill & Settings icon
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: () {
                              click();
                              unawaited(showFairnessDialog(context));
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: GridPopColors.surfaceCard,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: GridPopColors.boardFrame,
                                  width: 1.5,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_rounded,
                                    size: 16,
                                    color: GridPopColors.accentMint,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Fair Play',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: GridPopColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Settings',
                            style: IconButton.styleFrom(
                              backgroundColor: GridPopColors.surfaceCard,
                              foregroundColor: GridPopColors.ink,
                              minimumSize: const Size(48, 48),
                              side: const BorderSide(
                                color: GridPopColors.boardFrame,
                                width: 1.5,
                              ),
                            ),
                            onPressed: () {
                              click();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.settings_rounded),
                          ),
                        ],
                      ),

                      const Spacer(flex: 2),

                      // Brand mark & title
                      const GridPopLogo(size: 82),
                      const SizedBox(height: 14),
                      const Text(
                        'GridPop',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                          color: GridPopColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Classic 8×8 Block Puzzle',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: GridPopColors.inkMuted,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Best Score Card
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 320),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: GridPopColors.surfaceCard,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: GridPopColors.boardFrame,
                            width: 1.8,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: GridPopColors.accentGold.withValues(
                                  alpha: 0.16,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.emoji_events_rounded,
                                color: GridPopColors.accentGold,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'BEST SCORE',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                    color: GridPopColors.inkMuted,
                                  ),
                                ),
                                Text(
                                  '${profile.bestScore}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: GridPopColors.ink,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Primary actions
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (session.hasSavedRun && !session.isTutorial) ...[
                              _PrimaryActionButton(
                                label: 'Continue Run',
                                subtitle: 'Score ${session.gameState.score}',
                                icon: Icons.play_arrow_rounded,
                                color: GridPopColors.primary,
                                lipColor: GridPopColors.primaryDark,
                                onPressed: () => openGame(resume: true),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  side: const BorderSide(
                                    color: GridPopColors.boardInner,
                                    width: 1.8,
                                  ),
                                  foregroundColor: GridPopColors.ink,
                                  backgroundColor: GridPopColors.surfaceCard,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                onPressed: () => openGame(resume: false),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('New Game'),
                              ),
                            ] else
                              _PrimaryActionButton(
                                label: 'Play',
                                icon: Icons.play_arrow_rounded,
                                color: GridPopColors.primary,
                                lipColor: GridPopColors.primaryDark,
                                onPressed: () => openGame(resume: false),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Remove Ads status or one-time purchase pill
                      if (!profile.adsRemoved)
                        TextButton.icon(
                          onPressed: () async {
                            click();
                            final ok = await ref
                                .read(profileProvider.notifier)
                                .purchaseRemoveAds();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Ads removed! Revives now require no ad.'
                                      : 'Purchase cancelled.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.block_rounded, size: 17),
                          label: Text(
                            'Remove ads • ${purchases.removeAdsDisplayPrice} once',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        )
                      else
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: GridPopColors.accentMint,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Ad-Free Unlocked',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: GridPopColors.accentMint,
                              ),
                            ),
                          ],
                        ),

                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.lipColor,
    required this.onPressed,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final Color lipColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: lipColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Container(
          margin: const EdgeInsets.only(bottom: 5),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
