import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/crow_mascot.dart';
import '../../data/app_settings.dart';
import 'game_controller.dart';

// -----------------------------------------------------------------------------
// Backdrop
// -----------------------------------------------------------------------------

/// Static illustrated rooftop-at-dusk backdrop for the arena.
///
/// The scene is split into a thin band of dusk sky and skyline at the top, a
/// brick parapet strung with warm fairy lights, and a large rooftop floor
/// where the game takes place. All measurements are relative to the canvas
/// so the art scales cleanly from small phones to tablets.
class ArenaBackdropPainter extends CustomPainter {
  const ArenaBackdropPainter({
    this.horizonFraction = 0.115,
    this.parapetFraction = 0.032,
    this.seed = 11,
  });

  /// Height of the back edge of the roof as a fraction of the canvas.
  final double horizonFraction;

  /// Thickness of the parapet wall beneath the skyline.
  final double parapetFraction;

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final horizonY = h * horizonFraction;
    final parapetBottom = horizonY + h * parapetFraction;
    final unit = w / 342.0;

    _paintSky(canvas, size, horizonY, unit);
    _paintSkyline(
      canvas,
      size,
      baseY: horizonY,
      maxHeight: h * 0.085,
      color: const Color(0xFF433166),
      seed: seed,
      unit: unit,
      bright: true,
    );
    _paintSkyline(
      canvas,
      size,
      baseY: horizonY + 1,
      maxHeight: h * 0.064,
      color: const Color(0xFF272049),
      seed: seed + 5,
      unit: unit,
      bright: false,
    );
    _paintParapet(canvas, size, horizonY, parapetBottom, unit);
    _paintFloor(canvas, size, horizonY, parapetBottom, unit);
    _paintStringLights(canvas, size, horizonY, parapetBottom, unit);
    _paintVignette(canvas, size);
  }

  void _paintSky(Canvas canvas, Size size, double horizonY, double unit) {
    final w = size.width;
    final h = size.height;
    final skyRect = Rect.fromLTWH(0, 0, w, horizonY);

    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            AppColors.nightSky,
            Color(0xFF2A2152),
            Color(0xFF4B2F60),
            AppColors.horizonGlow,
            AppColors.sunsetOrange,
          ],
          stops: const [0.0, 0.32, 0.60, 0.86, 1.0],
        ).createShader(skyRect),
    );

    // Low sun glow spilling over the skyline.
    final sunCenter = Offset(w * 0.76, horizonY - h * 0.004);
    final glowRadius = w * 0.62;
    canvas.drawCircle(
      sunCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.alpha(AppColors.brightGold, 0.55),
            AppColors.alpha(AppColors.sunsetOrange, 0.30),
            AppColors.alpha(AppColors.sunsetOrange, 0.0),
          ],
          stops: const [0.0, 0.36, 1.0],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: glowRadius)),
    );

    // Half-set sun, clipped by the horizon.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, horizonY));
    canvas.drawCircle(
      sunCenter,
      w * 0.115,
      Paint()..color = const Color(0xFFFFD98A),
    );
    canvas.restore();

    // Soft cloud bands.
    final clouds = [
      (Offset(w * 0.16, horizonY - h * 0.055), w * 0.34, h * 0.011, 0.26),
      (Offset(w * 0.50, horizonY - h * 0.082), w * 0.26, h * 0.008, 0.18),
      (Offset(w * 0.86, horizonY - h * 0.05), w * 0.30, h * 0.012, 0.24),
      (Offset(w * 0.30, horizonY - h * 0.022), w * 0.44, h * 0.009, 0.20),
    ];
    for (final (center, width, height, opacity) in clouds) {
      _paintCloud(canvas, center, width, height, opacity);
    }

    // Early evening stars.
    final rnd = math.Random(seed + 21);
    final starPaint = Paint();
    final starCount = horizonY < 90 ? 16 : 26;
    for (var i = 0; i < starCount; i++) {
      final x = rnd.nextDouble() * w;
      final y = rnd.nextDouble() * horizonY * 0.58;
      final radius = (0.5 + rnd.nextDouble() * 1.1) * unit;
      starPaint.color = AppColors.alpha(
        AppColors.creamText,
        0.25 + rnd.nextDouble() * 0.5,
      );
      canvas.drawCircle(Offset(x, y), radius, starPaint);
    }
  }

  void _paintCloud(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double opacity,
  ) {
    final soft = AppColors.alpha(const Color(0xFFB36B8C), opacity * 0.55);
    final warm = AppColors.alpha(const Color(0xFFFFB07A), opacity);
    final rect = Rect.fromCenter(center: center, width: width, height: height * 2.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(height * 1.2)),
      Paint()..color = warm,
    );
    // A couple of puffs make the band read as a cloud.
    canvas.drawCircle(
      Offset(center.dx - width * 0.18, center.dy - height * 0.7),
      height * 1.7,
      Paint()..color = soft,
    );
    canvas.drawCircle(
      Offset(center.dx + width * 0.14, center.dy - height * 0.4),
      height * 1.3,
      Paint()..color = soft,
    );
  }

  void _paintSkyline(
    Canvas canvas,
    Size size, {
    required double baseY,
    required double maxHeight,
    required Color color,
    required int seed,
    required double unit,
    required bool bright,
  }) {
    final w = size.width;
    final rnd = math.Random(seed);
    final buildingPaint = Paint()..color = color;
    final windowPaint = Paint();

    var x = -12 * unit;
    while (x < w + 8 * unit) {
      final bw = (17 + rnd.nextDouble() * 25) * unit;
      final bh = maxHeight * (0.34 + rnd.nextDouble() * 0.66);
      final top = baseY - bh;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, bw, bh + 2),
          Radius.circular(1.4 * unit),
        ),
        buildingPaint,
      );

      // Rooftop silhouette details: antennas, water towers, stepped crowns.
      final variant = rnd.nextInt(5);
      if (variant == 0) {
        final ax = x + bw * (0.3 + rnd.nextDouble() * 0.4);
        canvas.drawRect(
          Rect.fromLTWH(ax, top - 9 * unit, 1.3 * unit, 9 * unit),
          buildingPaint,
        );
        canvas.drawCircle(
          Offset(ax + 0.65 * unit, top - 9.5 * unit),
          1.5 * unit,
          Paint()..color = AppColors.alpha(AppColors.sunsetOrange, 0.85),
        );
      } else if (variant == 1 && bw > 22 * unit) {
        final cx = x + bw * 0.5;
        canvas.drawRect(
          Rect.fromLTWH(cx - 4 * unit, top - 8.5 * unit, 8 * unit, 7 * unit),
          buildingPaint,
        );
        final roof = Path()
          ..moveTo(cx - 5.6 * unit, top - 8.5 * unit)
          ..lineTo(cx, top - 12.5 * unit)
          ..lineTo(cx + 5.6 * unit, top - 8.5 * unit)
          ..close();
        canvas.drawPath(roof, buildingPaint);
        canvas.drawRect(
          Rect.fromLTWH(cx - 3.2 * unit, top - 1.5 * unit, 1 * unit, 2 * unit),
          buildingPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + 2.2 * unit, top - 1.5 * unit, 1 * unit, 2 * unit),
          buildingPaint,
        );
      } else if (variant == 2) {
        canvas.drawRect(
          Rect.fromLTWH(x + bw * 0.26, top - 4 * unit, bw * 0.48, 4.5 * unit),
          buildingPaint,
        );
      }

      // Lit windows.
      final cell = (bright ? 5.0 : 5.4) * unit;
      final pad = 3 * unit;
      if (bw > cell + pad * 2) {
        final cols = ((bw - pad * 2 + 1.6 * unit) / (cell + 1.6 * unit)).floor();
        final rows = ((bh - pad + 1.4 * unit) / (cell + 1.4 * unit)).floor();
        for (var c = 0; c < cols; c++) {
          for (var r = 0; r < rows; r++) {
            if (rnd.nextDouble() < (bright ? 0.42 : 0.32)) {
              final warm = rnd.nextBool();
              windowPaint.color = AppColors.alpha(
                warm ? AppColors.goldAccent : AppColors.sunsetOrange,
                bright
                    ? 0.55 + rnd.nextDouble() * 0.35
                    : 0.32 + rnd.nextDouble() * 0.28,
              );
              final wx = x + pad + c * (cell + 1.6 * unit);
              final wy = top + pad + r * (cell + 1.4 * unit);
              canvas.drawRect(
                Rect.fromLTWH(wx, wy, cell * 0.62, cell * 0.82),
                windowPaint,
              );
            } else {
              // Consume a random value so both layers stay deterministic.
              rnd.nextDouble();
            }
          }
        }
      }

      x += bw + (0.6 + rnd.nextDouble() * 2.4) * unit;
    }
  }

  void _paintParapet(
    Canvas canvas,
    Size size,
    double horizonY,
    double parapetBottom,
    double unit,
  ) {
    final w = size.width;
    final rect = Rect.fromLTRB(0, horizonY, w, parapetBottom);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFE08A5A),
            Color(0xFFA55D66),
            Color(0xFF5E3A5A),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    // Capstone highlight along the very top of the wall.
    final capHeight = math.min(parapetBottom - horizonY, 5.5 * unit);
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY, w, capHeight),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.alpha(AppColors.brightGold, 0.55),
            AppColors.alpha(const Color(0xFFE58F63), 0.15),
          ],
        ).createShader(Rect.fromLTWH(0, horizonY, w, capHeight)),
    );
    canvas.drawLine(
      Offset(0, horizonY + 0.5),
      Offset(w, horizonY + 0.5),
      Paint()
        ..color = AppColors.alpha(AppColors.brightGold, 0.55)
        ..strokeWidth = 1,
    );

    // Brick joints on the wall face.
    final jointPaint = Paint()
      ..color = AppColors.alpha(AppColors.shadowInk, 0.22)
      ..strokeWidth = 1;
    final faceTop = horizonY + capHeight;
    final faceHeight = parapetBottom - faceTop;
    if (faceHeight > 2) {
      final brickWidth = 17 * unit;
      for (var row = 0; row < 2; row++) {
        final y = faceTop + faceHeight * (row == 0 ? 0.5 : 1.0);
        if (y > parapetBottom) continue;
        canvas.drawLine(Offset(0, y), Offset(w, y), jointPaint);
        final offset = row.isEven ? 0.0 : brickWidth * 0.5;
        for (var x = offset; x < w; x += brickWidth) {
          canvas.drawLine(
            Offset(x, y - faceHeight * 0.5),
            Offset(x, y),
            jointPaint,
          );
        }
      }
    }
  }

  void _paintFloor(
    Canvas canvas,
    Size size,
    double horizonY,
    double parapetBottom,
    double unit,
  ) {
    final w = size.width;
    final h = size.height;
    final floorRect = Rect.fromLTRB(0, parapetBottom, w, h);

    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFF56386A),
            Color(0xFF402C59),
            Color(0xFF2E2349),
            Color(0xFF1F1938),
          ],
          stops: const [0.0, 0.26, 0.62, 1.0],
        ).createShader(floorRect),
    );

    // Warm light from the sunset spilling onto the roof.
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -1.1),
          radius: 1.05,
          colors: [
            AppColors.alpha(AppColors.sunsetOrange, 0.34),
            AppColors.alpha(AppColors.sunsetOrange, 0.10),
            AppColors.alpha(AppColors.sunsetOrange, 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(floorRect),
    );

    // Cast shadow just under the parapet.
    canvas.drawRect(
      Rect.fromLTWH(0, parapetBottom, w, 7 * unit),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.alpha(AppColors.shadowInk, 0.35),
            AppColors.alpha(AppColors.shadowInk, 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, parapetBottom, w, 7 * unit)),
    );

    // Perspective seams radiating from the vanishing point.
    final vanish = Offset(w * 0.5, horizonY - h * 0.03);
    final seamPaint = Paint()
      ..color = AppColors.alpha(AppColors.creamText, 0.045)
      ..strokeWidth = 1;
    for (var i = -5; i <= 10; i++) {
      final bottomX = w * (i / 5.0);
      canvas.drawLine(vanish, Offset(bottomX, h), seamPaint);
    }

    // Horizontal depth lines, spaced with perspective.
    final depthPaint = Paint()
      ..color = AppColors.alpha(AppColors.creamText, 0.05)
      ..strokeWidth = 1;
    for (final t in const [0.16, 0.33, 0.54, 0.78]) {
      final y = parapetBottom + (h - parapetBottom) * math.pow(t, 1.55);
      canvas.drawLine(Offset(0, y), Offset(w, y), depthPaint);
    }

    // Faded rooftop emblem painted on the floor (centre of the arena).
    final emblemCenter = Offset(w * 0.5, parapetBottom + (h - parapetBottom) * 0.6);
    final emblemRadius = w * 0.21;
    canvas.drawCircle(
      emblemCenter,
      emblemRadius,
      Paint()
        ..color = AppColors.alpha(AppColors.goldAccent, 0.055)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(
      emblemCenter,
      emblemRadius * 0.78,
      Paint()
        ..color = AppColors.alpha(AppColors.goldAccent, 0.04)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    drawGlint(
      canvas,
      emblemCenter,
      emblemRadius * 0.56,
      AppColors.alpha(AppColors.goldAccent, 0.05),
      waist: 0.22,
    );

    // Manhole cover near the lower-left corner.
    final manhole = Offset(w * 0.17, parapetBottom + (h - parapetBottom) * 0.80);
    canvas.drawCircle(
      manhole,
      19 * unit,
      Paint()..color = AppColors.alpha(AppColors.shadowInk, 0.22),
    );
    canvas.drawCircle(
      manhole,
      19 * unit,
      Paint()
        ..color = AppColors.alpha(AppColors.creamText, 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      manhole,
      12 * unit,
      Paint()
        ..color = AppColors.alpha(AppColors.creamText, 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Skylight tucked into the lower-right corner.
    canvas.save();
    canvas.translate(w * 0.80, parapetBottom + (h - parapetBottom) * 0.86);
    canvas.rotate(-0.16);
    final skylight = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 82 * unit, height: 34 * unit),
      Radius.circular(6 * unit),
    );
    canvas.drawRRect(
      skylight,
      Paint()..color = AppColors.alpha(AppColors.secondary, 0.10),
    );
    canvas.drawRRect(
      skylight,
      Paint()
        ..color = AppColors.alpha(AppColors.outline, 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    for (final fx in const [-0.2, 0.12]) {
      canvas.drawLine(
        Offset(82 * unit * fx, -15 * unit),
        Offset(82 * unit * (fx - 0.16), 15 * unit),
        Paint()
          ..color = AppColors.alpha(AppColors.creamText, 0.12)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  void _paintStringLights(
    Canvas canvas,
    Size size,
    double horizonY,
    double parapetBottom,
    double unit,
  ) {
    final w = size.width;
    final wireY = horizonY + (parapetBottom - horizonY) * 0.36;
    final sag = (parapetBottom - horizonY) * 1.25 + 5 * unit;
    const spans = 3;
    final spanWidth = w / spans;
    final wirePaint = Paint()
      ..color = AppColors.alpha(AppColors.shadowInk, 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    for (var s = 0; s < spans; s++) {
      final x0 = s * spanWidth - 6 * unit;
      final x1 = (s + 1) * spanWidth + 6 * unit;
      final p0 = Offset(x0, wireY);
      final p1 = Offset(x1, wireY);
      final control = Offset((x0 + x1) / 2, wireY + sag * 2);
      final wire = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(control.dx, control.dy, p1.dx, p1.dy);
      canvas.drawPath(wire, wirePaint);

      // Bulbs along the wire.
      for (final t in const [0.18, 0.34, 0.5, 0.66, 0.82]) {
        final pos = _quadratic(p0, control, p1, t);
        final bulbColor = (t * 10).round().isEven
            ? AppColors.goldAccent
            : AppColors.sunsetOrange;
        canvas.drawCircle(
          pos,
          7 * unit,
          Paint()
            ..shader = RadialGradient(
              colors: [
                AppColors.alpha(bulbColor, 0.55),
                AppColors.alpha(bulbColor, 0.0),
              ],
            ).createShader(Rect.fromCircle(center: pos, radius: 7 * unit)),
        );
        canvas.drawCircle(
          Offset(pos.dx, pos.dy + 2.2 * unit),
          1.9 * unit,
          Paint()..color = AppColors.brightGold,
        );
      }
    }
  }

  Offset _quadratic(Offset p0, Offset control, Offset p1, double t) {
    final mt = 1 - t;
    return Offset(
      mt * mt * p0.dx + 2 * mt * t * control.dx + t * t * p1.dx,
      mt * mt * p0.dy + 2 * mt * t * control.dy + t * t * p1.dy,
    );
  }

  void _paintVignette(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [
            AppColors.alpha(AppColors.shadowInk, 0.0),
            AppColors.alpha(AppColors.shadowInk, 0.0),
            AppColors.alpha(AppColors.shadowInk, 0.42),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant ArenaBackdropPainter oldDelegate) {
    return oldDelegate.horizonFraction != horizonFraction ||
        oldDelegate.parapetFraction != parapetFraction ||
        oldDelegate.seed != seed;
  }
}

// -----------------------------------------------------------------------------
// Entities
// -----------------------------------------------------------------------------

/// Draws every interactive entity of the playing zone: nest, shinies,
/// hazards, the crow, floating score text and sparkles.
class ArenaEntitiesPainter extends CustomPainter {
  ArenaEntitiesPainter(
    this.controller, {
    this.skin = CrowSkin.classic,
    this.nestStyle = NestStyle.twig,
  }) : super(repaint: controller);

  final GameController controller;

  /// Cosmetic crow skin equipped in the profile.
  final CrowSkin skin;

  /// Cosmetic nest style equipped in the profile.
  final NestStyle nestStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final time = controller.clock;

    Offset toPx(Offset n) => Offset(n.dx * size.width, n.dy * size.height);

    // Nest zone.
    paintNest(
      canvas,
      toPx(GameTuning.nestCenter),
      GameTuning.nestRadiusPx,
      time: time,
      bankFlash: controller.bankFlash,
      style: nestStyle,
    );

    // Shinies.
    for (final shiny in controller.shinies) {
      if (!shiny.active) continue;
      final pop = Curves.easeOutBack.transform(
        (shiny.age / 0.28).clamp(0.0, 1.0),
      );
      paintShiny(
        canvas,
        shiny.kind,
        toPx(shiny.position),
        time: time,
        phase: shiny.phase,
        scale: (0.35 + 0.65 * pop).clamp(0.0, 1.12),
      );
    }

    // Special power-ups.
    for (final powerUp in controller.powerUps) {
      if (!powerUp.active) continue;
      final pop = Curves.easeOutBack.transform(
        (powerUp.age / 0.3).clamp(0.0, 1.0),
      );
      paintPowerUp(
        canvas,
        powerUp.kind,
        toPx(powerUp.position),
        time: time,
        phase: powerUp.phase,
        lifeRatio: (powerUp.life / GameTuning.powerUpVisibleSeconds)
            .clamp(0.0, 1.0),
        scale: (0.3 + 0.7 * pop).clamp(0.0, 1.12),
      );
    }

    // Guard vision cones sit on the floor, under the entities.
    for (final hazard in controller.hazards) {
      if (hazard.kind != HazardKind.human) continue;
      _paintGuardVisionCone(
        canvas,
        toPx(hazard.position),
        hazard.facing,
        hazard.isAlert,
        time,
      );
    }

    // Hazards.
    for (final hazard in controller.hazards) {
      final center = toPx(hazard.position);
      final bob = math.sin(time * 3.1 + hazard.path.first.dx * 19) * 0.9;
      final shifted = center + Offset(0, bob);
      if (hazard.kind == HazardKind.cat) {
        if (hazard.isLunging) {
          canvas.drawCircle(
            shifted,
            30,
            Paint()..color = AppColors.alpha(AppColors.error, 0.22),
          );
          canvas.drawCircle(
            shifted,
            30,
            Paint()
              ..color = AppColors.alpha(AppColors.error, 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
        paintCat(
          canvas,
          shifted,
          facing: hazard.facing,
          size: 52,
          time: hazard.sleeping ? time * 0.35 : time,
        );
        if (hazard.sleeping) {
          _paintSleepZzz(canvas, shifted, time, hazard.path.first.dx);
        }
      } else {
        paintHuman(
          canvas,
          shifted,
          facing: hazard.facing,
          size: 52,
          time: time,
        );
        if (hazard.isAlert) {
          _paintAlertBadge(canvas, shifted, time);
        }
      }
    }

    // Player crow.
    final stunRatio = controller.stunTimer > 0
        ? (controller.stunTimer / GameTuning.staggerSeconds).clamp(0.0, 1.0)
        : 0.0;
    final blinkHidden = controller.invulnerableTimer > 0 &&
        math.sin(controller.invulnerableTimer * 36) > 0.15;
    final moving = controller.joystickActive &&
        controller.joystick.distance > 0.08 &&
        controller.stunTimer <= 0;
    paintPlayerCrow(
      canvas,
      toPx(controller.crowPos),
      facing: controller.facing,
      clock: time,
      moving: moving,
      stunned: stunRatio > 0,
      blinkHidden: blinkHidden,
      shielded: controller.shieldActive,
      carriedKinds: controller.carriedKinds,
      skin: skin,
      size: 62,
    );

    // Sparkle particles.
    for (final sparkle in controller.sparkles) {
      final ratio = (sparkle.life / sparkle.maxLife).clamp(0.0, 1.0);
      drawGlint(
        canvas,
        toPx(sparkle.position),
        sparkle.size * (0.55 + ratio * 0.9),
        AppColors.alpha(sparkle.color, ratio),
      );
    }

    // Floating text.
    for (final floater in controller.floaters) {
      _paintFloatingText(canvas, size, floater);
    }
  }

  void _paintFloatingText(Canvas canvas, Size size, FloatingText floater) {
    final ratio = (floater.life / floater.maxLife).clamp(0.0, 1.0);
    final opacity = ratio < 0.22 ? ratio / 0.22 : 1.0;
    final painter = TextPainter(
      text: TextSpan(
        text: floater.text,
        style: AppText.headlineMd.copyWith(
          fontSize: floater.fontSize,
          color: AppColors.alpha(floater.color, opacity),
          shadows: [
            Shadow(
              color: AppColors.alpha(AppColors.shadowInk, 0.65 * opacity),
              offset: const Offset(0, 2),
              blurRadius: 4,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final center = Offset(
      floater.position.dx * size.width,
      floater.position.dy * size.height,
    );
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant ArenaEntitiesPainter oldDelegate) =>
      oldDelegate.controller != controller ||
      oldDelegate.skin != skin ||
      oldDelegate.nestStyle != nestStyle;
}

/// Static entities shown in the darkened arena preview behind the Ready card.
class ArenaPreviewEntitiesPainter extends CustomPainter {
  const ArenaPreviewEntitiesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    paintNest(
      canvas,
      Offset(w * 0.5, h * 0.415),
      GameTuning.nestRadiusPx,
      time: 1.2,
    );

    paintShiny(
      canvas,
      ShinyKind.key,
      Offset(w * 0.15, h * 0.52),
      time: 0.4,
      phase: 0.2,
    );
    paintShiny(
      canvas,
      ShinyKind.diamond,
      Offset(w * 0.86, h * 0.55),
      time: 1.3,
      phase: 1.6,
    );
    paintShiny(
      canvas,
      ShinyKind.coin,
      Offset(w * 0.20, h * 0.74),
      time: 2.1,
      phase: 2.9,
    );
    paintShiny(
      canvas,
      ShinyKind.key,
      Offset(w * 0.82, h * 0.72),
      time: 0.9,
      phase: 4.0,
    );

    paintCat(
      canvas,
      Offset(w * 0.27, h * 0.585),
      facing: 1,
      size: 54,
      time: 0.8,
    );
    paintHuman(
      canvas,
      Offset(w * 0.74, h * 0.64),
      facing: -1,
      size: 54,
      time: 0.3,
    );

    paintPlayerCrow(
      canvas,
      Offset(w * 0.5, h * 0.855),
      facing: 1,
      clock: 0.9,
      moving: false,
      stunned: false,
      size: 64,
    );
  }

  @override
  bool shouldRepaint(covariant ArenaPreviewEntitiesPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Reusable entity artwork
// -----------------------------------------------------------------------------

/// Paints a guard's flashlight-style vision cone on the rooftop floor.
void _paintGuardVisionCone(
  Canvas canvas,
  Offset apex,
  double facing,
  bool alerted,
  double time,
) {
  const range = GameTuning.guardVisionRangePx;
  const half = GameTuning.guardVisionHalfAngleRad;
  final direction = facing >= 0 ? 0.0 : math.pi;
  final color = alerted ? AppColors.error : AppColors.goldAccent;
  final rect = Rect.fromCircle(center: apex, radius: range);
  final cone = Path()
    ..moveTo(apex.dx, apex.dy)
    ..arcTo(rect, direction - half, half * 2, false)
    ..close();

  final pulse = 0.85 + 0.15 * math.sin(time * (alerted ? 12 : 4));
  canvas.drawPath(
    cone,
    Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.alpha(color, (alerted ? 0.32 : 0.16) * pulse),
          AppColors.alpha(color, 0.0),
        ],
        stops: const [0.12, 1.0],
      ).createShader(rect),
  );
  canvas.drawPath(
    cone,
    Paint()
      ..color = AppColors.alpha(color, alerted ? 0.60 : 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = alerted ? 1.6 : 1.1,
  );
}

/// Pulsing "!" badge above an alerted guard.
void _paintAlertBadge(Canvas canvas, Offset center, double time) {
  final bob = math.sin(time * 10) * 1.6;
  final badge = center + Offset(0, -36 + bob);
  canvas.drawCircle(badge, 9.5, Paint()..color = AppColors.error);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: badge + const Offset(0, -2),
        width: 2.8,
        height: 7.5,
      ),
      const Radius.circular(1.4),
    ),
    Paint()..color = AppColors.deepIndigo,
  );
  canvas.drawCircle(
    badge + const Offset(0, 4.4),
    1.6,
    Paint()..color = AppColors.deepIndigo,
  );
}

/// Floating "Zzz" letters above a napping cat.
void _paintSleepZzz(
  Canvas canvas,
  Offset center,
  double time,
  double seed,
) {
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (var i = 0; i < 3; i++) {
    final phase = (time * 0.55 + i * 0.33 + seed * 7) % 1.0;
    final size = 4.0 + i * 1.5;
    final pos =
        center + Offset(14 + i * 6 + phase * 4, -18 - i * 7 - phase * 8);
    final alpha = ((1 - phase) * (0.35 + 0.55 * (i / 2))).clamp(0.0, 0.9);
    stroke.color = AppColors.alpha(AppColors.creamText, alpha);
    final path = Path()
      ..moveTo(pos.dx, pos.dy)
      ..lineTo(pos.dx + size, pos.dy)
      ..lineTo(pos.dx, pos.dy + size)
      ..lineTo(pos.dx + size, pos.dy + size);
    canvas.drawPath(path, stroke);
  }
}

/// Paints the nest zone with a rotating dashed teal ring, glow and twig nest.
void paintNest(
  Canvas canvas,
  Offset center,
  double radius, {
  double time = 0,
  double bankFlash = 0,
  NestStyle style = NestStyle.twig,
}) {
  // Soft coloured aura (colour depends on the equipped nest style).
  final glowRadius = radius * 1.72;
  canvas.drawCircle(
    center,
    glowRadius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.alpha(style.glow, 0.42 + 0.25 * bankFlash),
          AppColors.alpha(style.glow, 0.14 + 0.10 * bankFlash),
          AppColors.alpha(style.glow, 0.0),
        ],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
  );

  // Rotating dashed ring.
  final ringPaint = Paint()
    ..color = AppColors.alpha(style.ring, 0.95)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  const dashCount = 18;
  final ringRect = Rect.fromCircle(center: center, radius: radius);
  for (var i = 0; i < dashCount; i++) {
    final start = time * 0.22 + i * (math.pi * 2 / dashCount);
    canvas.drawArc(ringRect, start, math.pi * 2 / dashCount * 0.58, false, ringPaint);
  }

  // Inner disc.
  final innerRadius = radius * 0.6;
  canvas.drawCircle(
    center,
    innerRadius,
    Paint()..color = AppColors.alpha(AppColors.surface, 0.86),
  );
  canvas.drawCircle(
    center,
    innerRadius,
    Paint()
      ..color = AppColors.alpha(style.accent, 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );

  // Twig nest with golden eggs.
  _paintTwigNest(
    canvas,
    center + Offset(0, innerRadius * 0.14),
    innerRadius * 0.66,
    twigColors: style.twigs,
    accent: style.accent,
  );

  // Expanding flash ring when loot has just been banked.
  if (bankFlash > 0) {
    final progress = 1 - bankFlash;
    canvas.drawCircle(
      center,
      radius * (0.72 + 0.55 * progress),
      Paint()
        ..color = AppColors.alpha(AppColors.accent, 0.85 * bankFlash)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 4 * bankFlash,
    );
  }
}

void _paintTwigNest(
  Canvas canvas,
  Offset center,
  double r, {
  List<Color> twigColors = const [
    Color(0xFFD9A15B),
    Color(0xFFB77A3F),
    Color(0xFFF0C27B),
  ],
  Color accent = AppColors.goldAccent,
}) {
  // Hollow shadow.
  canvas.drawOval(
    Rect.fromCenter(center: center + Offset(0, r * 0.12), width: r * 2.05, height: r * 1.05),
    Paint()..color = const Color(0xFF4A2B25),
  );
  canvas.drawOval(
    Rect.fromCenter(center: center + Offset(0, r * 0.02), width: r * 1.42, height: r * 0.62),
    Paint()..color = const Color(0xFF231727),
  );

  // Woven twigs around the rim.
  final rimRect = Rect.fromCenter(
    center: center + Offset(0, r * 0.10),
    width: r * 2.08,
    height: r * 1.12,
  );
  for (var i = 0; i < 12; i++) {
    final angle = i * (math.pi * 2 / 12) + 0.2;
    final paint = Paint()
      ..color = twigColors[i % twigColors.length]
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, r * 0.11)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rimRect, angle, 0.62, false, paint);

    // A few loose twigs poking out of the rim.
    if (i.isEven) {
      final point = Offset(
        center.dx + math.cos(angle + 0.3) * r * 1.04,
        center.dy + r * 0.10 + math.sin(angle + 0.3) * r * 0.56,
      );
      final tip = Offset(
        center.dx + math.cos(angle + 0.42) * r * 1.24,
        center.dy + r * 0.10 + math.sin(angle + 0.42) * r * 0.72,
      );
      canvas.drawLine(point, tip, paint);
    }
  }

  // Front rim highlights.
  canvas.drawArc(
    rimRect,
    math.pi * 0.18,
    math.pi * 0.64,
    false,
    Paint()
      ..color = twigColors[2]
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, r * 0.12)
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawArc(
    rimRect,
    math.pi * 0.70,
    math.pi * 0.26,
    false,
    Paint()
      ..color = twigColors[1]
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, r * 0.10)
      ..strokeCap = StrokeCap.round,
  );

  // Golden eggs (the cache).
  final egg1 = center + Offset(-r * 0.26, -r * 0.02);
  final egg2 = center + Offset(r * 0.24, r * 0.05);
  canvas.drawCircle(egg1, r * 0.22, Paint()..color = accent);
  canvas.drawCircle(
    egg1 + Offset(-r * 0.06, -r * 0.07),
    r * 0.065,
    Paint()..color = Colors.white,
  );
  canvas.drawCircle(egg2, r * 0.18, Paint()..color = AppColors.brightGold);
  canvas.drawCircle(
    egg2 + Offset(-r * 0.05, -r * 0.06),
    r * 0.05,
    Paint()..color = Colors.white,
  );
  drawGlint(
    canvas,
    center + Offset(r * 0.06, -r * 0.42),
    r * 0.24,
    AppColors.alpha(AppColors.brightGold, 0.9),
  );
}

/// Paints a special power-up orb with a despawn timer ring.
void paintPowerUp(
  Canvas canvas,
  PowerUpKind kind,
  Offset center, {
  double time = 0,
  double phase = 0,
  double lifeRatio = 1,
  double scale = 1,
}) {
  if (scale <= 0) return;
  final color = kind.color;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale, scale);

  // Coloured halo.
  canvas.drawCircle(
    Offset.zero,
    40,
    Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.alpha(color, 0.50),
          AppColors.alpha(color, 0.16),
          AppColors.alpha(color, 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 40)),
  );

  // Orb.
  const radius = 22.0;
  canvas.drawCircle(
    Offset.zero,
    radius,
    Paint()..color = AppColors.alpha(AppColors.surface, 0.90),
  );
  canvas.drawCircle(
    Offset.zero,
    radius,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2,
  );

  // Despawn countdown ring.
  if (lifeRatio < 0.999) {
    final sweep = math.pi * 2 * lifeRatio.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius + 4.5),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = AppColors.alpha(color, 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  final bob = math.sin(time * 3.0 + phase) * 2.0;
  canvas.save();
  canvas.translate(0, bob);
  switch (kind) {
    case PowerUpKind.feather:
      _paintFeatherIcon(canvas, color);
    case PowerUpKind.clock:
      _paintClockIcon(canvas, color);
    case PowerUpKind.vortex:
      _paintVortexIcon(canvas, color);
  }
  canvas.restore();

  final twinkle = (0.5 + 0.5 * math.sin(time * 4.2 + phase)).clamp(0.0, 1.0);
  drawGlint(
    canvas,
    const Offset(14, -14),
    3.5 + 3.0 * twinkle,
    AppColors.alpha(Colors.white, 0.5 + 0.45 * twinkle),
  );
  canvas.restore();
}

void _paintFeatherIcon(Canvas canvas, Color color) {
  final feather = Path()
    ..moveTo(0, 11)
    ..quadraticBezierTo(11, 3, 3.5, -11.5)
    ..quadraticBezierTo(-2, -4, -8.5, -2)
    ..quadraticBezierTo(-9, 5, 0, 11)
    ..close();
  canvas.drawPath(
    feather,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.brightGold, color, AppColors.deepGold],
      ).createShader(const Rect.fromLTWH(-10, -12, 22, 24)),
  );
  final quill = Paint()
    ..color = AppColors.alpha(AppColors.deepIndigo, 0.65)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(0.5, 10.5), const Offset(3, -8), quill);
  canvas.drawLine(const Offset(0.8, 4.5), const Offset(-4.5, 0.5), quill);
  canvas.drawLine(const Offset(1.2, 0.0), const Offset(5.2, -3.5), quill);
}

void _paintClockIcon(Canvas canvas, Color color) {
  final fill = Paint()..color = AppColors.alpha(color, 0.22);
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  // Bells and feet.
  canvas.drawCircle(const Offset(-6.5, -9.5), 2.6, Paint()..color = color);
  canvas.drawCircle(const Offset(6.5, -9.5), 2.6, Paint()..color = color);
  canvas.drawLine(const Offset(-4.5, 8.5), const Offset(-6.5, 11), stroke);
  canvas.drawLine(const Offset(4.5, 8.5), const Offset(6.5, 11), stroke);
  // Face.
  canvas.drawCircle(Offset.zero, 9.5, fill);
  canvas.drawCircle(Offset.zero, 9.5, stroke);
  canvas.drawLine(Offset.zero, const Offset(0, -5.5), stroke);
  canvas.drawLine(Offset.zero, const Offset(4.2, 2.2), stroke);
  canvas.drawCircle(Offset.zero, 1.6, Paint()..color = color);
}

void _paintVortexIcon(Canvas canvas, Color color) {
  canvas.drawCircle(
    Offset.zero,
    10.5,
    Paint()..color = AppColors.alpha(AppColors.deepIndigo, 0.92),
  );
  final swirl = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.1
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 3; i++) {
    final radius = 8.0 - i * 2.6;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius),
      i * 2.1,
      math.pi * 1.15,
      false,
      swirl,
    );
  }
  canvas.drawCircle(Offset.zero, 1.4, Paint()..color = color);
}

/// Paints one collectible shiny inside its glowing gold bubble.
void paintShiny(
  Canvas canvas,
  ShinyKind kind,
  Offset center, {
  double time = 0,
  double phase = 0,
  double scale = 1,
}) {
  if (scale <= 0) return;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale, scale);

  // Halo.
  canvas.drawCircle(
    Offset.zero,
    36,
    Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.alpha(AppColors.accent, 0.42),
          AppColors.alpha(AppColors.accent, 0.15),
          AppColors.alpha(AppColors.accent, 0.0),
        ],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 36)),
  );

  // Bubble.
  const bubbleRadius = 20.0;
  canvas.drawCircle(
    Offset.zero,
    bubbleRadius,
    Paint()..color = AppColors.alpha(AppColors.accent, 0.22),
  );
  canvas.drawCircle(
    Offset.zero,
    bubbleRadius,
    Paint()
      ..color = AppColors.alpha(AppColors.accent, 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );

  // Collectible with a gentle bob.
  final bob = math.sin(time * 2.4 + phase) * 1.4;
  canvas.save();
  canvas.translate(0, bob);
  switch (kind) {
    case ShinyKind.key:
      _paintKeyIcon(canvas);
    case ShinyKind.diamond:
      _paintDiamondIcon(canvas);
    case ShinyKind.coin:
      _paintCoinIcon(canvas);
  }
  canvas.restore();

  // Twinkle glints.
  final twinkle = (0.55 + 0.45 * math.sin(time * 3.2 + phase * 1.7)).clamp(0.0, 1.0);
  drawGlint(
    canvas,
    const Offset(13, -13),
    4.2 + 3.4 * twinkle,
    AppColors.alpha(Colors.white, 0.45 + 0.5 * twinkle),
  );
  drawGlint(
    canvas,
    const Offset(-14, 10),
    2.4 + 2.0 * (1 - twinkle),
    AppColors.alpha(AppColors.brightGold, 0.4 + 0.45 * (1 - twinkle)),
  );

  canvas.restore();
}

void _paintKeyIcon(Canvas canvas) {
  canvas.save();
  canvas.rotate(-0.62);
  canvas.translate(-2, 0);

  final fill = Paint()..color = AppColors.goldAccent;
  final shade = Paint()..color = AppColors.brightGold;
  final stroke = Paint()
    ..color = AppColors.deepGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  // Shaft.
  final shaft = RRect.fromRectAndRadius(
    const Rect.fromLTWH(0, -1.7, 12.5, 3.4),
    const Radius.circular(1.4),
  );
  canvas.drawRRect(shaft, fill);
  // Teeth.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(6.2, 1.2, 2.3, 4.6),
      const Radius.circular(0.8),
    ),
    fill,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(9.8, 1.2, 2.3, 3.4),
      const Radius.circular(0.8),
    ),
    fill,
  );
  canvas.drawRRect(shaft, stroke);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(6.2, 1.2, 2.3, 4.6),
      const Radius.circular(0.8),
    ),
    stroke,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(9.8, 1.2, 2.3, 3.4),
      const Radius.circular(0.8),
    ),
    stroke,
  );

  // Bow.
  const bowCenter = Offset(-5.2, 0);
  canvas.drawCircle(bowCenter, 5.3, fill);
  canvas.drawCircle(bowCenter, 5.3, stroke);
  canvas.drawCircle(bowCenter, 2.1, Paint()..color = const Color(0xFF3A2450));
  canvas.drawCircle(
    bowCenter,
    2.1,
    Paint()
      ..color = AppColors.deepGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2,
  );
  // Highlight.
  canvas.drawArc(
    Rect.fromCircle(center: bowCenter, radius: 3.9),
    math.pi * 1.05,
    math.pi * 0.45,
    false,
    Paint()
      ..color = AppColors.alpha(Colors.white, 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(const Offset(1.4, -0.8), const Offset(9.5, -0.8), shade);

  canvas.restore();
}

void _paintDiamondIcon(Canvas canvas) {
  final outlinePaint = Paint()
    ..color = AppColors.deepGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeJoin = StrokeJoin.round;

  final gem = Path()
    ..moveTo(-5.5, -7.5)
    ..lineTo(5.5, -7.5)
    ..lineTo(9.5, -1.8)
    ..lineTo(0, 9.5)
    ..lineTo(-9.5, -1.8)
    ..close();
  canvas.drawPath(
    gem,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFEDB0), AppColors.goldAccent, AppColors.deepGold],
        stops: [0.0, 0.5, 1.0],
      ).createShader(const Rect.fromLTWH(-10, -8, 20, 18)),
  );

  // Facets.
  final leftFacet = Path()
    ..moveTo(-5.5, -7.5)
    ..lineTo(-9.5, -1.8)
    ..lineTo(-3.1, -1.8)
    ..close();
  canvas.drawPath(
    leftFacet,
    Paint()..color = AppColors.alpha(Colors.white, 0.34),
  );
  final rightFacet = Path()
    ..moveTo(5.5, -7.5)
    ..lineTo(3.1, -1.8)
    ..lineTo(9.5, -1.8)
    ..close();
  canvas.drawPath(
    rightFacet,
    Paint()..color = AppColors.alpha(const Color(0xFFB8761F), 0.55),
  );
  final lowerRight = Path()
    ..moveTo(3.1, -1.8)
    ..lineTo(9.5, -1.8)
    ..lineTo(0, 9.5)
    ..close();
  canvas.drawPath(
    lowerRight,
    Paint()..color = AppColors.alpha(const Color(0xFFB8761F), 0.36),
  );

  final facetPaint = Paint()
    ..color = AppColors.alpha(AppColors.deepIndigo, 0.40)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeJoin = StrokeJoin.round;
  canvas.drawLine(const Offset(-9.5, -1.8), const Offset(9.5, -1.8), facetPaint);
  canvas.drawLine(const Offset(-5.5, -7.5), const Offset(-3.1, -1.8), facetPaint);
  canvas.drawLine(const Offset(-3.1, -1.8), const Offset(0, 9.5), facetPaint);
  canvas.drawLine(const Offset(5.5, -7.5), const Offset(3.1, -1.8), facetPaint);
  canvas.drawLine(const Offset(3.1, -1.8), const Offset(0, 9.5), facetPaint);

  canvas.drawPath(gem, outlinePaint);
}

void _paintCoinIcon(Canvas canvas) {
  const center = Offset(0, 0.4);
  canvas.drawCircle(center, 9.2, Paint()..color = AppColors.goldAccent);
  canvas.drawCircle(
    center,
    9.2,
    Paint()
      ..color = AppColors.deepGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );
  canvas.drawCircle(
    center,
    6.4,
    Paint()
      ..color = AppColors.alpha(const Color(0xFFB8761F), 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2,
  );
  drawGlint(
    canvas,
    center,
    4.2,
    AppColors.alpha(AppColors.deepIndigo, 0.55),
  );
  canvas.drawArc(
    Rect.fromCircle(center: center, radius: 7.5),
    math.pi * 1.05,
    math.pi * 0.5,
    false,
    Paint()
      ..color = AppColors.alpha(Colors.white, 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round,
  );
}

/// Paints the rooftop cat hazard: a seated indigo silhouette with a warm
/// sunset outline, glowing gold eyes and a swaying tail.
void paintCat(
  Canvas canvas,
  Offset center, {
  double facing = 1,
  double size = 52,
  double time = 0,
}) {
  final s = size / 48.0;
  canvas.save();
  canvas.translate(center.dx, center.dy);

  // Ground shadow.
  canvas.drawOval(
    Rect.fromCenter(center: Offset(0, 21 * s), width: 36 * s, height: 9 * s),
    Paint()..color = AppColors.alpha(AppColors.shadowInk, 0.38),
  );

  canvas.save();
  canvas.scale(facing * s, s);

  final bodyColor = AppColors.deepIndigo;
  final outline = Paint()
    ..color = AppColors.sunsetOrange
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  // Tail (sways gently).
  final sway = math.sin(time * 2.4 + center.dx * 0.02) * 2.4;
  final tail = Path()
    ..moveTo(-10, 16)
    ..cubicTo(-22, 16, -26 + sway * 0.4, 4, -19 + sway, -8 + sway * 0.5);
  canvas.drawPath(
    tail,
    Paint()
      ..color = AppColors.sunsetOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.6
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawPath(
    tail,
    Paint()
      ..color = bodyColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round,
  );

  // Body + head + ears as one union so only the outer silhouette is outlined.
  final body = Path()
    ..addOval(
      Rect.fromCenter(center: const Offset(-1, 10), width: 26, height: 25),
    );
  final head = Path()
    ..addOval(Rect.fromCircle(center: const Offset(7, -7), radius: 9.6));
  final leftEar = Path()
    ..moveTo(0.2, -13.2)
    ..lineTo(-0.6, -22.2)
    ..lineTo(7.2, -15.6)
    ..close();
  final rightEar = Path()
    ..moveTo(10.2, -15.4)
    ..lineTo(16.8, -22.2)
    ..lineTo(16.4, -12.2)
    ..close();

  var silhouette = Path.combine(PathOperation.union, body, head);
  silhouette = Path.combine(PathOperation.union, silhouette, leftEar);
  silhouette = Path.combine(PathOperation.union, silhouette, rightEar);

  canvas.drawPath(silhouette, Paint()..color = bodyColor);
  canvas.drawPath(silhouette, outline);

  // Inner ears.
  final earPaint = Paint()..color = AppColors.alpha(AppColors.sunsetOrange, 0.55);
  canvas.drawPath(
    Path()
      ..moveTo(1.8, -14.4)
      ..lineTo(1.2, -19.4)
      ..lineTo(5.2, -15.8)
      ..close(),
    earPaint,
  );
  canvas.drawPath(
    Path()
      ..moveTo(11.6, -15.6)
      ..lineTo(15.0, -19.4)
      ..lineTo(15.0, -14.2)
      ..close(),
    earPaint,
  );

  // Eyes.
  final eyeGlow = Paint()
    ..color = AppColors.alpha(AppColors.goldAccent, 0.45)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
  for (final eye in const [Offset(10.8, -8.2), Offset(15.9, -8.2)]) {
    canvas.drawCircle(eye, 2.4, eyeGlow);
    canvas.drawCircle(eye, 1.9, Paint()..color = AppColors.goldAccent);
    canvas.drawOval(
      Rect.fromCenter(center: eye + const Offset(0.5, 0), width: 1.1, height: 3.0),
      Paint()..color = AppColors.deepIndigo,
    );
  }

  // Nose and whiskers.
  final nose = Path()
    ..moveTo(13.6, -4.8)
    ..lineTo(15.8, -4.8)
    ..lineTo(14.7, -3.2)
    ..close();
  canvas.drawPath(nose, Paint()..color = AppColors.sunsetOrange);
  final whisker = Paint()
    ..color = AppColors.alpha(AppColors.creamText, 0.62)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(14.2, -3.4), const Offset(20.2, -4.8), whisker);
  canvas.drawLine(const Offset(14.2, -2.8), const Offset(20.0, -1.8), whisker);

  // Front paws hint.
  canvas.drawLine(
    const Offset(2.5, 20.2),
    const Offset(2.5, 16.8),
    Paint()
      ..color = AppColors.alpha(AppColors.creamText, 0.22)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    const Offset(7.2, 20.2),
    const Offset(7.2, 16.8),
    Paint()
      ..color = AppColors.alpha(AppColors.creamText, 0.22)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round,
  );

  canvas.restore();
  canvas.restore();
}

/// Paints the rooftop guard hazard: a simple indigo silhouette with a warm
/// coral outline and a little cap.
void paintHuman(
  Canvas canvas,
  Offset center, {
  double facing = 1,
  double size = 52,
  double time = 0,
}) {
  final s = size / 48.0;
  canvas.save();
  canvas.translate(center.dx, center.dy);

  canvas.drawOval(
    Rect.fromCenter(center: Offset(0, 21.5 * s), width: 34 * s, height: 8 * s),
    Paint()..color = AppColors.alpha(AppColors.shadowInk, 0.38),
  );

  canvas.save();
  canvas.scale(facing * s, s);

  final bodyColor = AppColors.deepIndigo;
  final outline = Paint()
    ..color = AppColors.error
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  // Torso: rounded shoulders tapering down.
  final torso = Path()
    ..moveTo(-13, 22)
    ..cubicTo(-13.5, 4, -8, -1.5, 0, -1.5)
    ..cubicTo(8, -1.5, 13.5, 4, 13, 22)
    ..close();
  canvas.drawPath(torso, Paint()..color = bodyColor);
  canvas.drawPath(torso, outline);

  // Head.
  final headCenter = Offset(0.5, -11);
  canvas.drawCircle(headCenter, 8.6, Paint()..color = bodyColor);
  canvas.drawCircle(headCenter, 8.6, outline);

  // Cap with a small brim.
  final capRect = Rect.fromCenter(
    center: const Offset(0.5, -16.2),
    width: 15,
    height: 6.4,
  );
  final cap = Path()
    ..addArc(capRect, math.pi, math.pi)
    ..close();
  canvas.drawPath(cap, Paint()..color = bodyColor);
  canvas.drawPath(cap, outline);
  canvas.drawLine(const Offset(4, -16.4), const Offset(12.5, -15.6), outline);
  canvas.drawLine(const Offset(-7, -16.4), const Offset(8, -16.4), outline);

  // Collar / badge detail.
  canvas.drawLine(
    const Offset(-4.5, 2.2),
    const Offset(4.5, 2.2),
    Paint()
      ..color = AppColors.alpha(AppColors.error, 0.55)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawCircle(
    const Offset(5.2, 8),
    1.9,
    Paint()..color = AppColors.goldAccent,
  );

  canvas.restore();
  canvas.restore();
}

/// Paints the player crow with a cream outline so it pops off the rooftop.
void paintPlayerCrow(
  Canvas canvas,
  Offset center, {
  required double facing,
  required double clock,
  required bool moving,
  required bool stunned,
  bool blinkHidden = false,
  bool shielded = false,
  List<ShinyKind> carriedKinds = const [],
  CrowSkin skin = CrowSkin.classic,
  double size = 62,
}) {
  final carried = carriedKinds.length;
  final bob = moving
      ? -math.sin(clock * 9.5).abs() * 2.6
      : math.sin(clock * 2.6) * 1.2;

  canvas.save();
  canvas.translate(center.dx, center.dy);

  // Golden Feather shield bubble.
  if (shielded) {
    final pulse = 0.5 + 0.5 * math.sin(clock * 6);
    final radius = size * 0.62 + pulse * 2.5;
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = AppColors.alpha(
          AppColors.secondary,
          0.14 + 0.08 * pulse,
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = AppColors.alpha(AppColors.secondary, 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  // Shadow stays on the floor while the crow bobs.
  final shadowScale = 1 - (bob.abs() / 12);
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(0, size * 0.46),
      width: size * 0.70 * shadowScale,
      height: size * 0.20 * shadowScale,
    ),
    Paint()..color = AppColors.alpha(AppColors.shadowInk, 0.42),
  );

  if (!blinkHidden) {
    canvas.save();
    final tilt = stunned
        ? math.sin(clock * 24) * 0.12
        : moving
        ? math.sin(clock * 9.5) * 0.055
        : 0.0;
    canvas.translate(0, bob);
    canvas.rotate(tilt);
    final s = size / 64.0;
    canvas.scale(facing * s, s);
    canvas.translate(-32, -32);
    paintCrowMascot(
      canvas,
      bodyColor: skin.body,
      outlineColor: skin.outline,
      wingColor: skin.wing,
      showStar: false,
    );
    canvas.restore();
  }

  // Carried shinies orbit over the crow's head, coloured by kind/value.
  if (carried > 0) {
    const orbitColors = {
      ShinyKind.coin: AppColors.goldAccent,
      ShinyKind.key: AppColors.sunsetOrange,
      ShinyKind.diamond: Color(0xFF9BE8FF),
    };
    for (var i = 0; i < carried; i++) {
      final kind = carriedKinds[i];
      final color = orbitColors[kind] ?? AppColors.goldAccent;
      final angle = -math.pi / 2 + (i - (carried - 1) / 2) * 0.62;
      final orbit = size * 0.52;
      final pos = Offset(
        math.cos(angle) * orbit,
        math.sin(angle) * orbit * 0.72 + bob - size * 0.06,
      );
      canvas.drawCircle(
        pos,
        10,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.alpha(color, 0.60),
              AppColors.alpha(color, 0.0),
            ],
          ).createShader(Rect.fromCircle(center: pos, radius: 10)),
      );
      canvas.drawCircle(pos, 5.2, Paint()..color = color);
      canvas.drawCircle(
        pos,
        5.2,
        Paint()
          ..color = AppColors.alpha(AppColors.deepIndigo, 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      drawGlint(
        canvas,
        pos + const Offset(2.2, -2.4),
        2.6 + math.sin(clock * 5 + i * 1.4) * 0.9,
        Colors.white,
      );
    }
  }

  // Dizzy stars while staggered.
  if (stunned) {
    for (var i = 0; i < 3; i++) {
      final angle = clock * 7 + i * (math.pi * 2 / 3);
      final pos = Offset(
        math.cos(angle) * 20,
        -size * 0.58 + math.sin(angle) * 5,
      );
      drawGlint(canvas, pos, 4.6, AppColors.goldAccent);
    }
  }

  canvas.restore();
}
