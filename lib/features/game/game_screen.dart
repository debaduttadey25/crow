import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/services/game_audio.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/crow_mascot.dart';
import '../../core/widgets/hud_chip.dart';
import '../../data/app_settings.dart';
import 'arena_painter.dart';
import 'game_controller.dart';
import 'widgets/joystick_ring.dart';

/// Screen 4 — Playing zone (in-game HUD).
///
/// A minimal translucent HUD sits above and below the rooftop arena: score,
/// timer and carry pills on top, the virtual joystick ring and pause button
/// underneath. The arena itself is driven by [GameController]; dragging
/// anywhere on the arena steers the crow.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.difficulty,
    required this.initialBestScore,
    required this.onBestScore,
    this.mode = GameMode.classic,
    this.onRoundFinished,
    this.showTutorial = true,
  });

  final Difficulty difficulty;
  final GameMode mode;
  final int initialBestScore;
  final ValueChanged<int> onBestScore;
  final ValueChanged<GameRoundSummary>? onRoundFinished;

  /// When true, a short 3-step coach-mark overlay is shown before the round
  /// starts and the simulation clock waits until it is dismissed.
  final bool showTutorial;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _joystickTravelRadius = 44;
  static const double _joystickDeadZone = 5;

  late final GameController _controller;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  /// Exposed so widget tests can fast-forward the round timer.
  @visibleForTesting
  GameController get controller => _controller;

  int? _activePointer;
  Offset _pointerOrigin = Offset.zero;
  int? _tutorialStep;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tutorialStep = widget.showTutorial ? 0 : null;
    _controller = GameController(
      difficulty: widget.difficulty,
      mode: widget.mode,
      bestScore: widget.initialBestScore,
      onBestScore: widget.onBestScore,
      onRoundFinished: widget.onRoundFinished,
      onSfx: (cue, pitch) => GameAudio.instance.sfx(cue, pitch: pitch),
      onHaptic: GameAudio.instance.haptic,
    );
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick).inMicroseconds /
        Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    // Hold the simulation clock until the player dismisses the tutorial.
    if (_tutorialStep != null) return;
    _controller.tick(dt);
  }

  void _nextTutorialStep() {
    final step = _tutorialStep;
    if (step == null) return;
    setState(() {
      _tutorialStep = step + 1 >= _tutorialSteps.length ? null : step + 1;
    });
  }

  void _skipTutorial() {
    if (_tutorialStep == null) return;
    setState(() => _tutorialStep = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the app mid-round pauses the game automatically.
    if (state != AppLifecycleState.resumed && _controller.isPlaying) {
      _releaseJoystick();
      _controller.togglePause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Virtual joystick
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event) {
    if (!_controller.isPlaying || _activePointer != null) return;
    _activePointer = event.pointer;
    _pointerOrigin = event.localPosition;
    _controller.setJoystick(Offset.zero, true);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer || !_controller.isPlaying) return;
    final delta = event.localPosition - _pointerOrigin;
    if (delta.distance < _joystickDeadZone) {
      _controller.setJoystick(Offset.zero, true);
      return;
    }
    _controller.setJoystick(delta / _joystickTravelRadius, true);
  }

  void _handlePointerEnd(PointerEvent event) {
    if (event.pointer == _activePointer) {
      _releaseJoystick();
    }
  }

  void _releaseJoystick() {
    _activePointer = null;
    _controller.setJoystick(Offset.zero, false);
  }

  void _togglePause() {
    if (_controller.isFinished) return;
    _releaseJoystick();
    _controller.togglePause();
  }

  void _resumeFromMenu() {
    if (!_controller.isPaused) return;
    _releaseJoystick();
    _controller.togglePause();
  }

  void _restartFromMenu() {
    _activePointer = null;
    _controller.restart();
  }

  /// Camera shake offset derived from the controller's decaying shake timer.
  Offset get _shakeOffset {
    final timer = _controller.shakeTimer;
    if (timer <= 0) return Offset.zero;
    final ratio = (timer / GameTuning.shakeSeconds).clamp(0.0, 1.0);
    final phase = _controller.clock * 96;
    return Offset(
      math.sin(phase) * GameTuning.shakeMagnitudePx * ratio,
      math.cos(phase * 1.37) * GameTuning.shakeMagnitudePx * 0.65 * ratio,
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  void _playAgain() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.ready);
  }

  void _goHome() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.landing,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tutorialStep = _tutorialStep;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildPlayfield(),
          if (tutorialStep != null)
            _TutorialOverlay(
              stepIndex: tutorialStep,
              onNext: _nextTutorialStep,
              onSkip: _skipTutorial,
            ),
        ],
      ),
    );
  }

  Widget _buildPlayfield() {
    return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF211D46), AppColors.surface, Color(0xFF15152F)],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              40,
              AppSpacing.pageMargin,
              32,
            ),
            child: Column(
              children: [
                // Top HUD bar.
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) => _GameHud(controller: _controller),
                ),
                const SizedBox(height: AppSpacing.md),

                // Rooftop arena.
                Expanded(child: _buildArena()),
                const SizedBox(height: AppSpacing.md),

                // Bottom controls.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ListenableBuilder(
                          listenable: _controller,
                          builder: (context, _) => JoystickRing(
                            offset: _controller.joystick,
                            active: _controller.joystickActive,
                          ),
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) => AppIconButton(
                        key: const Key('pause-btn'),
                        icon: _controller.isPaused
                            ? Icons.play_arrow
                            : Icons.pause,
                        semanticLabel: _controller.isPaused
                            ? 'Resume game'
                            : 'Pause game',
                        onPressed: _controller.isFinished ? null : _togglePause,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildArena() {
    final settings = AppSettingsScope.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.alpha(AppColors.outlineVariant, 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.alpha(AppColors.shadowInk, 0.45),
            offset: const Offset(0, 12),
            blurRadius: 28,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _controller.setArenaSize(size);
            });
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              // The illustrated world shakes on impacts; UI overlays stay put.
              ListenableBuilder(
                listenable: _controller,
                builder: (context, child) => Transform.translate(
                  offset: _shakeOffset,
                  child: child,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Static illustrated rooftop (cached in its own layer).
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: const ArenaBackdropPainter(),
                        isComplex: true,
                        willChange: false,
                        child: const SizedBox.expand(),
                      ),
                    ),

                    // Moving entities.
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: ArenaEntitiesPainter(
                          _controller,
                          skin: settings.skin,
                          nestStyle: settings.nest,
                        ),
                        isComplex: true,
                        willChange: true,
                        child: const SizedBox.expand(),
                      ),
                    ),

                    // Drag surface for the virtual joystick.
                    Listener(
                      key: const Key('arena-drag-surface'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _handlePointerDown,
                      onPointerMove: _handlePointerMove,
                      onPointerUp: _handlePointerEnd,
                      onPointerCancel: _handlePointerEnd,
                      child: const SizedBox.expand(),
                    ),
                  ],
                ),
              ),

              // Active power-up badges (non-interactive).
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: IgnorePointer(
                  child: ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) =>
                        _StatusBadges(controller: _controller),
                  ),
                ),
              ),

              // Pause / round-over states drawn over the arena.
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) {
                  if (_controller.isPaused) {
                    return _PausedOverlay(
                      onResume: _resumeFromMenu,
                      onRestart: _restartFromMenu,
                      onHome: _goHome,
                    );
                  }
                  if (_controller.isFinished) {
                    return _RoundOverOverlay(
                      controller: _controller,
                      onPlayAgain: _playAgain,
                      onHome: _goHome,
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Translucent top HUD: score pill, timer pill and carry indicator.
class _GameHud extends StatelessWidget {
  const _GameHud({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final paused = controller.isPaused;
    final scoreChip = HudChip(
      key: const Key('hud-score'),
      icon: Icons.stars,
      iconColor: AppColors.accent,
      iconSize: 18,
      label: '${controller.score}',
      trailing: controller.nextBankMultiplier > 1.0
          ? _ComboBadge(multiplier: controller.nextBankMultiplier)
          : null,
      semanticLabel: 'Score ${controller.score}',
    );
    final marathon = controller.mode == GameMode.marathon;
    final timerIcon = paused
        ? Icons.pause
        : marathon
        ? Icons.all_inclusive
        : Icons.timer_outlined;
    final timerChip = HudChip(
      key: const Key('hud-timer'),
      icon: timerIcon,
      iconColor: AppColors.secondary,
      iconSize: 18,
      label: paused ? 'Paused' : '${controller.secondsLeft}s',
      semanticLabel: paused
          ? 'Paused'
          : '${controller.secondsLeft} seconds left',
    );
    final carryChip = HudChip(
      key: const Key('hud-carry'),
      horizontalPadding: 16,
      trailingGap: 8,
      label: '${controller.carried}/${controller.capacity}',
      trailing: CarryDots(
        filled: controller.carried,
        total: controller.capacity,
      ),
      semanticLabel:
          'Carrying ${controller.carried} of ${controller.capacity} shinies',
    );

    // Scale each chip down instead of overflowing on narrow phones or when a
    // long combo badge appears beside the score.
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: scoreChip,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: timerChip,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: carryChip,
          ),
        ),
      ],
    );
  }
}

/// Small pill shown beside the score once a combo is building.
class _ComboBadge extends StatelessWidget {
  const _ComboBadge({required this.multiplier});

  final double multiplier;

  String get _label {
    final text = multiplier.toStringAsFixed(2);
    final trimmed = text.replaceFirst(RegExp(r'\.?0+$'), '');
    return 'x$trimmed';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hud-combo'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.primary, 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.alpha(AppColors.primary, 0.70)),
      ),
      child: Text(
        _label,
        style: AppText.labelSm.copyWith(color: AppColors.primary),
      ),
    );
  }
}

/// Active power-up indicators floating in the top-left of the arena.
class _StatusBadges extends StatelessWidget {
  const _StatusBadges({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[
      if (controller.shieldActive)
        _StatusBadge(
          key: const Key('badge-shield'),
          icon: Icons.shield_rounded,
          label: 'Shield',
          color: AppColors.secondary,
        ),
      if (controller.boostTimer > 0)
        _StatusBadge(
          key: const Key('badge-boost'),
          icon: Icons.bolt_rounded,
          label: '${controller.boostTimer.toStringAsFixed(1)}s',
          color: AppColors.accent,
        ),
      if (controller.mode == GameMode.marathon)
        _StatusBadge(
          key: const Key('badge-marathon'),
          icon: Icons.all_inclusive,
          label: 'Marathon +4s/bank',
          color: AppColors.primary,
        ),
      if (controller.dailyModifier != null)
        _StatusBadge(
          key: const Key('badge-daily'),
          icon: controller.dailyModifier!.icon,
          label: controller.dailyModifier!.label,
          color: AppColors.secondary,
        ),
    ];
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: badges,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.82),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.alpha(color, 0.70)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelSm.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pause menu drawn over the arena: resume, restart the round or quit home.
/// The footer pause button still toggles between play and pause.
class _PausedOverlay extends StatelessWidget {
  const _PausedOverlay({
    required this.onResume,
    required this.onRestart,
    required this.onHome,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.alpha(AppColors.shadowInk, 0.58),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 250),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.alpha(AppColors.surfaceContainerHigh, 0.97),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: AppColors.alpha(AppColors.outlineVariant, 0.70),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.alpha(AppColors.surface, 0.88),
                    border: Border.all(
                      color: AppColors.alpha(AppColors.primary, 0.60),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.pause_rounded,
                    size: 32,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Paused',
                  style: AppText.headlineLg.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap play to resume',
                  style: AppText.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppPrimaryButton(
                  key: const Key('resume-btn'),
                  label: 'RESUME',
                  icon: Icons.play_arrow_rounded,
                  height: 48,
                  onPressed: onResume,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppTextButton(
                  key: const Key('restart-btn'),
                  label: 'Restart round',
                  onPressed: onRestart,
                ),
                AppTextButton(
                  key: const Key('quit-btn'),
                  label: 'Quit to Home',
                  foregroundColor: AppColors.error,
                  onPressed: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// End-of-round summary card. Appears only when the 60 second timer expires.
class _RoundOverOverlay extends StatelessWidget {
  const _RoundOverOverlay({
    required this.controller,
    required this.onPlayAgain,
    required this.onHome,
  });

  final GameController controller;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.alpha(AppColors.shadowInk, 0.62),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.alpha(AppColors.surfaceContainerHigh, 0.97),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: AppColors.alpha(AppColors.outlineVariant, 0.70),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.alpha(AppColors.shadowInk, 0.65),
                  offset: const Offset(0, 16),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CrowMascot(size: 52, showStar: true),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  "Time's up!",
                  style: AppText.headlineLg.copyWith(color: AppColors.onSurface),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${controller.score}',
                  key: const Key('final-score'),
                  style: AppText.displayLg.copyWith(
                    color: AppColors.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'points banked',
                  style: AppText.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _ResultStat(
                        statKey: const Key('stat-banked'),
                        label: 'Banked',
                        value: '${controller.bankedItems}',
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        statKey: const Key('stat-dropped'),
                        label: 'Dropped',
                        value: '${controller.droppedItems}',
                        valueColor: controller.droppedItems > 0
                            ? AppColors.error
                            : null,
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        statKey: const Key('stat-streak'),
                        label: 'Streak',
                        value: '${controller.bestStreak}',
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        statKey: const Key('stat-best-bank'),
                        label: 'Top bank',
                        value: '+${controller.bestBank}',
                      ),
                    ),
                  ],
                ),
                if (controller.lastSummary != null &&
                    controller.lastSummary!.feathersEarned > 0) ...[
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      key: const Key('final-feathers'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.emoji_nature_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '+${controller.lastSummary!.feathersEarned} feathers',
                          style: AppText.labelMd.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (controller.beatBest)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.alpha(AppColors.secondary, 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.alpha(AppColors.secondary, 0.70),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 16,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'New best!',
                              style: AppText.labelMd.copyWith(
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Text(
                  'Best: ${controller.bestScore}',
                  key: const Key('final-best'),
                  style: AppText.labelMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  key: const Key('play-again-btn'),
                  label: 'PLAY AGAIN',
                  icon: Icons.replay,
                  height: 52,
                  semanticLabel: 'Play again',
                  onPressed: onPlayAgain,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppTextButton(
                  key: const Key('home-btn'),
                  label: 'Home',
                  onPressed: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TutorialStep {
  const _TutorialStep({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

const List<_TutorialStep> _tutorialSteps = [
  _TutorialStep(
    icon: Icons.pan_tool_alt_rounded,
    title: 'Drag to fly',
    body:
        'Touch and drag anywhere on the rooftop — the crow follows your thumb.',
  ),
  _TutorialStep(
    icon: Icons.diamond_rounded,
    title: 'Collect shinies',
    body: 'Coin 10 · Key 20 · Diamond 30.\nYou can carry three at once.',
  ),
  _TutorialStep(
    icon: Icons.savings_rounded,
    title: 'Bank at the nest',
    body:
        'Fly into the glowing nest at the top to bank your loot. Dodge the cats and guards!',
  ),
];

/// Three-step coach-mark card shown before the first round when the
/// "Show Tutorial" setting is on. The simulation clock waits until the card
/// is dismissed.
class _TutorialOverlay extends StatelessWidget {
  const _TutorialOverlay({
    required this.stepIndex,
    required this.onNext,
    required this.onSkip,
  });

  final int stepIndex;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final step = _tutorialSteps[stepIndex];
    final isLast = stepIndex == _tutorialSteps.length - 1;
    return Material(
      key: const Key('tutorial-overlay'),
      color: AppColors.alpha(AppColors.shadowInk, 0.82),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: AppColors.alpha(AppColors.outlineVariant, 0.70),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.alpha(AppColors.shadowInk, 0.65),
                    offset: const Offset(0, 16),
                    blurRadius: 40,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(
                        color: AppColors.alpha(AppColors.primary, 0.75),
                        width: 2,
                      ),
                    ),
                    child: Icon(step.icon, size: 32, color: AppColors.accent),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Tutorial ${stepIndex + 1} of ${_tutorialSteps.length}',
                    style: AppText.labelMd.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    step.title,
                    style: AppText.headlineLg.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    step.body,
                    textAlign: TextAlign.center,
                    style: AppText.bodyLg.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _tutorialSteps.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        AnimatedContainer(
                          duration: AppMotion.stateChange,
                          width: i == stepIndex ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == stepIndex
                                ? AppColors.accent
                                : AppColors.alpha(
                                    AppColors.onSurfaceVariant,
                                    0.35,
                                  ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    key: const Key('tutorial-next'),
                    label: isLast ? 'GOT IT' : 'NEXT',
                    icon: isLast
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    height: 52,
                    onPressed: onNext,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextButton(
                    key: const Key('tutorial-skip'),
                    label: 'Skip tutorial',
                    onPressed: onSkip,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One compact stat tile in the round-over summary.
class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.statKey,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final Key statKey;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: statKey,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppText.titleMd.copyWith(
            color: valueColor ?? AppColors.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.labelSm.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
