import 'package:flutter/material.dart';

/// Original warm-ceramic / sunlit-tile palette for GridPop.
/// High contrast for daylight readability on budget phones.
class GridPopColors {
  GridPopColors._();

  // Surfaces
  static const Color background = Color(0xFFF6F1E7);
  static const Color backgroundAccent = Color(0xFFEDE4D3);
  static const Color surfaceCard = Color(0xFFFFFCF6);
  static const Color boardFrame = Color(0xFFDFD6C3);
  static const Color boardInner = Color(0xFFCDC2AB);
  static const Color cellEmpty = Color(0xFFE7DFCF);
  static const Color cellEmptyHighlight = Color(0xFFF1E9DA);

  // Typography & accents
  static const Color ink = Color(0xFF1F2430);
  static const Color inkMuted = Color(0xFF666C7A);
  static const Color primary = Color(0xFF3E5CE6);
  static const Color primaryDark = Color(0xFF2841B5);
  static const Color accentGold = Color(0xFFF59E0B);
  static const Color accentMint = Color(0xFF10B981);
  static const Color accentCoral = Color(0xFFF43F5E);
  static const Color clearGlow = Color(0xFFFFD166);
  static const Color validGhost = Color(0xFF10B981);
  static const Color invalidGhost = Color(0xFFEF4444);

  /// 8 vibrant matte-tile block base colors (paired with geometric patterns
  /// when color-blind accessibility mode is enabled).
  static const List<Color> blockBase = [
    Color(0xFFF59E0B), // 0: Warm Amber
    Color(0xFF0EA5E9), // 1: Sky Cerulean
    Color(0xFF14B8A6), // 2: Mint Teal
    Color(0xFF6366F1), // 3: Indigo Iris
    Color(0xFFF43F5E), // 4: Coral Berry
    Color(0xFF22C55E), // 5: Emerald Leaf
    Color(0xFFF97316), // 6: Sunset Tangerine
    Color(0xFFA855F7), // 7: Plum Magenta
  ];

  static const List<Color> blockLight = [
    Color(0xFFFCD34D),
    Color(0xFF7DD3FC),
    Color(0xFF5EEAD4),
    Color(0xFFA5B4FC),
    Color(0xFFFDA4AF),
    Color(0xFF86EFAC),
    Color(0xFFFDBA74),
    Color(0xFFD8B4FE),
  ];

  static const List<Color> blockDark = [
    Color(0xFFB45309),
    Color(0xFF0369A1),
    Color(0xFF0F766E),
    Color(0xFF4338CA),
    Color(0xFFBE123C),
    Color(0xFF15803D),
    Color(0xFFC2410C),
    Color(0xFF7E22CE),
  ];

  static Color baseAt(int index) => blockBase[index % blockBase.length];
  static Color lightAt(int index) => blockLight[index % blockLight.length];
  static Color darkAt(int index) => blockDark[index % blockDark.length];
}

class GridPopTheme {
  GridPopTheme._();

  static ThemeData build() {
    const scheme = ColorScheme.light(
      primary: GridPopColors.primary,
      secondary: GridPopColors.accentGold,
      surface: GridPopColors.surfaceCard,
      onSurface: GridPopColors.ink,
      error: GridPopColors.accentCoral,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: GridPopColors.background,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: GridPopColors.ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: GridPopColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GridPopColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(120, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: GridPopColors.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: GridPopColors.boardFrame, width: 1.5),
        ),
      ),
    );
  }
}
