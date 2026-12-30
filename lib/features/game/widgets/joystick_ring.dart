import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Visual representation of the virtual joystick in the bottom-left corner.
///
/// The ring is always subtly visible at 40% opacity and brightens to 95%
/// while the player is touching the arena, matching the HTML reference.
/// The inner knob follows the current drag offset.
class JoystickRing extends StatelessWidget {
  const JoystickRing({
    super.key,
    required this.offset,
    required this.active,
    this.size = 96,
  });

  /// Direction vector, clamped to unit length.
  final Offset offset;

  /// True while a pointer is held on the arena.
  final bool active;

  final double size;

  static const double _maxTravel = 26;
  static const double _knobSize = 40;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedOpacity(
        key: const Key('joystick-opacity'),
        opacity: active ? 0.95 : 0.40,
        duration: AppMotion.stateChange,
        curve: AppMotion.stateCurve,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.alpha(AppColors.surface, 0.40),
            border: Border.all(
              color: AppColors.alpha(AppColors.onSurface, 0.40),
              width: 2,
            ),
          ),
          child: Center(
            child: Transform.translate(
              offset: Offset(
                offset.dx * _maxTravel,
                offset.dy * _maxTravel,
              ),
              child: Container(
                width: _knobSize,
                height: _knobSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.alpha(AppColors.onSurface, 0.55),
                  border: Border.all(
                    color: AppColors.alpha(AppColors.onSurface, 0.70),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.alpha(AppColors.shadowInk, 0.35),
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
