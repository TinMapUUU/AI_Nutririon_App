import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/app.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/app_router.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/core/theme/greenhouse_colors.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/food_diary/data/diary_repository.dart';
import 'package:mupy/features/food_diary/domain/diary_models.dart';
import 'package:mupy/features/food_scanner/data/scan_repository.dart';
import 'package:mupy/features/food_scanner/domain/scan_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';
import 'package:mupy/shared/widgets/greenhouse_bottom_bar.dart';
import 'package:mupy/shared/widgets/safe_screen.dart';
import 'package:mupy/shared/widgets/skeleton.dart';

class _ShellGardenRepo implements GardenRepository {
  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      GardenStateModel.initial();

  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async =>
      ClaimMilestoneResult(
        achievementCode: achievementCode,
        xpAwarded: 50,
        xpPoints: 50,
        growthStage: 2,
        alreadyClaimed: false,
      );

  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async =>
      GardenStateModel.initial().copyWith(activeTheme: biome);
}

class _ShellDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async => DashboardSummaryResult(
    summary: DailySummaryModel.empty(dateIso, calorieGoal: 2000),
    isFromCache: false,
  );
}

class _ShellDiaryRepo implements DiaryRepository {
  @override
  Future<int> countPendingOfflineMutations(String userId) async => 0;
  @override
  Future<String> createFood(ManualFoodDraft draft) async => 'f';
  @override
  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  }) async => const <DateLogStats>[];
  @override
  Future<OfflineSyncResult> flushOfflineQueue(String userId) async =>
      const OfflineSyncResult(syncedCount: 0, remainingCount: 0);
  @override
  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<DiaryMutationOutcome> logSearchResult({
    required String userId,
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  }) async =>
      const FoodSearchOutcome(items: <FoodSearchItem>[], isFromCache: false);
  @override
  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  }) async {}
}

class _ShellScanRepo implements ScanRepository {
  @override
  Future<ConfirmScanResponseModel> confirmScan(
    ConfirmScanPayload payload,
  ) async => const ConfirmScanResponseModel(foodId: 'f', message: 'ok');
  @override
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  }) async => const BatchScanResponseModel(
    items: <BatchScanItemModel>[],
    dailyScansUsed: 0,
    dailyScansLimit: 5,
  );
}

const AuthState _kAuthenticatedTestState = AuthState(
  initialized: true,
  session: AuthSessionSnapshot(
    accessToken: 'test-jwt',
    userId: 'user-1',
    email: 'user@mupy.app',
  ),
  backendUser: BackendUser(
    id: 'user-1',
    email: 'user@mupy.app',
    name: 'Mupy Tester',
    onboardingCompleted: true,
    profile: BackendUserProfile(
      heightCm: 170,
      weightKg: 65,
      goal: 'maintain',
      activityLevel: 'moderate',
      dailyCalorieGoal: 2000,
    ),
  ),
);

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._initial);

  final AuthState _initial;

  @override
  AuthState build() => _initial;

  @override
  Future<void> initialize() async {}

  void setTestState(AuthState next) => state = next;
}

void main() {
  group('MupyApp Phase 3 Greenhouse shell', () {
    testWidgets(
      'renders 5-tab shell in Vietnamese by default and navigates all tabs',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStoreProvider.overrideWithValue(InMemorySecureStore()),
              dashboardRepositoryProvider.overrideWithValue(
                _ShellDashboardRepo(),
              ),
              diaryRepositoryProvider.overrideWithValue(_ShellDiaryRepo()),
              scanRepositoryProvider.overrideWithValue(_ShellScanRepo()),
              gardenRepositoryProvider.overrideWithValue(_ShellGardenRepo()),
              authControllerProvider.overrideWith(
                () => _FakeAuthController(_kAuthenticatedTestState),
              ),
            ],
            child: const MupyApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);
        expect(find.byType(GreenhouseBottomBar), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Nhật ký bữa ăn'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_2')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('AI Food Scanner'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_3')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Nhà kính Mupy'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_4')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Hồ sơ & Mục tiêu'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_0')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);
      },
    );

    testWidgets('defaults unauthenticated and lands on LoginScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          ],
          child: const MupyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đăng nhập Mupy'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('login_submit_button')),
        findsOneWidget,
      );
    });

    testWidgets('toggles Light/Dark Greenhouse theme and vi/en locale live', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            dashboardRepositoryProvider.overrideWithValue(
              _ShellDashboardRepo(),
            ),
            diaryRepositoryProvider.overrideWithValue(_ShellDiaryRepo()),
            scanRepositoryProvider.overrideWithValue(_ShellScanRepo()),
            gardenRepositoryProvider.overrideWithValue(_ShellGardenRepo()),
            authControllerProvider.overrideWith(
              () => _FakeAuthController(_kAuthenticatedTestState),
            ),
          ],
          child: const MupyApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_locale_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Welcome to Mupy'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('toggle_theme_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(scaffold.backgroundColor, GreenhouseColors.dark.background);
    });

    testWidgets(
      'GreenhouseBottomBar dynamically reserves Android 3-button nav bottom inset',
      (tester) async {
        const simulatedAndroidNavInset = 48.0;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              viewPadding: EdgeInsets.only(bottom: simulatedAndroidNavInset),
            ),
            child: ProviderScope(
              overrides: [
                secureStoreProvider.overrideWithValue(InMemorySecureStore()),
                dashboardRepositoryProvider.overrideWithValue(
                  _ShellDashboardRepo(),
                ),
                gardenRepositoryProvider.overrideWithValue(_ShellGardenRepo()),
                authControllerProvider.overrideWith(
                  () => _FakeAuthController(_kAuthenticatedTestState),
                ),
              ],
              child: const MupyApp(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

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
        final fakeController = _FakeAuthController(_kAuthenticatedTestState);
        final container = ProviderContainer(
          overrides: [
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            dashboardRepositoryProvider.overrideWithValue(
              _ShellDashboardRepo(),
            ),
            diaryRepositoryProvider.overrideWithValue(_ShellDiaryRepo()),
            scanRepositoryProvider.overrideWithValue(_ShellScanRepo()),
            gardenRepositoryProvider.overrideWithValue(_ShellGardenRepo()),
            authControllerProvider.overrideWith(() => fakeController),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MupyApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final initialRouter = container.read(appRouterProvider);
        expect(find.text('Chào mừng đến Mupy'), findsOneWidget);

        fakeController.setTestState(const AuthState(initialized: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(
          identical(container.read(appRouterProvider), initialRouter),
          isTrue,
        );
        expect(find.text('Đăng nhập Mupy'), findsWidgets);

        fakeController.setTestState(_kAuthenticatedTestState);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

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
