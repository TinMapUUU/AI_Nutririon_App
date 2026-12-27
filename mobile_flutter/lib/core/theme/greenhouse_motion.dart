import 'package:material_ui/material_ui.dart';

/// Motion timing and curve tokens with reduced-motion support.
@immutable
class GreenhouseMotion extends ThemeExtension<GreenhouseMotion> {
  const GreenhouseMotion({
    this.fast = const Duration(milliseconds: 140),
    this.normal = const Duration(milliseconds: 240),
    this.slow = const Duration(milliseconds: 380),
    this.reduced = const Duration(milliseconds: 1),
    this.standardCurve = Curves.easeOutCubic,
    this.emphasizedCurve = Curves.easeInOutCubicEmphasized,
  });

  final Duration fast;
  final Duration normal;
  final Duration slow;
  final Duration reduced;
  final Curve standardCurve;
  final Curve emphasizedCurve;

  static const GreenhouseMotion standard = GreenhouseMotion();

  Duration resolve(Duration preferred, {required bool reduceMotion}) {
    return reduceMotion ? reduced : preferred;
  }

  @override
  GreenhouseMotion copyWith({
    Duration? fast,
    Duration? normal,
    Duration? slow,
    Duration? reduced,
    Curve? standardCurve,
    Curve? emphasizedCurve,
  }) {
    return GreenhouseMotion(
      fast: fast ?? this.fast,
      normal: normal ?? this.normal,
      slow: slow ?? this.slow,
      reduced: reduced ?? this.reduced,
      standardCurve: standardCurve ?? this.standardCurve,
      emphasizedCurve: emphasizedCurve ?? this.emphasizedCurve,
    );
  }

  @override
  GreenhouseMotion lerp(ThemeExtension<GreenhouseMotion>? other, double t) {
    if (other is! GreenhouseMotion) return this;
    return t < 0.5 ? this : other;
  }
}
