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
  });
}
