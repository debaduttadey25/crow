import 'package:crows_cache/app.dart';
import 'package:crows_cache/data/app_settings.dart';
import 'package:crows_cache/features/game/game_screen.dart';
import 'package:crows_cache/features/game/widgets/joystick_ring.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppSettings> pumpApp(
    WidgetTester tester, {
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs);

    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(CrowsCacheApp(settings: settings));
    await tester.pumpAndSettle();
    return settings;
  }

  /// Pumps through a route transition without waiting for the game ticker.
  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 260));
  }

  group('Landing screen', () {
    testWidgets('shows brand, tagline, actions and best score', (tester) async {
      await pumpApp(tester);

      expect(find.text("Crow's Cache"), findsOneWidget);
      expect(
        find.text("Steal shiny. Bank it. Don't get caught."),
        findsOneWidget,
      );
      expect(find.text('PLAY'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Best: 120'), findsOneWidget);
      expect(find.byKey(const Key('play-btn')), findsOneWidget);
      expect(find.byKey(const Key('settings-btn')), findsOneWidget);
    });

    testWidgets('PLAY opens the Ready screen', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('play-btn')));
      await pumpRoute(tester);

      expect(find.text('Ready?'), findsOneWidget);
      expect(
        find.text('Drag to move. Collect shinies. Return to nest.'),
        findsOneWidget,
      );
      expect(find.text('Tap to start'), findsOneWidget);
      // Never leave the countdown timer pending when the test ends.
      await tester.tap(find.byKey(const Key('ready-card')));
      await pumpRoute(tester);
    });
  });

  group('Settings screen', () {
    testWidgets('toggles, difficulty and two-tap reset update the profile', (
      tester,
    ) async {
      final settings = await pumpApp(tester);

      await tester.tap(find.byKey(const Key('settings-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('Vibration'), findsOneWidget);
      expect(find.text('Difficulty'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);
      expect(find.text('Normal'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Show Tutorial'), findsOneWidget);
      expect(find.text('v1.0'), findsOneWidget);
      expect(find.text('Made with Flutter'), findsOneWidget);

      // Toggles flip and persist immediately.
      await tester.tap(find.text('Sound'));
      await tester.pumpAndSettle();
      expect(settings.sound, isFalse);

      await tester.tap(find.text('Vibration'));
      await tester.pumpAndSettle();
      expect(settings.vibration, isTrue);

      // Difficulty segmented control.
      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();
      expect(settings.difficulty, Difficulty.hard);

      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();
      expect(settings.difficulty, Difficulty.easy);

      // Reset requires two taps before the score is cleared.
      await tester.tap(find.byKey(const Key('reset-score-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Tap again to confirm'), findsOneWidget);
      expect(settings.bestScore, 120);
      expect(find.text('This will permanently reset your best score to 0.'),
          findsOneWidget);

      await tester.tap(find.byKey(const Key('reset-score-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Best Score Reset'), findsOneWidget);
      expect(settings.bestScore, 0);

      // Back on the landing screen the chip reflects the cleared score.
      await tester.tap(find.byKey(const Key('settings-back-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Best: 0'), findsOneWidget);
    });

    testWidgets('switches keep a 48px+ touch target', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('settings-btn')));
      await tester.pumpAndSettle();

      for (final label in ['Sound', 'Music', 'Vibration', 'Show Tutorial']) {
        final row = tester.getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(InkWell),
          ).first,
        );
        expect(row.height, greaterThanOrEqualTo(48), reason: label);
      }
    });
  });

  group('Ready screen', () {
    testWidgets('shows the countdown card and HUD preview', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('play-btn')));
      await pumpRoute(tester);

      expect(find.text('Ready?'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.byKey(const Key('ready-score')), findsOneWidget);
      expect(find.byKey(const Key('ready-carry')), findsOneWidget);
      expect(find.byKey(const Key('ready-timer')), findsOneWidget);

      // Counts down 3 -> 2 -> 1 on its own.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('2'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('1'), findsOneWidget);

      // The next tick starts the round automatically.
      await tester.pump(const Duration(seconds: 1));
      await pumpRoute(tester);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('tapping the card starts the round immediately', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('play-btn')));
      await pumpRoute(tester);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ready-card')));
      await pumpRoute(tester);

      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.byKey(const Key('hud-score')), findsOneWidget);
      expect(find.byKey(const Key('hud-timer')), findsOneWidget);
      expect(find.byKey(const Key('hud-carry')), findsOneWidget);
      expect(find.text('0/3'), findsOneWidget);
    });

    testWidgets('back button cancels the countdown', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('play-btn')));
      await pumpRoute(tester);
      await tester.tap(find.byKey(const Key('ready-back-btn')));
      await tester.pumpAndSettle();

      expect(find.text("Crow's Cache"), findsOneWidget);
      expect(find.text('Ready?'), findsNothing);
    });
  });

  group('Playing zone', () {
    Future<void> startGame(WidgetTester tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('play-btn')));
      await pumpRoute(tester);
      await tester.tap(find.byKey(const Key('ready-card')));
      await pumpRoute(tester);
    }

    testWidgets('HUD shows score, timer and carry with a joystick + pause', (
      tester,
    ) async {
      await startGame(tester);

      expect(find.byKey(const Key('hud-score')), findsOneWidget);
      expect(find.text('60s'), findsOneWidget);
      expect(find.text('0/3'), findsOneWidget);
      expect(find.byType(JoystickRing), findsOneWidget);
      expect(find.byKey(const Key('pause-btn')), findsOneWidget);
      expect(find.byKey(const Key('arena-drag-surface')), findsOneWidget);

      // No extra menus are open while playing.
      expect(find.text('Paused'), findsNothing);
      expect(find.text("Time's up!"), findsNothing);
    });

    testWidgets('dragging the arena steers the crow and lights the joystick', (
      tester,
    ) async {
      await startGame(tester);

      final state = tester.state<GameScreenState>(find.byType(GameScreen));
      final controller = state.controller;
      final start = controller.crowPos;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('arena-drag-surface'))),
      );
      await tester.pump(const Duration(milliseconds: 16));
      // Drag toward the upper-left.
      await gesture.moveBy(const Offset(-40, -40));
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(controller.joystickActive, isTrue);
      expect(controller.joystick.dx, lessThan(0));
      expect(controller.joystick.dy, lessThan(0));

      final opacity = tester.widget<AnimatedOpacity>(
        find.byKey(const Key('joystick-opacity')),
      );
      expect(opacity.opacity, 0.95);

      expect(
        controller.crowPos.dx < start.dx || controller.crowPos.dy < start.dy,
        isTrue,
      );

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.joystickActive, isFalse);
      expect(controller.joystick, Offset.zero);
    });

    testWidgets('pause button toggles the paused state without a popup menu', (
      tester,
    ) async {
      await startGame(tester);

      final state = tester.state<GameScreenState>(find.byType(GameScreen));
      final controller = state.controller;

      await tester.tap(find.byKey(const Key('pause-btn')));
      await tester.pump(const Duration(milliseconds: 150));

      expect(controller.isPaused, isTrue);
      expect(find.text('Paused'), findsWidgets);
      expect(find.text('Tap play to resume'), findsOneWidget);

      final clockAtPause = controller.clock;
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.clock, clockAtPause);

      await tester.tap(find.byKey(const Key('pause-btn')));
      await tester.pump(const Duration(milliseconds: 150));
      expect(controller.isPlaying, isTrue);
      expect(find.text('Tap play to resume'), findsNothing);
    });

    testWidgets('timer reaching zero shows the round summary and Home works', (
      tester,
    ) async {
      await startGame(tester);

      final state = tester.state<GameScreenState>(find.byType(GameScreen));
      state.controller.debugSetCarried(2);
      state.controller.debugPlaceCrow(Offset(0.5, 0.185));
      // Bank the two carried shinies at the nest (20 points).
      await tester.pump(const Duration(milliseconds: 20));
      expect(state.controller.score, 20);
      expect(state.controller.carried, 0);

      // Let the timer run out.
      state.controller.debugSetTimeLeft(0.02);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump();

      expect(find.text("Time's up!"), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('final-score'))).data,
        '20',
      );
      expect(find.text('points banked'), findsOneWidget);
      expect(find.text('Best: 120'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home-btn')));
      await tester.pumpAndSettle();

      expect(find.text("Crow's Cache"), findsOneWidget);
      expect(find.byType(GameScreen), findsNothing);
    });
  });
}
