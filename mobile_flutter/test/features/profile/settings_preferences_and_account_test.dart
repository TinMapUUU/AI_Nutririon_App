import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/app_database.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/data/auth_gateway.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/profile/data/profile_repository.dart';
import 'package:mupy/features/profile/domain/profile_models.dart';
import 'package:mupy/features/profile/presentation/screens/change_password_screen.dart';
import 'package:mupy/features/profile/presentation/screens/preferences_screen.dart';
import 'package:mupy/features/profile/presentation/screens/settings_screen.dart';

class _FakeProfileRepo implements ProfileRepository {
  UserPersonalizationModel stored = const UserPersonalizationModel(
    allergies: <String>['shellfish'],
    dietaryPreferences: <String>['eat_clean'],
    cuisinePreferences: <String>['vietnamese'],
    healthConditions: <HealthConditionItem>[
      HealthConditionItem(condition: 'Hypertension'),
    ],
  );
  UserPersonalizationModel? lastSaved;
  bool failDelete = false;
  int deleteCalls = 0;

  @override
  Future<UserPersonalizationModel> fetchPersonalization({
    CancelToken? cancelToken,
  }) async => stored;

  @override
  Future<UserPersonalizationModel> updatePersonalization(
    UserPersonalizationModel model,
  ) async {
    lastSaved = model;
    stored = model;
    return model;
  }

  @override
  Future<String> deleteAccount() async {
    deleteCalls += 1;
    if (failDelete) {
      throw const ServiceUnavailableFailure();
    }
    return 'deleted';
  }

  @override
  Future<AppVersionCheckModel> checkAppVersion({
    CancelToken? cancelToken,
  }) async => const AppVersionCheckModel(
    minVersion: '1.5.0',
    latestVersion: '2.1.0',
    updateUrlAndroid: 'https://play.google.com/store',
    enabled: true,
  );
}

class _TestAuthController extends AuthController {
  _TestAuthController({
    required this.googleOnly,
    required this.passwordEnabled,
  });

  final bool googleOnly;
  final bool passwordEnabled;

  @override
  AuthState build() => AuthState(
    initialized: true,
    session: AuthSessionSnapshot(
      accessToken: 'tok',
      userId: 'u1',
      email: 'test@mupy.app',
      providerList: googleOnly
          ? const <String>['google']
          : const <String>['email'],
    ),
    backendUser: const BackendUser(
      id: 'u1',
      email: 'test@mupy.app',
      name: 'Tester',
      phone: '090****123',
      onboardingCompleted: true,
    ),
    passwordAuthEnabled: passwordEnabled,
  );
}

class _RecordingAuthGateway extends UnconfiguredAuthGateway {
  bool throwOnSignIn = false;
  int signInCalls = 0;
  int updatePasswordCalls = 0;
  int signOutLocalCalls = 0;

  @override
  Future<AuthSessionSnapshot> signInWithPassword({
    required String email,
    required String password,
  }) async {
    signInCalls += 1;
    if (throwOnSignIn) {
      throw const AuthGatewayException(
        message: 'Invalid login credentials',
        code: 'invalid_credentials',
        status: 400,
      );
    }
    return AuthSessionSnapshot(
      accessToken: 'reauth-tok',
      userId: 'u1',
      email: email,
      providerList: const <String>['email'],
    );
  }

  @override
  Future<void> updatePassword({
    required String newPassword,
    required AuthSessionSnapshot? currentSession,
  }) async {
    updatePasswordCalls += 1;
  }

  @override
  Future<void> signOutLocal() async {
    signOutLocalCalls += 1;
  }
}

Widget _wrapScreen({
  required Widget home,
  required _FakeProfileRepo repo,
  _RecordingAuthGateway? gateway,
  bool googleOnly = false,
  bool passwordEnabled = true,
}) {
  final router = GoRouter(
    initialLocation: '/target',
    routes: <RouteBase>[
      GoRoute(path: '/target', builder: (_, _) => home),
      GoRoute(
        path: RoutePaths.changePassword,
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        builder: (_, _) => const Scaffold(body: Text('FORGOT_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      appDatabaseProvider.overrideWith((ref) {
        final db = AppDatabase(NativeDatabase.memory());
        ref.onDispose(db.close);
        return db;
      }),
      profileRepositoryProvider.overrideWithValue(repo),
      authGatewayProvider.overrideWithValue(gateway ?? _RecordingAuthGateway()),
      authControllerProvider.overrideWith(
        () => _TestAuthController(
          googleOnly: googleOnly,
          passwordEnabled: passwordEnabled,
        ),
      ),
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
  test('UserPersonalizationModel serializes strict backend JSON shapes', () {
    const model = UserPersonalizationModel(
      allergies: <String>['  Peanut ', 'PEANUT', 'Shellfish'],
      dietaryPreferences: <String>['Eat_Clean'],
      cuisinePreferences: <String>['Vietnamese'],
      healthConditions: <HealthConditionItem>[
        HealthConditionItem(condition: 'Hypertension', notes: 'Low sodium'),
      ],
      foodPreferences: <FoodPreferenceItem>[
        FoodPreferenceItem(
          originalText: 'Less sugar',
          normalizedTags: <String>['low_sugar'],
        ),
      ],
    );

    final json = model.toProfileUpdateJson();
    expect(json['allergies'], <String>['peanut', 'shellfish']);
    expect(json['dietary_preferences'], <String>['eat_clean']);
    expect(json['cuisine_preferences'], <String>['vietnamese']);
    expect(json['health_conditions'], <Map<String, dynamic>>[
      <String, dynamic>{'condition': 'Hypertension', 'notes': 'Low sodium'},
    ]);
    expect(json['food_preferences'], <Map<String, dynamic>>[
      <String, dynamic>{
        'original_text': 'Less sugar',
        'normalized_tags': <String>['low_sugar'],
      },
    ]);
  });

  test('evaluateAppVersion respects feature flag, force & optional update', () {
    const server = AppVersionCheckModel(
      minVersion: '1.5.0',
      latestVersion: '2.1.0',
      updateUrlAndroid: 'https://play.google.com',
      enabled: true,
    );
    expect(
      evaluateAppVersion(
        currentVersion: '1.2.0',
        serverInfo: server,
        featureEnabled: false,
      ),
      AppUpdateStatus.upToDate,
    );
    expect(
      evaluateAppVersion(
        currentVersion: '1.4.9',
        serverInfo: server,
        featureEnabled: true,
      ),
      AppUpdateStatus.forceUpdate,
    );
    expect(
      evaluateAppVersion(
        currentVersion: '2.0.0',
        serverInfo: server,
        featureEnabled: true,
      ),
      AppUpdateStatus.optionalUpdate,
    );
    expect(
      evaluateAppVersion(
        currentVersion: '2.1.0',
        serverInfo: server,
        featureEnabled: true,
      ),
      AppUpdateStatus.upToDate,
    );
  });

  testWidgets(
    'PreferencesScreen toggles presets, adds custom item, and saves',
    (tester) async {
      final repo = _FakeProfileRepo();
      await tester.pumpWidget(
        _wrapScreen(home: const PreferencesScreen(), repo: repo),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('prefs_allergies_egg')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('prefs_add_allergies')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('prefs_custom_input')),
        'Mango',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('prefs_custom_confirm_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('prefs_save_btn')));
      await tester.pumpAndSettle();

      expect(
        repo.lastSaved?.allergies,
        containsAll(<String>['shellfish', 'egg', 'mango']),
      );
      expect(
        repo.lastSaved?.healthConditions.map((e) => e.condition),
        contains('Hypertension'),
      );
    },
  );

  testWidgets(
    'ChangePasswordScreen hides current password for Google-only and verifies existing password otherwise',
    (tester) async {
      final gwGoogle = _RecordingAuthGateway();
      await tester.pumpWidget(
        _wrapScreen(
          home: const ChangePasswordScreen(),
          repo: _FakeProfileRepo(),
          gateway: gwGoogle,
          googleOnly: true,
          passwordEnabled: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('change_pw_current_field')),
        findsNothing,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_new_field')),
        'StrongPass123',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_confirm_field')),
        'StrongPass123',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('change_pw_submit_btn')),
      );
      await tester.pumpAndSettle();
      expect(gwGoogle.signInCalls, 0);
      expect(gwGoogle.updatePasswordCalls, 1);
    },
  );

  testWidgets(
    'ChangePasswordScreen verifies current password for email users and rejects wrong password',
    (tester) async {
      final gw = _RecordingAuthGateway()..throwOnSignIn = true;
      await tester.pumpWidget(
        _wrapScreen(
          home: const ChangePasswordScreen(),
          repo: _FakeProfileRepo(),
          gateway: gw,
          googleOnly: false,
          passwordEnabled: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('change_pw_current_field')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_current_field')),
        'WrongPass123',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_new_field')),
        'NewStrongPass123',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_confirm_field')),
        'NewStrongPass123',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('change_pw_submit_btn')),
      );
      await tester.pumpAndSettle();
      expect(gw.signInCalls, 1);
      expect(gw.updatePasswordCalls, 0);
      expect(
        find.byKey(const ValueKey<String>('change_pw_error')),
        findsOneWidget,
      );

      gw.throwOnSignIn = false;
      await tester.enterText(
        find.byKey(const ValueKey<String>('change_pw_current_field')),
        'RightPass123',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('change_pw_submit_btn')),
      );
      await tester.pumpAndSettle();
      expect(gw.signInCalls, 2);
      expect(gw.updatePasswordCalls, 1);
    },
  );

  testWidgets(
    'SettingsScreen delete flow keeps user signed in on backend failure and signs out on success',
    (tester) async {
      final repo = _FakeProfileRepo()..failDelete = true;
      final gw = _RecordingAuthGateway();
      await tester.pumpWidget(
        _wrapScreen(home: const SettingsScreen(), repo: repo, gateway: gw),
      );
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(
        const ValueKey<String>('settings_delete_account_btn'),
      );
      await tester.scrollUntilVisible(
        deleteBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_delete_continue_1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_delete_confirm_2')),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(repo.deleteCalls, 1);
      expect(gw.signOutLocalCalls, 0);
      expect(container.read(authControllerProvider).hasSession, isTrue);

      // Clear the failure SnackBar so the retry tap reaches the button.
      ScaffoldMessenger.of(tester.element(find.byType(SettingsScreen)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      repo.failDelete = false;
      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_delete_continue_1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_delete_confirm_2')),
      );
      await tester.pumpAndSettle();

      expect(repo.deleteCalls, 2);
      expect(gw.signOutLocalCalls, 1);
      expect(container.read(authControllerProvider).hasSession, isFalse);
    },
  );
}
