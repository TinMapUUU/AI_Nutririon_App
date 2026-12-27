import 'package:material_ui/material_ui.dart';

import 'greenhouse_colors.dart';
import 'greenhouse_motion.dart';
import 'greenhouse_spacing.dart';
import 'greenhouse_typography.dart';

/// Builds decoupled Greenhouse Light & Dark `ThemeData` instances.
///
/// Isolates feature code from Flutter 3.50's evolving `material_ui` defaults
/// by exposing all tokens through 4 dedicated `ThemeExtension`s.
abstract final class GreenhouseTheme {
  static ThemeData light() => _build(GreenhouseColors.light);
  static ThemeData dark() => _build(GreenhouseColors.dark);

  static ThemeData _build(GreenhouseColors colors) {
    final typography = GreenhouseTypography.fromColors(
      primaryText: colors.textPrimary,
      secondaryText: colors.textSecondary,
    );
    const spacing = GreenhouseSpacing.standard;
    const motion = GreenhouseMotion.standard;

    final colorScheme = ColorScheme(
      brightness: colors.brightness,
      primary: colors.brandPrimary,
      onPrimary: colors.onBrandPrimary,
      secondary: colors.brandAccent,
      onSecondary: colors.onBrandAccent,
      error: colors.error,
      onError: colors.onError,
      surface: colors.surfaceCard,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceElevated,
      outline: colors.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colors.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      dividerColor: colors.borderSubtle,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.headline,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spacing.radiusLg),
          side: BorderSide(color: colors.borderSubtle),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        colors,
        typography,
        spacing,
        motion,
      ],
    );
  }
}

extension GreenhouseThemeContext on BuildContext {
  GreenhouseColors get ghColors =>
      Theme.of(this).extension<GreenhouseColors>() ?? GreenhouseColors.light;

  GreenhouseTypography get ghTypography =>
      Theme.of(this).extension<GreenhouseTypography>() ??
      GreenhouseTypography.fromColors(
        primaryText: ghColors.textPrimary,
        secondaryText: ghColors.textSecondary,
      );

  GreenhouseSpacing get ghSpacing =>
      Theme.of(this).extension<GreenhouseSpacing>() ??
      GreenhouseSpacing.standard;

  GreenhouseMotion get ghMotion =>
      Theme.of(this).extension<GreenhouseMotion>() ?? GreenhouseMotion.standard;
}
