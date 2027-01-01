import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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

final Uint8List _kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

const AiScanResultModel _kMultiPlate = AiScanResultModel(
  foodName: 'Mixed 3-Item Plate',
  foodNameVi: 'Đĩa hỗn hợp 3 món',
  caloriesPer100g: 170,
  proteinG: 10.5,
  carbsG: 18.0,
  fatG: 6.2,
  fiberG: 1.5,
  confidence: 0.9,
  estimatedQuantityG: 430,
  servingSizeG: 430,
  items: <AiScanDetectedItemModel>[
    AiScanDetectedItemModel(
      itemId: 'item_1',
      foodName: 'Spring Rolls',
      foodNameVi: 'Gỏi cuốn tôm thịt',
      count: 2,
      unitLabel: 'roll',
      unitLabelVi: 'cuốn',
      confidence: 0.92,
      estimatedQuantityG: 150,
      caloriesPer100g: 120,
      proteinG: 8.6,
      carbsG: 16.0,
      fatG: 2.2,
      fiberG: 1.8,
      anchorX: 0.25,
      anchorY: 0.30,
      vitamins: <String, double>{'vitamin_c_mg': 8.0},
      minerals: <String, double>{'iron_mg': 1.1},
    ),
    AiScanDetectedItemModel(
      itemId: 'item_2',
      foodName: 'Mac & Cheese',
      foodNameVi: 'Mac & Cheese',
      count: 1,
      unitLabel: 'portion',
      unitLabelVi: 'phần',
      confidence: 0.88,
      estimatedQuantityG: 120,
      caloriesPer100g: 165,
      proteinG: 6.8,
      carbsG: 19.2,
      fatG: 6.9,
      fiberG: 0.9,
      anchorX: 0.72,
      anchorY: 0.32,
      vitamins: <String, double>{'vitamin_a_mcg': 90},
      minerals: <String, double>{'calcium_mg': 160},
    ),
    AiScanDetectedItemModel(
      itemId: 'item_3',
      foodName: 'Korean Fried Chicken',
      foodNameVi: 'Gà rán sốt Hàn Quốc',
      count: 2,
      unitLabel: 'piece',
      unitLabelVi: 'miếng',
      confidence: 0.93,
      estimatedQuantityG: 160,
      caloriesPer100g: 235,
      proteinG: 17.5,
      carbsG: 13.0,
      fatG: 12.6,
      fiberG: 0.4,
      anchorX: 0.50,
      anchorY: 0.65,
      vitamins: <String, double>{'vitamin_b12_mcg': 0.35},
      minerals: <String, double>{'zinc_mg': 1.8},
    ),
  ],
);

class _FakePicker implements ScanImagePickerAdapter {
  @override
  Future<ScanImageDraft?> pickFromCamera() async => ScanImageDraft(
    id: 'multi-1',
    bytes: _kTinyPng,
    filename: 'plate.png',
    mimeType: 'image/png',
  );

  @override
  Future<List<ScanImageDraft>> pickFromGallery({required int limit}) async =>
      <ScanImageDraft>[
        ScanImageDraft(
          id: 'multi-1',
          bytes: _kTinyPng,
          filename: 'plate.png',
          mimeType: 'image/png',
        ),
      ];
}

class _CapturingScanRepo implements ScanRepository {
  ConfirmScanPayload? lastPayload;

  @override
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    onUploadProgress?.call(1.0);
    return const BatchScanResponseModel(
      items: <BatchScanItemModel>[
        BatchScanItemModel(
          imageIndex: 0,
          status: BatchScanStatus.success,
          scanId: 'scan-multi-1',
          modelUsed: 'gpt-4o',
          result: _kMultiPlate,
        ),
      ],
      dailyScansUsed: 1,
      dailyScansLimit: 5,
    );
  }

  @override
  Future<ConfirmScanResponseModel> confirmScan(
    ConfirmScanPayload payload,
  ) async {
    lastPayload = payload;
    return ConfirmScanResponseModel(
      foodId: 'food-multi',
      foodLogId: 'log-multi',
      itemsLogged: payload.selectedItems?.length ?? 1,
      message: 'ok',
    );
  }
}

class _StubDashRepo implements DashboardRepository {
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
  required _CapturingScanRepo scanRepo,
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
      scanImagePickerProvider.overrideWithValue(_FakePicker()),
      scanRepositoryProvider.overrideWithValue(scanRepo),
      dashboardRepositoryProvider.overrideWithValue(_StubDashRepo()),
      diaryRepositoryProvider.overrideWithValue(_StubDiaryRepo()),
      gardenRepositoryProvider.overrideWithValue(_StubGardenRepo()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: GreenhouseTheme.light(),
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(size: const Size(390, 844), disableAnimations: true),
        child: widget!,
      ),
    ),
  );
}

void main() {
  test('AiScanResultModel parses multi-item anchors & counts and omits selected_items when null', () {
    final parsed = AiScanResultModel.fromJson(<String, dynamic>{
      'food_name': 'Mixed Plate',
      'calories_per_100g': 150,
      'protein_g': 10,
      'carbs_g': 15,
      'fat_g': 5,
      'confidence': 0.9,
      'estimated_quantity_g': 320,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'item_id': 'item_1',
          'food_name': 'Chicken Wings',
          'food_name_vi': 'Cánh gà',
          'count': 4,
          'unit_label': 'piece',
          'unit_label_vi': 'miếng',
          'confidence': 0.91,
          'estimated_quantity_g': 200,
          'calories_per_100g': 220,
          'protein_g': 18,
          'carbs_g': 8,
          'fat_g': 12,
          'fiber_g': 0.2,
          'anchor_x': 0.3,
          'anchor_y': 0.4,
          'vitamins': <String, dynamic>{'vitamin_b12_mcg': 0.4},
        },
      ],
    });

    expect(parsed.items.length, 1);
    expect(parsed.items.first.count, 4);
    expect(parsed.items.first.gramsPerUnit, 50.0);
    expect(parsed.items.first.unitLabelForLocale('vi'), 'miếng');
    expect(parsed.items.first.anchorX, 0.3);

    const singlePayload = ConfirmScanPayload(
      scanId: 's1',
      quantityG: 200,
      mealType: MealType.lunch,
      loggedAtIso: '2026-12-31T05:00:00Z',
    );
    expect(singlePayload.toJson().containsKey('selected_items'), isFalse);

    const multiPayload = ConfirmScanPayload(
      scanId: 's1',
      quantityG: 200,
      mealType: MealType.lunch,
      loggedAtIso: '2026-12-31T05:00:00Z',
      selectedItems: <ConfirmScanItemInputModel>[
        ConfirmScanItemInputModel(itemId: 'item_1', quantityG: 250, count: 5),
      ],
    );
    expect(multiPayload.toJson()['selected_items'], hasLength(1));
  });

  testWidgets(
    'Free tier shows locked pins + teaser banner, routes to /paywall, and never sends selected_items',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _CapturingScanRepo();
      await tester.pumpWidget(_wrapScan(scanRepo: repo, isPremium: false));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('scan_gallery_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('scan_submit_btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('scan_pin_locked_0_item_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('scan_multi_locked_banner_0')),
        findsOneWidget,
      );

      // Save in Free mode first: selectedItems must be null!
      await tester.tap(find.byKey(const ValueKey<String>('scan_save_all_btn')));
      await tester.pumpAndSettle();
      expect(repo.lastPayload, isNotNull);
      expect(repo.lastPayload!.selectedItems, isNull);

      // Close success dialog and tap locked pin -> /paywall
      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('scan_pin_locked_0_item_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
    },
  );

  testWidgets(
    'Premium tier taps Pin #3, scales count 2 -> 3 pieces, excludes Item #2, and saves 2 separate rows',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _CapturingScanRepo();
      await tester.pumpWidget(_wrapScan(scanRepo: repo, isPremium: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('scan_gallery_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('scan_submit_btn')));
      await tester.pumpAndSettle();

      // Tap Pin #3 (Korean Fried Chicken, 2 pieces, 160g total => 80g/piece)
      await tester.tap(find.byKey(const ValueKey<String>('scan_pin_0_item_3')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('scan_pin_tooltip_0_item_3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('scan_item_count_val_0_item_3')),
        findsOneWidget,
      );
      expect(find.text('—'), findsNothing); // rendered inside "Label: —" pills
      expect(find.textContaining('Vit D (mcg): —'), findsOneWidget);

      // Bump count 2 -> 3 pieces => grams scale 160 -> 240g
      final plusBtn = find.byKey(
        const ValueKey<String>('scan_item_count_plus_0_item_3'),
      );
      await tester.ensureVisible(plusBtn);
      await tester.pumpAndSettle();
      await tester.tap(plusBtn);
      await tester.pumpAndSettle();
      expect(find.text('240g'), findsOneWidget);

      // Switch to Item #2 chip and exclude it
      final chip2 = find.byKey(
        const ValueKey<String>('scan_dish_chip_0_item_2'),
      );
      await tester.ensureVisible(chip2);
      await tester.pumpAndSettle();
      await tester.tap(chip2);
      await tester.pumpAndSettle();

      final includeBox = find.byKey(
        const ValueKey<String>('scan_item_include_0_item_2'),
      );
      await tester.ensureVisible(includeBox);
      await tester.pumpAndSettle();
      await tester.tap(includeBox);
      await tester.pumpAndSettle();

      // Save All => only item_1 and item_3 (with count=3, quantityG=240)!
      await tester.tap(find.byKey(const ValueKey<String>('scan_save_all_btn')));
      await tester.pumpAndSettle();

      final selected = repo.lastPayload?.selectedItems;
      expect(selected, isNotNull);
      expect(selected!.map((e) => e.itemId).toList(), <String>[
        'item_1',
        'item_3',
      ]);
      final chicken = selected.firstWhere((e) => e.itemId == 'item_3');
      expect(chicken.count, 3);
      expect(chicken.quantityG, closeTo(240.0, 0.1));
    },
  );
}
