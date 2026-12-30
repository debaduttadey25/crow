import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/rooftop_background.dart';
import '../../core/widgets/setting_controls.dart';
import '../../data/app_settings.dart';

/// Tracks the two-tap confirmation flow for resetting the best score.
enum _ResetStep { idle, confirm, done }

/// Screen 2 — Settings.
///
/// The same dusk rooftop background as the landing screen sits under an 85%
/// deep-indigo overlay. Preferences are grouped in elevated cards with
/// 48px+ touch targets and are persisted as they change.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  _ResetStep _resetStep = _ResetStep.idle;

  void _handleResetPressed(AppSettings settings) {
    if (_resetStep == _ResetStep.confirm) {
      settings.resetBestScore();
      setState(() => _resetStep = _ResetStep.done);
    } else {
      setState(() => _resetStep = _ResetStep.confirm);
    }
  }

  String get _resetLabel => switch (_resetStep) {
    _ResetStep.idle => 'Reset Best Score',
    _ResetStep.confirm => 'Tap again to confirm',
    _ResetStep.done => 'Best Score Reset',
  };

  String _resetHint(int bestScore) => switch (_resetStep) {
    _ResetStep.idle => bestScore > 0
        ? 'Clears your saved score of $bestScore. Requires confirmation.'
        : 'No saved score yet. Your best is 0.',
    _ResetStep.confirm => 'This will permanently reset your best score to 0.',
    _ResetStep.done => 'Best score cleared to 0.',
  };

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);

    return Scaffold(
      body: RooftopBackground(
        scrim: ColoredBox(color: AppColors.alpha(AppColors.surface, 0.85)),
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
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          onBack: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Audio & haptics.
                        SettingCard(
                          children: [
                            ToggleRow(
                              label: 'Sound',
                              value: settings.sound,
                              onChanged: settings.setSound,
                            ),
                            ToggleRow(
                              label: 'Music',
                              value: settings.music,
                              onChanged: settings.setMusic,
                            ),
                            ToggleRow(
                              label: 'Vibration',
                              value: settings.vibration,
                              onChanged: settings.setVibration,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Difficulty & tutorial.
                        SettingCard(
                          children: [
                            _DifficultySection(
                              value: settings.difficulty,
                              onChanged: settings.setDifficulty,
                            ),
                            ToggleRow(
                              label: 'Show Tutorial',
                              value: settings.showTutorial,
                              onChanged: settings.setShowTutorial,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Profile, stats and cosmetic collection.
                        SettingCard(
                          divider: false,
                          children: [
                            AppTextButton(
                              key: const Key('profile-link-btn'),
                              label: 'Profile, Stats & Collection',
                              icon: Icons.person_rounded,
                              expand: true,
                              onPressed: () =>
                                  Navigator.of(context).pushNamed(
                                    AppRoutes.profile,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Destructive action with confirmation hint.
                        SettingCard(
                          divider: false,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                children: [
                                  AppTextButton(
                                    key: const Key('reset-score-btn'),
                                    label: _resetLabel,
                                    expand: true,
                                    foregroundColor: AppColors.error,
                                    hoverColor: AppColors.alpha(
                                      AppColors.error,
                                      0.10,
                                    ),
                                    onPressed: () =>
                                        _handleResetPressed(settings),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    _resetHint(settings.bestScore),
                                    key: const Key('reset-hint'),
                                    textAlign: TextAlign.center,
                                    style: AppText.bodyMd.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const _Footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIconButton(
          key: const Key('settings-back-btn'),
          icon: Icons.arrow_back,
          semanticLabel: 'Back to landing',
          onPressed: onBack,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            'Settings',
            style: AppText.headlineLg.copyWith(color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }
}

class _DifficultySection extends StatelessWidget {
  const _DifficultySection({required this.value, required this.onChanged});

  final Difficulty value;
  final ValueChanged<Difficulty> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Difficulty',
            style: AppText.bodyLg.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: AppColors.alpha(AppColors.outlineVariant, 0.50),
              ),
            ),
            child: Row(
              children: [
                for (var i = 0; i < Difficulty.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _DifficultySegment(
                      difficulty: Difficulty.values[i],
                      selected: Difficulty.values[i] == value,
                      onTap: () => onChanged(Difficulty.values[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultySegment extends StatelessWidget {
  const _DifficultySegment({
    required this.difficulty,
    required this.selected,
    required this.onTap,
  });

  final Difficulty difficulty;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${difficulty.label} difficulty',
      child: AnimatedContainer(
        duration: AppMotion.stateChange,
        curve: AppMotion.stateCurve,
        height: 48,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.alpha(AppColors.shadowInk, 0.25),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(AppRadius.md),
            focusColor: AppColors.alpha(AppColors.accent, 0.20),
            child: Center(
              child: Text(
                difficulty.label,
                style: AppText.labelMd.copyWith(
                  color: selected
                      ? AppColors.onPrimary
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

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'v1.0',
            style: AppText.labelSm.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Made with Flutter',
            style: AppText.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
