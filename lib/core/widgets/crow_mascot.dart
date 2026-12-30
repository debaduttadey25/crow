import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Friendly cartoon crow mascot rendered as crisp vector art.
///
/// The artwork matches the brand emblem used across the landing and
/// ready screens: round indigo body, shiny cream eye, golden-orange beak
/// and an optional glinting star.
class CrowMascot extends StatelessWidget {
  const CrowMascot({
    super.key,
    this.size = 56,
    this.showStar = false,
    this.outlineColor = AppColors.duskPurple,
    this.wingColor = AppColors.surfaceContainer,
    this.bodyColor = AppColors.deepIndigo,
    this.semanticLabel,
  });

  final double size;
  final bool showStar;
  final Color outlineColor;
  final Color wingColor;
  final Color bodyColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final art = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _CrowMascotPainter(
          showStar: showStar,
          outlineColor: outlineColor,
          wingColor: wingColor,
          bodyColor: bodyColor,
        ),
      ),
    );

    final label = semanticLabel;
    if (label == null) {
      return ExcludeSemantics(child: art);
    }
    return Semantics(image: true, label: label, child: art);
  }
}

class _CrowMascotPainter extends CustomPainter {
  const _CrowMascotPainter({
    required this.showStar,
    required this.outlineColor,
    required this.wingColor,
    required this.bodyColor,
  });

  final bool showStar;
  final Color outlineColor;
  final Color wingColor;
  final Color bodyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 64.0;
    canvas.save();
    canvas.scale(scale, scale);
    paintCrowMascot(
      canvas,
      bodyColor: bodyColor,
      outlineColor: outlineColor,
      wingColor: wingColor,
      showStar: showStar,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CrowMascotPainter oldDelegate) {
    return oldDelegate.showStar != showStar ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.wingColor != wingColor ||
        oldDelegate.bodyColor != bodyColor;
  }
}

/// Paints the crow mascot inside a 64 x 64 logical box.
///
/// Callers are responsible for translating/scaling the canvas so that the
/// origin maps to the top-left of the 64 x 64 box.
void paintCrowMascot(
  Canvas canvas, {
  Color bodyColor = AppColors.deepIndigo,
  Color outlineColor = AppColors.duskPurple,
  Color wingColor = AppColors.surfaceContainer,
  bool showStar = false,
  double strokeWidth = 2.0,
}) {
  final bodyPaint = Paint()..color = bodyColor;
  final outlinePaint = Paint()
    ..color = outlineColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth;

  // Body.
  final bodyRect = Rect.fromCenter(
    center: const Offset(32, 39),
    width: 32,
    height: 30,
  );
  canvas.drawOval(bodyRect, bodyPaint);
  canvas.drawOval(bodyRect, outlinePaint);

  // Head.
  final headCenter = const Offset(32, 23);
  canvas.drawCircle(headCenter, 12, bodyPaint);
  canvas.drawCircle(headCenter, 12, outlinePaint);

  // Wing.
  final wing = Path()
    ..moveTo(18, 36)
    ..cubicTo(15, 44, 21, 51, 29, 48)
    ..cubicTo(26, 43, 24, 38, 18, 36)
    ..close();
  canvas.drawPath(wing, Paint()..color = wingColor);

  // Shiny eye.
  canvas.drawCircle(const Offset(35, 21), 4, Paint()..color = AppColors.creamText);
  canvas.drawCircle(const Offset(36, 21), 2.2, Paint()..color = AppColors.deepIndigo);
  canvas.drawCircle(const Offset(37, 19.8), 0.9, Paint()..color = Colors.white);

  // Small golden-orange beak.
  final beak = Path()
    ..moveTo(42, 21)
    ..lineTo(52, 24)
    ..lineTo(42, 27)
    ..close();
  canvas.drawPath(beak, Paint()..color = AppColors.goldAccent);
  canvas.drawPath(
    beak,
    Paint()
      ..color = AppColors.sunsetOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round,
  );

  if (showStar) {
    final star = Path()
      ..moveTo(51, 12)
      ..lineTo(52.4, 15.2)
      ..lineTo(55.6, 16.6)
      ..lineTo(52.4, 18)
      ..lineTo(51, 21.2)
      ..lineTo(49.6, 18)
      ..lineTo(46.4, 16.6)
      ..lineTo(49.6, 15.2)
      ..close();
    canvas.drawPath(star, Paint()..color = AppColors.goldAccent);
  }
}

/// Draws a soft four-point glint star centred on [center].
void drawGlint(
  Canvas canvas,
  Offset center,
  double radius,
  Color color, {
  double waist = 0.28,
}) {
  final inner = radius * waist;
  final path = Path()
    ..moveTo(center.dx, center.dy - radius)
    ..lineTo(center.dx + inner, center.dy - inner)
    ..lineTo(center.dx + radius, center.dy)
    ..lineTo(center.dx + inner, center.dy + inner)
    ..lineTo(center.dx, center.dy + radius)
    ..lineTo(center.dx - inner, center.dy + inner)
    ..lineTo(center.dx - radius, center.dy)
    ..lineTo(center.dx - inner, center.dy - inner)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}
