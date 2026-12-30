import 'board.dart';
import 'piece.dart';
import 'piece_catalog.dart';

/// Complete serializable snapshot of an active or finished Classic run.
class GameState {
  GameState({
    required this.board,
    required List<Piece?> tray,
    required this.score,
    required this.combo,
    required this.movesSinceClear,
    required this.reviveUsed,
    required this.seed,
    required this.rngState,
    this.movesMade = 0,
    this.linesClearedTotal = 0,
    this.maxCombo = 0,
    this.elapsedMs = 0,
    this.isGameOver = false,
    this.schemaVersion = currentSchemaVersion,
  }) : assert(tray.length == 3, 'tray must always have exactly 3 slots'),
       tray = List<Piece?>.unmodifiable(tray);

  /// Deserializes a saved [GameState], migrating older schema versions if needed.
  factory GameState.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as int?) ?? 1;
    final board = Board.fromJson(json['board'] as Map<String, dynamic>);
    final rawTray = json['tray'] as List<dynamic>;
    final tray = rawTray
        .map<Piece?>((entry) {
          if (entry == null) return null;
          if (entry is String) return PieceCatalog.byId(entry);
          final map = entry as Map<String, dynamic>;
          return PieceCatalog.byId(map['id'] as String);
        })
        .toList(growable: false);

    // Schema v1 -> v2 migration fills in optional run stats cleanly.
    return GameState(
      board: board,
      tray: tray,
      score: (json['score'] as int?) ?? 0,
      combo: (json['combo'] as int?) ?? 0,
      movesSinceClear: (json['movesSinceClear'] as int?) ?? 0,
      reviveUsed: (json['reviveUsed'] as bool?) ?? false,
      seed: (json['seed'] as int?) ?? 0,
      rngState: (json['rngState'] as int?) ?? 0,
      movesMade: version >= 2 ? ((json['movesMade'] as int?) ?? 0) : 0,
      linesClearedTotal: version >= 2
          ? ((json['linesClearedTotal'] as int?) ?? 0)
          : 0,
      maxCombo: version >= 2 ? ((json['maxCombo'] as int?) ?? 0) : 0,
      elapsedMs: version >= 2 ? ((json['elapsedMs'] as int?) ?? 0) : 0,
      isGameOver: (json['isGameOver'] as bool?) ?? false,
      schemaVersion: currentSchemaVersion,
    );
  }

  /// Current save format schema version.
  static const int currentSchemaVersion = 2;

  final Board board;
  final List<Piece?> tray;
  final int score;
  final int combo;
  final int movesSinceClear;
  final bool reviveUsed;
  final int seed;
  final int rngState;
  final int movesMade;
  final int linesClearedTotal;
  final int maxCombo;
  final int elapsedMs;
  final bool isGameOver;
  final int schemaVersion;

  bool get isTrayEmpty => tray.every((p) => p == null);

  bool get canRevive => isGameOver && !reviveUsed;

  int get remainingPieceCount => tray.where((p) => p != null).length;

  GameState copyWith({
    Board? board,
    List<Piece?>? tray,
    int? score,
    int? combo,
    int? movesSinceClear,
    bool? reviveUsed,
    int? seed,
    int? rngState,
    int? movesMade,
    int? linesClearedTotal,
    int? maxCombo,
    int? elapsedMs,
    bool? isGameOver,
  }) => GameState(
    board: board ?? this.board,
    tray: tray ?? this.tray,
    score: score ?? this.score,
    combo: combo ?? this.combo,
    movesSinceClear: movesSinceClear ?? this.movesSinceClear,
    reviveUsed: reviveUsed ?? this.reviveUsed,
    seed: seed ?? this.seed,
    rngState: rngState ?? this.rngState,
    movesMade: movesMade ?? this.movesMade,
    linesClearedTotal: linesClearedTotal ?? this.linesClearedTotal,
    maxCombo: maxCombo ?? this.maxCombo,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    isGameOver: isGameOver ?? this.isGameOver,
    schemaVersion: currentSchemaVersion,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': currentSchemaVersion,
    'board': board.toJson(),
    'tray': [for (final p in tray) p?.id],
    'score': score,
    'combo': combo,
    'movesSinceClear': movesSinceClear,
    'reviveUsed': reviveUsed,
    'seed': seed,
    'rngState': rngState,
    'movesMade': movesMade,
    'linesClearedTotal': linesClearedTotal,
    'maxCombo': maxCombo,
    'elapsedMs': elapsedMs,
    'isGameOver': isGameOver,
  };
}
