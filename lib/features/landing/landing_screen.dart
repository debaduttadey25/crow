import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/crow_mascot.dart';
import '../../core/widgets/hud_chip.dart';
import '../../core/widgets/rooftop_background.dart';
import '../../data/app_settings.dart';

/// Screen 1 — Landing.
///
/// Full-bleed dusk rooftop illustration, a single clear call to action
/// (PLAY) and a quiet Settings link. The best-score chip reads from the
/// saved profile and updates when the score is reset in Settings.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _openReady(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.ready);
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.settings);
  }

  void _openProfile(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);

    return Scaffold(
      body: RooftopBackground(
        scrim: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.alpha(AppColors.surface, 0.70),
                AppColors.alpha(AppColors.surface, 0.35),
                AppColors.alpha(AppColors.surface, 0.90),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              48,
              AppSpacing.pageMargin,
              40,
            ),
            child: Column(
              children: [
                // Top bar: best score chip + profile / collection shortcut.
                Row(
                  children: [
                    BestScoreChip(bestScore: settings.bestScore),
                    const Spacer(),
                    AppIconButton(
                      key: const Key('profile-btn'),
                      icon: Icons.person_rounded,
                      semanticLabel: 'Profile and collection',
                      onPressed: () => _openProfile(context),
                    ),
                  ],
                ),

                // Centre brand hero. Scrolls instead of overflowing on very
                // short screens or with large accessibility text.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 24, bottom: 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const _BrandEmblem(),
                                const SizedBox(height: AppSpacing.md),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 320),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      "Crow's Cache",
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      style: AppText.displayLgMobile.copyWith(
                                        shadows: [
                                          Shadow(
                                            color: AppColors.alpha(
                                              AppColors.shadowInk,
                                              0.85,
                                            ),
                                            offset: const Offset(0, 4),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                const _Tagline(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom action stack.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppPrimaryButton(
                      key: const Key('play-btn'),
                      label: 'PLAY',
                      icon: Icons.play_arrow,
                      semanticLabel: 'Play',
                      onPressed: () => _openReady(context),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextButton(
                      key: const Key('settings-btn'),
                      label: 'Settings',
                      onPressed: () => _openSettings(context),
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
}

/// 80 x 80 gold-rimmed squircle holding the crow mascot.
class _BrandEmblem extends StatelessWidget {
  const _BrandEmblem();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.85),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.alpha(AppColors.accent, 0.70),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.alpha(AppColors.shadowInk, 0.55),
            offset: const Offset(0, 12),
            blurRadius: 28,
          ),
        ],
      ),
      child: const CrowMascot(
        size: 56,
        showStar: true,
        semanticLabel: 'Crow mascot logo',
      ),
    );
  }
}

/// Translucent tagline pill beneath the title.
class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.65),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.alpha(AppColors.outlineVariant, 0.40),
        ),
      ),
      child: Text(
        "Steal shiny. Bank it. Don't get caught.",
        textAlign: TextAlign.center,
        style: AppText.bodyLg.copyWith(color: AppColors.onSurface),
      ),
    );
  }
}
