import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_coach/presentation/screens/ai_coach_screen.dart';
import '../../features/authentication/presentation/screens/auth_callback_screen.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/authentication/presentation/screens/reset_password_screen.dart';
import '../../features/authentication/presentation/screens/transfer_device_screen.dart';
import '../../features/authentication/presentation/screens/verify_email_screen.dart';
import '../../features/dashboard/presentation/screens/home_screen.dart';
import '../../features/food_3d_viewer/presentation/screens/food_3d_viewer_screen.dart';
import '../../features/food_diary/presentation/screens/diary_screen.dart';
import '../../features/food_scanner/presentation/screens/scan_screen.dart';
import '../../features/nutrition_insights/presentation/screens/nutrition_insights_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/profile/presentation/screens/change_password_screen.dart';
import '../../features/profile/presentation/screens/preferences_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/recipes/presentation/screens/recipes_screen.dart';
import '../../features/subscription/presentation/screens/paywall_screen.dart';
import '../../features/virtual_garden/presentation/screens/garden_screen.dart';
import '../../shared/widgets/greenhouse_bottom_bar.dart';
import '../l10n/generated/app_localizations.dart';
import '../providers/app_providers.dart';
import 'auth_redirect.dart';
import 'route_paths.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'mupy_root_nav',
);

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthRedirectState>(authRedirectStateProvider, (previous, next) {
    refreshNotifier.refresh();
  });

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RoutePaths.home,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authRedirectStateProvider);
      return evaluateAuthRedirect(
        state: authState,
        currentPath: state.uri.path,
      );
    },
    routes: <RouteBase>[
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: RoutePaths.verifyEmail,
        builder: (context, state) => VerifyEmailScreen(
          initialEmail: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.transferDevice,
        builder: (context, state) => TransferDeviceScreen(
          initialEmail: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.authCallback,
        builder: (context, state) => const AuthCallbackScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.paywall,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PaywallScreen(),
      ),
      GoRoute(
        path: RoutePaths.recipes,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecipesScreen(),
      ),
      GoRoute(
        path: RoutePaths.nutritionInsights,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NutritionInsightsScreen(),
      ),
      GoRoute(
        path: RoutePaths.aiCoach,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AiCoachScreen(),
      ),
      GoRoute(
        path: RoutePaths.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.preferences,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PreferencesScreen(),
      ),
      GoRoute(
        path: RoutePaths.changePassword,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.food3dViewer,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const Food3dViewerScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainTabScaffold(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.diary,
                builder: (context, state) => const DiaryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.scan,
                builder: (context, state) => const ScanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.garden,
                builder: (context, state) => const GardenScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });
  return router;
});

class _MainTabScaffold extends StatelessWidget {
  const _MainTabScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: GreenhouseBottomBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        items: <GreenhouseNavItem>[
          GreenhouseNavItem(
            label: l10n.tabHome,
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
          GreenhouseNavItem(
            label: l10n.tabDiary,
            icon: Icons.book_outlined,
            activeIcon: Icons.book_rounded,
          ),
          GreenhouseNavItem(
            label: l10n.tabScan,
            icon: Icons.center_focus_weak_rounded,
            activeIcon: Icons.camera_alt_rounded,
            isPrimaryAction: true,
          ),
          GreenhouseNavItem(
            label: l10n.tabGarden,
            icon: Icons.eco_outlined,
            activeIcon: Icons.eco_rounded,
          ),
          GreenhouseNavItem(
            label: l10n.tabProfile,
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }
}
