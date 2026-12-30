import 'dart:async';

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
import '../game/arena_painter.dart';

/// Screen 3 — Game starting page (pre-round countdown / ready screen).
///
/// A darkened preview of the rooftop arena sits behind a centred "Ready?"
/// card. The 3-2-1 countdown advances automatically once per second; tapping
/// the card (or the "Tap to start" hint) starts the round immediately.
class ReadyScreen extends StatefulWidget {
  const ReadyScreen({super.key});

  @override
  State<ReadyScreen> createState() => _ReadyScreenState();
}

class _ReadyScreenState extends State<ReadyScreen> {
  static const int _countdownStart = 3;
  static const Duration _stepDuration = Duration(seconds: 1);

  int _count = _countdownStart;
  Timer? _timer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    GameAudio.instance.sfx(GameSfx.countdown);
    _timer = Timer.periodic(_stepDuration, (_) => _onCountdownTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onCountdownTick() {
    if (!mounted || _started) return;
    GameAudio.instance.sfx(GameSfx.countdown);
    if (_count > 1) {
      setState(() => _count -= 1);
    } else {
      _startGame();
    }
  }

  void _startGame() {
    if (_started || !mounted) return;
    _started = true;
    _timer?.cancel();
    final settings = AppSettingsScope.read(context);
    final mode = settings.mode;
    final difficulty = settings.difficulty;
    final daily = mode == GameMode.daily ? DailyChallenge.today() : null;
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.game,
      arguments: GameRouteArgs(
        difficulty: difficulty,
        mode: mode,
        bestScore: settings.bestFor(mode, difficulty, date: daily?.date),
        onBestScore: (score) => settings.recordScore(
          score,
          difficulty: difficulty,
          mode: mode,
          dailyDate: daily?.date,
        ),
        onRoundFinished: settings.recordRound,
        showTutorial: settings.showTutorial,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final mode = settings.mode;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Darkened game arena preview.
          RepaintBoundary(
            child: CustomPaint(
              painter: const ArenaBackdropPainter(
                horizonFraction: 0.34,
                parapetFraction: 0.034,
              ),
              isComplex: true,
              willChange: false,
              child: const SizedBox.expand(),
            ),
          ),
          const RepaintBoundary(
            child: CustomPaint(
              painter: ArenaPreviewEntitiesPainter(),
              isComplex: true,
              willChange: false,
              child: SizedBox.expand(),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.alpha(AppColors.surface, 0.68),
                  AppColors.alpha(AppColors.surface, 0.76),
                  AppColors.alpha(AppColors.surface, 0.86),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                40,
                AppSpacing.pageMargin,
                40,
              ),
              child: Column(
                children: [
                  _ReadyHud(
                    mode: mode,
                    onCancel: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: _ReadyCard(
                              count: _count,
                              onTap: _startGame,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _ModeSelector(mode: mode, onChanged: settings.setMode),
                  const SizedBox(height: AppSpacing.sm),
                  _ModeInfo(
                    mode: mode,
                    difficulty: settings.difficulty,
                    best: settings.bestFor(mode, settings.difficulty),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Top HUD preview: cancel button, score 0, carried 0/3 and the starting
/// timer for the selected mode.
class _ReadyHud extends StatelessWidget {
  const _ReadyHud({required this.mode, required this.onCancel});

  final GameMode mode;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final startSeconds = mode == GameMode.marathon ? 20 : 60;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIconButton(
          key: const Key('ready-back-btn'),
          icon: Icons.arrow_back,
          semanticLabel: 'Cancel and return',
          onPressed: onCancel,
        ),
        const SizedBox(width: AppSpacing.sm),
        // Chips wrap onto a second line on very narrow / large-text layouts
        // instead of overflowing the HUD row.
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.xs,
            spacing: AppSpacing.sm,
            children: [
              const HudChip(
                key: Key('ready-score'),
                icon: Icons.stars,
                iconColor: AppColors.accent,
                iconSize: 16,
                horizontalPadding: AppSpacing.sm,
                label: '0',
                semanticLabel: 'Score 0',
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HudChip(
                    key: Key('ready-carry'),
                    icon: Icons.diamond,
                    iconColor: AppColors.accent,
                    iconSize: 16,
                    horizontalPadding: AppSpacing.sm,
                    label: '0/3',
                    semanticLabel: 'Carrying 0 of 3 shinies',
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  HudChip(
                    key: const Key('ready-timer'),
                    icon: mode == GameMode.marathon
                        ? Icons.all_inclusive
                        : Icons.timer_outlined,
                    iconColor: AppColors.secondary,
                    iconSize: 16,
                    horizontalPadding: AppSpacing.sm,
                    label: '${startSeconds}s',
                    semanticLabel: 'Timer $startSeconds seconds',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Three-way pill selector for Classic, Marathon and Daily modes.
class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.mode, required this.onChanged});

  final GameMode mode;
  final ValueChanged<GameMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.alpha(AppColors.outlineVariant, 0.55),
        ),
      ),
      child: Row(
        children: [
          for (final option in GameMode.values)
            Expanded(
              child: _ModePill(
                key: Key('mode-${option.name}'),
                label: option.label,
                selected: option == mode,
                onTap: () => onChanged(option),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      pressedScale: 0.96,
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.labelMd.copyWith(
                  color: selected
                      ? AppColors.deepIndigo
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contextual description + personal best for the selected mode.
class _ModeInfo extends StatelessWidget {
  const _ModeInfo({
    required this.mode,
    required this.difficulty,
    required this.best,
  });

  final GameMode mode;
  final Difficulty difficulty;
  final int best;

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case GameMode.classic:
        return _InfoLine(
          key: const Key('mode-info'),
          icon: Icons.timer_outlined,
          color: AppColors.onSurfaceVariant,
          text: '60s heist · Best on ${difficulty.label}: $best',
        );
      case GameMode.marathon:
        return _InfoLine(
          key: const Key('mode-info'),
          icon: Icons.all_inclusive,
          color: AppColors.accent,
          text: 'Start with 20s · every bank adds +4s · Best: $best',
        );
      case GameMode.daily:
        final daily = DailyChallenge.today();
        return _InfoLine(
          key: const Key('mode-info'),
          icon: daily.modifier.icon,
          color: AppColors.secondary,
          text:
              'Daily · ${daily.modifier.label}: ${daily.modifier.description}'
              ' · Best today: $best',
        );
    }
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.72),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.alpha(color, 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.labelSm.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centred "Ready?" card with crow emblem, instructions and countdown.
class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      pressedScale: 0.98,
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.alpha(AppColors.surfaceContainerHigh, 0.95),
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('ready-card'),
            onTap: onTap,
            focusColor: AppColors.alpha(AppColors.accent, 0.15),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Small crow mascot icon.
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: AppColors.alpha(AppColors.accent, 0.60),
                      ),
                    ),
                    child: const CrowMascot(
                      size: 48,
                      semanticLabel: 'Crow mascot',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Ready?',
                    style: AppText.headlineLg.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      'Drag to move. Collect shinies. Return to nest.',
                      textAlign: TextAlign.center,
                      style: AppText.bodyLg.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 3-2-1 countdown indicator.
                  Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.primary, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.alpha(AppColors.primary, 0.35),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: AnimatedSwitcher(
                      duration: AppMotion.surfaceEnter,
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 1.35,
                              end: 1.0,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        '$count',
                        key: ValueKey<int>(count),
                        style: AppText.displayLgMobile.copyWith(
                          color: AppColors.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Tap to start',
                    style: AppText.labelMd.copyWith(color: AppColors.secondary),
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
