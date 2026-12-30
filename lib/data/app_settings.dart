import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/game_audio.dart';

/// Round difficulty. Each level scales the number and speed of rooftop
/// hazards in the playing zone.
enum Difficulty {
  easy('Easy', hazardSpeed: 56, extraHazards: 0, chipLabel: 'Easy'),
  normal('Normal', hazardSpeed: 82, extraHazards: 1, chipLabel: 'Normal'),
  hard('Hard', hazardSpeed: 108, extraHazards: 2, chipLabel: 'Hard');

  const Difficulty(
    this.label, {
    required this.hazardSpeed,
    required this.extraHazards,
    required this.chipLabel,
  });

  /// Human-readable name shown in the segmented control.
  final String label;

  /// Base patrol speed of hazards in logical pixels per second.
  final double hazardSpeed;

  /// How many hazards are added on top of the cat + guard pair.
  final int extraHazards;

  final String chipLabel;

  static Difficulty fromName(String? name) {
    return Difficulty.values.firstWhere(
      (d) => d.name == name,
      orElse: () => Difficulty.normal,
    );
  }
}

/// Persistent player profile: best score and game preferences.
///
/// A fresh install starts with a best score of 120 (matching the design's
/// "Best: 120" chip), sound/music/tutorial on and vibration off.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    _load();
    _syncAudio();
  }

  static const int initialBestScore = 120;

  static const String bestScoreKey = 'best_score';
  static const String soundKey = 'sound_enabled';
  static const String musicKey = 'music_enabled';
  static const String vibrationKey = 'vibration_enabled';
  static const String difficultyKey = 'difficulty';
  static const String tutorialKey = 'show_tutorial';

  final SharedPreferences _prefs;

  int _bestScore = initialBestScore;
  bool _sound = true;
  bool _music = true;
  bool _vibration = false;
  Difficulty _difficulty = Difficulty.normal;
  bool _showTutorial = true;

  int get bestScore => _bestScore;
  bool get sound => _sound;
  bool get music => _music;
  bool get vibration => _vibration;
  Difficulty get difficulty => _difficulty;
  bool get showTutorial => _showTutorial;

  void _load() {
    _bestScore = _prefs.getInt(bestScoreKey) ?? initialBestScore;
    _sound = _prefs.getBool(soundKey) ?? true;
    _music = _prefs.getBool(musicKey) ?? true;
    _vibration = _prefs.getBool(vibrationKey) ?? false;
    _difficulty = Difficulty.fromName(_prefs.getString(difficultyKey));
    _showTutorial = _prefs.getBool(tutorialKey) ?? true;
  }

  void setSound(bool value) {
    _setBool(soundKey, value, (v) => _sound = v, _sound);
    _syncAudio();
  }

  void setMusic(bool value) {
    _setBool(musicKey, value, (v) => _music = v, _music);
    _syncAudio();
  }

  void setVibration(bool value) {
    _setBool(vibrationKey, value, (v) => _vibration = v, _vibration);
    _syncAudio();
    if (value) GameAudio.instance.haptic(GameHaptic.selection);
  }

  void setShowTutorial(bool value) =>
      _setBool(tutorialKey, value, (v) => _showTutorial = v, _showTutorial);

  /// Keeps the audio service in sync with the stored preferences.
  void _syncAudio() {
    GameAudio.instance.configure(
      sound: _sound,
      music: _music,
      vibration: _vibration,
    );
  }

  void setDifficulty(Difficulty value) {
    if (_difficulty == value) return;
    _difficulty = value;
    notifyListeners();
    _prefs.setString(difficultyKey, value.name);
  }

  /// Raises the stored best score; lower or equal scores are ignored.
  void recordScore(int score) {
    if (score <= _bestScore) return;
    _bestScore = score;
    notifyListeners();
    _prefs.setInt(bestScoreKey, score);
  }

  /// Clears the saved best score (confirmed from the settings screen).
  void resetBestScore() {
    _bestScore = 0;
    notifyListeners();
    _prefs.setInt(bestScoreKey, 0);
  }

  void _setBool(
    String key,
    bool value,
    void Function(bool) assign,
    bool current,
  ) {
    if (current == value) return;
    assign(value);
    notifyListeners();
    _prefs.setBool(key, value);
  }
}

/// Makes [AppSettings] available to the widget tree and rebuilds dependants
/// whenever the profile changes (for example after a best-score reset).
class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope not found in the widget tree');
    return scope!.notifier!;
  }

  /// Reads the settings without subscribing to changes.
  static AppSettings read(BuildContext context) {
    final scope =
        context.getInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope not found in the widget tree');
    return scope!.notifier!;
  }
}
