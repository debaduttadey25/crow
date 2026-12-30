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
    this.showTutorial = true,
  });

  final Difficulty difficulty;
  final int initialBestScore;
  final ValueChanged<int> onBestScore;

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
      bestScore: widget.initialBestScore,
      onBestScore: widget.onBestScore,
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
      ),
    );
  }

  Widget _buildArena() {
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
                  painter: ArenaEntitiesPainter(_controller),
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

              // Active power-up badges (non-interactive).
              Positioned(
                top: 10,
                left: 10,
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
                    return const _PausedOverlay();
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        HudChip(
          key: const Key('hud-score'),
          icon: Icons.stars,
          iconColor: AppColors.accent,
          iconSize: 18,
          label: '${controller.score}',
          trailing: controller.nextBankMultiplier > 1.0
              ? _ComboBadge(multiplier: controller.nextBankMultiplier)
              : null,
          semanticLabel: 'Score ${controller.score}',
        ),
        HudChip(
          key: const Key('hud-timer'),
          icon: paused ? Icons.pause : Icons.timer_outlined,
          iconColor: AppColors.secondary,
          iconSize: 18,
          label: paused ? 'Paused' : '${controller.secondsLeft}s',
          semanticLabel: paused
              ? 'Paused'
              : '${controller.secondsLeft} seconds left',
        ),
        HudChip(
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
    ];
    if (badges.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < badges.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          badges[i],
        ],
      ],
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
          Text(
            label,
            style: AppText.labelSm.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Dim layer shown while the round is paused. Not interactive: the pause
/// button in the footer turns into a play button to resume.
class _PausedOverlay extends StatelessWidget {
  const _PausedOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ColoredBox(
        color: AppColors.alpha(AppColors.shadowInk, 0.48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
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
                  size: 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Paused',
                style: AppText.headlineLg.copyWith(color: AppColors.onSurface),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tap play to resume',
                style: AppText.bodyMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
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
                const SizedBox(height: AppSpacing.md),
                if (controller.beatBest)
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
