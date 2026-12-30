import 'package:material_ui/material_ui.dart';

/// Brand and semantic colours for Crow's Cache.
///
/// Mirrors the design tokens used across the four reference screens:
/// deep indigo surfaces, a dusk-purple card tone, sunset-orange primary,
/// gold accents, cream text and muted-teal secondary controls.
abstract final class AppColors {
  // Brand palette.
  static const Color deepIndigo = Color(0xFF1B1B3A);
  static const Color duskPurple = Color(0xFF3D2C5A);
  static const Color sunsetOrange = Color(0xFFFF8C42);
  static const Color goldAccent = Color(0xFFFFC857);
  static const Color creamText = Color(0xFFFFF4E0);
  static const Color mutedTeal = Color(0xFF2EC4B6);

  // Semantic roles.
  static const Color primary = sunsetOrange;
  static const Color onPrimary = deepIndigo;
  static const Color secondary = mutedTeal;
  static const Color onSecondary = deepIndigo;
  static const Color accent = goldAccent;
  static const Color onAccent = deepIndigo;

  static const Color surface = deepIndigo;
  static const Color onSurface = creamText;
  static const Color surfaceContainer = Color(0xFF2D2D4D);
  static const Color surfaceContainerHigh = duskPurple;
  static const Color onSurfaceVariant = Color(0xFFCFC5B3);
  static const Color outline = Color(0xFF8E8DB3);
  static const Color outlineVariant = Color(0xFF444465);
  static const Color error = Color(0xFFFF897D);
  static const Color onError = deepIndigo;

  // Supporting tones.
  static const Color primaryShadow = Color(0xFFBE5B10);
  static const Color shadowInk = Color(0xFF0A0A1C);
  static const Color brightGold = Color(0xFFFFE08A);
  static const Color deepGold = Color(0xFFE09A2F);
  static const Color nightSky = Color(0xFF15142F);
  static const Color horizonGlow = Color(0xFFC75F52);

  /// Returns [color] with an alpha channel expressed as a 0..1 opacity.
  static Color alpha(Color color, double opacity) =>
      color.withValues(alpha: opacity.clamp(0.0, 1.0));
}
