import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/dashboard/domain/home_metrics.dart';
import 'package:mupy/features/dashboard/presentation/widgets/calorie_progress_ring.dart';
import 'package:mupy/features/food_3d_viewer/domain/food_3d_models.dart';
import 'package:mupy/features/food_3d_viewer/presentation/widgets/interactive_3d_dish_stage.dart';
import 'package:mupy/features/food_scanner/data/scan_image_picker.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';
import 'package:mupy/features/virtual_garden/presentation/widgets/greenhouse_stage_art.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: GreenhouseTheme.light(),
    locale: const Locale('vi'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  test('scan image picker compresses captures to bounded payload', () {
    expect(kScanImageMaxDimension, 1280);
    expect(kScanImageQuality, 80);
  });

  testWidgets('CalorieProgressRing isolates repaints and exposes Semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(
          const CalorieProgressRing(
            calorieState: CalorieState(
              consumed: 1200,
              target: 2000,
              remaining: 800,
              progress: 0.6,
              isOverTarget: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(CalorieProgressRing),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
      expect(find.bySemanticsLabel(RegExp(r'800')), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('GreenhouseStageArt isolates repaints and exposes Semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 260,
            height: 260,
            child: GreenhouseStageArt(biome: GardenBiome.classic, stage: 3),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(GreenhouseStageArt),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Greenhouse.*3.*5')),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'Interactive3dDishStage isolates repaints and exposes Semantics',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final specimen = kShowcaseFood3dSpecimens.first;
        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 300,
              height: 260,
              child: Interactive3dDishStage(
                specimen: specimen,
                selectedHotspotId: specimen.hotspots.first.id,
                autoRotate: false,
                zoom: 1.0,
                onSelectHotspot: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(Interactive3dDishStage),
            matching: find.byType(RepaintBoundary),
          ),
          findsWidgets,
        );
        expect(find.bySemanticsLabel(specimen.nameVi), findsOneWidget);
      } finally {
        handle.dispose();
      }
    },
  );
}
