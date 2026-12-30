import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio_service.dart';
import '../state/providers.dart';
import '../theme/gridpop_theme.dart';
import '../widgets/fairness_dialog.dart';
import 'game_screen.dart';

/// End-of-run Results screen showing score, best score, stats,
/// Play Again, Home, and fairness badge.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(gameControllerProvider);
    final profile = ref.watch(profileProvider);
    final gs = session.gameState;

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

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Column(
                      children: [
                        const Spacer(),
                        if (session.isNewBestThisRun)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: GridPopColors.accentGold.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 16,
                                  color: GridPopColors.accentGold,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'NEW BEST SCORE!',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFB45309),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Text(
                          'No Moves Left',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: GridPopColors.ink,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 28,
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'SCORE',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: GridPopColors.inkMuted,
                                  ),
                                ),
                                Text(
                                  '${gs.score}',
                                  style: const TextStyle(
                                    fontSize: 56,
                                    fontWeight: FontWeight.w900,
                                    color: GridPopColors.primary,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                const Divider(height: 1),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _StatTile(
                                      label: 'BEST',
                                      value: '${profile.bestScore}',
                                    ),
                                    _StatTile(
                                      label: 'LINES',
                                      value: '${gs.linesClearedTotal}',
                                    ),
                                    _StatTile(
                                      label: 'MOVES',
                                      value: '${gs.movesMade}',
                                    ),
                                    _StatTile(
                                      label: 'MAX COMBO',
                                      value: '×${gs.maxCombo}',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () async {
                                  click();
                                  await ref
                                      .read(gameControllerProvider.notifier)
                                      .startNewRun();
                                  if (!context.mounted) return;
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const GameScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.replay_rounded,
                                  size: 22,
                                ),
                                label: const Text('Play Again'),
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
                                onPressed: () {
                                  click();
                                  Navigator.of(context)
                                      .popUntil((r) => r.isFirst);
                                },
                                icon: const Icon(Icons.home_rounded),
                                label: const Text('Home'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () =>
                              unawaited(showFairnessDialog(context)),
                          icon: const Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: GridPopColors.accentMint,
                          ),
                          label: const Text(
                            'Same rules for everyone',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: GridPopColors.inkMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: GridPopColors.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: GridPopColors.ink,
          ),
        ),
      ],
    );
  }
}
