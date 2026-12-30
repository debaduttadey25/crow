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
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.game,
      arguments: GameRouteArgs(
        difficulty: settings.difficulty,
        bestScore: settings.bestScore,
        onBestScore: settings.recordScore,
        showTutorial: settings.showTutorial,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    onCancel: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Center(
                      child: _ReadyCard(
                        count: _count,
                        onTap: _startGame,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Top HUD preview: cancel button, score 0, carried 0/3 and timer 60s.
class _ReadyHud extends StatelessWidget {
  const _ReadyHud({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIconButton(
          key: const Key('ready-back-btn'),
          icon: Icons.arrow_back,
          semanticLabel: 'Cancel and return',
          onPressed: onCancel,
        ),
        const SizedBox(width: AppSpacing.sm),
        const HudChip(
          key: Key('ready-score'),
          icon: Icons.stars,
          iconColor: AppColors.accent,
          iconSize: 16,
          horizontalPadding: AppSpacing.sm,
          label: '0',
          semanticLabel: 'Score 0',
        ),
        const Spacer(),
        const HudChip(
          key: Key('ready-carry'),
          icon: Icons.diamond,
          iconColor: AppColors.accent,
          iconSize: 16,
          horizontalPadding: AppSpacing.sm,
          label: '0/3',
          semanticLabel: 'Carrying 0 of 3 shinies',
        ),
        const SizedBox(width: AppSpacing.sm),
        const HudChip(
          key: Key('ready-timer'),
          icon: Icons.timer_outlined,
          iconColor: AppColors.secondary,
          iconSize: 16,
          horizontalPadding: AppSpacing.sm,
          label: '60s',
          semanticLabel: 'Timer 60 seconds',
        ),
      ],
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
