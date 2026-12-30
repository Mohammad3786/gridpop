import 'package:flutter/material.dart';

import '../theme/gridpop_theme.dart';

/// Original GridPop brand mark: a playful 2x2 ceramic tile cluster.
class GridPopLogo extends StatelessWidget {
  const GridPopLogo({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tile = (size - 8) / 2;
    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Tile(
                size: tile,
                color: GridPopColors.blockBase[3],
                lip: GridPopColors.blockDark[3],
              ),
              _Tile(
                size: tile,
                color: GridPopColors.blockBase[0],
                lip: GridPopColors.blockDark[0],
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Tile(
                size: tile,
                color: GridPopColors.blockBase[2],
                lip: GridPopColors.blockDark[2],
              ),
              _Tile(
                size: tile,
                color: GridPopColors.blockBase[4],
                lip: GridPopColors.blockDark[4],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.size, required this.color, required this.lip});

  final double size;
  final Color color;
  final Color lip;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.26);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: lip, borderRadius: radius),
      padding: EdgeInsets.only(bottom: size * 0.10),
      child: Container(
        decoration: BoxDecoration(color: color, borderRadius: radius),
        alignment: Alignment.topCenter,
        padding: EdgeInsets.only(
          top: size * 0.12,
          left: size * 0.16,
          right: size * 0.16,
        ),
        child: Container(
          height: size * 0.18,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.34),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}
