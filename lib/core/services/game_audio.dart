import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Short sound cues used across the app.
enum GameSfx { click, pickup, bank, hit, powerUp, countdown, roundEnd }

/// Haptic pulse strengths.
enum GameHaptic { selection, light, medium, heavy }

/// Central audio + haptics service.
///
/// Flags are kept in sync with [AppSettings] through [configure]. Every plugin
/// call is guarded so the game keeps working (silently) when audio is not
/// available, for example inside widget tests or on a device with no audio
/// output.
class GameAudio {
  GameAudio._();

  static final GameAudio instance = GameAudio._();

  /// Audio playback is skipped under `flutter test` where the native audio
  /// plugins are not registered.
  static final bool _isFlutterTest =
      Platform.environment['FLUTTER_TEST'] == 'true';

  bool soundEnabled = true;
  bool musicEnabled = true;
  bool vibrationEnabled = false;

  static const Map<GameSfx, String> _sfxAssets = {
    GameSfx.click: 'audio/click.wav',
    GameSfx.pickup: 'audio/pickup.wav',
    GameSfx.bank: 'audio/bank.wav',
    GameSfx.hit: 'audio/hit.wav',
    GameSfx.powerUp: 'audio/powerup.wav',
    GameSfx.countdown: 'audio/countdown.wav',
    GameSfx.roundEnd: 'audio/round_end.wav',
  };

  static const int _sfxPoolSize = 3;

  final List<AudioPlayer> _sfxPool = [];
  int _nextPlayer = 0;
  AudioPlayer? _musicPlayer;
  bool _musicPlaying = false;
  bool _musicStarting = false;
  bool _audioUnavailable = false;

  /// Applies the latest user preferences and starts/stops music as needed.
  void configure({
    required bool sound,
    required bool music,
    required bool vibration,
  }) {
    final musicChanged = musicEnabled != music;
    soundEnabled = sound;
    musicEnabled = music;
    vibrationEnabled = vibration;
    if (_isFlutterTest || _audioUnavailable) return;
    if (musicChanged || (music && !_musicPlaying && !_musicStarting)) {
      unawaited(_syncMusic());
    }
  }

  /// Plays a one-shot sound effect if Sound is enabled.
  ///
  /// [pitch] scales the playback rate (e.g. rising pickup blips) and
  /// [volume] scales the cue volume.
  void sfx(GameSfx cue, {double pitch = 1.0, double volume = 1.0}) {
    if (!soundEnabled || _isFlutterTest || _audioUnavailable) return;
    unawaited(_playSfx(cue, pitch, volume));
  }

  /// Fires a haptic pulse if Vibration is enabled.
  void haptic(GameHaptic cue) {
    if (!vibrationEnabled) return;
    final Future<void> pulse;
    switch (cue) {
      case GameHaptic.selection:
        pulse = HapticFeedback.selectionClick();
      case GameHaptic.light:
        pulse = HapticFeedback.lightImpact();
      case GameHaptic.medium:
        pulse = HapticFeedback.mediumImpact();
      case GameHaptic.heavy:
        pulse = HapticFeedback.heavyImpact();
    }
    unawaited(pulse.catchError((Object _) {}));
  }

  Future<void> _playSfx(GameSfx cue, double pitch, double volume) async {
    try {
      if (_sfxPool.isEmpty) {
        for (var i = 0; i < _sfxPoolSize; i++) {
          final player = AudioPlayer();
          await player.setReleaseMode(ReleaseMode.stop);
          _sfxPool.add(player);
        }
      }
      final player = _sfxPool[_nextPlayer];
      _nextPlayer = (_nextPlayer + 1) % _sfxPool.length;
      await player.setPlaybackRate(pitch.clamp(0.5, 2.0));
      await player.play(
        AssetSource(_sfxAssets[cue]!),
        volume: volume.clamp(0.0, 1.0),
      );
    } catch (_) {
      _audioUnavailable = true;
    }
  }

  Future<void> _syncMusic() async {
    if (_audioUnavailable || _isFlutterTest) return;
    try {
      if (musicEnabled) {
        if (_musicPlaying || _musicStarting) return;
        _musicStarting = true;
        final player = _musicPlayer ??= AudioPlayer();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(0.32);
        await player.play(AssetSource('audio/music_loop.wav'));
        _musicPlaying = true;
      } else {
        final player = _musicPlayer;
        if (player != null && _musicPlaying) {
          await player.stop();
        }
        _musicPlaying = false;
      }
    } catch (_) {
      _audioUnavailable = true;
      _musicPlaying = false;
    } finally {
      _musicStarting = false;
    }
  }
}
