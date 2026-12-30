import 'package:material_ui/material_ui.dart';

import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Gives any tappable child a springy press response.
///
/// Matches the HTML references: buttons compress to 95% (`active:scale-95`)
/// or slide down 2px (`active:translate-y-0.5`), over 120ms ease-out.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.95,
    this.pressedOffsetY = 0,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final double pressedOffsetY;
  final bool enabled;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant PressableScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: AppMotion.stateChange,
        curve: AppMotion.stateCurve,
        child: AnimatedContainer(
          duration: AppMotion.stateChange,
          curve: AppMotion.stateCurve,
          transform: Matrix4.translationValues(
            0,
            _pressed ? widget.pressedOffsetY : 0,
            0,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Large sunset-orange call-to-action button with a chunky 3D base.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 56,
    this.expand = true,
    this.semanticLabel,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final handleTap = enabled
        ? () {
            GameAudio.instance.sfx(GameSfx.click);
            GameAudio.instance.haptic(GameHaptic.selection);
            onPressed!.call();
          }
        : null;
    final content = SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 26, color: AppColors.onPrimary),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.headlineMd.copyWith(
                  color: AppColors.onPrimary,
                  letterSpacing: 0.55,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      child: PressableScale(
        pressedScale: 0.995,
        pressedOffsetY: 2,
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: [
              const BoxShadow(
                color: AppColors.primaryShadow,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
              BoxShadow(
                color: AppColors.alpha(AppColors.shadowInk, 0.55),
                offset: const Offset(0, 14),
                blurRadius: 28,
              ),
            ],
          ),
          child: Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: handleTap,
              excludeFromSemantics: true,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              focusColor: AppColors.alpha(AppColors.accent, 0.25),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet text button (the "Settings" action on the landing screen).
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.foregroundColor = AppColors.onSurface,
    this.hoverColor,
    this.semanticLabel,
    this.expand = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color foregroundColor;
  final Color? hoverColor;
  final String? semanticLabel;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final handleTap = onPressed == null
        ? null
        : () {
            GameAudio.instance.sfx(GameSfx.click);
            GameAudio.instance.haptic(GameHaptic.selection);
            onPressed!.call();
          };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel ?? label,
      child: PressableScale(
        pressedScale: 0.95,
        enabled: onPressed != null,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: handleTap,
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            hoverColor: hoverColor ?? AppColors.alpha(AppColors.surfaceContainerHigh, 0.7),
            focusColor: AppColors.alpha(AppColors.accent, 0.2),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              width: expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: foregroundColor),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppText.labelLg.copyWith(color: foregroundColor),
                    ),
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

/// 48 x 48 rounded icon button used for back and pause actions.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.size = 48,
    this.showShadow = true,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final handleTap = onPressed == null
        ? null
        : () {
            GameAudio.instance.sfx(GameSfx.click);
            GameAudio.instance.haptic(GameHaptic.selection);
            onPressed!.call();
          };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      child: PressableScale(
        pressedScale: 0.95,
        enabled: onPressed != null,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.alpha(AppColors.surfaceContainerHigh, 0.90),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: AppColors.alpha(AppColors.outlineVariant, 0.60),
            ),
            boxShadow: showShadow
                ? [
                    BoxShadow(
                      color: AppColors.alpha(AppColors.shadowInk, 0.45),
                      offset: const Offset(0, 6),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: handleTap,
              excludeFromSemantics: true,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              hoverColor: AppColors.alpha(AppColors.surfaceContainerHigh, 0.95),
              focusColor: AppColors.alpha(AppColors.accent, 0.25),
              child: Center(
                child: Icon(icon, size: 24, color: AppColors.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
