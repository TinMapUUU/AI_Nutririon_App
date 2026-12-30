import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/theme/greenhouse_colors.dart';

void main() {
  group('Greenhouse WCAG 2.1 AA contrast verification (>= 4.5:1)', () {
    void verifyPalette(String name, GreenhouseColors palette) {
      final pairs = <(String, Color, Color)>[
        (
          '$name: textPrimary on background',
          palette.textPrimary,
          palette.background,
        ),
        (
          '$name: textPrimary on surfaceCard',
          palette.textPrimary,
          palette.surfaceCard,
        ),
        (
          '$name: textSecondary on background',
          palette.textSecondary,
          palette.background,
        ),
        (
          '$name: textSecondary on surfaceCard',
          palette.textSecondary,
          palette.surfaceCard,
        ),
        (
          '$name: brandPrimary on background',
          palette.brandPrimary,
          palette.background,
        ),
        (
          '$name: brandPrimary on surfaceCard',
          palette.brandPrimary,
          palette.surfaceCard,
        ),
        (
          '$name: onBrandPrimary on brandPrimary',
          palette.onBrandPrimary,
          palette.brandPrimary,
        ),
        (
          '$name: onBrandAccent on brandAccent',
          palette.onBrandAccent,
          palette.brandAccent,
        ),
        ('$name: error on surfaceCard', palette.error, palette.surfaceCard),
        ('$name: onError on error', palette.onError, palette.error),
        ('$name: warning on surfaceCard', palette.warning, palette.surfaceCard),
        (
          '$name: macroProtein on surfaceCard',
          palette.macroProtein,
          palette.surfaceCard,
        ),
        (
          '$name: macroCarbs on surfaceCard',
          palette.macroCarbs,
          palette.surfaceCard,
        ),
        (
          '$name: macroFat on surfaceCard',
          palette.macroFat,
          palette.surfaceCard,
        ),
        (
          '$name: macroFiber on surfaceCard',
          palette.macroFiber,
          palette.surfaceCard,
        ),
      ];

      for (final (label, fg, bg) in pairs) {
        final ratio = wcagContrastRatio(fg, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$label measured ${ratio.toStringAsFixed(2)}:1 (< 4.5:1)',
        );
      }

      // Ensure all 4 macro indicators are visually distinct colors.
      final uniqueMacros = <Color>{
        palette.macroProtein,
        palette.macroCarbs,
        palette.macroFat,
        palette.macroFiber,
      };
      expect(uniqueMacros.length, 4);
    }

    test(
      'Light palette meets WCAG 2.1 AA across all semantic and macro pairs',
      () {
        verifyPalette('Light', GreenhouseColors.light);
      },
    );

    test(
      'Dark palette meets WCAG 2.1 AA across all semantic and macro pairs',
      () {
        verifyPalette('Dark', GreenhouseColors.dark);
      },
    );

    test(
      'White text on brandAccent (#86D3A0) fails WCAG and is never paired',
      () {
        final whiteOnMint = wcagContrastRatio(
          Colors.white,
          GreenhouseColors.light.brandAccent,
        );
        expect(whiteOnMint, lessThan(2.0));
        expect(GreenhouseColors.light.onBrandAccent, isNot(Colors.white));
        expect(GreenhouseColors.dark.onBrandAccent, isNot(Colors.white));
      },
    );
  });
}
