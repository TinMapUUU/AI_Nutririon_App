import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/food_3d_viewer/presentation/screens/food_3d_viewer_screen.dart';

Widget _wrap3d({bool disableAnimations = true}) {
  final router = GoRouter(
    initialLocation: '/3d',
    routes: <RouteBase>[
      GoRoute(path: '/3d', builder: (_, _) => const Food3dViewerScreen()),
      GoRoute(
        path: RoutePaths.scan,
        builder: (_, _) => const Scaffold(body: Text('SCAN_ROUTE')),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    theme: GreenhouseTheme.light(),
    locale: const Locale('vi'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
  );
}

void main() {
  testWidgets(
    'Food3dViewerScreen switches dishes, rotates on drag, selects hotspot, and respects Reduced Motion',
    (tester) async {
      await tester.pumpWidget(_wrap3d(disableAnimations: true));
      await tester.pumpAndSettle();

      // Reduced Motion pause note is displayed above the fold.
      expect(find.textContaining('Đã tạm dừng tự xoay'), findsOneWidget);

      // Drag the 3D stage to orbit.
      await tester.drag(
        find.byKey(const ValueKey<String>('food3d_stage')),
        const Offset(90, -25),
      );
      await tester.pumpAndSettle();

      // Switch to Cơm Gà Áp Chảo.
      await tester.tap(
        find.byKey(const ValueKey<String>('food3d_chip_com_ga')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('540 kcal'), findsOneWidget);

      // Tap Broccoli fiber hotspot pin.
      await tester.tap(
        find.byKey(const ValueKey<String>('food3d_hotspot_broccoli_fiber')),
      );
      await tester.pumpAndSettle();

      // Scroll hotspot readout card into view on 800x600 viewport.
      final hotspotCard = find.byKey(
        const ValueKey<String>('food3d_hotspot_card'),
      );
      await tester.scrollUntilVisible(
        hotspotCard,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('6.4 g Fiber'), findsOneWidget);
      expect(find.text('Bông cải xanh'), findsOneWidget);

      // Scroll down to verify the honest disclaimer card.
      final disclaimer = find.textContaining(
        'không phải phép quét thể tích từ ảnh 2D',
      );
      await tester.scrollUntilVisible(
        disclaimer,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(disclaimer, findsOneWidget);
    },
  );
}
