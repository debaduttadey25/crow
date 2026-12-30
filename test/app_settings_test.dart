import 'package:crows_cache/data/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppSettings> freshSettings() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(prefs);
  }

  group('AppSettings', () {
    test('starts with the design defaults', () async {
      final settings = await freshSettings();

      expect(settings.bestScore, 120);
      expect(settings.sound, isTrue);
      expect(settings.music, isTrue);
      expect(settings.vibration, isFalse);
      expect(settings.difficulty, Difficulty.normal);
      expect(settings.showTutorial, isTrue);
    });

    test('persists toggles and difficulty', () async {
      final settings = await freshSettings();

      settings.setSound(false);
      settings.setMusic(false);
      settings.setVibration(true);
      settings.setShowTutorial(false);
      settings.setDifficulty(Difficulty.hard);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppSettings.soundKey), isFalse);
      expect(prefs.getBool(AppSettings.musicKey), isFalse);
      expect(prefs.getBool(AppSettings.vibrationKey), isTrue);
      expect(prefs.getBool(AppSettings.tutorialKey), isFalse);
      expect(prefs.getString(AppSettings.difficultyKey), 'hard');

      final reloaded = AppSettings(prefs);
      expect(reloaded.sound, isFalse);
      expect(reloaded.music, isFalse);
      expect(reloaded.vibration, isTrue);
      expect(reloaded.showTutorial, isFalse);
      expect(reloaded.difficulty, Difficulty.hard);
    });

    test('unknown difficulty names fall back to Normal', () {
      expect(Difficulty.fromName(null), Difficulty.normal);
      expect(Difficulty.fromName('nightmare'), Difficulty.normal);
      expect(Difficulty.fromName('easy'), Difficulty.easy);
    });

    test('recordScore only raises the best score', () async {
      final settings = await freshSettings();
      var notifications = 0;
      settings.addListener(() => notifications++);

      settings.recordScore(40);
      expect(settings.bestScore, 120);
      expect(notifications, 0);

      settings.recordScore(150);
      expect(settings.bestScore, 150);
      expect(notifications, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppSettings.bestScoreKey), 150);
    });

    test('resetBestScore clears the stored value', () async {
      final settings = await freshSettings();

      settings.resetBestScore();
      expect(settings.bestScore, 0);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppSettings.bestScoreKey), 0);
    });

    test('tracks per-difficulty, marathon and daily bests separately', () async {
      final settings = await freshSettings();
      expect(settings.bestForDifficulty(Difficulty.normal), 120);
      expect(settings.bestForDifficulty(Difficulty.easy), 0);
      expect(settings.bestFor(GameMode.classic, Difficulty.normal), 120);

      settings.recordScore(90, difficulty: Difficulty.hard);
      expect(settings.bestForDifficulty(Difficulty.hard), 90);
      expect(settings.bestForDifficulty(Difficulty.easy), 0);
      expect(settings.bestScore, 120);

      settings.recordScore(200, difficulty: Difficulty.hard);
      expect(settings.bestScore, 200);
      expect(settings.bestFor(GameMode.classic, Difficulty.hard), 200);

      settings.recordScore(75, mode: GameMode.marathon);
      expect(settings.marathonBest, 75);
      expect(settings.bestFor(GameMode.marathon, Difficulty.normal), 75);

      final day = DateTime(2026, 12, 30);
      settings.recordScore(55, mode: GameMode.daily, dailyDate: day);
      expect(settings.dailyBest(day), 55);
      expect(settings.dailyBest(DateTime(2026, 12, 31)), 0);
      expect(settings.bestFor(GameMode.daily, Difficulty.normal, date: day), 55);

      // Everything survives a reload from SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      final reloaded = AppSettings(prefs);
      expect(reloaded.bestForDifficulty(Difficulty.hard), 200);
      expect(reloaded.marathonBest, 75);
      expect(reloaded.dailyBest(day), 55);

      reloaded.resetBestScore();
      expect(reloaded.bestScore, 0);
      expect(reloaded.bestForDifficulty(Difficulty.hard), 0);
      expect(reloaded.bestForDifficulty(Difficulty.normal), 0);
      expect(reloaded.marathonBest, 0);
      expect(reloaded.dailyBest(day), 0);
    });

    test('mode choice persists', () async {
      final settings = await freshSettings();
      expect(settings.mode, GameMode.classic);

      settings.setMode(GameMode.marathon);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppSettings.modeKey), 'marathon');
      expect(AppSettings(prefs).mode, GameMode.marathon);
      expect(GameMode.fromName('nightmare'), GameMode.classic);
    });

    test('recordRound updates lifetime stats and awards feathers', () async {
      final settings = await freshSettings();
      settings.recordRound(
        const GameRoundSummary(
          score: 250,
          difficulty: Difficulty.normal,
          mode: GameMode.classic,
          bankedItems: 9,
          droppedItems: 2,
          stolenItems: 11,
          banksMade: 3,
          bestBank: 100,
          bestStreak: 3,
          hazardsHit: 1,
          powerUpsCollected: 2,
        ),
      );
      expect(settings.roundsPlayed, 1);
      expect(settings.totalBanked, 9);
      expect(settings.totalShinies, 11);
      expect(settings.totalDropped, 2);
      expect(settings.bestStreakEver, 3);
      expect(settings.feathers, 25);

      // Daily rounds pay a +5 feather bonus.
      settings.recordRound(
        const GameRoundSummary(
          score: 100,
          difficulty: Difficulty.normal,
          mode: GameMode.daily,
          dailyModifier: DailyModifier.goldRush,
          bankedItems: 4,
          droppedItems: 0,
          stolenItems: 4,
          banksMade: 2,
          bestBank: 60,
          bestStreak: 2,
          hazardsHit: 0,
          powerUpsCollected: 1,
        ),
      );
      expect(settings.feathers, 25 + 10 + 5);
      expect(settings.roundsPlayed, 2);
      expect(settings.bestStreakEver, 3);

      final prefs = await SharedPreferences.getInstance();
      final reloaded = AppSettings(prefs);
      expect(reloaded.feathers, 40);
      expect(reloaded.roundsPlayed, 2);
      expect(reloaded.totalBanked, 13);

      // Resetting scores also clears lifetime stats (cosmetics are kept).
      reloaded.resetBestScore();
      expect(reloaded.roundsPlayed, 0);
      expect(reloaded.totalBanked, 0);
      expect(reloaded.bestStreakEver, 0);
      expect(reloaded.feathers, 40);
    });

    test('cosmetics can be unlocked with feathers and equipped', () async {
      final settings = await freshSettings();
      settings.recordRound(
        const GameRoundSummary(
          score: 610,
          difficulty: Difficulty.normal,
          mode: GameMode.classic,
          bankedItems: 20,
          droppedItems: 0,
          stolenItems: 20,
          banksMade: 7,
          bestBank: 100,
          bestStreak: 5,
          hazardsHit: 0,
          powerUpsCollected: 0,
        ),
      );
      expect(settings.feathers, 61);

      // Ember costs 60; Frost (80) is still too expensive.
      expect(settings.unlockedSkins.contains(CrowSkin.ember), isFalse);
      expect(settings.unlockSkin(CrowSkin.ember), isTrue);
      expect(settings.feathers, 1);
      expect(settings.unlockedSkins.contains(CrowSkin.ember), isTrue);
      expect(settings.unlockSkin(CrowSkin.frost), isFalse);
      expect(settings.unlockedSkins.contains(CrowSkin.frost), isFalse);

      settings.equipSkin(CrowSkin.ember);
      expect(settings.skin, CrowSkin.ember);
      // Cannot equip a locked skin.
      settings.equipSkin(CrowSkin.royal);
      expect(settings.skin, CrowSkin.ember);

      // Default nest is free; locked ones cannot be unlocked with 1 feather.
      expect(settings.unlockedNests.contains(NestStyle.moss), isFalse);
      expect(settings.unlockNest(NestStyle.moss), isFalse);
      settings.equipNest(NestStyle.twig);
      expect(settings.nest, NestStyle.twig);

      final prefs = await SharedPreferences.getInstance();
      final reloaded = AppSettings(prefs);
      expect(reloaded.feathers, 1);
      expect(reloaded.skin, CrowSkin.ember);
      expect(reloaded.unlockedSkins.contains(CrowSkin.ember), isTrue);
    });
  });
}
