import 'package:audioplayers/audioplayers.dart';

/// Discrete original sound effects synthesized locally as lightweight WAV files.
enum SoundEffect {
  pickup('audio/pickup.wav'),
  place('audio/place.wav'),
  clear('audio/clear.wav'),
  combo('audio/combo.wav'),
  boardClear('audio/board_clear.wav'),
  invalid('audio/invalid.wav'),
  gameOver('audio/game_over.wav'),
  revive('audio/revive.wav'),
  button('audio/button.wav'),
  bestScore('audio/best_score.wav');

  const SoundEffect(this.assetPath);
  final String assetPath;
}

/// Audio service interface for SFX and optional gentle ambient music loop.
abstract interface class AudioService {
  Future<void> init();
  Future<void> play(SoundEffect effect, {required bool enabled});
  Future<void> setMusicEnabled(bool enabled);
  Future<void> dispose();
}

/// Lightweight offline audio engine using pre-generated WAV assets.
class OfflineAudioService implements AudioService {
  final Map<SoundEffect, AudioPlayer> _players = {};
  AudioPlayer? _musicPlayer;
  bool _initialized = false;
  bool _musicActive = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {
      // Safe no-op on unsupported test platforms.
    }
  }

  @override
  Future<void> play(SoundEffect effect, {required bool enabled}) async {
    if (!enabled) return;
    try {
      final player = _players.putIfAbsent(effect, () {
        final p = AudioPlayer();
        p.setReleaseMode(ReleaseMode.stop);
        return p;
      });
      await player.stop();
      await player.play(AssetSource(effect.assetPath), volume: 0.75);
    } catch (_) {
      // Audio playback must never crash gameplay.
    }
  }

  @override
  Future<void> setMusicEnabled(bool enabled) async {
    if (enabled == _musicActive) return;
    _musicActive = enabled;
    try {
      if (enabled) {
        final music = _musicPlayer ??= AudioPlayer();
        await music.setReleaseMode(ReleaseMode.loop);
        await music.play(AssetSource('audio/ambient_loop.wav'), volume: 0.16);
      } else {
        await _musicPlayer?.stop();
      }
    } catch (_) {
      // Ignore audio backend errors on headless/unsupported environments.
    }
  }

  @override
  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    await _musicPlayer?.dispose();
    _musicPlayer = null;
  }
}

class SilentAudioService implements AudioService {
  @override
  Future<void> init() async {}

  @override
  Future<void> play(SoundEffect effect, {required bool enabled}) async {}

  @override
  Future<void> setMusicEnabled(bool enabled) async {}

  @override
  Future<void> dispose() async {}
}
