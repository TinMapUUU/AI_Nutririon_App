// DEV/DEMO PREVIEW ENTRYPOINT ONLY.
// Strictly separate from production `lib/main.dart`.
// Provides realistic in-memory Vietnamese nutrition data, 11 micronutrients,
// live TDEE calculations, interactive 5-stage/3-Biome Garden, Free/PRO
// Paywall toggling, live Food Diary CRUD, and AI Food Scanner batch flow
// sharing one in-memory store so changes update Dashboard immediately.

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/errors/app_failure.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/router/route_paths.dart';
import 'core/storage/secure_storage_keys.dart';
import 'core/theme/greenhouse_colors.dart';
import 'features/ai_coach/data/coach_repository.dart';
import 'features/ai_coach/domain/coach_models.dart';
import 'features/authentication/domain/auth_models.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/dashboard/domain/dashboard_models.dart';
import 'features/dashboard/domain/home_metrics.dart';
import 'features/food_diary/data/diary_repository.dart';
import 'features/food_diary/domain/diary_models.dart';
import 'features/food_scanner/data/scan_image_picker.dart';
import 'features/food_scanner/data/scan_repository.dart';
import 'features/food_scanner/domain/scan_models.dart';
import 'features/nutrition_insights/data/insights_repository.dart';
import 'features/nutrition_insights/domain/insights_models.dart';
import 'features/onboarding/data/onboarding_repository.dart';
import 'features/onboarding/domain/onboarding_models.dart';
import 'features/onboarding/domain/tdee_calculator.dart';
import 'features/onboarding/domain/underage_goal.dart';
import 'features/profile/data/profile_repository.dart';
import 'features/profile/domain/profile_models.dart';
import 'features/recipes/data/recipe_repository.dart';
import 'features/recipes/domain/recipe_models.dart';
import 'features/subscription/data/revenuecat_adapter.dart';
import 'features/subscription/data/subscription_repository.dart';
import 'features/subscription/domain/subscription_models.dart';
import 'features/virtual_garden/data/garden_repository.dart';
import 'features/virtual_garden/domain/garden_models.dart';

const AuthSessionSnapshot _kDemoSession = AuthSessionSnapshot(
  accessToken: 'demo-preview-token',
  userId: 'demo-user-1',
  email: 'minh.anh@mupy.demo',
  userMetadata: <String, Object?>{'full_name': 'Minh Anh'},
  providerList: <String>['email'],
);

const BackendUserProfile _kDemoProfile = BackendUserProfile(
  id: 'demo-profile-1',
  userId: 'demo-user-1',
  heightCm: 165,
  weightKg: 58,
  targetWeightKg: 55,
  goal: 'maintain',
  activityLevel: 'moderate',
  dailyCalorieGoal: 2000,
  dailyProteinGoalG: 135,
  dailyCarbsGoalG: 220,
  dailyFatGoalG: 65,
);

const BackendUser _kDemoUser = BackendUser(
  id: 'demo-user-1',
  email: 'minh.anh@mupy.demo',
  name: 'Minh Anh',
  age: 24,
  gender: 'female',
  onboardingCompleted: true,
  profile: _kDemoProfile,
);

// 1x1 transparent PNG fallback if asset bytes aren't reachable in a test env.
final Uint8List _kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _DemoNutritionStore {
  _DemoNutritionStore() {
    final todayIso = formatDateIso(DateTime.now());
    final yesterdayIso = formatDateIso(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    _logsByDate[todayIso] = <FoodLogEntryModel>[
      FoodLogEntryModel(
        id: 'demo-l1',
        foodId: 'food-pho-bo',
        mealType: MealType.breakfast,
        caloriesTotal: 520,
        proteinTotalG: 32,
        carbsTotalG: 62,
        fatTotalG: 15,
        fiberTotalG: 4.5,
        quantityG: 420,
        loggedAt: '${todayIso}T00:30:00Z',
        displayName: 'Phở Bò Tái',
        vitamins: const <String, double>{
          'vitamin_a_mcg': 140,
          'vitamin_c_mg': 12.5,
          'vitamin_b12_mcg': 1.2,
        },
        minerals: const <String, double>{
          'iron_mg': 4.1,
          'zinc_mg': 3.4,
          'calcium_mg': 110,
          'potassium_mg': 520,
        },
      ),
      FoodLogEntryModel(
        id: 'demo-l2',
        foodId: 'food-com-ga',
        mealType: MealType.lunch,
        caloriesTotal: 680,
        proteinTotalG: 48,
        carbsTotalG: 68,
        fatTotalG: 21,
        fiberTotalG: 11.2,
        quantityG: 380,
        loggedAt: '${todayIso}T05:15:00Z',
        displayName: 'Cơm Gà Áp Chảo & Bông Cải Xanh',
        vitamins: const <String, double>{
          'vitamin_a_mcg': 380,
          'vitamin_c_mg': 46.0,
          'vitamin_d_mcg': 5.0,
          'vitamin_e_mg': 6.2,
          'vitamin_b12_mcg': 0.9,
        },
        minerals: const <String, double>{
          'calcium_mg': 240,
          'iron_mg': 5.2,
          'magnesium_mg': 165,
          'potassium_mg': 1180,
          'zinc_mg': 3.8,
          'phosphorus_mg': 430,
        },
      ),
      FoodLogEntryModel(
        id: 'demo-l3',
        foodId: 'food-sua-chua',
        mealType: MealType.snack,
        caloriesTotal: 150,
        proteinTotalG: 12,
        carbsTotalG: 15,
        fatTotalG: 5,
        fiberTotalG: 6.8,
        quantityG: 180,
        loggedAt: '${todayIso}T09:00:00Z',
        displayName: 'Sữa Chua Hy Lạp, Hạt Chia & Kiwi',
        vitamins: const <String, double>{
          'vitamin_a_mcg': 100,
          'vitamin_c_mg': 16.0,
          'vitamin_d_mcg': 3.2,
          'vitamin_e_mg': 5.2,
          'vitamin_b12_mcg': 0.5,
        },
        minerals: const <String, double>{
          'calcium_mg': 330,
          'iron_mg': 3.1,
          'magnesium_mg': 110,
          'potassium_mg': 780,
          'zinc_mg': 1.7,
          'phosphorus_mg': 290,
        },
      ),
    ];
    _logsByDate[yesterdayIso] = <FoodLogEntryModel>[
      FoodLogEntryModel(
        id: 'demo-p1',
        foodId: 'food-bun-thit',
        mealType: MealType.lunch,
        caloriesTotal: 640,
        proteinTotalG: 42,
        carbsTotalG: 72,
        fatTotalG: 19,
        fiberTotalG: 8.5,
        quantityG: 360,
        loggedAt: '${yesterdayIso}T05:00:00Z',
        displayName: 'Bún Thịt Nướng',
        vitamins: const <String, double>{
          'vitamin_a_mcg': 240,
          'vitamin_c_mg': 28,
          'vitamin_b12_mcg': 1.1,
        },
        minerals: const <String, double>{
          'calcium_mg': 210,
          'iron_mg': 4.8,
          'zinc_mg': 3.2,
        },
      ),
    ];
  }

  final Map<String, List<FoodLogEntryModel>> _logsByDate =
      <String, List<FoodLogEntryModel>>{};
  final Map<String, _PendingDemoScan> _pendingScans =
      <String, _PendingDemoScan>{};
  int _nextId = 100;

  static const List<FoodSearchItem> catalog = <FoodSearchItem>[
    FoodSearchItem(
      id: 'vn-101',
      name: 'Chicken Pho',
      nameVi: 'Phở Gà Ta',
      caloriesPer100g: 112,
      proteinG: 8.5,
      carbsG: 12.2,
      fatG: 2.8,
      fiberG: 1.0,
      servingSizeG: 400,
      source: 'food_database_vn',
    ),
    FoodSearchItem(
      id: 'vn-102',
      name: 'Broken Rice with Grilled Pork',
      nameVi: 'Cơm Tấm Sườn Bì',
      caloriesPer100g: 168,
      proteinG: 8.8,
      carbsG: 19.5,
      fatG: 5.9,
      fiberG: 1.2,
      servingSizeG: 360,
      source: 'food_database_vn',
    ),
    FoodSearchItem(
      id: 'food-salmon',
      name: 'Pan-Seared Salmon',
      nameVi: 'Cá Hồi Áp Chảo',
      caloriesPer100g: 206,
      proteinG: 22.0,
      carbsG: 0.0,
      fatG: 12.5,
      fiberG: 0.0,
      servingSizeG: 150,
      source: 'usda',
    ),
    FoodSearchItem(
      id: 'food-salad',
      name: 'Chicken Avocado Salad',
      nameVi: 'Salad Ức Gà & Bơ',
      caloriesPer100g: 126,
      proteinG: 11.5,
      carbsG: 6.4,
      fatG: 6.2,
      fiberG: 3.1,
      servingSizeG: 260,
      source: 'custom',
    ),
  ];

  DailySummaryModel buildSummary(String dateIso) {
    final logs = List<FoodLogEntryModel>.from(
      _logsByDate[dateIso] ?? const <FoodLogEntryModel>[],
    );
    final totalCal = logs.fold<double>(0, (s, e) => s + e.caloriesTotal);
    final totalP = logs.fold<double>(0, (s, e) => s + e.proteinTotalG);
    final totalC = logs.fold<double>(0, (s, e) => s + e.carbsTotalG);
    final totalF = logs.fold<double>(0, (s, e) => s + e.fatTotalG);
    final totalFiber = logs.fold<double>(0, (s, e) => s + (e.fiberTotalG ?? 0));

    final vitamins = <String, double>{};
    final minerals = <String, double>{};
    var covered = 0;
    for (final log in logs) {
      if ((log.vitamins?.isNotEmpty ?? false) ||
          (log.minerals?.isNotEmpty ?? false)) {
        covered++;
      }
      log.vitamins?.forEach((k, v) => vitamins[k] = (vitamins[k] ?? 0) + v);
      log.minerals?.forEach((k, v) => minerals[k] = (minerals[k] ?? 0) + v);
    }

    return DailySummaryModel(
      dateIso: dateIso,
      totalCalories: totalCal,
      totalProteinG: totalP,
      totalCarbsG: totalC,
      totalFatG: totalF,
      totalFiberG: totalFiber,
      calorieGoal: 2000,
      proteinGoalG: 135,
      carbsGoalG: 220,
      fatGoalG: 65,
      remainingCalories: 2000 - totalCal,
      totalVitamins: vitamins.isEmpty ? null : vitamins,
      totalMinerals: minerals.isEmpty ? null : minerals,
      micronutrientCoveredLogs: covered,
      micronutrientSources: covered > 0
          ? const <String>['ai_estimated', 'vn_database']
          : const <String>[],
      logs: logs,
    );
  }

  List<DateLogStats> buildMonthStats(String monthIso) {
    final out = <DateLogStats>[];
    _logsByDate.forEach((dateIso, logs) {
      if (dateIso.startsWith(monthIso) && logs.isNotEmpty) {
        final kcal = logs.fold<double>(0, (s, e) => s + e.caloriesTotal);
        out.add(
          DateLogStats(
            dateIso: dateIso,
            totalCalories: kcal,
            calorieGoal: 2000,
            ratio: kcal / 2000.0,
          ),
        );
      }
    });
    return out;
  }

  void addLog(String dateIso, FoodLogEntryModel entry) {
    final list = _logsByDate.putIfAbsent(dateIso, () => <FoodLogEntryModel>[]);
    list.add(entry);
  }

  void updateLog(FoodLogEditDraft draft) {
    for (final entryList in _logsByDate.values) {
      final idx = entryList.indexWhere((item) => item.id == draft.logId);
      if (idx >= 0) {
        final old = entryList[idx];
        final newQty = draft.quantityG ?? old.quantityG;
        final ratio = old.quantityG > 0 ? newQty / old.quantityG : 1.0;
        entryList[idx] = FoodLogEntryModel(
          id: old.id,
          foodId: old.foodId,
          recipeId: old.recipeId,
          mealType: draft.mealType,
          quantityG: newQty,
          servingsLogged: draft.servingsLogged ?? old.servingsLogged,
          caloriesTotal: old.caloriesTotal * ratio,
          proteinTotalG: old.proteinTotalG * ratio,
          carbsTotalG: old.carbsTotalG * ratio,
          fatTotalG: old.fatTotalG * ratio,
          fiberTotalG: old.fiberTotalG == null
              ? null
              : old.fiberTotalG! * ratio,
          loggedAt: old.loggedAt,
          displayName: old.displayName,
          note: draft.note,
          vitamins: old.vitamins?.map((k, v) => MapEntry(k, v * ratio)),
          minerals: old.minerals?.map((k, v) => MapEntry(k, v * ratio)),
        );
        return;
      }
    }
  }

  void deleteLog(String logId) {
    for (final entryList in _logsByDate.values) {
      entryList.removeWhere((item) => item.id == logId);
    }
  }

  String allocateId(String prefix) => '$prefix-${_nextId++}';

  void registerPendingScan(String scanId, AiScanResultModel result) {
    _pendingScans[scanId] = _PendingDemoScan(result);
  }

  AiScanResultModel? consumePendingScan(String scanId) =>
      _pendingScans[scanId]?.result;
}

class _PendingDemoScan {
  const _PendingDemoScan(this.result);
  final AiScanResultModel result;
}

class _DemoAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: _kDemoSession,
    backendUser: _kDemoUser,
  );

  @override
  Future<void> initialize() async {}

  void _ensureSignedIn(String route) {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: _kDemoUser,
      passwordAuthEnabled: true,
    );
    ref.read(appRouterProvider).go(route);
  }

  void showDashboard() => _ensureSignedIn(RoutePaths.home);
  void showDiary() => _ensureSignedIn(RoutePaths.diary);
  void showScan() => _ensureSignedIn(RoutePaths.scan);
  void showRecipes() => _ensureSignedIn(RoutePaths.recipes);
  void showInsights() => _ensureSignedIn(RoutePaths.nutritionInsights);
  void showCoach() => _ensureSignedIn(RoutePaths.aiCoach);
  void showGarden() => _ensureSignedIn(RoutePaths.garden);
  void showFood3d() => _ensureSignedIn(RoutePaths.food3dViewer);
  void showProfile() => _ensureSignedIn(RoutePaths.profile);
  void showSettings() => _ensureSignedIn(RoutePaths.settings);
  void showPaywall() => _ensureSignedIn(RoutePaths.paywall);

  void showOnboarding() {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: BackendUser(
        id: 'demo-user-1',
        email: 'minh.anh@mupy.demo',
        name: 'Minh Anh',
      ),
    );
  }

  void showLogin() {
    state = const AuthState(initialized: true);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    showDashboard();
  }

  @override
  Future<String> signInWithGoogle() async {
    showDashboard();
    return 'success';
  }

  @override
  Future<void> signOut() async => showLogin();

  @override
  Future<void> changeOrCreatePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    state = state.copyWith(isLoading: false, passwordAuthEnabled: true);
  }

  @override
  Future<void> deleteAccount() async {
    await ref.read(profileRepositoryProvider).deleteAccount();
    showLogin();
  }
}

class _DemoSubscriptionController extends SubscriptionController {
  @override
  SubscriptionState build() => const SubscriptionState(
    isInitialized: true,
    isPremium: false,
    guardState: PurchaseGuardState.eligible,
    packages: kFallbackPreviewOffers,
    usage: UsageSummarySnapshot(
      plan: 'free',
      nutritionScan: QuotaPoolSnapshot(
        feature: 'nutrition_scan',
        limit: 5,
        used: 2,
        remaining: 3,
        unit: 'request_count',
      ),
      recipeAi: QuotaPoolSnapshot(
        feature: 'recipe_ai',
        limit: 60,
        used: 12,
        remaining: 48,
        unit: 'credit_cost',
      ),
    ),
  );

  @override
  Future<void> refresh() async {}

  void consumeScans(int count) {
    final current = state.usage;
    if (current == null) return;
    final nextUsed = (current.nutritionScan.used + count).clamp(
      0,
      current.nutritionScan.limit,
    );
    state = state.copyWith(
      usage: UsageSummarySnapshot(
        plan: current.plan,
        nutritionScan: QuotaPoolSnapshot(
          feature: 'nutrition_scan',
          limit: current.nutritionScan.limit,
          used: nextUsed,
          remaining: (current.nutritionScan.limit - nextUsed).clamp(0, 999),
          unit: current.nutritionScan.unit,
        ),
        recipeAi: current.recipeAi,
      ),
    );
  }

  void setDemoPremium(bool enabled) {
    state = state.copyWith(
      isInitialized: true,
      isPremium: enabled,
      activePlanId: enabled ? SubscriptionPlanId.premiumAnnual : null,
      guardState: enabled
          ? PurchaseGuardState.active
          : PurchaseGuardState.eligible,
      usage: enabled
          ? const UsageSummarySnapshot(
              plan: 'premium_annual',
              nutritionScan: QuotaPoolSnapshot(
                feature: 'nutrition_scan',
                limit: 300,
                used: 28,
                remaining: 272,
                unit: 'request_count',
              ),
              recipeAi: QuotaPoolSnapshot(
                feature: 'recipe_ai',
                limit: 30,
                used: 6,
                remaining: 24,
                unit: 'request_count',
              ),
            )
          : const UsageSummarySnapshot(
              plan: 'free',
              nutritionScan: QuotaPoolSnapshot(
                feature: 'nutrition_scan',
                limit: 5,
                used: 2,
                remaining: 3,
                unit: 'request_count',
              ),
              recipeAi: QuotaPoolSnapshot(
                feature: 'recipe_ai',
                limit: 60,
                used: 12,
                remaining: 48,
                unit: 'credit_cost',
              ),
            ),
    );
  }

  @override
  Future<bool> purchase(StoreOfferPackage offer) async {
    state = state.copyWith(isPurchasing: true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    setDemoPremium(true);
    state = state.copyWith(isPurchasing: false, activePlanId: offer.planId);
    return true;
  }

  @override
  Future<bool> restore() async {
    setDemoPremium(true);
    return true;
  }
}

class _DemoBillingAdapter implements BillingAdapter {
  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {}

  @override
  Future<List<StoreOfferPackage>> fetchOfferings() async =>
      kFallbackPreviewOffers;

  @override
  Future<StoreCustomerSnapshot> purchasePackage(
    StoreOfferPackage offer,
  ) async => StoreCustomerSnapshot(
    isEntitled: true,
    planId: offer.planId,
    productId: offer.productId,
  );

  @override
  Future<StoreCustomerSnapshot> restorePurchases() async =>
      const StoreCustomerSnapshot(
        isEntitled: true,
        planId: SubscriptionPlanId.premiumAnnual,
        productId: 'mupy_premium:annual',
      );
}

class _DemoSubscriptionRepository implements SubscriptionRepository {
  @override
  Future<EntitlementSnapshot> fetchEntitlement({
    CancelToken? cancelToken,
  }) async => const EntitlementSnapshot(entitled: false);

  @override
  Future<EntitlementSnapshot> syncSubscription({
    String? productId,
    CancelToken? cancelToken,
  }) async => EntitlementSnapshot(
    entitled: true,
    planId: resolvePlanFromId(productId) ?? SubscriptionPlanId.premiumAnnual,
    productId: productId,
  );

  @override
  Future<UsageSummarySnapshot> fetchUsageSummary({
    CancelToken? cancelToken,
  }) async => UsageSummarySnapshot.defaultFree;
}

class _DemoGardenRepository implements GardenRepository {
  GardenStateModel _state = GardenStateModel(
    currentStreak: 7,
    longestStreak: 7,
    growthStage: 3,
    xpPoints: 200,
    balancedNutritionDays: 3,
    activeTheme: GardenBiome.classic,
    achievements: <GardenAchievementModel>[
      GardenAchievementModel(
        achievementCode: 'first_log',
        xpReward: 50,
        unlockedAt: DateTime.utc(2026, 12, 22),
        claimedAt: DateTime.utc(2026, 12, 22),
      ),
      GardenAchievementModel(
        achievementCode: 'streak_3',
        xpReward: 100,
        unlockedAt: DateTime.utc(2026, 12, 24),
        claimedAt: DateTime.utc(2026, 12, 24),
      ),
      GardenAchievementModel(
        achievementCode: 'nutrition_balance_3',
        xpReward: 150,
        unlockedAt: DateTime.utc(2026, 12, 28),
      ),
      GardenAchievementModel(
        achievementCode: 'streak_7',
        xpReward: 250,
        unlockedAt: DateTime.utc(2026, 12, 28),
      ),
    ],
  );

  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      _state;

  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async {
    final idx = _state.achievements.indexWhere(
      (a) => a.achievementCode == achievementCode,
    );
    if (idx < 0) throw const UnknownFailure();
    final ach = _state.achievements[idx];
    if (ach.isClaimed) {
      return ClaimMilestoneResult(
        achievementCode: achievementCode,
        xpAwarded: 0,
        xpPoints: _state.xpPoints,
        growthStage: _state.growthStage,
        alreadyClaimed: true,
      );
    }
    final nextXp = _state.xpPoints + ach.xpReward;
    final nextStage = computeGardenStage(nextXp);
    final updated = List<GardenAchievementModel>.from(_state.achievements)
      ..[idx] = ach.copyWith(claimedAt: DateTime.now().toUtc());
    _state = _state.copyWith(
      xpPoints: nextXp,
      growthStage: nextStage,
      achievements: updated,
    );
    return ClaimMilestoneResult(
      achievementCode: achievementCode,
      xpAwarded: ach.xpReward,
      xpPoints: nextXp,
      growthStage: nextStage,
      alreadyClaimed: false,
    );
  }

  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async {
    _state = _state.copyWith(activeTheme: biome);
    return _state;
  }
}

class _DemoOnboardingRepository extends OnboardingRepository {
  _DemoOnboardingRepository() : super(Dio());

  @override
  Future<OnboardingSubmissionResult> submitOnboarding(
    OnboardingPayload payload,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (isProactiveUnderageWeightLoss(age: payload.age, goal: payload.goal)) {
      throw const UnderageWeightLossFailure();
    }

    final bmr =
        calculatePreviewBmr(
          gender: payload.gender,
          weightKg: payload.weightKg,
          heightCm: payload.heightCm,
          age: payload.age,
        ) ??
        1450;
    final rawTypes = payload.activityType ?? const <String>['walking'];
    final baseTypes = <String>[];
    String? subActivity;
    for (final entry in rawTypes) {
      if (entry.startsWith('sub:')) {
        subActivity = entry.substring(4);
      } else {
        baseTypes.add(entry);
      }
    }
    final info = ActivityHabitInfo(
      activityTypes: baseTypes.isEmpty ? const <String>['walking'] : baseTypes,
      subActivity: subActivity,
      sessionsPerWeek: payload.sessionsPerWeek ?? 3,
      minutesPerSession: payload.minutesPerSession ?? 60,
      workoutStyle: WorkoutStyle.values.firstWhere(
        (s) => s.wireValue == payload.workoutStyle,
        orElse: () => WorkoutStyle.moderate,
      ),
    );
    final breakdown = estimateActivityTdee(
      bmr: bmr,
      weightKg: payload.weightKg,
      info: info,
    );
    final weeklyRate = payload.weeklyGoalKg ?? 0;
    final goalSnapshot = buildPreviewWeightGoalSnapshot(
      bmr: bmr,
      tdee: breakdown.tdee,
      goal: payload.goal,
      weeklyRateKg: weeklyRate,
      isFeasible: weeklyRate <= 1.0,
    );

    final user = BackendUser(
      id: 'demo-user-1',
      email: 'minh.anh@mupy.demo',
      name: payload.name,
      age: payload.age,
      gender: payload.gender.wireValue,
      onboardingCompleted: true,
      profile: BackendUserProfile(
        id: 'demo-profile-1',
        userId: 'demo-user-1',
        heightCm: payload.heightCm,
        weightKg: payload.weightKg,
        targetWeightKg: payload.targetWeightKg,
        targetDate: payload.targetDate,
        weeklyGoalKg: weeklyRate,
        goal: payload.goal.wireValue,
        activityLevel: breakdown.level.wireValue,
        dailyCalorieGoal: goalSnapshot.dailyCalorieGoal.toDouble(),
        dailyProteinGoalG: goalSnapshot.proteinG,
        dailyCarbsGoalG: goalSnapshot.carbG,
        dailyFatGoalG: goalSnapshot.fatG,
      ),
    );

    return OnboardingSubmissionResult(user: user, weightGoal: goalSnapshot);
  }
}

class _DemoDashboardRepository implements DashboardRepository {
  _DemoDashboardRepository(this._store);

  final _DemoNutritionStore _store;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    return DashboardSummaryResult(
      summary: _store.buildSummary(dateIso),
      isFromCache: false,
    );
  }
}

class _DemoDiaryRepository implements DiaryRepository {
  _DemoDiaryRepository(this._store);

  final _DemoNutritionStore _store;

  @override
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  }) async => _store.buildMonthStats(monthIso);

  @override
  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final q = query.trim().toLowerCase();
    final hits = _DemoNutritionStore.catalog
        .where(
          (item) =>
              item.name.toLowerCase().contains(q) ||
              (item.nameVi?.toLowerCase().contains(q) ?? false),
        )
        .take(limit)
        .toList(growable: false);
    return FoodSearchOutcome(items: hits, isFromCache: false);
  }

  @override
  Future<String> createFood(ManualFoodDraft draft) async =>
      _store.allocateId('demo-food');

  @override
  Future<DiaryMutationOutcome> logSearchResult({
    required String userId,
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async {
    final ratio = quantityG / 100.0;
    _store.addLog(
      dateIso,
      FoodLogEntryModel(
        id: _store.allocateId('demo-log'),
        foodId: food.isVnDatabaseEntry ? _store.allocateId('vn-mat') : food.id,
        mealType: mealType,
        quantityG: quantityG,
        caloriesTotal: food.caloriesPer100g * ratio,
        proteinTotalG: food.proteinG * ratio,
        carbsTotalG: food.carbsG * ratio,
        fatTotalG: food.fatG * ratio,
        fiberTotalG: food.fiberG * ratio,
        loggedAt: loggedAtUtcForDateIso(dateIso),
        displayName: food.nameVi ?? food.name,
        note: note,
        vitamins: const <String, double>{'vitamin_c_mg': 8.0},
        minerals: const <String, double>{'iron_mg': 2.2, 'calcium_mg': 45.0},
      ),
    );
    return const DiaryMutationOutcome(queuedOffline: false);
  }

  @override
  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  }) async {
    final ratio = draft.quantityG / 100.0;
    _store.addLog(
      dateIso,
      FoodLogEntryModel(
        id: _store.allocateId('demo-log'),
        foodId: _store.allocateId('demo-food'),
        mealType: draft.mealType,
        quantityG: draft.quantityG,
        caloriesTotal: draft.caloriesPer100g * ratio,
        proteinTotalG: draft.proteinG * ratio,
        carbsTotalG: draft.carbsG * ratio,
        fatTotalG: draft.fatG * ratio,
        fiberTotalG: draft.fiberG * ratio,
        loggedAt: draft.loggedAtIso,
        displayName: draft.name,
        note: draft.note,
      ),
    );
    return const DiaryMutationOutcome(queuedOffline: false);
  }

  @override
  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  }) async => _store.updateLog(draft);

  @override
  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  }) async {
    _store.deleteLog(logId);
    return const DiaryMutationOutcome(queuedOffline: false);
  }

  @override
  Future<OfflineSyncResult> flushOfflineQueue(String userId) async =>
      const OfflineSyncResult(syncedCount: 0, remainingCount: 0);

  @override
  Future<int> countPendingOfflineMutations(String userId) async => 0;
}

class _DemoScanImagePickerAdapter implements ScanImagePickerAdapter {
  int _counter = 0;

  static const List<String> _sampleNames = <String>[
    'demo_mixed_plate_5_items.png',
    'demo_korean_chicken_8pcs.png',
  ];

  Future<Uint8List> _renderMixedPlatePng() async {
    try {
      const w = 480.0;
      const h = 360.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));

      // Warm wooden bistro table backdrop.
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF4C392C), Color(0xFF2D2119)],
          ).createShader(const Rect.fromLTWH(0, 0, w, h)),
      );
      // Matte cream ceramic platter.
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.5, h * 0.52),
          width: 420,
          height: 300,
        ),
        Paint()..color = const Color(0x22000000),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.5, h * 0.50),
          width: 408,
          height: 288,
        ),
        Paint()..color = const Color(0xFFF3EFE6),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.5, h * 0.50),
          width: 374,
          height: 256,
        ),
        Paint()..color = const Color(0xFFE7E1D3),
      );

      // 1. Gỏi cuốn tôm thịt (0.26, 0.30)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: const Offset(w * 0.24, h * 0.29),
            width: 70,
            height: 28,
          ),
          const Radius.circular(14),
        ),
        Paint()..color = const Color(0xFFDCEDCD),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: const Offset(w * 0.29, h * 0.35),
            width: 72,
            height: 28,
          ),
          const Radius.circular(14),
        ),
        Paint()..color = const Color(0xFFE9F4DC),
      );
      canvas.drawCircle(
        const Offset(w * 0.25, h * 0.29),
        7,
        Paint()..color = const Color(0xFFE47B56),
      );
      canvas.drawCircle(
        const Offset(w * 0.30, h * 0.35),
        7,
        Paint()..color = const Color(0xFFE47B56),
      );

      // 2. Khoai lang lắc phô mai (0.70, 0.28)
      for (var i = 0; i < 3; i++) {
        canvas.save();
        canvas.translate(w * 0.66 + i * 20, h * 0.28 + (i.isEven ? -6 : 6));
        canvas.rotate((i - 1) * 0.32);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 52, height: 18),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFFEB9B3E),
        );
        canvas.restore();
      }

      // 3. Gà rán sốt Hàn Quốc (0.50, 0.54)
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.45, h * 0.53),
          width: 76,
          height: 50,
        ),
        Paint()..color = const Color(0xFFB33F24),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.56, h * 0.56),
          width: 74,
          height: 48,
        ),
        Paint()..color = const Color(0xFFA0321B),
      );
      // Sesame specks
      for (final p in const <Offset>[
        Offset(w * 0.43, h * 0.51),
        Offset(w * 0.47, h * 0.55),
        Offset(w * 0.54, h * 0.54),
        Offset(w * 0.58, h * 0.57),
      ]) {
        canvas.drawCircle(p, 2.2, Paint()..color = const Color(0xFFFFF3C4));
      }

      // 4. Mac & Cheese (0.27, 0.72)
      canvas.drawCircle(
        const Offset(w * 0.27, h * 0.72),
        44,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.drawCircle(
        const Offset(w * 0.27, h * 0.72),
        38,
        Paint()..color = const Color(0xFFF3BA38),
      );
      for (var i = 0; i < 6; i++) {
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.24 + (i % 3) * 14, h * 0.69 + (i ~/ 3) * 16),
            width: 16,
            height: 12,
          ),
          0.2,
          3.1,
          false,
          Paint()
            ..color = const Color(0xFFE09119)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5,
        );
      }

      // 5. Tart trứng nướng (0.76, 0.70)
      canvas.drawCircle(
        const Offset(w * 0.76, h * 0.70),
        38,
        Paint()..color = const Color(0xFFD9A663),
      );
      canvas.drawCircle(
        const Offset(w * 0.76, h * 0.70),
        27,
        Paint()..color = const Color(0xFFF4CE5C),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(w * 0.75, h * 0.69),
          width: 22,
          height: 14,
        ),
        Paint()..color = const Color(0xFF9C5420),
      );

      final picture = recorder.endRecording();
      final img = await picture.toImage(w.toInt(), h.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List() ?? _kTinyPng;
    } catch (_) {
      return _kTinyPng;
    }
  }

  Future<ScanImageDraft> _nextDraft() async {
    final idx = _counter++ % _sampleNames.length;
    final bytes = await _renderMixedPlatePng();
    return ScanImageDraft(
      id: 'demo-img-$_counter',
      bytes: bytes,
      filename: _sampleNames[idx],
      mimeType: 'image/png',
    );
  }

  @override
  Future<ScanImageDraft?> pickFromCamera() => _nextDraft();

  @override
  Future<List<ScanImageDraft>> pickFromGallery({required int limit}) async {
    final take = limit >= 2 ? 2 : limit;
    final out = <ScanImageDraft>[];
    for (var i = 0; i < take; i++) {
      out.add(await _nextDraft());
    }
    return out;
  }
}

class _DemoScanRepository implements ScanRepository {
  _DemoScanRepository(this._store, this._onScansUsed);

  final _DemoNutritionStore _store;
  final void Function(int count) _onScansUsed;

  static const List<AiScanResultModel> _presets = <AiScanResultModel>[
    AiScanResultModel(
      foodName: 'Mixed 5-Item Plate',
      foodNameVi: 'Đĩa ăn hỗn hợp 5 món',
      cuisineType: 'fusion',
      caloriesPer100g: 136,
      proteinG: 8.2,
      carbsG: 14.5,
      fatG: 5.1,
      fiberG: 1.4,
      confidence: 0.89,
      estimatedQuantityG: 605,
      servingSizeG: 605,
      ingredients: <String>[
        'Gỏi cuốn',
        'Khoai lang',
        'Gà sốt Hàn Quốc',
        'Mac & Cheese',
        'Tart trứng',
      ],
      items: <AiScanDetectedItemModel>[
        AiScanDetectedItemModel(
          itemId: 'item_1',
          foodName: 'Fresh Shrimp Spring Rolls',
          foodNameVi: 'Gỏi cuốn tôm thịt',
          count: 2,
          unitLabel: 'roll',
          unitLabelVi: 'cuốn',
          confidence: 0.91,
          estimatedQuantityG: 150,
          caloriesPer100g: 120,
          proteinG: 8.6,
          carbsG: 16.0,
          fatG: 2.2,
          fiberG: 1.8,
          anchorX: 0.26,
          anchorY: 0.30,
          vitamins: <String, double>{
            'vitamin_a_mcg': 65,
            'vitamin_c_mg': 8.5,
            'vitamin_b12_mcg': 0.4,
          },
          minerals: <String, double>{
            'calcium_mg': 32,
            'iron_mg': 1.1,
            'potassium_mg': 145,
          },
        ),
        AiScanDetectedItemModel(
          itemId: 'item_2',
          foodName: 'Cheese Sweet Potato Fries',
          foodNameVi: 'Khoai lang lắc phô mai',
          count: 3,
          unitLabel: 'piece',
          unitLabelVi: 'miếng',
          confidence: 0.87,
          estimatedQuantityG: 110,
          caloriesPer100g: 175,
          proteinG: 3.1,
          carbsG: 26.5,
          fatG: 6.4,
          fiberG: 3.2,
          anchorX: 0.70,
          anchorY: 0.28,
          vitamins: <String, double>{
            'vitamin_a_mcg': 480,
            'vitamin_c_mg': 11.2,
            'vitamin_e_mg': 0.9,
          },
          minerals: <String, double>{
            'calcium_mg': 78,
            'potassium_mg': 310,
            'magnesium_mg': 24,
          },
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
          anchorY: 0.54,
          vitamins: <String, double>{
            'vitamin_b12_mcg': 0.35,
            'vitamin_e_mg': 1.1,
          },
          minerals: <String, double>{
            'iron_mg': 1.3,
            'zinc_mg': 1.8,
            'phosphorus_mg': 170,
          },
        ),
        AiScanDetectedItemModel(
          itemId: 'item_4',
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
          anchorX: 0.27,
          anchorY: 0.72,
          vitamins: <String, double>{
            'vitamin_a_mcg': 92,
            'vitamin_d_mcg': 0.4,
            'vitamin_b12_mcg': 0.5,
          },
          minerals: <String, double>{'calcium_mg': 160, 'phosphorus_mg': 135},
        ),
        AiScanDetectedItemModel(
          itemId: 'item_5',
          foodName: 'Portuguese Egg Tart',
          foodNameVi: 'Tart trứng nướng',
          count: 1,
          unitLabel: 'tart',
          unitLabelVi: 'cái',
          confidence: 0.90,
          estimatedQuantityG: 65,
          caloriesPer100g: 270,
          proteinG: 5.2,
          carbsG: 29.0,
          fatG: 14.8,
          fiberG: 0.5,
          anchorX: 0.76,
          anchorY: 0.70,
          vitamins: <String, double>{
            'vitamin_a_mcg': 110,
            'vitamin_d_mcg': 0.9,
          },
          minerals: <String, double>{'calcium_mg': 65, 'iron_mg': 0.9},
        ),
      ],
    ),
    AiScanResultModel(
      foodName: 'Korean Fried Chicken (8 pcs)',
      foodNameVi: 'Gà rán sốt Hàn Quốc (8 miếng)',
      cuisineType: 'korean',
      caloriesPer100g: 235,
      proteinG: 17.5,
      carbsG: 13.0,
      fatG: 12.6,
      fiberG: 0.4,
      confidence: 0.91,
      estimatedQuantityG: 480,
      servingSizeG: 480,
      ingredients: <String>['Ức & đùi gà', 'Sốt cay ngọt', 'Mè rang'],
      items: <AiScanDetectedItemModel>[
        AiScanDetectedItemModel(
          itemId: 'item_1',
          foodName: 'Korean Fried Chicken',
          foodNameVi: 'Gà rán sốt Hàn Quốc',
          count: 8,
          unitLabel: 'piece',
          unitLabelVi: 'miếng',
          confidence: 0.91,
          estimatedQuantityG: 480,
          caloriesPer100g: 235,
          proteinG: 17.5,
          carbsG: 13.0,
          fatG: 12.6,
          fiberG: 0.4,
          anchorX: 0.50,
          anchorY: 0.50,
          vitamins: <String, double>{
            'vitamin_b12_mcg': 0.35,
            'vitamin_e_mg': 1.1,
          },
          minerals: <String, double>{
            'iron_mg': 1.3,
            'zinc_mg': 1.8,
            'phosphorus_mg': 170,
          },
        ),
      ],
    ),
  ];

  @override
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    onUploadProgress?.call(0.35);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    onUploadProgress?.call(0.85);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    onUploadProgress?.call(1.0);

    final items = <BatchScanItemModel>[];
    for (var i = 0; i < images.length; i++) {
      final preset = _presets[i % _presets.length];
      final scanId = _store.allocateId('demo-scan');
      _store.registerPendingScan(scanId, preset);
      items.add(
        BatchScanItemModel(
          imageIndex: i,
          status: BatchScanStatus.success,
          scanId: scanId,
          modelUsed: 'gpt-4o',
          result: preset,
        ),
      );
    }
    _onScansUsed(images.length);
    return BatchScanResponseModel(
      items: items,
      dailyScansUsed: images.length,
      dailyScansLimit: 5,
    );
  }

  @override
  Future<ConfirmScanResponseModel> confirmScan(
    ConfirmScanPayload payload,
  ) async {
    final result = _store.consumePendingScan(payload.scanId) ?? _presets.first;
    final dateIso = payload.loggedAtIso.length >= 10
        ? payload.loggedAtIso.substring(0, 10)
        : formatDateIso(DateTime.now());

    if (payload.selectedItems != null && payload.selectedItems!.isNotEmpty) {
      final byId = <String, AiScanDetectedItemModel>{
        for (final item in result.items) item.itemId: item,
      };
      String? lastLogId;
      var logged = 0;
      for (final selected in payload.selectedItems!) {
        final detected = byId[selected.itemId];
        if (detected == null) continue;
        final ratio = selected.quantityG / 100.0;
        final logId = _store.allocateId('demo-scan-log');
        final unit = detected.unitLabelVi ?? detected.unitLabel ?? 'phần';
        _store.addLog(
          dateIso,
          FoodLogEntryModel(
            id: logId,
            foodId: _store.allocateId('demo-scan-food'),
            mealType: payload.mealType,
            quantityG: selected.quantityG,
            caloriesTotal: detected.caloriesPer100g * ratio,
            proteinTotalG: detected.proteinG * ratio,
            carbsTotalG: detected.carbsG * ratio,
            fatTotalG: detected.fatG * ratio,
            fiberTotalG: detected.fiberG * ratio,
            loggedAt: payload.loggedAtIso,
            displayName: detected.foodNameVi ?? detected.foodName,
            note: selected.count != null ? '${selected.count} $unit' : null,
            vitamins: detected.vitamins?.map((k, v) => MapEntry(k, v * ratio)),
            minerals: detected.minerals?.map((k, v) => MapEntry(k, v * ratio)),
          ),
        );
        lastLogId = logId;
        logged++;
      }
      return ConfirmScanResponseModel(
        foodId: _store.allocateId('demo-scan-food'),
        foodLogId: lastLogId,
        loggedAtIso: payload.loggedAtIso,
        itemsLogged: logged,
        message: 'Đã xác nhận và lưu $logged món vào nhật ký',
      );
    }

    final ratio = payload.quantityG / 100.0;
    final logId = _store.allocateId('demo-scan-log');
    _store.addLog(
      dateIso,
      FoodLogEntryModel(
        id: logId,
        foodId: _store.allocateId('demo-scan-food'),
        mealType: payload.mealType,
        quantityG: payload.quantityG,
        caloriesTotal: result.caloriesPer100g * ratio,
        proteinTotalG: result.proteinG * ratio,
        carbsTotalG: result.carbsG * ratio,
        fatTotalG: result.fatG * ratio,
        fiberTotalG: result.fiberG * ratio,
        loggedAt: payload.loggedAtIso,
        displayName: result.foodNameVi ?? result.foodName,
        vitamins: result.vitamins?.map((k, v) => MapEntry(k, v * ratio)),
        minerals: result.minerals?.map((k, v) => MapEntry(k, v * ratio)),
      ),
    );
    return ConfirmScanResponseModel(
      foodId: _store.allocateId('demo-scan-food'),
      foodLogId: logId,
      loggedAtIso: payload.loggedAtIso,
      itemsLogged: 1,
      message: 'Đã xác nhận và lưu vào nhật ký',
    );
  }
}

class _DemoRecipeRepository implements RecipeRepository {
  _DemoRecipeRepository(this._store);

  final _DemoNutritionStore _store;
  final List<RecipeCollectionModel> _collections = <RecipeCollectionModel>[
    const RecipeCollectionModel(
      id: 'col-eatclean',
      name: 'Eat Clean',
      recipeIds: <String>['rec-1', 'rec-3'],
    ),
  ];
  final List<RecipeModel> _recipes = <RecipeModel>[
    RecipeModel(
      id: 'rec-1',
      userId: 'demo-user-1',
      label: 'Cơm gạo lứt cá hồi áp chảo',
      name: 'Cơm gạo lứt cá hồi áp chảo',
      localizedNames: const <String, String>{
        'vi': 'Cơm gạo lứt cá hồi áp chảo',
        'en': 'Pan-seared salmon brown rice bowl',
      },
      nameSource: 'AI',
      pinned: true,
      source: 'url',
      cookTimeMinutes: 20,
      servings: 2,
      kcal: 510,
      proteinG: 36,
      carbsG: 48,
      fatG: 18,
      fiberG: 5.5,
      recipeText: 'Nguyên liệu:\n- 250g phi lê cá hồi\n- 150g gạo lứt chín\n- 120g bông cải xanh\n- 1 thìa cà phê dầu ô liu\n\nCách làm:\n1. Áp chảo cá hồi mỗi mặt 3 phút.\n2. Hấp bông cải xanh giữ độ giòn.\n3. Bày cùng gạo lứt nóng và rắc tiêu đen.',
      createdAt: DateTime.utc(2026, 12, 26),
      updatedAt: DateTime.utc(2026, 12, 26),
    ),
    RecipeModel(
      id: 'rec-2',
      userId: 'demo-user-1',
      label: 'Phở gà ta thanh đạm',
      name: 'Phở gà ta thanh đạm',
      localizedNames: const <String, String>{
        'vi': 'Phở gà ta thanh đạm',
        'en': 'Light Vietnamese chicken pho',
      },
      nameSource: 'AI',
      pinned: false,
      source: 'image',
      cookTimeMinutes: 35,
      servings: 2,
      kcal: 420,
      proteinG: 32,
      carbsG: 52,
      fatG: 9,
      fiberG: 3.2,
      recipeText: 'Nguyên liệu:\n- 200g ức gà ta luộc xé\n- 160g bánh phở tươi\n- Gừng nướng, hành tây, quế, hồi\n\nCách làm:\n1. Ninh nước dùng gà với gừng và hành nướng.\n2. Chần bánh phở, xếp thịt gà và rau thơm.\n3. Chan nước dùng nóng, thêm chanh ớt vừa ăn.',
      createdAt: DateTime.utc(2026, 12, 27),
      updatedAt: DateTime.utc(2026, 12, 27),
    ),
    RecipeModel(
      id: 'rec-3',
      userId: 'demo-user-1',
      label: 'Salad ức gà bơ tươi',
      name: 'Salad ức gà bơ tươi',
      localizedNames: const <String, String>{
        'vi': 'Salad ức gà bơ tươi',
        'en': 'Grilled chicken avocado salad',
      },
      nameSource: 'AI',
      pinned: false,
      source: 'url',
      cookTimeMinutes: 15,
      servings: 1,
      kcal: 360,
      proteinG: 34,
      carbsG: 16,
      fatG: 17,
      fiberG: 7.4,
      recipeText: 'Nguyên liệu:\n- 150g ức gà áp chảo\n- 1/2 quả bơ chín\n- Xà lách, cà chua bi, sốt chanh leo\n\nCách làm:\n1. Cắt lát ức gà và bơ.\n2. Trộn đều cùng rau xanh và sốt chanh leo ít đường.',
      createdAt: DateTime.utc(2026, 12, 28),
      updatedAt: DateTime.utc(2026, 12, 28),
    ),
  ];

  @override
  Future<List<RecipeModel>> listRecipes({
    String? query,
    CancelToken? cancelToken,
  }) async {
    if (query == null || query.trim().isEmpty) {
      return List<RecipeModel>.from(_recipes);
    }
    final q = query.trim().toLowerCase();
    return _recipes
        .where((r) => r.label.toLowerCase().contains(q))
        .toList(growable: false);
  }

  @override
  Future<RecipeModel> createRecipe(RecipeCreatePayload payload) async {
    final now = DateTime.now().toUtc();
    final created = RecipeModel(
      id: _store.allocateId('rec'),
      userId: 'demo-user-1',
      label: payload.label,
      name: payload.label,
      originalName: payload.originalName,
      localizedNames: payload.localizedNames,
      nameSource: payload.nameSource ?? 'USER',
      localizedRecipeTexts: payload.localizedRecipeTexts,
      pinned: payload.pinned,
      source: payload.source,
      imageUrl: payload.imageUrl,
      cookTimeMinutes: payload.cookTimeMinutes,
      servings: payload.servings,
      kcal: payload.kcal,
      proteinG: payload.proteinG,
      carbsG: payload.carbsG,
      fatG: payload.fatG,
      fiberG: payload.fiberG,
      recipeText: payload.recipeText,
      note: payload.note,
      createdAt: now,
      updatedAt: now,
    );
    _recipes.insert(0, created);
    return created;
  }

  @override
  Future<RecipeModel> updateRecipe(
    String recipeId,
    RecipeCreatePayload payload,
  ) async {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    final updated = await createRecipe(payload);
    if (idx >= 0) {
      _recipes.removeAt(0);
      _recipes[idx] = updated;
    }
    return updated;
  }

  @override
  Future<RecipeModel> togglePin(String recipeId, {required bool pinned}) async {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx < 0) throw const UnknownFailure();
    final next = _recipes[idx].copyWith(pinned: pinned);
    _recipes[idx] = next;
    return next;
  }

  @override
  Future<void> deleteRecipe(String recipeId) async {
    _recipes.removeWhere((r) => r.id == recipeId);
  }

  @override
  Future<String> localizeRecipe(String recipeId, String locale) async {
    final r = _recipes.where((e) => e.id == recipeId).firstOrNull;
    if (r == null) throw const UnknownFailure();
    return locale == 'en'
        ? 'Ingredients & steps (EN demo):\n${r.displayTitle('en')}\n\n1. Prep lean protein & fresh veggies.\n2. Cook lightly and serve warm.'
        : r.recipeText;
  }

  @override
  Future<GeneratedRecipeDraft> generateFromName({
    required String dishName,
    required String locale,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return GeneratedRecipeDraft(
      label: dishName,
      originalName: dishName,
      localizedNames: <String, String>{'vi': dishName, 'en': dishName},
      servings: 2,
      kcal: 445,
      proteinG: 34,
      carbsG: 46,
      fatG: 13,
      fiberG: 6.0,
      cookTimeMinutes: 25,
      sourceReliability: 'high',
      recipeText:
          'Nguyên liệu cho "$dishName":\n- 200g đạm nạc\n- 150g tinh bột chậm\n- 150g rau xanh theo mùa\n\nCách làm:\n1. Sơ chế sạch và ướp gia vị ít natri.\n2. Chế biến nhanh giữ trọn vi chất.',
    );
  }

  @override
  Future<GeneratedRecipeDraft> generateFromUrl({
    required String url,
    required String locale,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return generateFromName(dishName: 'Món ăn từ liên kết', locale: locale);
  }

  @override
  Future<RecipeOptimizeResult> optimizeRecipe({
    required String recipeText,
    required double kcal,
    required int servings,
    required List<RecipeIngredientModel> ingredients,
    required String locale,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final lowerKcal = (kcal * 0.85).clamp(120.0, 2000.0);
    return RecipeOptimizeResult(
      recipeText:
          '$recipeText\n\n[Gợi ý tối ưu PRO]\n- Giảm 30% dầu ăn và thay bằng nồi chiên không dầu.\n- Tăng thêm 80g rau xanh để bổ sung chất xơ & Kali.',
      kcal: lowerKcal,
      changes: const <String>[
        'Giảm 15% calories',
        'Tăng chất xơ +4g',
        'Ít natri hơn',
      ],
    );
  }

  @override
  Future<void> logRecipeToDiary({
    required String recipeId,
    required double servingsLogged,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async {
    final r = _recipes.where((e) => e.id == recipeId).firstOrNull;
    if (r == null) throw const UnknownFailure();
    _store.addLog(
      dateIso,
      FoodLogEntryModel(
        id: _store.allocateId('demo-rec-log'),
        recipeId: r.id,
        servingsLogged: servingsLogged,
        mealType: mealType,
        quantityG: 0,
        caloriesTotal: r.kcal * servingsLogged,
        proteinTotalG: (r.proteinG ?? 0) * servingsLogged,
        carbsTotalG: (r.carbsG ?? 0) * servingsLogged,
        fatTotalG: (r.fatG ?? 0) * servingsLogged,
        fiberTotalG: (r.fiberG ?? 0) * servingsLogged,
        loggedAt: loggedAtUtcForDateIso(dateIso),
        displayName: r.label,
        note: note,
        vitamins: const <String, double>{
          'vitamin_c_mg': 18.0,
          'vitamin_a_mcg': 180.0,
        },
        minerals: const <String, double>{'potassium_mg': 420.0, 'iron_mg': 2.6},
      ),
    );
  }

  @override
  Future<List<RecipeCollectionModel>> loadCollections(String userId) async =>
      List<RecipeCollectionModel>.from(_collections);

  @override
  Future<void> saveCollections(
    String userId,
    List<RecipeCollectionModel> collections,
  ) async {
    _collections
      ..clear()
      ..addAll(collections);
  }
}

class _DemoInsightsRepository implements InsightsRepository {
  _DemoInsightsRepository(this._isPremiumReader);

  final bool Function() _isPremiumReader;

  @override
  Future<NutritionTrendsModel> fetchTrends({
    required String fromIso,
    required String toIso,
    CancelToken? cancelToken,
  }) async {
    final start = DateTime.tryParse(fromIso) ?? DateTime.now();
    final end = DateTime.tryParse(toIso) ?? DateTime.now();
    final count = end.difference(start).inDays + 1;
    if (count > 7 && !_isPremiumReader()) {
      throw const PremiumRequiredFailure();
    }

    final days = <TrendDayPointModel>[];
    for (var i = 0; i < count; i++) {
      final date = start.add(Duration(days: i));
      final wave = (i % 7) - 3;
      final kcal = 1860.0 + (wave * 85) + (i % 2 == 0 ? 45 : -30);
      final hit = kcal >= 1800 && kcal <= 2200;
      days.add(
        TrendDayPointModel(
          dateIso: formatDateIso(date),
          calories: kcal,
          calorieGoal: 2000,
          proteinG: 118.0 + (wave * 5),
          carbsG: 195.0 + (wave * 11),
          fatG: 58.0 + (wave * 3),
          goalHit: hit,
        ),
      );
    }

    return NutritionTrendsModel(
      fromDateIso: fromIso,
      toDateIso: toIso,
      timezone: 'Asia/Ho_Chi_Minh',
      days: days,
    );
  }

  @override
  Future<WeeklyReportModel> fetchWeeklyReport({
    String? weekStartIso,
    CancelToken? cancelToken,
  }) async {
    final today = DateTime.now();
    final start = today.subtract(const Duration(days: 6));
    return WeeklyReportModel(
      weekStartIso: formatDateIso(start),
      weekEndIso: formatDateIso(today),
      daysLogged: 7,
      averageCalories: 1912,
      averageProteinG: 122,
      averageCarbsG: 201,
      averageFatG: 60,
      averageFiberG: 24.6,
      daysWithinCalorieTarget: 5,
      micronutrientCoverageRatio: 0.82,
      note: 'Trung bình chỉ tính các ngày có nhật ký.',
    );
  }
}

class _DemoCoachRepository implements CoachRepository {
  @override
  Future<List<CoachMessageModel>> fetchHistory({
    int limit = 50,
    CancelToken? cancelToken,
  }) async => <CoachMessageModel>[
    CoachMessageModel(
      id: 'hist-1',
      isUser: false,
      createdAt: DateTime.now().toUtc().subtract(const Duration(minutes: 10)),
      content: 'Chào Minh Anh! Mình đã đọc nhật ký hôm nay của bạn. Hãy hỏi mình gợi ý bữa tối cân bằng hoặc cách tăng đạm lành mạnh nhé.',
      quickReplies: const <String>[
        'Gợi ý bữa tối giàu đạm',
        'Cân bằng calo phần còn lại',
        'Hôm nay tôi còn thiếu chất gì?',
      ],
      appliedConstraints: const <CoachAppliedConstraintModel>[
        CoachAppliedConstraintModel(type: 'goal', label: 'Duy trì 2000 kcal'),
      ],
    ),
  ];

  @override
  Future<CoachChatResponseModel> sendMessage({
    required String message,
    required String requestId,
    required CoachSessionContextModel session,
    String? dateIso,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 240));
    final lower = message.toLowerCase();
    final medical =
        lower.contains('đau') ||
        lower.contains('tiểu đường') ||
        lower.contains('thận') ||
        lower.contains('bệnh');
    return CoachChatResponseModel(
      answer: medical
          ? 'Với thắc mắc liên quan đến sức khỏe/bệnh lý, mình khuyên bạn ưu tiên thực phẩm ít đường, kiểm soát khẩu phần và trao đổi trực tiếp với bác sĩ điều trị để có phác đồ an toàn.'
          : 'Dựa trên nhật ký hôm nay, bạn nên chọn bữa tối giàu đạm nạc kết hợp rau xanh giàu chất xơ và kali để giữ cân bằng năng lượng và nuôi dưỡng Nhà kính.',
      session: CoachSessionContextModel(
        includeTags: const <String>['high_protein', 'high_fiber'],
        excludeTags: session.excludeTags,
        lastRecommendationIds: const <String>['rec-1', 'rec-3'],
        mealContext: 'dinner',
      ),
      appliedConstraints: const <CoachAppliedConstraintModel>[
        CoachAppliedConstraintModel(type: 'goal', label: 'Duy trì 2000 kcal'),
        CoachAppliedConstraintModel(type: 'preference', label: 'Món Việt nhẹ'),
      ],
      recommendations: const <CoachRecommendationModel>[
        CoachRecommendationModel(
          id: 'rec-3',
          name: 'Salad ức gà bơ tươi (360 kcal)',
          reason: '34g Protein, 7.4g Chất xơ — phù hợp bữa tối nhẹ.',
        ),
        CoachRecommendationModel(
          id: 'rec-1',
          name: 'Cơm gạo lứt cá hồi áp chảo (510 kcal)',
          reason: 'Giàu Omega-3, 36g Protein & Vitamin D.',
        ),
      ],
      quickReplies: const <String>[
        'Đổi món ít tinh bột hơn',
        'Thêm rau giàu Kali',
      ],
      confidence: 'high',
      disclaimerRequired: medical,
    );
  }
}

class _DemoProfileRepository implements ProfileRepository {
  UserPersonalizationModel _data = const UserPersonalizationModel(
    allergies: <String>['shellfish'],
    dietaryPreferences: <String>['eat_clean', 'high_protein'],
    cuisinePreferences: <String>['vietnamese', 'japanese'],
    healthConditions: <HealthConditionItem>[],
  );

  @override
  Future<UserPersonalizationModel> fetchPersonalization({
    CancelToken? cancelToken,
  }) async => _data;

  @override
  Future<UserPersonalizationModel> updatePersonalization(
    UserPersonalizationModel model,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _data = model;
    return _data;
  }

  @override
  Future<String> deleteAccount() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return 'Tài khoản demo đã được xóa.';
  }

  @override
  Future<AppVersionCheckModel> checkAppVersion({
    CancelToken? cancelToken,
  }) async => const AppVersionCheckModel(
    minVersion: '1.0.0',
    latestVersion: '2.0.0',
    updateUrlAndroid: 'https://play.google.com/store',
    enabled: true,
  );
}

class _DemoShell extends ConsumerWidget {
  const _DemoShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authController =
        ref.read(authControllerProvider.notifier) as _DemoAuthController;
    final subController = ref.read(
      subscriptionControllerProvider.notifier,
    ) as _DemoSubscriptionController;
    final subState = ref.watch(subscriptionControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    final activeView = !authState.hasSession
        ? 'login'
        : (authState.backendUser?.profile == null ? 'onboarding' : 'dashboard');

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0B140F)
            : const Color(0xFFE7EFE8),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 520;
            final bar = Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: GreenhouseColors.dark.background,
                border: const Border(
                  bottom: BorderSide(color: Color(0xFF2A4235)),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'MUPY v2 DEMO',
                      style: TextStyle(
                        color: GreenhouseColors.dark.brandAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: 0.6,
                      ),
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_dashboard'),
                      label: 'Dashboard',
                      active: activeView == 'dashboard',
                      onTap: authController.showDashboard,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_diary'),
                      label: 'Diary',
                      active: false,
                      onTap: authController.showDiary,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_scan'),
                      label: 'Scan',
                      active: false,
                      onTap: authController.showScan,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_recipes'),
                      label: 'Recipes',
                      active: false,
                      onTap: authController.showRecipes,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_insights'),
                      label: 'Insights',
                      active: false,
                      onTap: authController.showInsights,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_coach'),
                      label: 'Coach',
                      active: false,
                      onTap: authController.showCoach,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_garden'),
                      label: 'Garden',
                      active: false,
                      onTap: authController.showGarden,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_3d'),
                      label: '3D View',
                      active: false,
                      onTap: authController.showFood3d,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_paywall'),
                      label: 'Paywall',
                      active: false,
                      onTap: authController.showPaywall,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_profile'),
                      label: 'Profile',
                      active: false,
                      onTap: authController.showProfile,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_settings'),
                      label: 'Settings',
                      active: false,
                      onTap: authController.showSettings,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_onboarding'),
                      label: 'Onboarding',
                      active: activeView == 'onboarding',
                      onTap: authController.showOnboarding,
                    ),
                    _DemoSwitchButton(
                      key: const ValueKey<String>('demo_btn_toggle_tier'),
                      label: subState.isPremium ? 'Tier: PRO' : 'Tier: Free',
                      active: subState.isPremium,
                      onTap: () =>
                          subController.setDemoPremium(!subState.isPremium),
                    ),
                  ],
                ),
              ),
            );

            final appFrame = isWide
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      width: 412,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFF2A4235),
                          width: 2,
                        ),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 32,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: const MupyApp(),
                      ),
                    ),
                  )
                : const MupyApp();

            return Column(
              children: <Widget>[
                bar,
                Expanded(child: appFrame),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DemoSwitchButton extends StatelessWidget {
  const _DemoSwitchButton({
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: active
            ? GreenhouseColors.dark.brandAccent
            : const Color(0xFF1C2F25),
        foregroundColor: active
            ? GreenhouseColors.dark.onBrandAccent
            : GreenhouseColors.dark.textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        minimumSize: const Size(0, 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = _DemoNutritionStore();
  late final ProviderContainer container;
  container = ProviderContainer(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      onboardingRepositoryProvider.overrideWithValue(
        _DemoOnboardingRepository(),
      ),
      dashboardRepositoryProvider.overrideWithValue(
        _DemoDashboardRepository(store),
      ),
      diaryRepositoryProvider.overrideWithValue(_DemoDiaryRepository(store)),
      scanImagePickerProvider.overrideWithValue(_DemoScanImagePickerAdapter()),
      scanRepositoryProvider.overrideWithValue(
        _DemoScanRepository(store, (count) {
          final ctrl = container.read(
            subscriptionControllerProvider.notifier,
          ) as _DemoSubscriptionController;
          ctrl.consumeScans(count);
        }),
      ),
      recipeRepositoryProvider.overrideWithValue(_DemoRecipeRepository(store)),
      insightsRepositoryProvider.overrideWithValue(
        _DemoInsightsRepository(
          () => container.read(subscriptionControllerProvider).isPremium,
        ),
      ),
      coachRepositoryProvider.overrideWithValue(_DemoCoachRepository()),
      billingAdapterProvider.overrideWithValue(_DemoBillingAdapter()),
      subscriptionRepositoryProvider.overrideWithValue(
        _DemoSubscriptionRepository(),
      ),
      gardenRepositoryProvider.overrideWithValue(_DemoGardenRepository()),
      profileRepositoryProvider.overrideWithValue(_DemoProfileRepository()),
      authControllerProvider.overrideWith(_DemoAuthController.new),
      subscriptionControllerProvider.overrideWith(
        _DemoSubscriptionController.new,
      ),
    ],
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const _DemoShell()),
  );
}
