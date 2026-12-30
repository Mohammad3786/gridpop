import 'package:flutter/foundation.dart';

/// Recorded analytics event matching PRD section 3.6 event names.
class AnalyticsEvent {
  const AnalyticsEvent({
    required this.name,
    required this.parameters,
    required this.timestamp,
  });

  final String name;
  final Map<String, Object> parameters;
  final DateTime timestamp;
}

/// Analytics abstraction ready for Firebase Analytics drop-in.
abstract interface class AnalyticsService {
  void logTutorialComplete({required bool skipped});
  void logRunStart({required int seed, required bool resumed});
  void logRunEnd({
    required int score,
    required int moves,
    required int durationSeconds,
    required int linesCleared,
  });
  void logLinesCleared({
    required int count,
    required int combo,
    required bool boardClear,
  });
  void logReviveOffered({required int score});
  void logReviveUsed({required int score, required bool withoutAd});
  void logAdShown({required String format, required String placement});
  void logPurchaseCompleted({
    required String productId,
    required String source,
  });
}

/// Offline-safe local analytics collector (never sends data off device in v1).
class LocalAnalyticsService implements AnalyticsService {
  final List<AnalyticsEvent> events = [];

  void _record(String name, [Map<String, Object> params = const {}]) {
    final event = AnalyticsEvent(
      name: name,
      parameters: Map<String, Object>.unmodifiable(params),
      timestamp: DateTime.now().toUtc(),
    );
    events.add(event);
    if (events.length > 200) {
      events.removeAt(0);
    }
    if (kDebugMode) {
      debugPrint('[Analytics] $name $params');
    }
  }

  @override
  void logTutorialComplete({required bool skipped}) =>
      _record('tutorial_complete', {'skipped': skipped});

  @override
  void logRunStart({required int seed, required bool resumed}) =>
      _record('run_start', {'seed': seed, 'resumed': resumed});

  @override
  void logRunEnd({
    required int score,
    required int moves,
    required int durationSeconds,
    required int linesCleared,
  }) => _record('run_end', {
    'score': score,
    'moves': moves,
    'duration': durationSeconds,
    'lines_cleared': linesCleared,
  });

  @override
  void logLinesCleared({
    required int count,
    required int combo,
    required bool boardClear,
  }) => _record('lines_cleared', {
    'count': count,
    'combo': combo,
    'board_clear': boardClear,
  });

  @override
  void logReviveOffered({required int score}) =>
      _record('revive_offered', {'score': score});

  @override
  void logReviveUsed({required int score, required bool withoutAd}) =>
      _record('revive_used', {'score': score, 'without_ad': withoutAd});

  @override
  void logAdShown({required String format, required String placement}) =>
      _record('ad_shown', {'format': format, 'placement': placement});

  @override
  void logPurchaseCompleted({
    required String productId,
    required String source,
  }) => _record('purchase_completed', {
    'product_id': productId,
    'source': source,
  });
}
