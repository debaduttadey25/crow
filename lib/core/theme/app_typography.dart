import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Text styles from the Crow's Cache design system.
///
/// Headings use Baloo 2 (rounded, chunky), body and labels use Nunito.
/// Both fonts ship as variable fonts, so every style pins the `wght` axis
/// explicitly for consistent rendering across platforms.
abstract final class AppText {
  static const String displayFamily = 'Baloo2';
  static const String bodyFamily = 'Nunito';

  static TextStyle _style({
    required String family,
    required double size,
    required double lineHeight,
    required int weight,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: FontWeight.values[(weight ~/ 100).clamp(1, 9) - 1],
      fontVariations: [FontVariation('wght', weight.toDouble())],
      letterSpacing: letterSpacing,
      color: AppColors.onSurface,
      decoration: TextDecoration.none,
    );
  }

  /// 32px / 36px — screen hero titles.
  static final TextStyle displayLgMobile = _style(
    family: displayFamily,
    size: 32,
    lineHeight: 36,
    weight: 800,
    letterSpacing: -0.25,
  );

  /// 40px / 44px — reserved for large numerals on roomy layouts.
  static final TextStyle displayLg = _style(
    family: displayFamily,
    size: 40,
    lineHeight: 44,
    weight: 800,
    letterSpacing: -0.5,
  );

  /// 28px / 34px — screen headings ("Settings", "Ready?").
  static final TextStyle headlineLg = _style(
    family: displayFamily,
    size: 28,
    lineHeight: 34,
    weight: 700,
    letterSpacing: -0.25,
  );

  /// 22px / 28px — primary button labels.
  static final TextStyle headlineMd = _style(
    family: displayFamily,
    size: 22,
    lineHeight: 28,
    weight: 700,
  );

  /// 18px / 24px.
  static final TextStyle titleMd = _style(
    family: bodyFamily,
    size: 18,
    lineHeight: 24,
    weight: 700,
  );

  /// 16px / 24px — body copy.
  static final TextStyle bodyLg = _style(
    family: bodyFamily,
    size: 16,
    lineHeight: 24,
    weight: 500,
  );

  /// 14px / 20px — supporting copy.
  static final TextStyle bodyMd = _style(
    family: bodyFamily,
    size: 14,
    lineHeight: 20,
    weight: 500,
  );

  /// 16px / 20px — large labels and text buttons.
  static final TextStyle labelLg = _style(
    family: bodyFamily,
    size: 16,
    lineHeight: 20,
    weight: 700,
    letterSpacing: 0.25,
  );

  /// 14px / 18px — chips and compact labels.
  static final TextStyle labelMd = _style(
    family: bodyFamily,
    size: 14,
    lineHeight: 18,
    weight: 700,
    letterSpacing: 0.25,
  );

  /// 12px / 16px — meta text such as the version number.
  static final TextStyle labelSm = _style(
    family: bodyFamily,
    size: 12,
    lineHeight: 16,
    weight: 700,
    letterSpacing: 0.4,
  );
}
