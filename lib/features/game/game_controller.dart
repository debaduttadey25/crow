import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/services/game_audio.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_settings.dart';

/// High-level state of a round in the playing zone.
enum GamePhase { playing, paused, finished }

/// The three collectible shiny types, each worth a different score.
enum ShinyKind {
  coin(points: 10, label: 'Coin'),
  key(points: 20, label: 'Key'),
  diamond(points: 30, label: 'Diamond');

  const ShinyKind({required this.points, required this.label});

  /// Base score awarded when this shiny is banked at the nest.
  final int points;

  final String label;
}

/// The two rooftop hazard archetypes.
enum HazardKind { cat, human }

/// Special pickups that occasionally appear on the rooftop.
enum PowerUpKind {
  /// Golden Feather: temporary speed boost plus a one-hit shield.
  feather(label: 'Golden Feather', color: Color(0xFFFFD166)),

  /// Alarm Clock: adds bonus seconds to the round timer.
  clock(label: 'Alarm Clock', color: Color(0xFF2EC4B6)),

  /// Black Hole Feather: instantly banks carried loot (or pays a bonus).
  vortex(label: 'Black Hole Feather', color: Color(0xFFB388FF));

  const PowerUpKind({required this.label, required this.color});

  final String label;
  final Color color;
}

/// A special pickup sitting on the rooftop.
class PowerUpItem {
  PowerUpItem({
    required this.kind,
    required this.position,
    required this.phase,
  });

  final PowerUpKind kind;
  Offset position;
  final double phase;
  bool active = false;

  /// Seconds left before the pickup despawns.
  double life = 0;

  /// Seconds since the pickup appeared (for its scale-in pop).
  double age = 0;
}

/// Tunable gameplay constants, expressed in logical pixels relative to the
/// arena viewport so the feel is identical on every phone size.
abstract final class GameTuning {
  static const int roundSeconds = 60;
  static const int carryCapacity = 3;
  static const int shinyCount = 6;

  /// Marathon mode: short starting clock, every bank adds time.
  static const double marathonStartSeconds = 20.0;
  static const double marathonBankBonusSeconds = 4.0;

  /// Daily modifier extras.
  static const int goldenHourFullLoadBonus = 40;
  static const double goldenHourBankSeconds = 1.0;
  static const double clockworkBankSeconds = 2.0;
  static const double featherFrenzyIntervalScale = 0.4;

  /// Juice: brief freeze-frame and camera shake on a hazard hit.
  static const double hitStopSeconds = 0.07;
  static const double shakeSeconds = 0.32;
  static const double shakeMagnitudePx = 7.0;

  static const double crowRadiusPx = 24;
  static const double crowSpeedPx = 235;
  static const double shinyPickupRadiusPx = 34;
  static const double nestRadiusPx = 56;
  static const double nestBankRadiusPx = 46;
  static const double hazardRadiusPx = 24;
  static const double hazardHitRadiusPx = 44;

  static const double staggerSeconds = 0.55;
  static const double invulnerableSeconds = 1.6;
  static const double shinyRespawnSeconds = 1.4;
  static const double bankCooldownSeconds = 0.9;

  /// Dynamic hazard tuning.
  static const double guardVisionRangePx = 132;
  static const double guardVisionHalfAngleRad = 0.52; // ~30 degrees
  static const double guardAlertSeconds = 2.2;
  static const double guardAlertSpeedFactor = 1.7;
  static const double catSleepSeconds = 2.2;
  static const double catAwakeSeconds = 3.6;
  static const double catLungeRangePx = 95;
  static const double catLungeSpeedPx = 250;
  static const double catLungeSeconds = 0.42;
  static const double catLungeCooldownSeconds = 2.6;

  /// Power-up tuning.
  static const double powerUpPickupRadiusPx = 40;
  static const double powerUpVisibleSeconds = 7.0;
  static const double powerUpFirstSpawnSeconds = 5.0;
  static const double powerUpSpawnMinSeconds = 7.0;
  static const double powerUpSpawnMaxSeconds = 11.0;
  static const double featherBoostSeconds = 5.0;
  static const double featherSpeedMultiplier = 1.35;
  static const double clockBonusSeconds = 5.0;
  static const int vortexBonusPoints = 15;
  static const double shieldInvulnerableSeconds = 1.2;

  /// Flat bonus added when a full load (all three slots) is banked at once.
  static const int fullLoadBonus = 20;

  /// Each consecutive bank without getting caught raises the multiplier by
  /// this step, up to [comboMaxSteps] steps.
  static const double comboStep = 0.25;
  static const int comboMaxSteps = 4;

  /// Nest centre in arena-normalised coordinates (top-centre of the rooftop).
  static const Offset nestCenter = Offset(0.5, 0.185);

  /// Where the crow lands at the start of a round.
  static const Offset crowStart = Offset(0.5, 0.82);

  /// Highest point the crow may fly to (just in front of the parapet).
  static const double crowTopBound = 0.155;

  /// Default arena viewport used before the first layout pass.
  static const Size defaultArenaSize = Size(342, 560);
}

/// A collectible shiny sitting on the rooftop.
class ShinyItem {
  ShinyItem({
    required this.kind,
    required this.position,
    required this.phase,
    this.age = 1,
  });

  final ShinyKind kind;

  /// Arena-normalised position (0..1 on both axes).
  Offset position;
  double phase;
  bool active = true;
  double respawn = 0;

  /// Seconds since the item appeared, used for a scale-in pop.
  double age;
}

/// A patrolling rooftop hazard (cat or guard) following a closed loop.
class Hazard {
  Hazard({
    required this.kind,
    required this.path,
    required this.speedFactor,
  }) : position = path.first;

  final HazardKind kind;
  final List<Offset> path;
  final double speedFactor;

  Offset position;
  int nextIndex = 1;
  double facing = 1;

  /// Cats: true while curled up asleep (stationary until startled).
  bool sleeping = false;

  /// Cats: seconds left before switching between asleep and awake.
  double stateTimer = 0;

  /// Cats: remaining time of a pounce toward the crow.
  double lungeTimer = 0;

  /// Cats: velocity of the current pounce, logical pixels per second.
  Offset lungeVelocity = Offset.zero;

  /// Cats: seconds before another pounce is allowed.
  double lungeCooldown = 0;

  /// Guards: seconds left of alerted (faster) patrol speed.
  double alertTimer = 0;

  bool get isAlert => alertTimer > 0;

  bool get isLunging => lungeTimer > 0;
}

/// Short-lived floating text such as "+30" or "Dropped 2!".
class FloatingText {
  FloatingText({
    required this.text,
    required this.position,
    required this.color,
    required this.fontSize,
    this.life = 1.0,
  }) : maxLife = life;

  final String text;
  Offset position;
  final Color color;
  final double fontSize;
  double life;
  final double maxLife;
}

/// Tiny celebration particle.
class Sparkle {
  Sparkle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.size,
    required this.life,
  }) : maxLife = life;

  /// Arena-normalised position.
  Offset position;

  /// Arena-normalised velocity in units per second.
  Offset velocity;
  final Color color;
  final double size;
  double life;
  final double maxLife;
}

class _ShinySpec {
  const _ShinySpec(this.kind, this.position);
  final ShinyKind kind;
  final Offset position;
}

/// Initial shiny placement (arena-normalised), matching the spread shown in
/// the reference playing-zone screen: a key top-left, a diamond top-right,
/// a coin lower-left and a few extras to keep the 60 second round lively.
const List<_ShinySpec> _initialShinies = [
  _ShinySpec(ShinyKind.key, Offset(0.111, 0.268)),
  _ShinySpec(ShinyKind.diamond, Offset(0.877, 0.264)),
  _ShinySpec(ShinyKind.coin, Offset(0.415, 0.718)),
  _ShinySpec(ShinyKind.key, Offset(0.620, 0.604)),
  _ShinySpec(ShinyKind.diamond, Offset(0.596, 0.889)),
  _ShinySpec(ShinyKind.coin, Offset(0.123, 0.571)),
];

// Patrol loops, arena-normalised. Order: cat, guard, cat, guard.
const List<Offset> _catLoopUpper = [
  Offset(0.228, 0.364),
  Offset(0.316, 0.404),
  Offset(0.304, 0.536),
  Offset(0.211, 0.511),
];
const List<Offset> _guardLoopRight = [
  Offset(0.877, 0.411),
  Offset(0.889, 0.607),
  Offset(0.766, 0.686),
  Offset(0.754, 0.450),
];
const List<Offset> _catLoopLower = [
  Offset(0.152, 0.714),
  Offset(0.292, 0.700),
  Offset(0.275, 0.864),
  Offset(0.134, 0.879),
];
const List<Offset> _guardLoopLower = [
  Offset(0.766, 0.714),
  Offset(0.883, 0.686),
  Offset(0.895, 0.879),
  Offset(0.772, 0.904),
];

/// Simulation for one 60 second round of Crow's Cache.
///
/// The controller is a plain [ChangeNotifier] with a single [tick] entry
/// point, which keeps the game loop testable without a widget tree.
class GameController extends ChangeNotifier {
  GameController({
    required this.difficulty,
    this.mode = GameMode.classic,
    required int bestScore,
    this.onBestScore,
    this.onRoundFinished,
    this.onSfx,
    this.onHaptic,
    DailyChallenge? dailyChallenge,
    int? seed,
    math.Random? random,
  }) : _daily =
           dailyChallenge ??
           (mode == GameMode.daily ? DailyChallenge.today() : null),
       _random = random ??
           math.Random(
             seed ??
                 dailyChallenge?.seed ??
                 (mode == GameMode.daily
                     ? DailyChallenge.today().seed
                     : null),
           ),
       _bestAtStart = bestScore,
       _bestScore = bestScore {
    _reset();
  }

  final Difficulty difficulty;

  /// Which way to play: Classic, Marathon or Daily Challenge.
  final GameMode mode;

  final DailyChallenge? _daily;

  /// Today's daily challenge details when playing [GameMode.daily].
  DailyChallenge? get daily => _daily;

  /// Active daily rule twist, or null outside the Daily Challenge.
  DailyModifier? get dailyModifier => _daily?.modifier;

  /// Called whenever the player beats their stored best score.
  final ValueChanged<int>? onBestScore;

  /// Called once when the round finishes with the final stats.
  final ValueChanged<GameRoundSummary>? onRoundFinished;

  /// Sound cue sink, usually wired to [GameAudio.sfx].
  final void Function(GameSfx cue, double pitch)? onSfx;

  /// Haptic sink, usually wired to [GameAudio.haptic].
  final void Function(GameHaptic haptic)? onHaptic;

  final math.Random _random;
  final int _bestAtStart;
  int _bestScore;

  Size _arena = GameTuning.defaultArenaSize;

  GamePhase phase = GamePhase.playing;
  double timeLeft = GameTuning.roundSeconds.toDouble();

  /// Monotonic clock (seconds) driving idle animations and twinkles.
  double clock = 0;
  double elapsed = 0;

  int score = 0;
  final List<ShinyKind> _carriedKinds = [];

  /// Number of shinies currently carried (0..[capacity]).
  int get carried => _carriedKinds.length;

  /// Kinds currently riding on the crow's back.
  List<ShinyKind> get carriedKinds => List.unmodifiable(_carriedKinds);

  /// Sum of the base value of everything currently carried (including any
  /// active daily modifier).
  int get carriedValue =>
      _carriedKinds.fold(0, (sum, kind) => sum + _pointsFor(kind));

  int _pointsFor(ShinyKind kind) {
    switch (dailyModifier) {
      case DailyModifier.goldRush:
        return (kind.points * 1.5).round();
      case DailyModifier.diamondRain:
        return kind == ShinyKind.diamond ? kind.points * 2 : kind.points;
      case DailyModifier.featherFrenzy:
      case DailyModifier.goldenHour:
      case DailyModifier.clockwork:
      case null:
        return kind.points;
    }
  }

  // --- Combo & round statistics ---------------------------------------------

  /// Consecutive banks completed without getting caught by a hazard.
  int streak = 0;

  /// Multiplier that the *next* bank will receive (1.0 .. 2.0).
  double get nextBankMultiplier =>
      1 + GameTuning.comboStep * math.min(streak, GameTuning.comboMaxSteps);

  /// Total shinies successfully banked this round.
  int bankedItems = 0;

  /// Total shinies dropped after hazard hits this round.
  int droppedItems = 0;

  /// Total shinies picked up this round (banked + carried + dropped).
  int stolenItems = 0;

  /// Number of completed banks at the nest.
  int banksMade = 0;

  /// Highest single bank gain this round.
  int bestBank = 0;

  /// Longest bank streak reached this round.
  int bestStreak = 0;

  /// Number of hazard collisions this round.
  int hazardsHit = 0;

  /// Brief freeze-frame and camera shake left after a hazard hit.
  double hitStopTimer = 0;
  double shakeTimer = 0;

  /// Monotonic counter bumped on every real hazard hit, used by the screen
  /// to trigger shake animations.
  int hitCount = 0;

  /// Stats snapshot of the last finished round, or null while playing.
  GameRoundSummary? lastSummary;

  /// True once the current round's score has passed the stored best.
  bool beatBest = false;

  Offset crowPos = GameTuning.crowStart;
  Offset _velPx = Offset.zero;
  double facing = 1;
  double stunTimer = 0;
  double invulnerableTimer = 0;
  double bankCooldown = 0;
  double bankFlash = 0;

  Offset joystick = Offset.zero;
  bool joystickActive = false;

  final List<ShinyItem> shinies = [];
  final List<Hazard> hazards = [];
  final List<PowerUpItem> powerUps = [];
  final List<FloatingText> floaters = [];
  final List<Sparkle> sparkles = [];

  /// Remaining seconds of the Golden Feather speed boost.
  double boostTimer = 0;

  /// True while a Golden Feather shield waits to absorb the next hit.
  bool shieldActive = false;

  /// Power-ups collected this round.
  int powerUpsCollected = 0;

  /// Scales power-up spawn intervals (used by the Feather Frenzy modifier).
  double powerUpIntervalScale = 1.0;

  double _powerUpSpawnTimer = GameTuning.powerUpFirstSpawnSeconds;
  double _trailTimer = 0;
  double _roundStartSeconds = GameTuning.roundSeconds.toDouble();

  int get bestScore => _bestScore;
  int get capacity => GameTuning.carryCapacity;
  bool get isPaused => phase == GamePhase.paused;
  bool get isFinished => phase == GamePhase.finished;
  bool get isPlaying => phase == GamePhase.playing;

  /// Whole seconds shown in the timer pill. Classic starts at 60; bonuses and
  /// Marathon mode can push it higher.
  int get secondsLeft => math.max(0, timeLeft.ceil());

  double get progress =>
      (1 - (timeLeft / _roundStartSeconds)).clamp(0.0, 1.0);

  /// True while the hit-stop freeze frame is active.
  bool get isHitStopped => hitStopTimer > 0;

  /// True when the crow can currently collect loot.
  bool get canPickUp => carried < capacity && stunTimer <= 0;

  Size get arena => _arena;

  Offset get nestPosition => GameTuning.nestCenter;

  void _reset() {
    phase = GamePhase.playing;
    _roundStartSeconds = mode == GameMode.marathon
        ? GameTuning.marathonStartSeconds
        : GameTuning.roundSeconds.toDouble();
    timeLeft = _roundStartSeconds;
    clock = 0;
    elapsed = 0;
    score = 0;
    hitStopTimer = 0;
    shakeTimer = 0;
    hitCount = 0;
    lastSummary = null;
    powerUpIntervalScale = dailyModifier == DailyModifier.featherFrenzy
        ? GameTuning.featherFrenzyIntervalScale
        : 1.0;
    _carriedKinds.clear();
    streak = 0;
    bankedItems = 0;
    droppedItems = 0;
    stolenItems = 0;
    banksMade = 0;
    bestBank = 0;
    bestStreak = 0;
    hazardsHit = 0;
    beatBest = false;
    powerUps.clear();
    boostTimer = 0;
    shieldActive = false;
    powerUpsCollected = 0;
    _powerUpSpawnTimer = GameTuning.powerUpFirstSpawnSeconds;
    _trailTimer = 0;
    crowPos = GameTuning.crowStart;
    _velPx = Offset.zero;
    facing = 1;
    stunTimer = 0;
    invulnerableTimer = 0;
    bankCooldown = 0;
    bankFlash = 0;
    joystick = Offset.zero;
    joystickActive = false;

    // The Daily Challenge shuffles which shiny sits at each spot using its
    // date-derived seed so every player gets the same layout, even after a
    // restart (the gameplay RNG has moved on by then).
    final kinds = [for (final spec in _initialShinies) spec.kind];
    if (_daily != null) kinds.shuffle(math.Random(_daily.seed));
    shinies
      ..clear()
      ..addAll([
        for (var i = 0; i < _initialShinies.length; i++)
          ShinyItem(
            kind: kinds[i],
            position: _initialShinies[i].position,
            phase: i * 1.37,
          ),
      ]);

    hazards
      ..clear()
      ..addAll([
        Hazard(kind: HazardKind.cat, path: _catLoopUpper, speedFactor: 1.08),
        Hazard(kind: HazardKind.human, path: _guardLoopRight, speedFactor: 0.92),
        if (difficulty.extraHazards >= 1)
          Hazard(kind: HazardKind.cat, path: _catLoopLower, speedFactor: 1.0),
        if (difficulty.extraHazards >= 2)
          Hazard(
            kind: HazardKind.human,
            path: _guardLoopLower,
            speedFactor: 0.95,
          ),
      ]);

    // Cats nap for a moment before they start prowling.
    for (var i = 0; i < hazards.length; i++) {
      final hazard = hazards[i];
      if (hazard.kind == HazardKind.cat) {
        hazard.sleeping = true;
        hazard.stateTimer =
            GameTuning.catSleepSeconds + (i >= 2 ? 1.4 : 0);
        hazard.lungeCooldown = 0.8;
      }
    }
  }

  /// The playing-zone viewport size, reported by the layout builder.
  void setArenaSize(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    if ((size.width - _arena.width).abs() < 0.5 &&
        (size.height - _arena.height).abs() < 0.5) {
      return;
    }
    _arena = size;
  }

  /// Updates the virtual joystick. [value] is a direction vector whose
  /// length is clamped to 1.
  void setJoystick(Offset value, bool active) {
    var next = active && phase == GamePhase.playing ? value : Offset.zero;
    final length = next.distance;
    if (length > 1) next = next / length;
    if (next.distanceSquared < 1e-5) next = Offset.zero;
    if (joystickActive == (active && phase == GamePhase.playing) &&
        (joystick - next).distanceSquared < 1e-7) {
      return;
    }
    joystick = next;
    joystickActive = active && phase == GamePhase.playing;
    notifyListeners();
  }

  /// Restarts the round from scratch (used by the pause menu).
  void restart() {
    _reset();
    notifyListeners();
  }

  /// Pauses or resumes the round. Pausing releases the joystick.
  void togglePause() {
    if (phase == GamePhase.playing) {
      phase = GamePhase.paused;
      joystick = Offset.zero;
      joystickActive = false;
      _velPx = Offset.zero;
    } else if (phase == GamePhase.paused) {
      phase = GamePhase.playing;
    } else {
      return;
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Simulation
  // ---------------------------------------------------------------------------

  Offset _toPx(Offset normalized) =>
      Offset(normalized.dx * _arena.width, normalized.dy * _arena.height);

  double _distancePx(Offset a, Offset b) => (_toPx(a) - _toPx(b)).distance;

  /// Advances the simulation by [dt] seconds.
  void tick(double dt) {
    if (phase != GamePhase.playing) return;
    final step = dt.clamp(0.0, 0.05);
    if (step <= 0) return;

    // Hit-stop: a tiny freeze frame sells the impact of getting caught.
    if (hitStopTimer > 0) {
      hitStopTimer = math.max(0, hitStopTimer - step);
      notifyListeners();
      return;
    }

    clock += step;
    elapsed += step;
    timeLeft -= step;

    if (timeLeft <= 0) {
      timeLeft = 0;
      _finishRound();
      notifyListeners();
      return;
    }

    stunTimer = math.max(0, stunTimer - step);
    invulnerableTimer = math.max(0, invulnerableTimer - step);
    bankCooldown = math.max(0, bankCooldown - step);
    bankFlash = math.max(0, bankFlash - step * 2.4);
    shakeTimer = math.max(0, shakeTimer - step);

    _updateCrow(step);
    _updateShinies(step);
    _updateHazards(step);
    _checkHazards();
    _checkNest();
    _updatePowerUps(step);
    _updateEffects(step);

    notifyListeners();
  }

  void _updateCrow(double step) {
    final speed = GameTuning.crowSpeedPx *
        (boostTimer > 0 ? GameTuning.featherSpeedMultiplier : 1.0);
    final target = stunTimer > 0 ? Offset.zero : joystick * speed;
    final blend = 1 - math.exp(-14 * step);
    _velPx = Offset.lerp(_velPx, target, blend)!;

    final next = crowPos + Offset(
      _velPx.dx * step / _arena.width,
      _velPx.dy * step / _arena.height,
    );

    final padX = (GameTuning.crowRadiusPx + 2) / _arena.width;
    final bottom = 1 - (GameTuning.crowRadiusPx + 6) / _arena.height;
    final clamped = Offset(
      next.dx.clamp(padX, 1 - padX),
      next.dy.clamp(GameTuning.crowTopBound, bottom),
    );

    // Kill velocity when bumping into the edges so the crow does not stick.
    if (clamped.dx != next.dx) _velPx = Offset(0, _velPx.dy);
    if (clamped.dy != next.dy) _velPx = Offset(_velPx.dx, 0);
    crowPos = clamped;

    if (_velPx.dx.abs() > 8) {
      facing = _velPx.dx.isNegative ? -1 : 1;
    }

    // Golden sparkle trail while the speed boost is active.
    _trailTimer -= step;
    if (boostTimer > 0 && _trailTimer <= 0) {
      _trailTimer = 0.045;
      sparkles.add(
        Sparkle(
          position: crowPos +
              Offset(
                (_random.nextDouble() - 0.5) * 0.03,
                (_random.nextDouble() - 0.5) * 0.03,
              ),
          velocity: Offset(
            (_random.nextDouble() - 0.5) * 0.05,
            (_random.nextDouble() - 0.5) * 0.05 + 0.03,
          ),
          color: AppColors.alpha(AppColors.brightGold, 0.9),
          size: 2.4 + _random.nextDouble() * 1.8,
          life: 0.3 + _random.nextDouble() * 0.12,
        ),
      );
    }
  }

  void _updatePowerUps(double step) {
    if (boostTimer > 0) {
      boostTimer = math.max(0, boostTimer - step);
    }

    for (final powerUp in powerUps) {
      if (!powerUp.active) continue;
      powerUp.age += step;
      powerUp.life -= step;
      if (powerUp.life <= 0) {
        powerUp.active = false;
        continue;
      }
      if (_distancePx(crowPos, powerUp.position) <=
          GameTuning.powerUpPickupRadiusPx) {
        _collectPowerUp(powerUp);
      }
    }

    _powerUpSpawnTimer -= step;
    if (_powerUpSpawnTimer <= 0) {
      if (powerUps.any((p) => p.active)) {
        _powerUpSpawnTimer = 2.0 * powerUpIntervalScale;
      } else {
        _spawnPowerUp();
        _powerUpSpawnTimer = (GameTuning.powerUpSpawnMinSeconds +
                _random.nextDouble() *
                    (GameTuning.powerUpSpawnMaxSeconds -
                        GameTuning.powerUpSpawnMinSeconds)) *
            powerUpIntervalScale;
      }
    }
  }

  void _spawnPowerUp() {
    const kinds = PowerUpKind.values;
    final kind = kinds[_random.nextInt(kinds.length)];
    powerUps.add(
      PowerUpItem(
        kind: kind,
        position: _randomPowerUpPosition(),
        phase: _random.nextDouble() * math.pi * 2,
      )
        ..active = true
        ..life = GameTuning.powerUpVisibleSeconds,
    );
  }

  Offset _randomPowerUpPosition() {
    for (var attempt = 0; attempt < 40; attempt++) {
      final candidate = Offset(
        0.14 + _random.nextDouble() * 0.72,
        0.28 + _random.nextDouble() * 0.56,
      );
      if (_distancePx(candidate, GameTuning.nestCenter) < 100) continue;
      if (_distancePx(candidate, crowPos) < 80) continue;
      if (hazards.any((h) => _distancePx(candidate, h.position) < 72)) {
        continue;
      }
      if (shinies.any(
        (s) => s.active && _distancePx(candidate, s.position) < 48,
      )) {
        continue;
      }
      if (powerUps.any(
        (p) => p.active && _distancePx(candidate, p.position) < 70,
      )) {
        continue;
      }
      return candidate;
    }
    return const Offset(0.5, 0.52);
  }

  void _collectPowerUp(PowerUpItem powerUp) {
    powerUp.active = false;
    powerUp.life = 0;
    powerUpsCollected += 1;

    final center = _toPx(powerUp.position);
    _spawnBurst(center, powerUp.kind.color, count: 12, speedPx: 120);
    final labelPos = powerUp.position + const Offset(0, -0.06);

    switch (powerUp.kind) {
      case PowerUpKind.feather:
        boostTimer = GameTuning.featherBoostSeconds;
        shieldActive = true;
        floaters.add(
          FloatingText(
            text: 'Speed + Shield!',
            position: labelPos,
            color: AppColors.goldAccent,
            fontSize: 18,
            life: 1.1,
          ),
        );
      case PowerUpKind.clock:
        timeLeft += GameTuning.clockBonusSeconds;
        floaters.add(
          FloatingText(
            text: '+${GameTuning.clockBonusSeconds.ceil()}s',
            position: labelPos,
            color: AppColors.secondary,
            fontSize: 20,
            life: 1.1,
          ),
        );
      case PowerUpKind.vortex:
        if (carried > 0) {
          floaters.add(
            FloatingText(
              text: 'Black hole!',
              position: labelPos,
              color: powerUp.kind.color,
              fontSize: 18,
              life: 1.1,
            ),
          );
          _bank(instant: true);
        } else {
          score += GameTuning.vortexBonusPoints;
          _recordBestIfNeeded();
          floaters.add(
            FloatingText(
              text: '+${GameTuning.vortexBonusPoints}',
              position: labelPos,
              color: powerUp.kind.color,
              fontSize: 20,
              life: 1.1,
            ),
          );
        }
    }

    onSfx?.call(GameSfx.powerUp, 1.0);
    onHaptic?.call(GameHaptic.medium);
  }

  void _updateShinies(double step) {
    for (final shiny in shinies) {
      if (!shiny.active) {
        shiny.respawn -= step;
        if (shiny.respawn <= 0) {
          shiny.position = _randomShinyPosition();
          shiny.active = true;
          shiny.age = 0;
          shiny.respawn = 0;
          shiny.phase = _random.nextDouble() * math.pi * 2;
        }
        continue;
      }

      shiny.age += step;
      if (canPickUp &&
          _distancePx(crowPos, shiny.position) <=
              GameTuning.shinyPickupRadiusPx) {
        shiny.active = false;
        shiny.respawn = GameTuning.shinyRespawnSeconds;
        _carriedKinds.add(shiny.kind);
        stolenItems += 1;
        onSfx?.call(GameSfx.pickup, 1.0 + 0.14 * (carried - 1));
        onHaptic?.call(GameHaptic.light);
        _spawnBurst(
          _toPx(shiny.position),
          AppColors.goldAccent,
          count: 6,
          speedPx: 70,
        );
      }
    }
  }

  Offset _randomShinyPosition() {
    for (var attempt = 0; attempt < 40; attempt++) {
      final candidate = Offset(
        0.11 + _random.nextDouble() * 0.78,
        0.24 + _random.nextDouble() * 0.66,
      );
      if (_distancePx(candidate, GameTuning.nestCenter) < 100) continue;
      if (_distancePx(candidate, crowPos) < 74) continue;
      if (hazards.any((h) => _distancePx(candidate, h.position) < 66)) {
        continue;
      }
      if (shinies.any(
        (s) => s.active && _distancePx(candidate, s.position) < 58,
      )) {
        continue;
      }
      return candidate;
    }
    return const Offset(0.32, 0.56);
  }

  void _updateHazards(double step) {
    for (final hazard in hazards) {
      hazard.lungeCooldown = math.max(0, hazard.lungeCooldown - step);
      if (hazard.kind == HazardKind.cat) {
        _updateCat(hazard, step);
      } else {
        _updateGuard(hazard, step);
      }
    }
  }

  void _updateGuard(Hazard hazard, double step) {
    if (hazard.alertTimer > 0) {
      hazard.alertTimer = math.max(0, hazard.alertTimer - step);
    } else {
      // Vision cone: guards notice the crow ahead of them within range.
      final toCrow = _toPx(crowPos) - _toPx(hazard.position);
      final dist = toCrow.distance;
      if (dist > 0.1 && dist <= GameTuning.guardVisionRangePx) {
        final cosAngle = (toCrow.dx * hazard.facing) / dist;
        if (cosAngle >= math.cos(GameTuning.guardVisionHalfAngleRad)) {
          hazard.alertTimer = GameTuning.guardAlertSeconds;
          floaters.add(
            FloatingText(
              text: '!',
              position: hazard.position + const Offset(0, -0.075),
              color: AppColors.error,
              fontSize: 22,
              life: 0.8,
            ),
          );
        }
      }
    }

    _advanceAlongPath(
      hazard,
      step,
      hazard.isAlert ? GameTuning.guardAlertSpeedFactor : 1.0,
    );
  }

  void _updateCat(Hazard hazard, double step) {
    // Mid-pounce: fly straight at where the crow was when the cat jumped.
    if (hazard.lungeTimer > 0) {
      hazard.lungeTimer = math.max(0, hazard.lungeTimer - step);
      final movedPx = _toPx(hazard.position) + hazard.lungeVelocity * step;
      hazard.position = Offset(
        (movedPx.dx / _arena.width).clamp(0.04, 0.96),
        (movedPx.dy / _arena.height).clamp(0.24, 0.94),
      );
      if (hazard.lungeTimer == 0) {
        hazard.lungeCooldown = GameTuning.catLungeCooldownSeconds;
      }
      return;
    }

    hazard.stateTimer = math.max(0, hazard.stateTimer - step);
    if (hazard.sleeping) {
      if (hazard.stateTimer <= 0) {
        hazard.sleeping = false;
        hazard.stateTimer = GameTuning.catAwakeSeconds;
      }
      return;
    }

    if (hazard.stateTimer <= 0) {
      hazard.sleeping = true;
      hazard.stateTimer = GameTuning.catSleepSeconds;
      return;
    }

    // Awake cats pounce on a crow that strays too close.
    if (hazard.lungeCooldown <= 0 &&
        stunTimer <= 0 &&
        invulnerableTimer <= 0) {
      final toCrow = _toPx(crowPos) - _toPx(hazard.position);
      final dist = toCrow.distance;
      if (dist > 0.1 && dist <= GameTuning.catLungeRangePx) {
        hazard.lungeTimer = GameTuning.catLungeSeconds;
        hazard.lungeVelocity =
            toCrow / dist * GameTuning.catLungeSpeedPx;
        if (toCrow.dx.abs() > 4) {
          hazard.facing = toCrow.dx.isNegative ? -1 : 1;
        }
        return;
      }
    }

    _advanceAlongPath(hazard, step, 1.0);
  }

  void _advanceAlongPath(
    Hazard hazard,
    double step,
    double speedMultiplier,
  ) {
    final target = hazard.path[hazard.nextIndex];
    final fromPx = _toPx(hazard.position);
    final toPx = _toPx(target);
    final delta = toPx - fromPx;
    final distance = delta.distance;

    if (delta.dx.abs() > 0.5) {
      hazard.facing = delta.dx.isNegative ? -1 : 1;
    }

    final stride = difficulty.hazardSpeed *
        hazard.speedFactor *
        speedMultiplier *
        step;
    if (distance <= stride || distance < 0.001) {
      hazard.position = target;
      hazard.nextIndex = _nextWaypoint(hazard);
    } else {
      final moved = fromPx + delta / distance * stride;
      hazard.position = Offset(
        moved.dx / _arena.width,
        moved.dy / _arena.height,
      );
    }
  }

  /// Picks a random different waypoint so patrol routes never repeat
  /// predictably.
  int _nextWaypoint(Hazard hazard) {
    final count = hazard.path.length;
    if (count <= 2) return (hazard.nextIndex + 1) % count;
    var next = _random.nextInt(count - 1);
    if (next >= hazard.nextIndex) next += 1;
    return next;
  }

  void _checkHazards() {
    if (stunTimer > 0 || invulnerableTimer > 0) return;
    for (final hazard in hazards) {
      if (_distancePx(crowPos, hazard.position) <=
          GameTuning.hazardHitRadiusPx) {
        _handleHazardHit(hazard);
        return;
      }
    }
  }

  void _handleHazardHit(Hazard hazard) {
    final crowPx = _toPx(crowPos);
    final hazardPx = _toPx(hazard.position);
    final away = crowPx - hazardPx;
    final direction = away.distance > 0.1 ? away / away.distance : const Offset(0, -1);

    // A Golden Feather shield absorbs the hit: no stun, no dropped loot and
    // the bank streak survives.
    if (shieldActive) {
      shieldActive = false;
      invulnerableTimer = GameTuning.shieldInvulnerableSeconds;
      bankCooldown = math.max(bankCooldown, 0.5);
      shakeTimer = GameTuning.shakeSeconds * 0.5;
      _velPx = direction * 220;
      floaters.add(
        FloatingText(
          text: 'Shield!',
          position: crowPos + const Offset(0, -0.075),
          color: AppColors.secondary,
          fontSize: 18,
          life: 0.9,
        ),
      );
      _spawnBurst(crowPx, AppColors.secondary, count: 10, speedPx: 110);
      onSfx?.call(GameSfx.powerUp, 1.1);
      onHaptic?.call(GameHaptic.medium);
      return;
    }

    _velPx = direction * 180;
    invulnerableTimer = GameTuning.invulnerableSeconds;
    bankCooldown = math.max(bankCooldown, 0.7);
    hazardsHit += 1;
    hitCount += 1;
    hitStopTimer = GameTuning.hitStopSeconds;
    shakeTimer = GameTuning.shakeSeconds;
    streak = 0;
    onSfx?.call(GameSfx.hit, 1.0);
    onHaptic?.call(GameHaptic.heavy);

    if (carried > 0) {
      final lost = carried;
      droppedItems += lost;
      _carriedKinds.clear();
      stunTimer = GameTuning.staggerSeconds;
      floaters.add(
        FloatingText(
          text: 'Dropped $lost!',
          position: crowPos + const Offset(0, -0.075),
          color: AppColors.error,
          fontSize: 20,
        ),
      );
      _spawnBurst(crowPx, AppColors.error, count: 7, speedPx: 80);
    } else {
      stunTimer = 0.35;
      floaters.add(
        FloatingText(
          text: 'Bonk!',
          position: crowPos + const Offset(0, -0.075),
          color: AppColors.error,
          fontSize: 18,
          life: 0.8,
        ),
      );
    }
  }

  void _checkNest() {
    if (carried <= 0 || bankCooldown > 0) return;
    if (_distancePx(crowPos, GameTuning.nestCenter) >
        GameTuning.nestBankRadiusPx) {
      return;
    }
    _bank();
  }

  void _bank({bool instant = false}) {
    final items = carried;
    if (items <= 0 && !instant) return;

    final base = carriedValue;
    final fullLoad = items >= GameTuning.carryCapacity
        ? (dailyModifier == DailyModifier.goldenHour
              ? GameTuning.goldenHourFullLoadBonus
              : GameTuning.fullLoadBonus)
        : 0;
    final multiplier = nextBankMultiplier;
    final gain = ((base + fullLoad) * multiplier).round();

    // Marathon and the daily timed modifiers extend the clock on every bank.
    final timeBonus = switch ((mode, dailyModifier)) {
      (GameMode.marathon, _) => GameTuning.marathonBankBonusSeconds,
      (_, DailyModifier.goldenHour) => GameTuning.goldenHourBankSeconds,
      (_, DailyModifier.clockwork) => GameTuning.clockworkBankSeconds,
      _ => 0.0,
    };
    if (timeBonus > 0) timeLeft += timeBonus;

    score += gain;
    bankedItems += items;
    banksMade += 1;
    streak += 1;
    if (streak > bestStreak) bestStreak = streak;
    if (gain > bestBank) bestBank = gain;
    _carriedKinds.clear();
    bankCooldown = GameTuning.bankCooldownSeconds;
    bankFlash = 1.0;
    onSfx?.call(GameSfx.bank, 1.0);
    onHaptic?.call(GameHaptic.medium);

    floaters.add(
      FloatingText(
        text: '+$gain',
        position: GameTuning.nestCenter + const Offset(0, -0.075),
        color: AppColors.goldAccent,
        fontSize: 24,
        life: 1.05,
      ),
    );

    final bonusParts = <String>[
      if (multiplier > 1.0) 'x${_formatMultiplier(multiplier)} combo',
      if (fullLoad > 0) 'full load +$fullLoad',
      if (timeBonus > 0) '+${_formatSeconds(timeBonus)}s',
    ];
    if (bonusParts.isNotEmpty) {
      floaters.add(
        FloatingText(
          text: bonusParts.join('  '),
          position: GameTuning.nestCenter + const Offset(0, 0.0),
          color: AppColors.secondary,
          fontSize: 14,
          life: 1.15,
        ),
      );
    }

    final nestPx = _toPx(GameTuning.nestCenter);
    _spawnBurst(nestPx, AppColors.goldAccent, count: 10, speedPx: 115);
    _spawnBurst(nestPx, AppColors.secondary, count: 8, speedPx: 90);

    _recordBestIfNeeded();
  }

  void _recordBestIfNeeded() {
    if (score > _bestScore) {
      _bestScore = score;
      onBestScore?.call(score);
    }
    if (score > _bestAtStart) beatBest = true;
  }

  String _formatMultiplier(double value) {
    final text = value.toStringAsFixed(2);
    return text.endsWith('0') ? value.toStringAsFixed(1) : text;
  }

  String _formatSeconds(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  void _spawnBurst(
    Offset centerPx,
    Color color, {
    required int count,
    required double speedPx,
  }) {
    for (var i = 0; i < count; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final speed = speedPx * (0.35 + _random.nextDouble() * 0.85);
      final life = 0.45 + _random.nextDouble() * 0.4;
      sparkles.add(
        Sparkle(
          position: Offset(
            centerPx.dx / _arena.width,
            centerPx.dy / _arena.height,
          ),
          velocity: Offset(
            math.cos(angle) * speed / _arena.width,
            math.sin(angle) * speed / _arena.height,
          ),
          color: color,
          size: 2.4 + _random.nextDouble() * 2.6,
          life: life,
        ),
      );
    }
  }

  void _updateEffects(double step) {
    for (final floater in floaters) {
      floater.life -= step;
      floater.position = floater.position - Offset(0, 0.055 * step);
    }
    floaters.removeWhere((f) => f.life <= 0);

    for (final sparkle in sparkles) {
      sparkle.life -= step;
      sparkle.position = sparkle.position + sparkle.velocity * step;
      sparkle.velocity = sparkle.velocity + Offset(0, 0.35 * step);
    }
    sparkles.removeWhere((s) => s.life <= 0);
  }

  void _finishRound() {
    phase = GamePhase.finished;
    joystick = Offset.zero;
    joystickActive = false;
    _velPx = Offset.zero;
    stunTimer = 0;
    hitStopTimer = 0;
    shakeTimer = 0;
    onSfx?.call(GameSfx.roundEnd, 1.0);
    onHaptic?.call(GameHaptic.medium);

    _recordBestIfNeeded();
    final summary = GameRoundSummary(
      score: score,
      difficulty: difficulty,
      mode: mode,
      dailyModifier: dailyModifier,
      bankedItems: bankedItems,
      droppedItems: droppedItems,
      stolenItems: stolenItems,
      banksMade: banksMade,
      bestBank: bestBank,
      bestStreak: bestStreak,
      hazardsHit: hazardsHit,
      powerUpsCollected: powerUpsCollected,
    );
    lastSummary = summary;
    onRoundFinished?.call(summary);
  }

  // ---------------------------------------------------------------------------
  // Test helpers
  // ---------------------------------------------------------------------------

  @visibleForTesting
  void debugPlaceCrow(Offset normalizedPosition) {
    crowPos = normalizedPosition;
    _velPx = Offset.zero;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetTimeLeft(double seconds) {
    timeLeft = seconds;
  }

  @visibleForTesting
  void debugPlaceShiny(int index, Offset normalizedPosition) {
    shinies[index].position = normalizedPosition;
    shinies[index].active = true;
    shinies[index].age = 1;
    notifyListeners();
  }

  @visibleForTesting
  void debugPlaceHazard(int index, Offset normalizedPosition) {
    hazards[index].position = normalizedPosition;
    notifyListeners();
  }

  @visibleForTesting
  void debugSpawnPowerUp(PowerUpKind kind, Offset normalizedPosition) {
    powerUps.add(
      PowerUpItem(
        kind: kind,
        position: normalizedPosition,
        phase: 0,
      )
        ..active = true
        ..life = GameTuning.powerUpVisibleSeconds
        ..age = 1,
    );
    notifyListeners();
  }

  @visibleForTesting
  void debugSetCarried(int value, {ShinyKind kind = ShinyKind.coin}) {
    _carriedKinds
      ..clear()
      ..addAll(
        List.filled(value.clamp(0, GameTuning.carryCapacity), kind),
      );
    notifyListeners();
  }

  @visibleForTesting
  void debugSetCarriedKinds(List<ShinyKind> kinds) {
    _carriedKinds
      ..clear()
      ..addAll(kinds.take(GameTuning.carryCapacity));
    notifyListeners();
  }
}
