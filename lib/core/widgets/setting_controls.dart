import 'package:material_ui/material_ui.dart';

import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Elevated dusk-purple card with 16px corners, a soft ink shadow and
/// hairline dividers between grouped rows.
class SettingCard extends StatelessWidget {
  const SettingCard({super.key, required this.children, this.divider = true});

  final List<Widget> children;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surfaceContainerHigh, 0.95),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.alpha(AppColors.outlineVariant, 0.60),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.alpha(AppColors.shadowInk, 0.50),
            offset: const Offset(0, 10),
            blurRadius: 28,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0 && divider)
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.alpha(AppColors.outlineVariant, 0.40),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Thumb-friendly settings row with a label and an animated switch.
///
/// The entire 56px-tall row is the touch target.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      toggled: value,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              GameAudio.instance.sfx(GameSfx.click);
              GameAudio.instance.haptic(GameHaptic.selection);
              onChanged(!value);
            },
            hoverColor: AppColors.alpha(AppColors.creamText, 0.04),
            focusColor: AppColors.alpha(AppColors.accent, 0.18),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppText.bodyLg.copyWith(color: AppColors.onSurface),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SettingSwitch(value: value),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated pill switch matching the reference: 56 x 32 track, 24px thumb,
/// muted teal when on, deep indigo with an outline when off.
class SettingSwitch extends StatelessWidget {
  const SettingSwitch({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 32,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: AppMotion.stateChange,
            curve: AppMotion.stateCurve,
            width: 56,
            height: 32,
            decoration: BoxDecoration(
              color: value ? AppColors.secondary : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: value ? AppColors.secondary : AppColors.outlineVariant,
              ),
            ),
          ),
          AnimatedPositioned(
            duration: AppMotion.stateChange,
            curve: AppMotion.stateCurve,
            left: value ? 27 : 4,
            top: 4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? AppColors.onSecondary : AppColors.onSurfaceVariant,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.alpha(AppColors.shadowInk, 0.30),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
