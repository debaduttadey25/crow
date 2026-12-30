import 'package:material_ui/material_ui.dart';

/// Full-bleed dusk rooftop illustration used on the landing and settings
/// screens, with a readability scrim layered between the art and content.
class RooftopBackground extends StatelessWidget {
  const RooftopBackground({
    super.key,
    required this.scrim,
    required this.child,
  });

  static const String assetPath = 'assets/images/rooftop_bg.png';

  final Widget scrim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          assetPath,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          excludeFromSemantics: true,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        ),
        scrim,
        child,
      ],
    );
  }
}
