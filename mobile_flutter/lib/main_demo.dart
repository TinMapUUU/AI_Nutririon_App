// DEV/DEMO PREVIEW ENTRYPOINT ONLY.
// Strictly separate from production `lib/main.dart`.
// Provides realistic in-memory Vietnamese nutrition data, 11 micronutrients,
// live TDEE calculations, interactive 5-stage/3-Biome Garden, and Free/PRO
// Paywall toggling so Mupy v2 (Greenhouse) can be previewed without live
// Supabase/FastAPI/RevenueCat.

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
import 'features/authentication/domain/auth_models.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/dashboard/domain/dashboard_models.dart';
import 'features/dashboard/domain/home_metrics.dart';
import 'features/onboarding/data/onboarding_repository.dart';
import 'features/onboarding/domain/onboarding_models.dart';
import 'features/onboarding/domain/tdee_calculator.dart';
import 'features/onboarding/domain/underage_goal.dart';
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

class _DemoAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: _kDemoSession,
    backendUser: _kDemoUser,
  );

  @override
  Future<void> initialize() async {}

  void showDashboard() {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: _kDemoUser,
    );
    ref.read(appRouterProvider).go(RoutePaths.home);
  }

  void showGarden() {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: _kDemoUser,
    );
    ref.read(appRouterProvider).go(RoutePaths.garden);
  }

  void showProfile() {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: _kDemoUser,
    );
    ref.read(appRouterProvider).go(RoutePaths.profile);
  }

  void showPaywall() {
    state = const AuthState(
      initialized: true,
      session: _kDemoSession,
      backendUser: _kDemoUser,
    );
    ref.read(appRouterProvider).go(RoutePaths.paywall);
  }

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
  Future<void> signOut() async {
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
    state = state.copyWith(
      isPurchasing: false,
      isPremium: true,
      activePlanId: offer.planId,
      guardState: PurchaseGuardState.active,
      usage: const UsageSummarySnapshot(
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
      ),
    );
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
    if (idx < 0) {
      throw const UnknownFailure();
    }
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
  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    final todayIso = formatDateIso(DateTime.now());
    final isToday = dateIso == todayIso;
    final logs = isToday
        ? <FoodLogEntryModel>[
            FoodLogEntryModel(
              id: 'demo-l1',
              mealType: MealType.breakfast,
              caloriesTotal: 520,
              proteinTotalG: 32,
              carbsTotalG: 62,
              fatTotalG: 15,
              fiberTotalG: 4.5,
              quantityG: 420,
              loggedAt: '${dateIso}T00:30:00Z',
              displayName: 'Phở Bò Tái',
            ),
            FoodLogEntryModel(
              id: 'demo-l2',
              mealType: MealType.lunch,
              caloriesTotal: 680,
              proteinTotalG: 48,
              carbsTotalG: 68,
              fatTotalG: 21,
              fiberTotalG: 11.2,
              quantityG: 380,
              loggedAt: '${dateIso}T05:15:00Z',
              displayName: 'Cơm Gà Áp Chảo & Bông Cải Xanh',
            ),
            FoodLogEntryModel(
              id: 'demo-l3',
              mealType: MealType.snack,
              caloriesTotal: 150,
              proteinTotalG: 12,
              carbsTotalG: 15,
              fatTotalG: 5,
              fiberTotalG: 6.8,
              quantityG: 180,
              loggedAt: '${dateIso}T09:00:00Z',
              displayName: 'Sữa Chua Hy Lạp, Hạt Chia & Kiwi',
            ),
          ]
        : <FoodLogEntryModel>[
            FoodLogEntryModel(
              id: 'demo-p1-$dateIso',
              mealType: MealType.lunch,
              caloriesTotal: 640,
              proteinTotalG: 42,
              carbsTotalG: 72,
              fatTotalG: 19,
              fiberTotalG: 8.5,
              quantityG: 360,
              loggedAt: '${dateIso}T05:00:00Z',
              displayName: 'Bún Thịt Nướng',
            ),
          ];

    final totalCal = logs.fold<double>(0, (s, e) => s + e.caloriesTotal);
    final totalP = logs.fold<double>(0, (s, e) => s + e.proteinTotalG);
    final totalC = logs.fold<double>(0, (s, e) => s + e.carbsTotalG);
    final totalF = logs.fold<double>(0, (s, e) => s + e.fatTotalG);
    final totalFiber = logs.fold<double>(0, (s, e) => s + (e.fiberTotalG ?? 0));

    return DashboardSummaryResult(
      summary: DailySummaryModel(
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
        totalVitamins: isToday
            ? const <String, double>{
                'vitamin_a_mcg': 620.0,
                'vitamin_c_mg': 74.5,
                'vitamin_d_mcg': 8.2,
                'vitamin_e_mg': 11.4,
                'vitamin_b12_mcg': 2.6,
              }
            : const <String, double>{
                'vitamin_a_mcg': 240.0,
                'vitamin_c_mg': 28.0,
                'vitamin_b12_mcg': 1.1,
              },
        totalMinerals: isToday
            ? const <String, double>{
                'calcium_mg': 680.0,
                'iron_mg': 12.4,
                'magnesium_mg': 275.0,
                'potassium_mg': 2480.0,
                'zinc_mg': 8.9,
                'phosphorus_mg': 720.0,
              }
            : const <String, double>{
                'calcium_mg': 210.0,
                'iron_mg': 4.8,
                'zinc_mg': 3.2,
              },
        micronutrientCoveredLogs: logs.length,
        micronutrientSources: isToday
            ? const <String>['ai_estimated', 'vn_database']
            : const <String>['ai_estimated'],
        logs: logs,
      ),
      isFromCache: false,
    );
  }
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
                      key: const ValueKey<String>('demo_btn_garden'),
                      label: 'Garden',
                      active: false,
                      onTap: authController.showGarden,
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
  runApp(
    ProviderScope(
      overrides: [
        secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        onboardingRepositoryProvider.overrideWithValue(
          _DemoOnboardingRepository(),
        ),
        dashboardRepositoryProvider.overrideWithValue(
          _DemoDashboardRepository(),
        ),
        billingAdapterProvider.overrideWithValue(_DemoBillingAdapter()),
        subscriptionRepositoryProvider.overrideWithValue(
          _DemoSubscriptionRepository(),
        ),
        gardenRepositoryProvider.overrideWithValue(_DemoGardenRepository()),
        authControllerProvider.overrideWith(_DemoAuthController.new),
        subscriptionControllerProvider.overrideWith(
          _DemoSubscriptionController.new,
        ),
      ],
      child: const _DemoShell(),
    ),
  );
}
