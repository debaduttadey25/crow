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

/// The three ways to play a round.
enum GameMode {
  /// Classic 60 second heist.
  classic('Classic', chipLabel: 'Classic'),

  /// Starts with only 20 seconds; every bank adds time to the clock.
  marathon('Marathon', chipLabel: 'Marathon'),

  /// Classic rules plus a date-seeded layout and a rotating daily modifier.
  daily('Daily', chipLabel: 'Daily');

  const GameMode(this.label, {required this.chipLabel});

  final String label;
  final String chipLabel;

  static GameMode fromName(String? name) {
    return GameMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => GameMode.classic,
    );
  }
}

/// Rotating rule twists applied by the Daily Challenge.
enum DailyModifier {
  goldRush(
    label: 'Gold Rush',
    icon: Icons.auto_awesome,
    description: 'Every shiny is worth 50% more.',
  ),
  diamondRain(
    label: 'Diamond Rain',
    icon: Icons.diamond,
    description: 'Diamonds are worth double.',
  ),
  featherFrenzy(
    label: 'Feather Frenzy',
    icon: Icons.bolt,
    description: 'Power-ups appear twice as often.',
  ),
  goldenHour(
    label: 'Golden Hour',
    icon: Icons.wb_sunny,
    description: 'Full loads pay +40 and every bank adds +1s.',
  ),
  clockwork(
    label: 'Clockwork',
    icon: Icons.timer,
    description: 'Every bank adds +2 seconds to the timer.',
  );

  const DailyModifier({
    required this.label,
    required this.icon,
    required this.description,
  });

  final String label;
  final IconData icon;
  final String description;
}

/// The date-seeded layout and modifier for a single day's Daily Challenge.
class DailyChallenge {
  const DailyChallenge({
    required this.date,
    required this.seed,
    required this.modifier,
  });

  final DateTime date;
  final int seed;
  final DailyModifier modifier;

  static DailyChallenge forDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final seed = day.year * 10000 + day.month * 100 + day.day;
    return DailyChallenge(
      date: day,
      seed: seed,
      modifier: DailyModifier.values[seed % DailyModifier.values.length],
    );
  }

  static DailyChallenge today() => forDate(DateTime.now());
}

/// Crow skins that can be unlocked with feathers.
enum CrowSkin {
  classic(
    'Classic',
    0,
    body: Color(0xFF221C4E),
    wing: Color(0xFF5E48A8),
    outline: Color(0xFFF7E8D0),
  ),
  midnight(
    'Midnight',
    40,
    body: Color(0xFF0E1030),
    wing: Color(0xFF2E42A8),
    outline: Color(0xFFD7E4FF),
  ),
  ember(
    'Ember',
    60,
    body: Color(0xFF4A1620),
    wing: Color(0xFFE4572E),
    outline: Color(0xFFFFE2C2),
  ),
  frost(
    'Frost',
    80,
    body: Color(0xFF1E3A52),
    wing: Color(0xFF7AD7F0),
    outline: Color(0xFFEFFBFF),
  ),
  royal(
    'Royal',
    120,
    body: Color(0xFF3A1C5C),
    wing: Color(0xFFFFC857),
    outline: Color(0xFFFFF1C9),
  );

  const CrowSkin(
    this.label,
    this.price, {
    required this.body,
    required this.wing,
    required this.outline,
  });

  final String label;
  final int price;
  final Color body;
  final Color wing;
  final Color outline;

  static CrowSkin fromName(String? name) {
    return CrowSkin.values.firstWhere(
      (s) => s.name == name,
      orElse: () => CrowSkin.classic,
    );
  }
}

/// Nest decorations that can be unlocked with feathers.
enum NestStyle {
  twig(
    'Twig Nest',
    0,
    glow: Color(0xFF2EC4B6),
    ring: Color(0xFF2EC4B6),
    accent: Color(0xFFFFD166),
    twigs: [Color(0xFFD9A15B), Color(0xFFB77A3F), Color(0xFFF0C27B)],
  ),
  moss(
    'Moss Nest',
    50,
    glow: Color(0xFF6BCB77),
    ring: Color(0xFF8FBF5A),
    accent: Color(0xFFD8F3A0),
    twigs: [Color(0xFF5C8A3C), Color(0xFF3F6B2A), Color(0xFF8FBF5A)],
  ),
  sunset(
    'Sunset Nest',
    70,
    glow: Color(0xFFFF7A59),
    ring: Color(0xFFFFB86B),
    accent: Color(0xFFFFD166),
    twigs: [Color(0xFFE4572E), Color(0xFFF4A259), Color(0xFFFFD166)],
  ),
  royal(
    'Royal Nest',
    110,
    glow: Color(0xFFB388FF),
    ring: Color(0xFFD4B8FF),
    accent: Color(0xFFFFD166),
    twigs: [Color(0xFF6A4FB3), Color(0xFFB388FF), Color(0xFFFFD166)],
  );

  const NestStyle(
    this.label,
    this.price, {
    required this.glow,
    required this.ring,
    required this.accent,
    required this.twigs,
  });

  final String label;
  final int price;
  final Color glow;
  final Color ring;
  final Color accent;
  final List<Color> twigs;

  static NestStyle fromName(String? name) {
    return NestStyle.values.firstWhere(
      (s) => s.name == name,
      orElse: () => NestStyle.twig,
    );
  }
}

/// Snapshot handed back when a round ends, used to update lifetime stats,
/// per-mode bests and the feather wallet.
class GameRoundSummary {
  const GameRoundSummary({
    required this.score,
    required this.difficulty,
    required this.mode,
    this.dailyModifier,
    required this.bankedItems,
    required this.droppedItems,
    required this.stolenItems,
    required this.banksMade,
    required this.bestBank,
    required this.bestStreak,
    required this.hazardsHit,
    required this.powerUpsCollected,
  });

  final int score;
  final Difficulty difficulty;
  final GameMode mode;
  final DailyModifier? dailyModifier;
  final int bankedItems;
  final int droppedItems;
  final int stolenItems;
  final int banksMade;
  final int bestBank;
  final int bestStreak;
  final int hazardsHit;
  final int powerUpsCollected;

  /// Feathers awarded for this round: 1 per 10 points, plus a daily bonus.
  int get feathersEarned => score ~/ 10 + (mode == GameMode.daily ? 5 : 0);
}

/// Persistent player profile: best scores, lifetime stats, feather wallet,
/// cosmetics and game preferences.
///
/// A fresh install starts with an overall best score of 120 (matching the
/// design's "Best: 120" chip), sound/music/tutorial on and vibration off.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    _load();
    _syncAudio();
  }

  static const int initialBestScore = 120;

  static const String bestScoreKey = 'best_score';
  static const String bestMarathonKey = 'best_marathon';
  static const String soundKey = 'sound_enabled';
  static const String musicKey = 'music_enabled';
  static const String vibrationKey = 'vibration_enabled';
  static const String difficultyKey = 'difficulty';
  static const String modeKey = 'game_mode';
  static const String tutorialKey = 'show_tutorial';
  static const String feathersKey = 'feathers';
  static const String skinKey = 'crow_skin';
  static const String nestKey = 'nest_style';
  static const String unlockedSkinsKey = 'unlocked_skins';
  static const String unlockedNestsKey = 'unlocked_nests';
  static const String roundsPlayedKey = 'stats_rounds';
  static const String totalBankedKey = 'stats_banked';
  static const String totalShiniesKey = 'stats_shinies';
  static const String bestStreakKey = 'stats_best_streak';
  static const String totalDroppedKey = 'stats_dropped';

  static String bestForDifficultyKey(Difficulty d) => 'best_${d.name}';
  static String dailyBestKey(DateTime date) =>
      'daily_best_${date.year}-${date.month}-${date.day}';

  final SharedPreferences _prefs;

  int _bestScore = initialBestScore;
  final Map<Difficulty, int> _bestByDifficulty = {};
  int _marathonBest = 0;
  final Map<String, int> _dailyBests = {};

  bool _sound = true;
  bool _music = true;
  bool _vibration = false;
  Difficulty _difficulty = Difficulty.normal;
  GameMode _mode = GameMode.classic;
  bool _showTutorial = true;

  // Lifetime stats.
  int _roundsPlayed = 0;
  int _totalBanked = 0;
  int _totalShinies = 0;
  int _bestStreakEver = 0;
  int _totalDropped = 0;

  // Meta progression.
  int _feathers = 0;
  CrowSkin _skin = CrowSkin.classic;
  NestStyle _nest = NestStyle.twig;
  final Set<CrowSkin> _unlockedSkins = {CrowSkin.classic};
  final Set<NestStyle> _unlockedNests = {NestStyle.twig};

  int get bestScore => _bestScore;
  int get marathonBest => _marathonBest;
  bool get sound => _sound;
  bool get music => _music;
  bool get vibration => _vibration;
  Difficulty get difficulty => _difficulty;
  GameMode get mode => _mode;
  bool get showTutorial => _showTutorial;

  int get roundsPlayed => _roundsPlayed;
  int get totalBanked => _totalBanked;
  int get totalShinies => _totalShinies;
  int get bestStreakEver => _bestStreakEver;
  int get totalDropped => _totalDropped;

  int get feathers => _feathers;
  CrowSkin get skin => _skin;
  NestStyle get nest => _nest;
  Set<CrowSkin> get unlockedSkins => Set.unmodifiable(_unlockedSkins);
  Set<NestStyle> get unlockedNests => Set.unmodifiable(_unlockedNests);

  int bestForDifficulty(Difficulty d) => _bestByDifficulty[d] ?? 0;

  int dailyBest(DateTime date) => _dailyBests[dailyBestKey(date)] ?? 0;

  int todayDailyBest() => dailyBest(DateTime.now());

  /// Best score relevant to a specific mode + difficulty combination.
  int bestFor(GameMode mode, Difficulty difficulty, {DateTime? date}) {
    return switch (mode) {
      GameMode.classic => bestForDifficulty(difficulty),
      GameMode.marathon => _marathonBest,
      GameMode.daily => dailyBest(date ?? DateTime.now()),
    };
  }

  void _load() {
    _bestScore = _prefs.getInt(bestScoreKey) ?? initialBestScore;
    for (final d in Difficulty.values) {
      _bestByDifficulty[d] =
          _prefs.getInt(bestForDifficultyKey(d)) ??
          (d == Difficulty.normal ? _bestScore : 0);
    }
    _marathonBest = _prefs.getInt(bestMarathonKey) ?? 0;
    for (final key in _prefs.getKeys()) {
      if (key.startsWith('daily_best_')) {
        _dailyBests[key] = _prefs.getInt(key) ?? 0;
      }
    }

    _sound = _prefs.getBool(soundKey) ?? true;
    _music = _prefs.getBool(musicKey) ?? true;
    _vibration = _prefs.getBool(vibrationKey) ?? false;
    _difficulty = Difficulty.fromName(_prefs.getString(difficultyKey));
    _mode = GameMode.fromName(_prefs.getString(modeKey));
    _showTutorial = _prefs.getBool(tutorialKey) ?? true;

    _roundsPlayed = _prefs.getInt(roundsPlayedKey) ?? 0;
    _totalBanked = _prefs.getInt(totalBankedKey) ?? 0;
    _totalShinies = _prefs.getInt(totalShiniesKey) ?? 0;
    _bestStreakEver = _prefs.getInt(bestStreakKey) ?? 0;
    _totalDropped = _prefs.getInt(totalDroppedKey) ?? 0;

    _feathers = _prefs.getInt(feathersKey) ?? 0;
    _skin = CrowSkin.fromName(_prefs.getString(skinKey));
    _nest = NestStyle.fromName(_prefs.getString(nestKey));
    _unlockedSkins
      ..clear()
      ..add(CrowSkin.classic)
      ..addAll(
        (_prefs.getStringList(unlockedSkinsKey) ?? const [])
            .map(CrowSkin.fromName),
      );
    _unlockedNests
      ..clear()
      ..add(NestStyle.twig)
      ..addAll(
        (_prefs.getStringList(unlockedNestsKey) ?? const [])
            .map(NestStyle.fromName),
      );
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

  void setMode(GameMode value) {
    if (_mode == value) return;
    _mode = value;
    notifyListeners();
    _prefs.setString(modeKey, value.name);
  }

  /// Raises the stored best score; lower or equal scores are ignored.
  ///
  /// Records the overall best (shown on the landing screen) as well as the
  /// best for the specific [mode] / [difficulty] / [dailyDate] combination.
  void recordScore(
    int score, {
    Difficulty? difficulty,
    GameMode? mode,
    DateTime? dailyDate,
  }) {
    final diff = difficulty ?? _difficulty;
    final gameMode = mode ?? GameMode.classic;
    var changed = false;

    if (score > _bestScore) {
      _bestScore = score;
      _prefs.setInt(bestScoreKey, score);
      changed = true;
    }

    switch (gameMode) {
      case GameMode.classic:
        if (score > (_bestByDifficulty[diff] ?? 0)) {
          _bestByDifficulty[diff] = score;
          _prefs.setInt(bestForDifficultyKey(diff), score);
          changed = true;
        }
      case GameMode.marathon:
        if (score > _marathonBest) {
          _marathonBest = score;
          _prefs.setInt(bestMarathonKey, score);
          changed = true;
        }
      case GameMode.daily:
        final key = dailyBestKey(dailyDate ?? DateTime.now());
        if (score > (_dailyBests[key] ?? 0)) {
          _dailyBests[key] = score;
          _prefs.setInt(key, score);
          changed = true;
        }
    }

    if (changed) notifyListeners();
  }

  /// Updates lifetime stats and awards feathers when a round finishes.
  void recordRound(GameRoundSummary summary) {
    _roundsPlayed += 1;
    _totalBanked += summary.bankedItems;
    _totalShinies += summary.stolenItems;
    _totalDropped += summary.droppedItems;
    if (summary.bestStreak > _bestStreakEver) {
      _bestStreakEver = summary.bestStreak;
    }
    _feathers += summary.feathersEarned;

    _prefs.setInt(roundsPlayedKey, _roundsPlayed);
    _prefs.setInt(totalBankedKey, _totalBanked);
    _prefs.setInt(totalShiniesKey, _totalShinies);
    _prefs.setInt(bestStreakKey, _bestStreakEver);
    _prefs.setInt(totalDroppedKey, _totalDropped);
    _prefs.setInt(feathersKey, _feathers);
    notifyListeners();
  }

  /// Unlocks [skin] by spending feathers. Returns true on success.
  bool unlockSkin(CrowSkin skin) {
    if (_unlockedSkins.contains(skin)) return true;
    if (_feathers < skin.price) return false;
    _feathers -= skin.price;
    _unlockedSkins.add(skin);
    _persistCosmetics();
    notifyListeners();
    return true;
  }

  void equipSkin(CrowSkin skin) {
    if (!_unlockedSkins.contains(skin) || _skin == skin) return;
    _skin = skin;
    _prefs.setString(skinKey, skin.name);
    notifyListeners();
  }

  /// Unlocks [style] by spending feathers. Returns true on success.
  bool unlockNest(NestStyle style) {
    if (_unlockedNests.contains(style)) return true;
    if (_feathers < style.price) return false;
    _feathers -= style.price;
    _unlockedNests.add(style);
    _persistCosmetics();
    notifyListeners();
    return true;
  }

  void equipNest(NestStyle style) {
    if (!_unlockedNests.contains(style) || _nest == style) return;
    _nest = style;
    _prefs.setString(nestKey, style.name);
    notifyListeners();
  }

  void _persistCosmetics() {
    _prefs.setInt(feathersKey, _feathers);
    _prefs.setStringList(
      unlockedSkinsKey,
      _unlockedSkins.map((s) => s.name).toList(),
    );
    _prefs.setStringList(
      unlockedNestsKey,
      _unlockedNests.map((s) => s.name).toList(),
    );
  }

  /// Clears the saved best scores, lifetime stats and daily bests
  /// (confirmed from the settings screen). Cosmetics are kept.
  void resetBestScore() {
    _bestScore = 0;
    _prefs.setInt(bestScoreKey, 0);
    for (final d in Difficulty.values) {
      _bestByDifficulty[d] = 0;
      _prefs.setInt(bestForDifficultyKey(d), 0);
    }
    _marathonBest = 0;
    _prefs.setInt(bestMarathonKey, 0);
    _dailyBests.clear();
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('daily_best_')) _prefs.remove(key);
    }

    _roundsPlayed = 0;
    _totalBanked = 0;
    _totalShinies = 0;
    _bestStreakEver = 0;
    _totalDropped = 0;
    _prefs.setInt(roundsPlayedKey, 0);
    _prefs.setInt(totalBankedKey, 0);
    _prefs.setInt(totalShiniesKey, 0);
    _prefs.setInt(bestStreakKey, 0);
    _prefs.setInt(totalDroppedKey, 0);

    notifyListeners();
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
