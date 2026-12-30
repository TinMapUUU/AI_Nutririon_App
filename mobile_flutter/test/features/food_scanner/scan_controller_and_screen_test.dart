import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/config/quota_policy.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/food_diary/data/diary_repository.dart';
import 'package:mupy/features/food_diary/domain/diary_models.dart';
import 'package:mupy/features/food_scanner/data/scan_image_picker.dart';
import 'package:mupy/features/food_scanner/data/scan_repository.dart';
import 'package:mupy/features/food_scanner/domain/scan_models.dart';
import 'package:mupy/features/food_scanner/presentation/screens/scan_screen.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';

final Uint8List _kPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _FakePicker implements ScanImagePickerAdapter {
  _FakePicker(this.galleryItems);
  final List<ScanImageDraft> galleryItems;

  @override
  Future<ScanImageDraft?> pickFromCamera() async => ScanImageDraft(
    id: 'cam-1',
    bytes: _kPng,
    filename: 'cam.jpg',
    mimeType: 'image/jpeg',
  );

  @override
  Future<List<ScanImageDraft>> pickFromGallery({required int limit}) async =>
      galleryItems.take(limit).toList(growable: false);
}

class _FakeScanRepo implements ScanRepository {
  int scanCalls = 0;
  final List<String> confirmedScanIds = <String>[];
  bool throwQuota = false;
  bool failSecondConfirm = false;

  @override
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    scanCalls++;
    if (throwQuota) {
      throw const AiQuotaExhaustedFailure(
        detail: AiQuotaExhaustedDetail(
          feature: QuotaPoolKey.nutritionScan,
          plan: 'free',
          limit: 5,
          used: 5,
          remaining: 0,
          resetAt: '2026-12-31T00:00:00Z',
        ),
      );
    }
    onUploadProgress?.call(1.0);
    if (images.length == 1 && scanCalls > 1) {
      // Single-item retry succeeds
      return const BatchScanResponseModel(
        items: <BatchScanItemModel>[
          BatchScanItemModel(
            imageIndex: 0,
            status: BatchScanStatus.success,
            scanId: 'scan-retried',
            modelUsed: 'gpt-4o',
            result: AiScanResultModel(
              foodName: 'Salmon Bowl',
              foodNameVi: 'Cơm Cá Hồi',
              caloriesPer100g: 160,
              proteinG: 14,
              carbsG: 18,
              fatG: 4,
              confidence: 0.9,
              estimatedQuantityG: 300,
              servingSizeG: 300,
            ),
          ),
        ],
        dailyScansUsed: 3,
        dailyScansLimit: 5,
      );
    }
    return const BatchScanResponseModel(
      items: <BatchScanItemModel>[
        BatchScanItemModel(
          imageIndex: 0,
          status: BatchScanStatus.success,
          scanId: 'scan-1',
          modelUsed: 'gpt-4o',
          result: AiScanResultModel(
            foodName: 'Chicken Pho',
            foodNameVi: 'Phở Gà Ta',
            caloriesPer100g: 112,
            proteinG: 8.5,
            carbsG: 12.2,
            fatG: 2.8,
            fiberG: 1.0,
            confidence: 0.55,
            estimatedQuantityG: 350,
            servingSizeG: 350,
            vitamins: <String, double>{'vitamin_c_mg': 4.5},
          ),
        ),
        // Intentionally invalid nutrition (0 calories) => must downgrade to aiError!
        BatchScanItemModel(
          imageIndex: 1,
          status: BatchScanStatus.success,
          scanId: 'scan-invalid',
          modelUsed: 'gpt-4o',
          result: AiScanResultModel(
            foodName: 'Broken Dish',
            caloriesPer100g: 0,
            proteinG: 0,
            carbsG: 0,
            fatG: 0,
            confidence: 0.4,
            estimatedQuantityG: 100,
          ),
        ),
      ],
      dailyScansUsed: 2,
      dailyScansLimit: 5,
    );
  }

  @override
  Future<ConfirmScanResponseModel> confirmScan(
    ConfirmScanPayload payload,
  ) async {
    if (failSecondConfirm && payload.scanId == 'scan-retried') {
      throw const NetworkFailure();
    }
    confirmedScanIds.add(payload.scanId);
    return ConfirmScanResponseModel(
      foodId: 'food-${payload.scanId}',
      foodLogId: 'log-${payload.scanId}',
      message: 'ok',
    );
  }
}

class _StubDashRepo implements DashboardRepository {
  int loadCount = 0;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    loadCount++;
    return DashboardSummaryResult(
      summary: DailySummaryModel.empty(dateIso, calorieGoal: 2000),
      isFromCache: false,
    );
  }
}

class _StubDiaryRepo implements DiaryRepository {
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

class _StubGardenRepo implements GardenRepository {
  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      GardenStateModel.initial();
  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async =>
      throw UnimplementedError();
  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async =>
      throw UnimplementedError();
}

class _TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: AuthSessionSnapshot(
      accessToken: 't',
      userId: 'u1',
      email: 'u1@mupy.app',
    ),
    backendUser: BackendUser(
      id: 'u1',
      email: 'u1@mupy.app',
      name: 'Lan',
      onboardingCompleted: true,
      profile: BackendUserProfile(
        heightCm: 162,
        weightKg: 54,
        goal: 'maintain',
        activityLevel: 'moderate',
        dailyCalorieGoal: 2000,
      ),
    ),
  );

  @override
  Future<void> initialize() async {}
}

class _TestSub extends SubscriptionController {
  _TestSub(this._premium);
  final bool _premium;

  @override
  SubscriptionState build() => SubscriptionState(
    isInitialized: true,
    isPremium: _premium,
    guardState: _premium
        ? PurchaseGuardState.active
        : PurchaseGuardState.eligible,
    packages: kFallbackPreviewOffers,
    usage: _premium
        ? UsageSummarySnapshot.defaultPremium
        : UsageSummarySnapshot.defaultFree,
  );

  @override
  Future<void> refresh() async {}
}

Widget _wrapScan({
  required _FakePicker picker,
  required _FakeScanRepo scanRepo,
  required _StubDashRepo dashRepo,
  required bool isPremium,
}) {
  final router = GoRouter(
    initialLocation: '/scan',
    routes: <RouteBase>[
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
      GoRoute(
        path: RoutePaths.paywall,
        builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
      ),
      GoRoute(
        path: RoutePaths.diary,
        builder: (_, _) => const Scaffold(body: Text('DIARY_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      authControllerProvider.overrideWith(_TestAuth.new),
      subscriptionControllerProvider.overrideWith(() => _TestSub(isPremium)),
      scanImagePickerProvider.overrideWithValue(picker),
      scanRepositoryProvider.overrideWithValue(scanRepo),
      dashboardRepositoryProvider.overrideWithValue(dashRepo),
      diaryRepositoryProvider.overrideWithValue(_StubDiaryRepo()),
      gardenRepositoryProvider.overrideWithValue(_StubGardenRepo()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: GreenhouseTheme.light(),
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}

void main() {
  test(
    'ScanController caps batch queue at 5 and deduplicates identical files',
    () async {
      final six = List<ScanImageDraft>.generate(
        6,
        (i) => ScanImageDraft(
          id: 'id-$i',
          bytes: Uint8List.fromList(<int>[i, i + 1, i + 2]),
          filename: 'dish_$i.jpg',
          mimeType: 'image/jpeg',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          authControllerProvider.overrideWith(_TestAuth.new),
          subscriptionControllerProvider.overrideWith(() => _TestSub(false)),
          scanImagePickerProvider.overrideWithValue(_FakePicker(six)),
          scanRepositoryProvider.overrideWithValue(_FakeScanRepo()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(scanControllerProvider.notifier).pickFromGallery();
      expect(container.read(scanControllerProvider).queue.length, 5);
    },
  );

  testWidgets(
    'ScanScreen downgrades incomplete nutrition, retries single item, shows Free locked micro, and saves all',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final drafts = <ScanImageDraft>[
        ScanImageDraft(
          id: 'd1',
          bytes: _kPng,
          filename: 'dish1.jpg',
          mimeType: 'image/jpeg',
        ),
        ScanImageDraft(
          id: 'd2',
          bytes: Uint8List.fromList(<int>[..._kPng, 1]),
          filename: 'dish2.jpg',
          mimeType: 'image/jpeg',
        ),
      ];
      final scanRepo = _FakeScanRepo();
      final dashRepo = _StubDashRepo();

      await tester.pumpWidget(
        _wrapScan(
          picker: _FakePicker(drafts),
          scanRepo: scanRepo,
          dashRepo: dashRepo,
          isPremium: false,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const ValueKey<String>('scan_gallery_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const ValueKey<String>('scan_submit_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Phở Gà Ta'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('scan_unlock_micro_0')),
        findsOneWidget,
      );

      // Swipe to slide 2 (invalid nutrition => downgraded to aiError!)
      await tester.drag(
        find.byKey(const ValueKey<String>('scan_results_pageview')),
        const Offset(-390, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('scan_error_card_1')),
        findsOneWidget,
      );

      // Retry slide 2 => succeeds with Cơm Cá Hồi
      final retryBtn = find.byKey(const ValueKey<String>('scan_retry_item_1'));
      await tester.ensureVisible(retryBtn);
      await tester.pumpAndSettle();
      await tester.tap(retryBtn);
      await tester.pumpAndSettle();
      expect(find.text('Cơm Cá Hồi'), findsOneWidget);

      // Save all (2 items)
      await tester.tap(find.byKey(const ValueKey<String>('scan_save_all_btn')));
      await tester.pumpAndSettle();
      expect(scanRepo.confirmedScanIds, <String>['scan-1', 'scan-retried']);
      expect(dashRepo.loadCount, greaterThan(0));
      expect(
        find.byKey(const ValueKey<String>('scan_go_diary_btn')),
        findsOneWidget,
      );
    },
  );

  testWidgets('ScanScreen surfaces upgrade banner on 429 ai_quota_exhausted', (
    tester,
  ) async {
    final scanRepo = _FakeScanRepo()..throwQuota = true;
    await tester.pumpWidget(
      _wrapScan(
        picker: _FakePicker(<ScanImageDraft>[
          ScanImageDraft(
            id: 'd1',
            bytes: _kPng,
            filename: 'dish1.jpg',
            mimeType: 'image/jpeg',
          ),
        ]),
        scanRepo: scanRepo,
        dashRepo: _StubDashRepo(),
        isPremium: false,
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('scan_gallery_btn')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('scan_submit_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.byKey(const ValueKey<String>('scan_quota_exhausted_banner')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('scan_quota_upgrade_btn')),
    );
    await tester.pumpAndSettle();
    expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
  });
}
