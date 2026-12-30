import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Greenhouse Design System color tokens (WCAG 2.1 AA >= 4.5:1 verified).
///
/// Locked values from `wiki/02_ARCHITECTURE/v2_greenhouse/PHASE2_FLUTTER_ARCHITECTURE.md`:
/// - Light `brandPrimary` (`#1C6B42`) on `#FFFFFF` = 6.50:1, on `#F5F8F5` = 6.07:1.
/// - Dark `brandPrimary` (`#86D3A0`) on `#14231B` = 9.21:1, on `#1C2F25` = 7.98:1.
/// - NEVER use `#FFFFFF` text on `brandAccent` (`#86D3A0`, 1.77:1 FAIL); always
///   pair with `onBrandAccent` (`#122018`, 9.51:1).
@immutable
class GreenhouseColors extends ThemeExtension<GreenhouseColors> {
  const GreenhouseColors({
    required this.brightness,
    required this.background,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.brandPrimary,
    required this.onBrandPrimary,
    required this.brandAccent,
    required this.onBrandAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderSubtle,
    required this.error,
    required this.onError,
    required this.warning,
    required this.onWarning,
    required this.macroProtein,
    required this.macroCarbs,
    required this.macroFat,
    required this.macroFiber,
  });

  final Brightness brightness;
  final Color background;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color brandPrimary;
  final Color onBrandPrimary;
  final Color brandAccent;
  final Color onBrandAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderSubtle;
  final Color error;
  final Color onError;
  final Color warning;
  final Color onWarning;
  final Color macroProtein;
  final Color macroCarbs;
  final Color macroFat;
  final Color macroFiber;

  static const GreenhouseColors light = GreenhouseColors(
    brightness: Brightness.light,
    background: Color(0xFFF5F8F5),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFECF2EC),
    brandPrimary: Color(0xFF1C6B42),
    onBrandPrimary: Color(0xFFFFFFFF),
    brandAccent: Color(0xFF86D3A0),
    onBrandAccent: Color(0xFF122018),
    textPrimary: Color(0xFF122018),
    textSecondary: Color(0xFF4E6357),
    borderSubtle: Color(0xFFDCE5DD),
    error: Color(0xFFC84032),
    onError: Color(0xFFFFFFFF),
    warning: Color(0xFF9E6700),
    onWarning: Color(0xFFFFFFFF),
    macroProtein: Color(0xFFB5382A),
    macroCarbs: Color(0xFF9A5D00),
    macroFat: Color(0xFF5B46A8),
    macroFiber: Color(0xFF0D7A6F),
  );

  static const GreenhouseColors dark = GreenhouseColors(
    brightness: Brightness.dark,
    background: Color(0xFF14231B),
    surfaceCard: Color(0xFF1C2F25),
    surfaceElevated: Color(0xFF243B2F),
    brandPrimary: Color(0xFF86D3A0),
    onBrandPrimary: Color(0xFF14231B),
    brandAccent: Color(0xFF86D3A0),
    onBrandAccent: Color(0xFF122018),
    textPrimary: Color(0xFFEEF5F0),
    textSecondary: Color(0xFFA4B8AC),
    borderSubtle: Color(0xFF2A4235),
    error: Color(0xFFF07C70),
    onError: Color(0xFF14231B),
    warning: Color(0xFFF2C15A),
    onWarning: Color(0xFF14231B),
    macroProtein: Color(0xFFF48C7F),
    macroCarbs: Color(0xFFF3C468),
    macroFat: Color(0xFFBFA8F7),
    macroFiber: Color(0xFF4FD1C5),
  );

  @override
  GreenhouseColors copyWith({
    Brightness? brightness,
    Color? background,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? brandPrimary,
    Color? onBrandPrimary,
    Color? brandAccent,
    Color? onBrandAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? borderSubtle,
    Color? error,
    Color? onError,
    Color? warning,
    Color? onWarning,
    Color? macroProtein,
    Color? macroCarbs,
    Color? macroFat,
    Color? macroFiber,
  }) {
    return GreenhouseColors(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      onBrandPrimary: onBrandPrimary ?? this.onBrandPrimary,
      brandAccent: brandAccent ?? this.brandAccent,
      onBrandAccent: onBrandAccent ?? this.onBrandAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      macroProtein: macroProtein ?? this.macroProtein,
      macroCarbs: macroCarbs ?? this.macroCarbs,
      macroFat: macroFat ?? this.macroFat,
      macroFiber: macroFiber ?? this.macroFiber,
    );
  }

  @override
  GreenhouseColors lerp(ThemeExtension<GreenhouseColors>? other, double t) {
    if (other is! GreenhouseColors) return this;
    return GreenhouseColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      onBrandPrimary: Color.lerp(onBrandPrimary, other.onBrandPrimary, t)!,
      brandAccent: Color.lerp(brandAccent, other.brandAccent, t)!,
      onBrandAccent: Color.lerp(onBrandAccent, other.onBrandAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      macroProtein: Color.lerp(macroProtein, other.macroProtein, t)!,
      macroCarbs: Color.lerp(macroCarbs, other.macroCarbs, t)!,
      macroFat: Color.lerp(macroFat, other.macroFat, t)!,
      macroFiber: Color.lerp(macroFiber, other.macroFiber, t)!,
    );
  }
}

/// Computes the WCAG 2.1 contrast ratio between two opaque colors.
double wcagContrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

double _relativeLuminance(Color color) {
  final r = _linearizeChannel(color.r);
  final g = _linearizeChannel(color.g);
  final b = _linearizeChannel(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _linearizeChannel(double channel) {
  if (channel <= 0.03928) {
    return channel / 12.92;
  }
  return math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}
