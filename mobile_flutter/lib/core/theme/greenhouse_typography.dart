import 'package:material_ui/material_ui.dart';

/// Greenhouse Design System typography scale.
///
/// Numeric styles (`metricLarge`, `metricMedium`, `metricSmall`) enforce
/// `FontFeature.tabularFigures()` so calories, macro grams, ml water, and
/// countdowns never jitter horizontally during dynamic updates.
@immutable
class GreenhouseTypography extends ThemeExtension<GreenhouseTypography> {
  const GreenhouseTypography({
    required this.display,
    required this.headline,
    required this.title,
    required this.body,
    required this.bodyMuted,
    required this.label,
    required this.caption,
    required this.metricLarge,
    required this.metricMedium,
    required this.metricSmall,
  });

  final TextStyle display;
  final TextStyle headline;
  final TextStyle title;
  final TextStyle body;
  final TextStyle bodyMuted;
  final TextStyle label;
  final TextStyle caption;
  final TextStyle metricLarge;
  final TextStyle metricMedium;
  final TextStyle metricSmall;

  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  factory GreenhouseTypography.fromColors({
    required Color primaryText,
    required Color secondaryText,
  }) {
    return GreenhouseTypography(
      display: TextStyle(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: primaryText,
      ),
      headline: TextStyle(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: primaryText,
      ),
      title: TextStyle(
        fontSize: 17,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      body: TextStyle(
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
      bodyMuted: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: secondaryText,
      ),
      label: TextStyle(
        fontSize: 13,
        height: 1.25,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      caption: TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
      metricLarge: TextStyle(
        fontSize: 32,
        height: 1.1,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        fontFeatures: tabularFeatures,
        color: primaryText,
      ),
      metricMedium: TextStyle(
        fontSize: 20,
        height: 1.2,
        fontWeight: FontWeight.w700,
        fontFeatures: tabularFeatures,
        color: primaryText,
      ),
      metricSmall: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        fontFeatures: tabularFeatures,
        color: primaryText,
      ),
    );
  }

  @override
  GreenhouseTypography copyWith({
    TextStyle? display,
    TextStyle? headline,
    TextStyle? title,
    TextStyle? body,
    TextStyle? bodyMuted,
    TextStyle? label,
    TextStyle? caption,
    TextStyle? metricLarge,
    TextStyle? metricMedium,
    TextStyle? metricSmall,
  }) {
    return GreenhouseTypography(
      display: display ?? this.display,
      headline: headline ?? this.headline,
      title: title ?? this.title,
      body: body ?? this.body,
      bodyMuted: bodyMuted ?? this.bodyMuted,
      label: label ?? this.label,
      caption: caption ?? this.caption,
      metricLarge: metricLarge ?? this.metricLarge,
      metricMedium: metricMedium ?? this.metricMedium,
      metricSmall: metricSmall ?? this.metricSmall,
    );
  }

  @override
  GreenhouseTypography lerp(
    ThemeExtension<GreenhouseTypography>? other,
    double t,
  ) {
    if (other is! GreenhouseTypography) return this;
    return GreenhouseTypography(
      display: TextStyle.lerp(display, other.display, t)!,
      headline: TextStyle.lerp(headline, other.headline, t)!,
      title: TextStyle.lerp(title, other.title, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyMuted: TextStyle.lerp(bodyMuted, other.bodyMuted, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      metricLarge: TextStyle.lerp(metricLarge, other.metricLarge, t)!,
      metricMedium: TextStyle.lerp(metricMedium, other.metricMedium, t)!,
      metricSmall: TextStyle.lerp(metricSmall, other.metricSmall, t)!,
    );
  }
}
