import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/app.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/app_router.dart';
import 'package:mupy/core/router/auth_redirect.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/core/theme/greenhouse_colors.dart';
import 'package:mupy/shared/widgets/greenhouse_bottom_bar.dart';
import 'package:mupy/shared/widgets/safe_screen.dart';
import 'package:mupy/shared/widgets/skeleton.dart';

void main() {
  group('MupyApp Phase 3A Greenhouse shell', () {
    testWidgets(
      'renders 5-tab shell in Vietnamese by default and navigates all tabs',
      (tester) async {
        await tester.pumpWidget(const ProviderScope(child: MupyApp()));
        await tester.pumpAndSettle();

        // Default locale is Vietnamese (`vi`).
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);
        expect(find.byType(GreenhouseBottomBar), findsOneWidget);

        // Navigate Diary -> Scan -> Garden -> Profile -> Home.
        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_1')));
        await tester.pumpAndSettle();
        expect(find.text('Nhật ký bữa ăn'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_2')));
        await tester.pumpAndSettle();
        expect(find.text('AI Food Scanner'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_3')));
        await tester.pumpAndSettle();
        expect(find.text('Khu vườn ảo'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_4')));
        await tester.pumpAndSettle();
        expect(find.text('Hồ sơ & Mục tiêu'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_0')));
        await tester.pumpAndSettle();
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);
      },
    );

    testWidgets('toggles Light/Dark Greenhouse theme and vi/en locale live', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: MupyApp()));
      await tester.pumpAndSettle();

      // Switch locale vi -> en.
      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_locale_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Mupy'), findsOneWidget);

      // Switch theme Light -> Dark.
      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_theme_button')),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(scaffold.backgroundColor, GreenhouseColors.dark.background);
    });

    testWidgets(
      'GreenhouseBottomBar dynamically reserves Android 3-button nav bottom inset',
      (tester) async {
        const simulatedAndroidNavInset = 48.0;

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(
              size: Size(390, 844),
              viewPadding: EdgeInsets.only(bottom: simulatedAndroidNavInset),
            ),
            child: ProviderScope(child: MupyApp()),
          ),
        );
        await tester.pumpAndSettle();

        final barSize = tester.getSize(find.byType(GreenhouseBottomBar));
        expect(
          barSize.height,
          greaterThanOrEqualTo(
            GreenhouseBottomBar.baseContentHeight + simulatedAndroidNavInset,
          ),
        );
      },
    );

    testWidgets(
      'GreenhouseSkeleton honors Reduced Motion without active animation',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(body: GreenhouseSkeleton(height: 24, width: 120)),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(GreenhouseSkeleton), findsOneWidget);
      },
    );

    testWidgets(
      'appRouterProvider refreshes redirects without recreating GoRouter instance',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MupyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final initialRouter = container.read(appRouterProvider);
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);

        // Sign out -> router must redirect to /login while keeping same GoRouter instance.
        container
            .read(authRedirectStateProvider.notifier)
            .update(
              const AuthRedirectState(
                initialized: true,
                i18nReady: true,
                themeReady: true,
                authLoading: false,
                hasSession: false,
              ),
            );
        await tester.pumpAndSettle();

        expect(
          identical(container.read(appRouterProvider), initialRouter),
          isTrue,
        );
        expect(find.text('Đăng nhập Mupy'), findsWidgets);

        // Sign back in -> redirects back to /home on same router instance.
        container
            .read(authRedirectStateProvider.notifier)
            .update(
              const AuthRedirectState(
                initialized: true,
                i18nReady: true,
                themeReady: true,
                authLoading: false,
                hasSession: true,
                hasBackendUser: true,
                onboardingProfile: OnboardingProfileSnapshot(
                  heightCm: 170,
                  weightKg: 65,
                  goal: 'maintain',
                  activityLevel: 'moderate',
                  dailyCalorieGoal: 2000,
                ),
              ),
            );
        await tester.pumpAndSettle();

        expect(
          identical(container.read(appRouterProvider), initialRouter),
          isTrue,
        );
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);
      },
    );

    testWidgets(
      'SafeScreen uses max(viewPadding.bottom, viewInsets.bottom) so keyboard never double-counts nav bar',
      (tester) async {
        const navInset = 48.0;
        const keyboardInset = 300.0;

        Future<EdgeInsets> measureBodyPadding(double kbInset) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: GreenhouseTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  viewPadding: const EdgeInsets.only(bottom: navInset),
                  viewInsets: EdgeInsets.only(bottom: kbInset),
                ),
                child: const SafeScreen(
                  child: SizedBox(key: ValueKey<String>('safe_child')),
                ),
              ),
            ),
          );
          final paddingWidget = tester.widget<Padding>(
            find
                .ancestor(
                  of: find.byKey(const ValueKey<String>('safe_child')),
                  matching: find.byType(Padding),
                )
                .first,
          );
          return paddingWidget.padding.resolve(TextDirection.ltr);
        }

        final closedPadding = await measureBodyPadding(0);
        expect(closedPadding.bottom, navInset);

        final openPadding = await measureBodyPadding(keyboardInset);
        expect(openPadding.bottom, keyboardInset);
      },
    );
  });
}
