import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Translucent, pill-shaped HUD element.
///
/// Used for the best-score chip, the in-game score / timer chips and the
/// ready-screen status row. Text uses tabular figures so counters do not
/// jitter as they change.
class HudChip extends StatelessWidget {
  const HudChip({
    super.key,
    required this.label,
    this.icon,
    this.iconColor = AppColors.accent,
    this.iconSize = 18,
    this.trailing,
    this.trailingGap = 8,
    this.leadingGap = 4,
    this.horizontalPadding = 16,
    this.borderColor,
    this.shadowBlur = 12,
    this.semanticLabel,
    this.labelColor = AppColors.onSurface,
  });

  final String label;
  final IconData? icon;
  final Color iconColor;
  final double iconSize;
  final Widget? trailing;
  final double trailingGap;
  final double leadingGap;
  final double horizontalPadding;
  final Color? borderColor;
  final double shadowBlur;
  final String? semanticLabel;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.alpha(AppColors.surface, 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: borderColor ?? AppColors.alpha(AppColors.outlineVariant, 0.60),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.alpha(AppColors.shadowInk, 0.45),
            offset: const Offset(0, 4),
            blurRadius: shadowBlur,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: iconColor),
            SizedBox(width: leadingGap),
          ],
          Text(
            label,
            style: AppText.labelMd.copyWith(
              color: labelColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: trailingGap),
            trailing!,
          ],
        ],
      ),
    );

    final semantic = semanticLabel;
    if (semantic == null) return chip;
    return Semantics(label: semantic, excludeSemantics: true, child: chip);
  }
}

/// The best-score chip pinned to the top of the landing screen.
class BestScoreChip extends StatelessWidget {
  const BestScoreChip({super.key, required this.bestScore});

  final int bestScore;

  @override
  Widget build(BuildContext context) {
    return HudChip(
      icon: Icons.emoji_events,
      iconColor: AppColors.accent,
      iconSize: 18,
      label: 'Best: $bestScore',
      borderColor: AppColors.alpha(AppColors.accent, 0.60),
      shadowBlur: 14,
      semanticLabel: 'Best score: $bestScore',
    );
  }
}

/// Three small shiny dots that fill up as the crow carries loot.
class CarryDots extends StatelessWidget {
  const CarryDots({
    super.key,
    required this.filled,
    this.total = 3,
    this.size = 8,
  });

  final int filled;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          AnimatedContainer(
            duration: AppMotion.stateChange,
            curve: AppMotion.stateCurve,
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? AppColors.accent : AppColors.surface,
              border: Border.all(color: AppColors.accent, width: 1),
              boxShadow: i < filled
                  ? [
                      BoxShadow(
                        color: AppColors.alpha(AppColors.accent, 0.65),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}
