import 'package:flutter/services.dart';

/// Tactile haptics abstraction honoring the player's haptics toggle.
abstract interface class HapticsService {
  void light({required bool enabled});
  void medium({required bool enabled});
  void heavy({required bool enabled});
  void selection({required bool enabled});
}

class FlutterHapticsService implements HapticsService {
  @override
  void light({required bool enabled}) {
    if (enabled) HapticFeedback.lightImpact();
  }

  @override
  void medium({required bool enabled}) {
    if (enabled) HapticFeedback.mediumImpact();
  }

  @override
  void heavy({required bool enabled}) {
    if (enabled) HapticFeedback.heavyImpact();
  }

  @override
  void selection({required bool enabled}) {
    if (enabled) HapticFeedback.selectionClick();
  }
}

class SilentHapticsService implements HapticsService {
  @override
  void light({required bool enabled}) {}

  @override
  void medium({required bool enabled}) {}

  @override
  void heavy({required bool enabled}) {}

  @override
  void selection({required bool enabled}) {}
}
