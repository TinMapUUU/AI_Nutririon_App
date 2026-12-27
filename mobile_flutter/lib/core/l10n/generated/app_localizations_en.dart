// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mupy';

  @override
  String get tabHome => 'Home';

  @override
  String get tabDiary => 'Diary';

  @override
  String get tabScan => 'Scan';

  @override
  String get tabGarden => 'Garden';

  @override
  String get tabProfile => 'Profile';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionSignIn => 'Sign in';

  @override
  String get actionSignOut => 'Sign out';

  @override
  String get actionSwitchTheme => 'Toggle theme';

  @override
  String get actionSwitchLanguage => 'Switch language';

  @override
  String get homeGreeting => 'Welcome to Mupy';

  @override
  String get homeSubtitle => 'Greenhouse smart nutrition foundation (Phase 3)';

  @override
  String get homeCaloriesLabel => 'Today\'s Calories';

  @override
  String get homeWaterLabel => 'Water Intake';

  @override
  String get homeMacroProtein => 'Protein';

  @override
  String get homeMacroCarbs => 'Carbs';

  @override
  String get homeMacroFat => 'Fat';

  @override
  String get homeRecipesCta => 'Open Recipe Studio';

  @override
  String get diaryTitle => 'Food Diary';

  @override
  String get diaryEmpty =>
      'No meals logged today yet. Scan or add a meal to get started.';

  @override
  String get scanTitle => 'AI Food Scanner';

  @override
  String get scanSubtitle =>
      'Live camera viewfinder, batch scan (1–5 photos), and barcode lookup arrive in Phase 4.';

  @override
  String get gardenTitle => 'Virtual Garden';

  @override
  String get gardenSubtitle =>
      'Your daily nutrition streaks and achievements grow here.';

  @override
  String get profileTitle => 'Profile & Goals';

  @override
  String get profileSubtitle =>
      'Manage weight goals, language, theme, and Premium membership.';

  @override
  String get loginTitle => 'Sign in to Mupy';

  @override
  String get loginSubtitle =>
      'Sign in to scan meals and track your macros every day.';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authEmailPlaceholder => 'you@example.com';

  @override
  String get authEmailInvalid => 'Please enter a valid email address.';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordPlaceholder => 'At least 8 characters';

  @override
  String get authPasswordTooShort => 'Password must be at least 8 characters.';

  @override
  String get authPasswordShow => 'Show password';

  @override
  String get authPasswordHide => 'Hide password';

  @override
  String get authOrDivider => 'or';

  @override
  String get authGoogleContinue => 'Continue with Google';

  @override
  String get authAppleContinue => 'Continue with Apple';

  @override
  String get authForgotPasswordLink => 'Forgot password?';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authRegisterLink => 'Sign up';

  @override
  String get authHasAccount => 'Already have an account?';

  @override
  String get authBackToLogin => 'Back to sign in';

  @override
  String get authLoginFailed =>
      'Sign in failed. Please check your email and password.';

  @override
  String get authBackendUnavailable =>
      'Signed in, but Mupy could not connect to the service. Please try again.';

  @override
  String get authGoogleFailed => 'Google sign-in failed. Please try again.';

  @override
  String get authGoogleCancelled => 'Google sign-in was cancelled.';

  @override
  String get authGooglePlayServices =>
      'Google Play Services needs to be updated. Please update and try again.';

  @override
  String get authGoogleDeveloperError =>
      'Google Sign-In configuration mismatch (SHA-1/Client ID).';

  @override
  String get authAppleFailed => 'Apple sign-in failed. Please try again.';

  @override
  String get authAppleCancelled => 'Apple sign-in was cancelled.';

  @override
  String get authSupabaseUnconfigured =>
      'SUPABASE_URL / SUPABASE_ANON_KEY are not configured. Run with --dart-define-from-file.';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerSubtitle =>
      'Start with personalized calorie goals and AI meal scanning.';

  @override
  String get registerNameLabel => 'Full name';

  @override
  String get registerNamePlaceholder => 'Alex Nguyen';

  @override
  String get registerNameRequired => 'Please enter your full name.';

  @override
  String get registerPhoneOptionalLabel => 'Phone number (optional)';

  @override
  String get registerPhonePlaceholder => '0xxxxxxxxx or +84xxxxxxxxx';

  @override
  String get registerPhoneInvalid => 'Invalid phone number.';

  @override
  String get registerSubmit => 'Create account';

  @override
  String get registerFailed =>
      'Registration failed. Please check your details and try again.';

  @override
  String get registerCheckEmail =>
      'We sent a confirmation email. Please verify your account before signing in.';

  @override
  String get verifyEmailTitle => 'Check your email';

  @override
  String get verifyEmailSubtitle =>
      'Open the confirmation link in your inbox to activate your Mupy account.';

  @override
  String get verifyEmailResend => 'Resend verification email';

  @override
  String verifyEmailResendCountdown(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get verifyEmailResendSuccess =>
      'Verification email resent. Please check your inbox.';

  @override
  String get verifyEmailResendRateLimitUser =>
      'Please wait 60 seconds before requesting another email.';

  @override
  String get verifyEmailResendRateLimitProject =>
      'Too many email requests. Please wait a few minutes and try again.';

  @override
  String get verifyEmailAlreadyConfirmed =>
      'This email is already confirmed. Please go back to sign in.';

  @override
  String get verifyEmailNotConfirmedYet =>
      'Your email is not confirmed yet. Check your inbox or resend below.';

  @override
  String get verifyEmailSmtpError =>
      'Email server error. Please try again later.';

  @override
  String get verifyEmailResendFailed =>
      'Could not resend verification email. Please try again later.';

  @override
  String get verifyEmailSuccess =>
      'Email verified. Mupy is preparing your account.';

  @override
  String get verifyEmailInvalidLink =>
      'The verification link is invalid or has expired.';

  @override
  String get verifyEmailBackendPending =>
      'Email verified, but Mupy could not finish loading your account.';

  @override
  String get verifyEmailRetryBackend => 'Retry loading account';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your account email to receive a password reset link.';

  @override
  String get forgotPasswordSubmit => 'Send reset link';

  @override
  String get forgotPasswordSuccess =>
      'Check your email to reset your password.';

  @override
  String get forgotPasswordFailed =>
      'Could not send password reset email. Please try again later.';

  @override
  String get resetPasswordTitle => 'Set a new password';

  @override
  String get resetPasswordSubtitle =>
      'Open the link from your email and choose a new password.';

  @override
  String get resetPasswordNewLabel => 'New password';

  @override
  String get resetPasswordConfirmLabel => 'Confirm new password';

  @override
  String get resetPasswordMismatch => 'Confirmation password does not match.';

  @override
  String get resetPasswordWaiting =>
      'Waiting to verify the reset link from your email...';

  @override
  String get resetPasswordInvalidLink =>
      'The password reset link is invalid or has expired.';

  @override
  String get resetPasswordSubmit => 'Update password';

  @override
  String get resetPasswordSuccess => 'Password updated. Please sign in again.';

  @override
  String get resetPasswordFailed =>
      'Could not update password. Please request a new reset link.';

  @override
  String get resetPasswordRequestNewLink => 'Request a new link';

  @override
  String get transferDeviceTitle => 'Verify new device';

  @override
  String get transferDeviceSubtitle =>
      'This account is active on another device. Verify your email to move the session here.';

  @override
  String get transferDeviceSend => 'Send verification email';

  @override
  String get transferDeviceSent =>
      'Verification email sent. Open the link in your inbox to finish.';

  @override
  String get transferDeviceFailed =>
      'Could not verify device transfer. Please try again.';

  @override
  String get authCallbackTitle => 'Completing sign-in';

  @override
  String get authCallbackSuccess =>
      'Sign-in succeeded. Mupy is preparing your account.';

  @override
  String get authCallbackInvalidLink =>
      'The sign-in link is invalid or has expired.';

  @override
  String get authCallbackBackendPending =>
      'Signed in, but Mupy could not finish loading your account.';

  @override
  String get authCallbackRetryBackend => 'Retry loading account';

  @override
  String get onboardingPlaceholderTitle => 'Complete your health profile';

  @override
  String get onboardingPlaceholderSubtitle =>
      'The full Onboarding flow arrives in Phase 4. You can sign out to test another account.';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Step $current / $total';
  }

  @override
  String get onboardingStep1Title => 'Basic details';

  @override
  String get onboardingStep1Subtitle =>
      'Mupy uses these details to calculate your personalized energy target.';

  @override
  String get onboardingStep2Title => 'Measurements & activity';

  @override
  String get onboardingStep2Subtitle =>
      'Enter your height, current weight, and weekly activity level.';

  @override
  String get onboardingStep3Title => 'Health goal';

  @override
  String get onboardingStep3Subtitle =>
      'Choose the goal that best fits your wellness journey.';

  @override
  String get onboardingAgeLabel => 'Age';

  @override
  String get onboardingAgeHint => '10 – 100';

  @override
  String get onboardingAgeInvalid => 'Please enter a valid age (10–100).';

  @override
  String get onboardingGenderLabel => 'Gender';

  @override
  String get onboardingGenderMale => 'Male';

  @override
  String get onboardingGenderFemale => 'Female';

  @override
  String get onboardingGenderOther => 'Other';

  @override
  String get onboardingHeightLabel => 'Height (cm)';

  @override
  String get onboardingHeightInvalid => 'Please enter a valid height (> 0).';

  @override
  String get onboardingWeightLabel => 'Weight (kg)';

  @override
  String get onboardingWeightInvalid => 'Please enter a valid weight (> 0).';

  @override
  String get onboardingTargetWeightLabel => 'Target weight (kg, optional)';

  @override
  String get onboardingActivityLabel => 'Activity level';

  @override
  String get onboardingActivitySedentary => 'Sedentary';

  @override
  String get onboardingActivityLight => 'Light (1–3 days/week)';

  @override
  String get onboardingActivityModerate => 'Moderate (3–5 days/week)';

  @override
  String get onboardingActivityActive => 'Active (6–7 days/week)';

  @override
  String get onboardingActivityVeryActive => 'Very active';

  @override
  String get onboardingGoalLose => 'Lose weight';

  @override
  String get onboardingGoalMaintain => 'Maintain weight';

  @override
  String get onboardingGoalGain => 'Gain muscle';

  @override
  String get onboardingUnderageTitle => 'Teen health note';

  @override
  String get onboardingUnderageMessage =>
      'People under 18 are still growing and should not use a calorie-deficit weight-loss plan. Switch to Maintain for healthy growth.';

  @override
  String get onboardingSwitchToMaintain => 'Switch to Maintain';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingCalculateGoal => 'Calculate goal';

  @override
  String get onboardingSubmitFailed =>
      'Could not save onboarding profile. Please check your details and try again.';

  @override
  String get onboardingSummaryTitle => 'Your personalized plan';

  @override
  String get onboardingSummarySubtitle =>
      'Mupy calculated your daily nutrition targets from your profile.';

  @override
  String get onboardingEnterApp => 'Enter app';

  @override
  String get onboardingDailyCaloriesUnit => 'kcal / day';

  @override
  String get onboardingDailyWaterUnit => 'ml / day';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeRemainingCalories => 'Remaining';

  @override
  String get homeOverCalories => 'Over target';

  @override
  String homeTargetLabel(int kcal) {
    return 'Target $kcal kcal';
  }

  @override
  String get homeMacrosTitle => 'Macronutrients';

  @override
  String get homeWaterTitle => 'Water intake';

  @override
  String homeWaterPendingBadge(int count) {
    return '$count pending sync';
  }

  @override
  String get homeWaterAdd250 => '+250 ml';

  @override
  String get homeWaterAdd500 => '+500 ml';

  @override
  String get homeCacheNotice => 'Showing locally cached data';

  @override
  String get homeMealsTitle => 'Meal summary';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get homeMealEmpty => 'Nothing logged';

  @override
  String get homeQuickActionsTitle => 'Quick actions';

  @override
  String get homeQuickScan => 'Scan meal';

  @override
  String get homeQuickDiary => 'Open diary';

  @override
  String homeMealCount(int count) {
    return '$count items';
  }

  @override
  String get errorNetwork =>
      'Could not reach the server. Please check your connection and try again.';

  @override
  String get errorTimeout => 'The request timed out. Please try again.';

  @override
  String get errorUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorPremiumRequired =>
      'This feature is available for Mupy Premium members.';

  @override
  String get errorDeviceTransfer =>
      'This account is active on another device. Device transfer verification is required.';

  @override
  String get errorQuotaExhausted =>
      'You have reached your AI allowance for the current window.';

  @override
  String get errorRateLimited =>
      'Too many requests. Please wait a few seconds and try again.';

  @override
  String get errorServiceUnavailable =>
      'Service is temporarily unavailable. Please try again shortly.';

  @override
  String get errorUnderageWeightLoss =>
      'Weight loss goals are not available for users under 18.';

  @override
  String get errorUnknown => 'An unexpected error occurred. Please try again.';
}
