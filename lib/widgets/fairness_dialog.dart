import 'package:flutter/material.dart';

import '../theme/gridpop_theme.dart';

/// Displays GridPop's published fairness commitment (PRD sections 1 & 2.5).
Future<void> showFairnessDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: GridPopColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: GridPopColors.boardFrame, width: 1.5),
      ),
      title: const Row(
        children: [
          Icon(Icons.verified_user_rounded, color: GridPopColors.accentMint),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Our Fairness Rule',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
          ),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RuleRow(
            icon: Icons.balance_rounded,
            text: 'Piece weights depend only on your score and the current board state — identical for every player.',
          ),
          SizedBox(height: 12),
          _RuleRow(
            icon: Icons.shield_outlined,
            text: 'We never tune difficulty using device price, location, spending, or ad history.',
          ),
          SizedBox(height: 12),
          _RuleRow(
            icon: Icons.check_circle_outline_rounded,
            text: 'Every new 3-piece tray is guaranteed to include at least one piece that fits.',
          ),
          SizedBox(height: 12),
          _RuleRow(
            icon: Icons.timer_outlined,
            text: 'Zero interstitial ads in your first 3 runs, and at most one every 3 minutes between runs.',
          ),
          SizedBox(height: 12),
          _RuleRow(
            icon: Icons.airplanemode_active_rounded,
            text: 'Classic mode works 100% offline with zero account required.',
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: GridPopColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.38,
              color: GridPopColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
