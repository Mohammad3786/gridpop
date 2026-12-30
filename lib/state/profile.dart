/// Player preferences persisted locally on device.
class GameSettings {
  const GameSettings({
    this.soundEnabled = true,
    this.musicEnabled = false,
    this.hapticsEnabled = true,
    this.colorBlindPatterns = false,
    this.tutorialCompleted = false,
  });

  factory GameSettings.fromJson(Map<String, dynamic> json) => GameSettings(
    soundEnabled: (json['soundEnabled'] as bool?) ?? true,
    musicEnabled: (json['musicEnabled'] as bool?) ?? false,
    hapticsEnabled: (json['hapticsEnabled'] as bool?) ?? true,
    colorBlindPatterns: (json['colorBlindPatterns'] as bool?) ?? false,
    tutorialCompleted: (json['tutorialCompleted'] as bool?) ?? false,
  );

  final bool soundEnabled;
  final bool musicEnabled;
  final bool hapticsEnabled;
  final bool colorBlindPatterns;
  final bool tutorialCompleted;

  GameSettings copyWith({
    bool? soundEnabled,
    bool? musicEnabled,
    bool? hapticsEnabled,
    bool? colorBlindPatterns,
    bool? tutorialCompleted,
  }) => GameSettings(
    soundEnabled: soundEnabled ?? this.soundEnabled,
    musicEnabled: musicEnabled ?? this.musicEnabled,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    colorBlindPatterns: colorBlindPatterns ?? this.colorBlindPatterns,
    tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
  );

  Map<String, dynamic> toJson() => {
    'soundEnabled': soundEnabled,
    'musicEnabled': musicEnabled,
    'hapticsEnabled': hapticsEnabled,
    'colorBlindPatterns': colorBlindPatterns,
    'tutorialCompleted': tutorialCompleted,
  };
}

/// Player profile matching PRD section 3.3 data model with schema versioning.
class PlayerProfile {
  const PlayerProfile({
    this.bestScore = 0,
    this.gamesPlayed = 0,
    this.adsRemoved = false,
    this.settings = const GameSettings(),
    this.schemaVersion = currentSchemaVersion,
  });

  factory PlayerProfile.fromJson(Map<String, dynamic> json) {
    final rawSettings = json['settings'];
    return PlayerProfile(
      bestScore: (json['bestScore'] as int?) ?? 0,
      gamesPlayed: (json['gamesPlayed'] as int?) ?? 0,
      adsRemoved: (json['adsRemoved'] as bool?) ?? false,
      settings: rawSettings is Map<String, dynamic>
          ? GameSettings.fromJson(rawSettings)
          : const GameSettings(),
      schemaVersion: currentSchemaVersion,
    );
  }

  static const int currentSchemaVersion = 1;

  final int bestScore;
  final int gamesPlayed;
  final bool adsRemoved;
  final GameSettings settings;
  final int schemaVersion;

  PlayerProfile copyWith({
    int? bestScore,
    int? gamesPlayed,
    bool? adsRemoved,
    GameSettings? settings,
  }) => PlayerProfile(
    bestScore: bestScore ?? this.bestScore,
    gamesPlayed: gamesPlayed ?? this.gamesPlayed,
    adsRemoved: adsRemoved ?? this.adsRemoved,
    settings: settings ?? this.settings,
    schemaVersion: currentSchemaVersion,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': currentSchemaVersion,
    'bestScore': bestScore,
    'gamesPlayed': gamesPlayed,
    'adsRemoved': adsRemoved,
    'settings': settings.toJson(),
  };
}
