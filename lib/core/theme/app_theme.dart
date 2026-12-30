import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Motion tokens shared by the custom controls.
abstract final class AppMotion {
  /// 120ms — quick state feedback (toggles, chips, presses).
  static const Duration stateChange = Duration(milliseconds: 120);

  /// 220ms — screen and surface entrances.
  static const Duration surfaceEnter = Duration(milliseconds: 220);

  /// 150ms — screen and surface exits.
  static const Duration surfaceExit = Duration(milliseconds: 150);

  static const Curve enterCurve = Cubic(0.2, 0, 0, 1);
  static const Curve exitCurve = Cubic(0.3, 0, 1, 1);
  static const Curve stateCurve = Curves.easeOut;
}

/// Spacing tokens from the design system.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double section = 40;
  static const double pageMargin = 24;
}

/// Corner radii from the design system.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

ThemeData buildAppTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    error: AppColors.error,
    onError: AppColors.onError,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    surfaceContainerHighest: AppColors.surfaceContainerHigh,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: AppColors.creamText,
    onInverseSurface: AppColors.deepIndigo,
    inversePrimary: Color(0xFFB8560F),
    tertiary: AppColors.goldAccent,
    onTertiary: AppColors.deepIndigo,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.surface,
    canvasColor: AppColors.surface,
    fontFamily: AppText.bodyFamily,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.onSurface,
      displayColor: AppColors.onSurface,
      fontFamily: AppText.bodyFamily,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.accent,
      selectionColor: AppColors.alpha(AppColors.primary, 0.4),
      selectionHandleColor: AppColors.primary,
    ),
    iconTheme: const IconThemeData(color: AppColors.onSurface),
    dividerTheme: DividerThemeData(
      color: AppColors.alpha(AppColors.outlineVariant, 0.4),
      thickness: 1,
      space: 1,
    ),
  );
}
