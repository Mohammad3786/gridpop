import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'theme/gridpop_theme.dart';

/// Root GridPop application widget.
class GridPopApp extends StatelessWidget {
  const GridPopApp({super.key, this.home});

  /// Optional override for widget tests.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GridPop',
      debugShowCheckedModeBanner: false,
      theme: GridPopTheme.build(),
      home: home ?? const SplashScreen(),
    );
  }
}
