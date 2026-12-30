import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio_service.dart';
import '../state/providers.dart';
import '../theme/gridpop_theme.dart';
import '../widgets/fairness_dialog.dart';
import 'game_screen.dart';

/// Settings screen covering PRD P0 preferences:
/// Sound, Music, Haptics, Color-blind patterns, Privacy/Consent,
/// Remove Ads purchase & Restore Purchases, Tutorial replay, and Fairness rule.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final consent = ref.watch(consentProvider);
    final purchases = ref.watch(purchasesServiceProvider);
    final s = profile.settings;

    void click() {
      unawaited(
        ref
            .read(audioServiceProvider)
            .play(SoundEffect.button, enabled: s.soundEnabled),
      );
      ref.read(hapticsServiceProvider).selection(enabled: s.hapticsEnabled);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SectionCard(
              title: 'Play & Accessibility',
              children: [
                SwitchListTile(
                  title: const Text(
                    'Sound effects',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Tile snaps, clears, and combos'),
                  secondary: const Icon(Icons.volume_up_rounded),
                  value: s.soundEnabled,
                  onChanged: (v) {
                    unawaited(
                      ref
                          .read(profileProvider.notifier)
                          .updateSettings(
                            (old) => old.copyWith(soundEnabled: v),
                          ),
                    );
                    if (v) {
                      unawaited(
                        ref
                            .read(audioServiceProvider)
                            .play(SoundEffect.button, enabled: true),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'Ambient music',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Soft offline background loop'),
                  secondary: const Icon(Icons.music_note_rounded),
                  value: s.musicEnabled,
                  onChanged: (v) {
                    click();
                    unawaited(
                      ref
                          .read(profileProvider.notifier)
                          .updateSettings(
                            (old) => old.copyWith(musicEnabled: v),
                          ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'Haptics',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Gentle tap feedback on moves'),
                  secondary: const Icon(Icons.vibration_rounded),
                  value: s.hapticsEnabled,
                  onChanged: (v) {
                    unawaited(
                      ref
                          .read(profileProvider.notifier)
                          .updateSettings(
                            (old) => old.copyWith(hapticsEnabled: v),
                          ),
                    );
                    ref.read(hapticsServiceProvider).light(enabled: v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'Color-blind patterns',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Adds distinct symbols on every tile'),
                  secondary: const Icon(Icons.pattern_rounded),
                  value: s.colorBlindPatterns,
                  onChanged: (v) {
                    click();
                    unawaited(
                      ref
                          .read(profileProvider.notifier)
                          .updateSettings(
                            (old) => old.copyWith(colorBlindPatterns: v),
                          ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Purchases',
              children: [
                ListTile(
                  leading: Icon(
                    profile.adsRemoved
                        ? Icons.check_circle_rounded
                        : Icons.block_rounded,
                    color: profile.adsRemoved
                        ? GridPopColors.accentMint
                        : GridPopColors.primary,
                  ),
                  title: Text(
                    profile.adsRemoved ? 'Ads removed' : 'Remove ads',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    profile.adsRemoved
                        ? 'Thank you! Revives now require no ad.'
                        : 'One-time purchase (${purchases.removeAdsDisplayPrice}). No banners or interstitials.',
                  ),
                  trailing: profile.adsRemoved
                      ? null
                      : FilledButton(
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
                                      ? 'Ads removed! Enjoy ad-free play.'
                                      : 'Purchase cancelled.',
                                ),
                              ),
                            );
                          },
                          child: Text(purchases.removeAdsDisplayPrice),
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text(
                    'Restore purchases',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Re-check previous Remove ads purchase'),
                  onTap: () async {
                    click();
                    final restored = await ref
                        .read(profileProvider.notifier)
                        .restorePurchases();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          restored
                              ? 'Purchase restored! Ads remain removed.'
                              : 'No previous purchase found on this device.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Privacy & Fairness',
              children: [
                SwitchListTile(
                  title: const Text(
                    'Personalized ads consent',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Off by default (DPDP & UMP privacy-ready).',
                  ),
                  secondary: const Icon(Icons.privacy_tip_outlined),
                  value: consent.personalizedAdsAllowed,
                  onChanged: (v) {
                    click();
                    unawaited(
                      ref.read(consentProvider.notifier).setPersonalizedAds(v),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.verified_user_rounded,
                    color: GridPopColors.accentMint,
                  ),
                  title: const Text(
                    'Published fairness rule',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('How GridPop deals pieces & limits ads'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    click();
                    unawaited(showFairnessDialog(context));
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.school_rounded),
                  title: const Text(
                    'Replay 3-move tutorial',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    click();
                    await ref
                        .read(gameControllerProvider.notifier)
                        .startNewRun(forceTutorial: true);
                    if (!context.mounted) return;
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const GameScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'GridPop v0.1 • Works 100% offline',
                style: TextStyle(
                  fontSize: 12.5,
                  color: GridPopColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: GridPopColors.inkMuted,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: children),
        ),
      ],
    );
  }
}
