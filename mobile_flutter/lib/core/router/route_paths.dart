/// Canonical GoRouter paths for Mupy v2 (`PHASE2_FLUTTER_ARCHITECTURE.md` §5.1).
abstract final class RoutePaths {
  // Auth & Public
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyEmail = '/verify-email';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String transferDevice = '/transfer-device';
  static const String authCallback = '/auth/callback';
  static const String onboarding = '/onboarding';

  // Main 5-Tab Shell
  static const String home = '/home';
  static const String diary = '/diary';
  static const String scan = '/scan';
  static const String garden = '/garden';
  static const String profile = '/profile';

  // Modal / Stack Routes (root navigator)
  static const String recipes = '/recipes';
  static const String recipeCreate = '/recipes/create';
  static const String recipeDetail = '/recipes/:id';
  static const String nutritionInsights = '/nutrition-insights';
  static const String aiCoach = '/ai-coach';
  static const String paywall = '/paywall';
  static const String settings = '/settings';
  static const String preferences = '/preferences';
  static const String changePassword = '/change-password';
  static const String food3dViewer = '/food-3d-viewer';

  static const Set<String> publicAuthRoutes = <String>{
    login,
    register,
    verifyEmail,
    forgotPassword,
    resetPassword,
    transferDevice,
    authCallback,
  };

  static bool isPublicAuthRoute(String path) => publicAuthRoutes.contains(path);

  static bool isAuthRoute(String path) =>
      publicAuthRoutes.contains(path) || path == onboarding;
}
