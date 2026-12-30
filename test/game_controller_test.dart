import 'dart:math' as math;

import 'package:crows_cache/data/app_settings.dart';
import 'package:crows_cache/features/game/game_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  GameController build({
    Difficulty difficulty = Difficulty.normal,
    GameMode mode = GameMode.classic,
    int bestScore = 120,
    void Function(int)? onBestScore,
    void Function(GameRoundSummary)? onRoundFinished,
    DailyChallenge? dailyChallenge,
  }) {
    return GameController(
      difficulty: difficulty,
      mode: mode,
      bestScore: bestScore,
      onBestScore: onBestScore,
      onRoundFinished: onRoundFinished,
      dailyChallenge: dailyChallenge,
      random: math.Random(7),
    );
  }

  DailyChallenge dailyWith(DailyModifier modifier) => DailyChallenge(
    date: DateTime(2026, 12, 30),
    seed: 1,
    modifier: modifier,
  );

  const step = 1 / 60;

  group('GameController', () {
    test('starts a 60 second round with no score and six shinies', () {
      final game = build();

      expect(game.phase, GamePhase.playing);
      expect(game.secondsLeft, 60);
      expect(game.score, 0);
      expect(game.carried, 0);
      expect(game.capacity, 3);
      expect(game.shinies, hasLength(6));
      expect(game.shinies.every((s) => s.active), isTrue);
    });

    test('counts down in whole seconds and finishes the round', () {
      final game = build();
      final scores = <int>[];
      final tracked = GameController(
        difficulty: Difficulty.normal,
        bestScore: 0,
        onBestScore: scores.add,
        random: math.Random(3),
      );

      // 1.2s left rounds up to 2 on the HUD.
      game.debugSetTimeLeft(1.2);
      for (var i = 0; i < 10; i++) {
        game.tick(step);
      }
      expect(game.secondsLeft, 2);
      expect(game.phase, GamePhase.playing);

      for (var i = 0; i < 20; i++) {
        game.tick(step);
      }
      expect(game.secondsLeft, 1);
      expect(game.phase, GamePhase.playing);

      // 0.2s left still reads as 1 second on the HUD...
      for (var i = 0; i < 30; i++) {
        game.tick(step);
      }
      expect(game.secondsLeft, 1);
      expect(game.phase, GamePhase.playing);

      // ...and the round ends as soon as the clock crosses zero.
      for (var i = 0; i < 20; i++) {
        game.tick(step);
      }
      expect(game.secondsLeft, 0);
      expect(game.phase, GamePhase.finished);
      expect(game.isFinished, isTrue);

      // A finished round ignores further ticks.
      final frozenAt = game.elapsed;
      game.tick(step);
      expect(game.elapsed, frozenAt);

      // A zero score does not overwrite an existing best.
      tracked.tick(step);
      tracked.debugSetTimeLeft(0.01);
      tracked.tick(step);
      expect(tracked.phase, GamePhase.finished);
      expect(scores, isEmpty);
    });

    test('difficulty scales the number of hazards', () {
      expect(build(difficulty: Difficulty.easy).hazards, hasLength(2));
      expect(build(difficulty: Difficulty.normal).hazards, hasLength(3));
      expect(build(difficulty: Difficulty.hard).hazards, hasLength(4));
    });

    test('picks up shinies up to the carry capacity', () {
      final game = build();
      final pickup = const Offset(0.60, 0.75);
      game.debugPlaceCrow(pickup);

      for (var i = 0; i < 3; i++) {
        game.debugPlaceShiny(2, pickup);
        game.tick(step);
        expect(game.carried, i + 1);
      }

      expect(game.canPickUp, isFalse);
      game.debugPlaceShiny(2, pickup);
      game.tick(step);
      expect(game.carried, 3);

      // The collected shiny goes on cooldown, then respawns elsewhere.
      game.debugSetCarried(0);
      game.debugPlaceShiny(2, pickup);
      game.tick(step);
      expect(game.shinies[2].active, isFalse);
      expect(game.carried, 1);
      for (var i = 0; i < 100; i++) {
        game.tick(step);
      }
      expect(game.shinies[2].active, isTrue);
    });

    test('banking values full loads and applies combo multipliers', () {
      final reported = <int>[];
      final game = build(bestScore: 20, onBestScore: reported.add);

      // Three coins: 30 base + 20 full-load bonus at x1.0 = 50.
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(3);
      game.tick(step);

      expect(game.carried, 0);
      expect(game.score, 50);
      expect(game.bestScore, 50);
      expect(game.beatBest, isTrue);
      expect(reported, [50]);
      expect(game.bankFlash, greaterThan(0));
      expect(game.sparkles, isNotEmpty);
      expect(game.floaters.first.text, '+50');
      expect(game.streak, 1);
      expect(game.bankedItems, 3);
      expect(game.bestStreak, 1);
      expect(game.bestBank, 50);
      expect(game.banksMade, 1);

      // A second visit inside the cooldown window is ignored.
      game.debugSetCarried(1);
      game.tick(step);
      expect(game.carried, 1);
      expect(game.score, 50);

      // After the cooldown one coin banks with the x1.25 combo:
      // 10 * 1.25 = 12.5 -> 13.
      for (var i = 0; i < 60; i++) {
        game.tick(step);
      }
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(1);
      game.tick(step);
      expect(game.score, 63);
      expect(game.bestScore, 63);
      expect(reported, [50, 63]);
      expect(game.streak, 2);
      expect(game.bestStreak, 2);
      expect(game.bestBank, 50);
    });

    test('shiny kinds are worth coin 10, key 20 and diamond 30', () {
      expect(ShinyKind.coin.points, 10);
      expect(ShinyKind.key.points, 20);
      expect(ShinyKind.diamond.points, 30);

      final game = build();
      // Initial spawns: index 1 is a diamond, index 0 is a key.
      game.debugPlaceCrow(const Offset(0.877, 0.264));
      game.tick(step);
      expect(game.carriedKinds, [ShinyKind.diamond]);
      expect(game.carriedValue, 30);

      game.debugPlaceCrow(const Offset(0.111, 0.268));
      game.tick(step);
      expect(game.carriedKinds, [ShinyKind.diamond, ShinyKind.key]);
      expect(game.carriedValue, 50);
      expect(game.stolenItems, 2);

      // Banking a diamond + key is worth 50 and even the first bank of a
      // full load gets the bonus on top.
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarriedKinds([ShinyKind.diamond, ShinyKind.key]);
      game.tick(step);
      expect(game.score, 50);
    });

    test('a hazard hit resets the combo streak and records dropped loot', () {
      final game = build();

      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(1);
      game.tick(step);
      expect(game.streak, 1);
      expect(game.nextBankMultiplier, 1.25);

      for (var i = 0; i < 60; i++) {
        game.tick(step);
      }

      final hitSpot = const Offset(0.5, 0.45);
      game.debugPlaceCrow(hitSpot);
      game.debugSetCarried(2);
      game.debugPlaceHazard(0, hitSpot);
      game.tick(step);

      expect(game.streak, 0);
      expect(game.nextBankMultiplier, 1.0);
      expect(game.droppedItems, 2);
      expect(game.hazardsHit, 1);
    });

    test('scores below the stored best leave it untouched', () {
      final reported = <int>[];
      final game = build(bestScore: 120, onBestScore: reported.add);

      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(2);
      game.tick(step);

      expect(game.score, 20);
      expect(game.bestScore, 120);
      expect(game.beatBest, isFalse);
      expect(reported, isEmpty);
    });

    test('Golden Feather boosts speed and its shield absorbs one hit', () {
      final boosted = build();
      boosted.debugPlaceCrow(const Offset(0.5, 0.5));
      boosted.debugSpawnPowerUp(
        PowerUpKind.feather,
        const Offset(0.5, 0.5),
      );
      boosted.tick(step);
      expect(boosted.powerUpsCollected, 1);
      expect(boosted.boostTimer, greaterThan(0));
      expect(boosted.shieldActive, isTrue);

      final plain = build();
      plain.debugPlaceCrow(const Offset(0.5, 0.5));
      boosted.setJoystick(const Offset(1, 0), true);
      plain.setJoystick(const Offset(1, 0), true);
      for (var i = 0; i < 15; i++) {
        boosted.tick(step);
        plain.tick(step);
      }
      expect(boosted.crowPos.dx, greaterThan(plain.crowPos.dx + 0.03));

      // The shield absorbs a hazard hit: loot and streak survive.
      boosted.setJoystick(Offset.zero, false);
      boosted.debugSetCarriedKinds([ShinyKind.diamond]);
      final hitSpot = const Offset(0.5, 0.45);
      boosted.debugPlaceCrow(hitSpot);
      boosted.debugPlaceHazard(0, hitSpot);
      boosted.tick(step);
      expect(boosted.shieldActive, isFalse);
      expect(boosted.carried, 1);
      expect(boosted.droppedItems, 0);
      expect(boosted.floaters.last.text, 'Shield!');
    });

    test('Alarm Clock adds time and Black Hole Feather banks loot', () {
      final clockGame = build();
      clockGame.debugSpawnPowerUp(
        PowerUpKind.clock,
        const Offset(0.4, 0.6),
      );
      clockGame.debugPlaceCrow(const Offset(0.4, 0.6));
      clockGame.tick(step);
      expect(clockGame.secondsLeft, 65);

      final vortexLoot = build();
      vortexLoot.debugSetCarriedKinds([ShinyKind.diamond, ShinyKind.diamond]);
      vortexLoot.debugSpawnPowerUp(
        PowerUpKind.vortex,
        const Offset(0.75, 0.8),
      );
      vortexLoot.debugPlaceCrow(const Offset(0.75, 0.8));
      vortexLoot.tick(step);
      expect(vortexLoot.carried, 0);
      expect(vortexLoot.score, 60);
      expect(vortexLoot.streak, 1);
      expect(vortexLoot.bankFlash, greaterThan(0));

      final vortexEmpty = build();
      vortexEmpty.debugSpawnPowerUp(
        PowerUpKind.vortex,
        const Offset(0.75, 0.8),
      );
      vortexEmpty.debugPlaceCrow(const Offset(0.75, 0.8));
      vortexEmpty.tick(step);
      expect(vortexEmpty.score, GameTuning.vortexBonusPoints);
      expect(vortexEmpty.powerUpsCollected, 1);
    });

    test('power-ups spawn on a timer and despawn when ignored', () {
      final game = build();
      game.debugPlaceCrow(const Offset(0.5, 0.9));
      for (var i = 0; i < 60 * 6; i++) {
        game.tick(step);
      }
      expect(game.powerUps, isNotEmpty);
      expect(game.powerUps.first.active, isTrue);

      // Spawn one far from the crow and leave it alone: it despawns after 7s.
      game.debugSpawnPowerUp(PowerUpKind.clock, const Offset(0.5, 0.26));
      final ignored = game.powerUps.last;
      for (var i = 0; i < 60 * 7 + 12; i++) {
        game.tick(step);
      }
      expect(ignored.active, isFalse);
    });

    test('guards spot the crow in their vision cone and speed up', () {
      final game = build();
      // Guard index 1 starts at (0.877, 0.411) facing right.
      game.debugPlaceCrow(const Offset(0.95, 0.42));
      game.tick(step);
      expect(game.hazards[1].isAlert, isTrue);
      expect(game.hazards[1].alertTimer, greaterThan(0));
      expect(game.floaters.any((f) => f.text == '!'), isTrue);

      // Alert decays over time.
      final alertStart = game.hazards[1].alertTimer;
      game.debugPlaceCrow(const Offset(0.5, 0.92));
      for (var i = 0; i < 30; i++) {
        game.tick(step);
      }
      expect(game.hazards[1].alertTimer, lessThan(alertStart));

      // Behind the guard is a blind spot.
      final behind = build();
      behind.debugPlaceCrow(const Offset(0.70, 0.45));
      behind.tick(step);
      expect(behind.hazards[1].isAlert, isFalse);
    });

    test('cats nap, wake up, lunge at a nearby crow and cool down', () {
      final game = build();
      final cat = game.hazards[0];
      expect(cat.sleeping, isTrue);

      // 85px to the right of the cat's starting spot.
      game.debugPlaceCrow(const Offset(0.478, 0.364));

      // Still asleep after 1 second, and it has not moved.
      final napSpot = cat.position;
      for (var i = 0; i < 60; i++) {
        game.tick(step);
      }
      expect(cat.sleeping, isTrue);
      expect(cat.position, napSpot);

      // Wakes after ~2.2s and pounces.
      for (var i = 0; i < 84; i++) {
        game.tick(step);
      }
      expect(cat.sleeping, isFalse);
      expect(cat.isLunging, isTrue);

      // The pounce connects, then the cat goes on cooldown.
      for (var i = 0; i < 40; i++) {
        game.tick(step);
      }
      expect(cat.isLunging, isFalse);
      expect(cat.lungeCooldown, greaterThan(0));
      expect(game.hazardsHit, greaterThanOrEqualTo(1));
    });

    test('patrol routes pick waypoints at random instead of looping', () {
      final game = build();
      game.debugPlaceCrow(const Offset(0.5, 0.93));
      final transitions = <String>[];
      var last = game.hazards[1].nextIndex;
      for (var i = 0; i < 60 * 25; i++) {
        game.tick(step);
        final now = game.hazards[1].nextIndex;
        if (now != last) {
          transitions.add('$last->$now');
          last = now;
        }
      }
      expect(transitions, isNotEmpty);
      final sequential = <String>{'0->1', '1->2', '2->3', '3->0'};
      expect(transitions.any((t) => !sequential.contains(t)), isTrue);
    });

    test('hazards make the crow drop carried shinies and stagger', () {
      final game = build();
      final hitSpot = const Offset(0.5, 0.45);

      game.debugPlaceCrow(hitSpot);
      game.debugSetCarried(2);
      game.debugPlaceHazard(0, hitSpot);
      game.tick(step);

      expect(game.carried, 0);
      expect(game.score, 0);
      expect(game.stunTimer, greaterThan(0));
      expect(game.invulnerableTimer, greaterThan(0));
      expect(game.floaters.last.text, 'Dropped 2!');

      // Invulnerable frames do not trigger another hit.
      game.debugPlaceHazard(0, game.crowPos);
      game.tick(step);
      expect(game.floaters.where((f) => f.text == 'Bonk!'), isEmpty);
    });

    test('hazards with no loot only bonk the crow', () {
      final game = build();
      final hitSpot = const Offset(0.5, 0.45);

      game.debugPlaceCrow(hitSpot);
      game.debugPlaceHazard(0, hitSpot);
      game.tick(step);

      expect(game.carried, 0);
      expect(game.stunTimer, greaterThan(0));
      expect(game.floaters.last.text, 'Bonk!');
    });

    test('joystick moves the crow and is released on pause', () {
      final game = build();
      final start = game.crowPos;

      game.setJoystick(const Offset(-1, 0), true);
      for (var i = 0; i < 12; i++) {
        game.tick(step);
      }
      expect(game.crowPos.dx, lessThan(start.dx));
      expect(game.facing, -1);

      // Joystick input is clamped to unit length.
      game.setJoystick(const Offset(3, 4), true);
      expect(game.joystick.distance, closeTo(1.0, 1e-6));

      final pausedAt = game.crowPos;
      game.togglePause();
      expect(game.isPaused, isTrue);
      expect(game.joystickActive, isFalse);
      expect(game.joystick, Offset.zero);

      final clockAtPause = game.clock;
      game.tick(step);
      expect(game.clock, clockAtPause);
      expect(game.crowPos, pausedAt);

      game.togglePause();
      expect(game.isPlaying, isTrue);
    });

    test('the crow stays inside the playable rooftop bounds', () {
      final game = build();

      game.setJoystick(const Offset(-1, -1), true);
      for (var i = 0; i < 200; i++) {
        game.debugSetCarried(0);
        game.tick(step);
      }
      expect(game.crowPos.dx, greaterThan(0));
      expect(game.crowPos.dy, greaterThanOrEqualTo(GameTuning.crowTopBound));

      game.setJoystick(const Offset(1, 1), true);
      for (var i = 0; i < 200; i++) {
        game.tick(step);
      }
      expect(game.crowPos.dx, lessThan(1));
      expect(game.crowPos.dy, lessThan(1));
    });

    test('marathon starts at 20 seconds and every bank adds 4s', () {
      final game = build(mode: GameMode.marathon);
      expect(game.mode, GameMode.marathon);
      expect(game.secondsLeft, 20);

      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(1);
      game.tick(step);
      expect(game.score, 10);
      // 20 - 1/60 + 4 = 23.983... -> displays 24.
      expect(game.secondsLeft, 24);
      expect(game.timeLeft, greaterThan(GameTuning.marathonStartSeconds));

      // Banking again (after cooldown) keeps adding time.
      for (var i = 0; i < 60; i++) {
        game.tick(step);
      }
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarriedKinds([ShinyKind.diamond]);
      game.tick(step);
      expect(game.timeLeft, greaterThan(26));
    });

    test('finishing a round reports a summary and records mode bests', () {
      final summaries = <GameRoundSummary>[];
      final game = build(
        mode: GameMode.marathon,
        difficulty: Difficulty.hard,
        bestScore: 0,
        onRoundFinished: summaries.add,
      );

      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(3);
      game.tick(step);
      game.debugSetTimeLeft(0.01);
      game.tick(step);

      expect(game.isFinished, isTrue);
      expect(summaries, hasLength(1));
      final summary = summaries.single;
      expect(summary.score, 50);
      expect(summary.mode, GameMode.marathon);
      expect(summary.difficulty, Difficulty.hard);
      expect(summary.bankedItems, 3);
      expect(summary.bestBank, 50);
      expect(summary.bestStreak, 1);
      expect(summary.powerUpsCollected, 0);
      expect(summary.feathersEarned, 5);
      expect(game.lastSummary, same(summary));

      // Finished rounds ignore further ticks and do not report twice.
      game.tick(step);
      expect(summaries, hasLength(1));
    });

    test('daily challenge is seeded by date and rotates modifiers', () {
      final day = DateTime(2026, 12, 30);
      final challenge = DailyChallenge.forDate(day);
      expect(challenge.date, DateTime(2026, 12, 30));
      expect(challenge.seed, 20261230);
      expect(challenge.modifier, DailyModifier.values[20261230 % 5]);

      // Same date -> same layout; different date -> (generally) different.
      final a = GameController(
        difficulty: Difficulty.normal,
        mode: GameMode.daily,
        bestScore: 0,
        dailyChallenge: challenge,
      );
      final b = GameController(
        difficulty: Difficulty.normal,
        mode: GameMode.daily,
        bestScore: 0,
        dailyChallenge: challenge,
      );
      expect(
        a.shinies.map((s) => s.kind).toList(),
        b.shinies.map((s) => s.kind).toList(),
      );
      expect(a.dailyModifier, challenge.modifier);

      final modifiers = {
        for (var i = 0; i < 5; i++)
          DailyChallenge.forDate(DateTime(2026, 12, 1 + i)).modifier,
      };
      expect(modifiers.length, greaterThan(1));
    });

    test('daily modifiers change scoring, power-ups and the clock', () {
      // Gold Rush: coin 10 -> 15, full load still +20 -> 65 for three coins.
      final gold = build(
        mode: GameMode.daily,
        dailyChallenge: dailyWith(DailyModifier.goldRush),
      );
      expect(gold.carriedValue, 0);
      gold.debugSetCarried(1);
      expect(gold.carriedValue, 15);
      gold.debugSetCarried(3);
      gold.debugPlaceCrow(GameTuning.nestCenter);
      gold.tick(step);
      expect(gold.score, 65);

      // Diamond Rain: diamond 30 -> 60.
      final diamonds = build(
        mode: GameMode.daily,
        dailyChallenge: dailyWith(DailyModifier.diamondRain),
      );
      diamonds.debugSetCarriedKinds([ShinyKind.diamond]);
      expect(diamonds.carriedValue, 60);
      diamonds.debugPlaceCrow(GameTuning.nestCenter);
      diamonds.tick(step);
      expect(diamonds.score, 60);

      // Feather Frenzy: power-ups spawn much more often.
      final frenzy = build(
        mode: GameMode.daily,
        dailyChallenge: dailyWith(DailyModifier.featherFrenzy),
      );
      expect(frenzy.powerUpIntervalScale, GameTuning.featherFrenzyIntervalScale);

      // Golden Hour: full load bonus is +40 and banks add +1s.
      final golden = build(
        mode: GameMode.daily,
        dailyChallenge: dailyWith(DailyModifier.goldenHour),
      );
      golden.debugPlaceCrow(GameTuning.nestCenter);
      golden.debugSetCarried(3);
      golden.tick(step);
      expect(golden.score, 70);
      expect(golden.timeLeft, closeTo(61 - step, 0.001));

      // Clockwork: each bank adds +2s.
      final clockwork = build(
        mode: GameMode.daily,
        dailyChallenge: dailyWith(DailyModifier.clockwork),
      );
      clockwork.debugPlaceCrow(GameTuning.nestCenter);
      clockwork.debugSetCarried(1);
      clockwork.tick(step);
      expect(clockwork.score, 10);
      expect(clockwork.timeLeft, closeTo(62 - step, 0.001));
    });

    test('hazard hits trigger a hit-stop freeze and camera shake', () {
      final game = build();
      final hitSpot = const Offset(0.5, 0.45);
      game.debugPlaceCrow(hitSpot);
      game.debugPlaceHazard(0, hitSpot);
      game.tick(step);

      expect(game.hazardsHit, 1);
      expect(game.hitCount, 1);
      expect(game.hitStopTimer, greaterThan(0));
      expect(game.shakeTimer, greaterThan(0));
      final frozenClock = game.clock;
      final frozenTimeLeft = game.timeLeft;

      // Five frames (~0.083s) are swallowed by the 0.07s freeze frame.
      for (var i = 0; i < 5; i++) {
        game.tick(step);
      }
      expect(game.clock, frozenClock);
      expect(game.timeLeft, frozenTimeLeft);

      // Afterwards the simulation resumes and the shake decays.
      game.tick(step);
      expect(game.clock, greaterThan(frozenClock));
      expect(game.hitStopTimer, 0);
      for (var i = 0; i < 30; i++) {
        game.tick(step);
      }
      expect(game.shakeTimer, 0);
    });

    test('daily restart keeps the same date-seeded layout', () {
      final challenge = DailyChallenge.forDate(DateTime(2026, 12, 30));
      final game = build(mode: GameMode.daily, dailyChallenge: challenge);
      final before = game.shinies.map((s) => s.kind).toList();

      game.restart();
      expect(game.shinies.map((s) => s.kind).toList(), before);

      // A brand-new controller for the same date matches as well.
      final other = build(mode: GameMode.daily, dailyChallenge: challenge);
      expect(other.shinies.map((s) => s.kind).toList(), before);
    });

    test('restart resets beat-best baseline to the stored best', () {
      final game = build(bestScore: 30);
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(3);
      game.tick(step);
      expect(game.score, 50);
      expect(game.beatBest, isTrue);

      game.restart();
      expect(game.beatBest, isFalse);
      expect(game.bestScore, 50);

      // Scoring below the stored best again must not re-trigger "New best!".
      for (var i = 0; i < 60; i++) {
        game.tick(step);
      }
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(1);
      game.tick(step);
      expect(game.score, 10);
      expect(game.beatBest, isFalse);
    });

    test('vortex with a full load applies the full-load bonus and combo', () {
      final game = build(bestScore: 0);
      game.debugPlaceCrow(const Offset(0.5, 0.5));
      game.debugSetCarried(3);
      game.debugSpawnPowerUp(PowerUpKind.vortex, const Offset(0.75, 0.8));
      game.debugPlaceCrow(const Offset(0.75, 0.8));
      game.tick(step);

      expect(game.score, 50);
      expect(game.bankedItems, 3);
      expect(game.streak, 1);
      expect(game.carried, 0);
    });

    test('restart resets the round in place', () {
      final game = build(mode: GameMode.marathon);
      game.debugPlaceCrow(GameTuning.nestCenter);
      game.debugSetCarried(3);
      game.tick(step);
      expect(game.score, 50);
      game.togglePause();
      expect(game.isPaused, isTrue);

      game.restart();
      expect(game.isPlaying, isTrue);
      expect(game.score, 0);
      expect(game.carried, 0);
      expect(game.secondsLeft, 20);
      expect(game.elapsed, 0);
      expect(game.bankedItems, 0);
      expect(game.lastSummary, isNull);
    });
  });
}
