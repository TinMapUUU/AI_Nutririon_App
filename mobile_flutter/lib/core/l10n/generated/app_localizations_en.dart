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
  String get homeSubtitle => 'Greenhouse smart nutrition system';

  @override
  String get homeCaloriesLabel => 'Today\'s Calories';

  @override
  String get homeMacroProtein => 'Protein';

  @override
  String get homeMacroCarbs => 'Carbs';

  @override
  String get homeMacroFat => 'Fat';

  @override
  String get homeMacroFiber => 'Fiber';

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
      'Live camera viewfinder, batch scan (1–5 photos), and barcode lookup arrive in Phase 4B.';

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
  String get onboardingStep4Label => 'Result';

  @override
  String get onboardingStepInfoLabel => 'Profile';

  @override
  String get onboardingStepGoalLabel => 'Goal';

  @override
  String get onboardingStepActivityLabel => 'Activity';

  @override
  String onboardingLiveBmrLabel(int kcal) {
    return 'Estimated BMR: $kcal kcal/day';
  }

  @override
  String get onboardingSuggestButton => 'Suggest';

  @override
  String get onboardingWeeklySpeedLabel => 'Weekly pace';

  @override
  String get onboardingTargetDateLabel => 'Target date';

  @override
  String onboardingDatePresetWeeks(int weeks) {
    return '+$weeks wk';
  }

  @override
  String get onboardingPickDate => 'Pick date';

  @override
  String get onboardingMaintainHint =>
      'In Maintain mode, Mupy keeps your calories balanced around your TDEE.';

  @override
  String get onboardingDeadlineSafeTitle => 'Safe & sustainable pace';

  @override
  String onboardingDeadlineSafeBody(String rate, String weeks, String minDate) {
    return '$rate kg/week over $weeks weeks (safe from $minDate).';
  }

  @override
  String get onboardingDeadlineWarningTitle => 'Aggressive pace';

  @override
  String onboardingDeadlineWarningBody(String rate, String maxRate) {
    return 'Selected pace $rate kg/week exceeds recommended $maxRate kg/week.';
  }

  @override
  String get onboardingDeadlineAcceptRisk =>
      'I understand the risk and want to proceed with this pace';

  @override
  String get onboardingDeadlineDangerTitle => 'Unsafe target deadline';

  @override
  String onboardingDeadlineDangerBody(
    String delta,
    int minWeeks,
    String minDate,
  ) {
    return 'A $delta kg change requires at least $minWeeks weeks (from $minDate).';
  }

  @override
  String onboardingDeadlineChooseSafe(String date) {
    return 'Use safe date ($date)';
  }

  @override
  String get onboardingActivityPickTitle => 'Your primary activities';

  @override
  String get onboardingActivitySedentaryNote =>
      'Sedentary mode uses TDEE = BMR × 1.2 (daily baseline activity).';

  @override
  String get onboardingSessionsLabel => 'Sessions per week';

  @override
  String get onboardingMinutesLabel => 'Minutes per session';

  @override
  String get onboardingIntensityLabel => 'Perceived intensity';

  @override
  String get onboardingIntensityLight => 'Light · Refreshed (0.75×)';

  @override
  String get onboardingIntensityModerate => 'Moderate · Good effort (1.0×)';

  @override
  String get onboardingIntensityHard => 'Hard · Needs recovery (1.3×)';

  @override
  String get onboardingIntensityIntense => 'Intense · All-out (1.6×)';

  @override
  String get onboardingTdeePreviewTitle => 'Live estimated TDEE';

  @override
  String onboardingTdeeWeeklyHours(String hours, String level) {
    return '$hours hrs/week · $level';
  }

  @override
  String get onboardingTdeeEeeLabel => 'Exercise burn (EEE)';

  @override
  String get onboardingTdeeBaselineLabel => 'Daily baseline (BMR × 1.2)';

  @override
  String get onboardingBmrTooltip =>
      'BMR (Basal Metabolic Rate) is the calories your body burns at complete rest.';

  @override
  String get onboardingTdeeTooltip =>
      'TDEE (Total Daily Energy Expenditure) is total daily burn: BMR × 1.2 + exercise energy (MET).';

  @override
  String get onboardingWeeklyRateRow => 'Weekly pace';

  @override
  String get onboardingFastGoalTitle => 'Note: Fast goal pace';

  @override
  String get onboardingFastGoalBody =>
      'Mupy applied a safe calorie floor to protect your metabolism and health.';

  @override
  String get actWalking => 'Walking';

  @override
  String get actGym => 'Gym / Strength';

  @override
  String get actRunning => 'Running';

  @override
  String get actCycling => 'Cycling';

  @override
  String get actSwimming => 'Swimming';

  @override
  String get actYoga => 'Yoga';

  @override
  String get actSports => 'Sports';

  @override
  String get actMartialArts => 'Martial arts';

  @override
  String get actHomeWorkout => 'Home workout';

  @override
  String get actOther => 'Other';

  @override
  String get actSedentary => 'Sedentary';

  @override
  String get onboardingSubActivityLabel => 'Choose specific sport';

  @override
  String get subFootball => 'Football';

  @override
  String get subBasketball => 'Basketball';

  @override
  String get subBadminton => 'Badminton';

  @override
  String get subPickleball => 'Pickleball';

  @override
  String get subVolleyball => 'Volleyball';

  @override
  String get subTableTennis => 'Table tennis';

  @override
  String get subBoxing => 'Boxing';

  @override
  String get subMuayThai => 'Muay Thai';

  @override
  String get subJudo => 'Judo';

  @override
  String get subTaekwondo => 'Taekwondo';

  @override
  String get subJiuJitsu => 'Jiu-Jitsu';

  @override
  String get ghStageSeed => 'Seed';

  @override
  String get ghStageSprout => 'Sprout';

  @override
  String get ghStageLush => 'Lush Canopy';

  @override
  String get ghStageBloom => 'Bloom';

  @override
  String get ghStageSanctuary => 'Sanctuary';

  @override
  String ghBalanceLabel(int percent) {
    return 'Balance $percent%';
  }

  @override
  String ghConsumedLabel(int kcal) {
    return 'Consumed $kcal kcal';
  }

  @override
  String get ghInsightBalanced =>
      'Your greenhouse is well balanced. Keep up your protein and fiber rhythm today.';

  @override
  String ghInsightProteinGap(int grams) {
    return '$grams g protein left today — try chicken breast, eggs, or Greek yogurt.';
  }

  @override
  String ghInsightFiberGap(int grams) {
    return '$grams g fiber left today — add leafy greens, oats, or whole fruit.';
  }

  @override
  String ghInsightOver(int kcal) {
    return 'You are $kcal kcal over target today. Consider a light dinner and a walk.';
  }

  @override
  String get gardenSanctuaryTitle => 'Mupy Greenhouse';

  @override
  String get gardenSanctuarySubtitle =>
      'Keep logging meals, protein & fiber to evolve through 5 conservatory stages.';

  @override
  String gardenStreakDays(int days) {
    return '$days day streak';
  }

  @override
  String gardenLevelBadge(int stage, int xp) {
    return 'Lv.$stage/5 · $xp XP';
  }

  @override
  String gardenXpProgressLabel(int current, int next) {
    return '$current / $next XP to next stage';
  }

  @override
  String gardenMaxStageLabel(int xp) {
    return 'Ancient Sanctuary reached ($xp XP)';
  }

  @override
  String get gardenTapHint => 'Tap the plant to spark warm conservatory light';

  @override
  String get gardenTapCheer =>
      'Your greenhouse glows! Keep your nutrition steady today.';

  @override
  String get gardenLevelPreviewLabel =>
      'Preview 5 growth stages (ready for Rive .riv drop-in in Phase 5A)';

  @override
  String get gardenBiomeTitle => 'Biomes & Species';

  @override
  String get gardenBiomeClassic => 'Classic Greenhouse';

  @override
  String get gardenBiomeClassicSub => 'Free · 5 stages';

  @override
  String get gardenBiomeZenBonsai => 'Zen Sakura Bonsai';

  @override
  String get gardenBiomeZenBonsaiSub => 'Premium · Exclusive';

  @override
  String get gardenBiomeTropicalOrchid => 'Tropical Jewel Orchid';

  @override
  String get gardenBiomeTropicalOrchidSub => 'Premium · Exclusive';

  @override
  String get gardenMilestoneTitle => 'XP Milestones';

  @override
  String gardenClaimXp(int xp) {
    return 'Claim +$xp XP';
  }

  @override
  String get gardenClaimed => 'Claimed';

  @override
  String get gardenLocked => 'Locked';

  @override
  String get gardenMilestoneFirstLog => 'Log your first meal';

  @override
  String get gardenMilestoneStreak3 => '3-day logging streak';

  @override
  String get gardenMilestoneStreak7 => '7-day dedicated streak';

  @override
  String get gardenMilestoneBalance3 => '3 balanced Protein / Fiber days';

  @override
  String gardenMilestoneBalanceProgress(int days) {
    return '$days/3 balanced nutrition days reached';
  }

  @override
  String gardenClaimCelebration(int xp, int stage) {
    return '+$xp XP! Your plant is evolving to Lv.$stage.';
  }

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
  String get homeUpgradePill => 'PRO';

  @override
  String get microTitle => 'Fiber & Micronutrients';

  @override
  String get microFiberLabel => 'Today\'s fiber';

  @override
  String microFiberGoal(String value, int goal) {
    return '$value / $goal g';
  }

  @override
  String get microTabVitamins => '5 Vitamins';

  @override
  String get microTabMinerals => '6 Minerals';

  @override
  String get microPremiumLockedTitle => 'Unlock 11 Micronutrients';

  @override
  String get microPremiumLockedBody =>
      'Track Vitamins A, C, D, E, B12 plus Calcium, Iron, Magnesium, Potassium, Zinc & Phosphorus unified from AI Scans and nutrition DB.';

  @override
  String get microUnlockCta => 'Unlock Premium';

  @override
  String microSourceBadge(String sources, int covered, int total) {
    return 'Sources: $sources ($covered/$total items)';
  }

  @override
  String get microDisclaimer =>
      'Micronutrient values are estimates for guidance, not medical advice.';

  @override
  String get microEmpty => 'No micronutrient data logged for this day yet.';

  @override
  String get paywallTitle => 'Mupy Premium';

  @override
  String get paywallSubtitle =>
      'Unlock full nutrition intelligence, 11 micronutrients & exclusive Garden biomes.';

  @override
  String get paywallBadgeRecommended => 'Best value';

  @override
  String get paywallPlanAnnual => 'Annual';

  @override
  String get paywallPlanMonthly => 'Monthly';

  @override
  String get paywallPlanLifetime => 'Lifetime';

  @override
  String get paywallPeriodAnnual => '/ year · most flexible';

  @override
  String get paywallPeriodMonthly => '/ month';

  @override
  String get paywallPeriodLifetime => 'One-time purchase';

  @override
  String get paywallBenefitScansTitle => '300 AI Food Scans / month';

  @override
  String get paywallBenefitScansSub => 'Free includes 5 scans per day.';

  @override
  String get paywallBenefitRecipesTitle => '30 Recipe AI / month';

  @override
  String get paywallBenefitRecipesSub =>
      'Create and optimize personalized meals.';

  @override
  String get paywallBenefitMicroTitle => 'Full 11 Micronutrients';

  @override
  String get paywallBenefitMicroSub =>
      'Unified across AI Scans & USDA / VN DB.';

  @override
  String get paywallBenefitGardenTitle => 'Exclusive Garden Biomes';

  @override
  String get paywallBenefitGardenSub =>
      'Zen Sakura Bonsai & Tropical Jewel Orchid.';

  @override
  String get paywallBenefitCoachTitle => 'AI Coach & 90-Day Trends';

  @override
  String get paywallBenefitCoachSub => 'Long-term insights with zero ads.';

  @override
  String get paywallCtaSubscribe => 'Upgrade to Mupy Premium';

  @override
  String get paywallCtaManage => 'Manage current plan';

  @override
  String get paywallCtaRestore => 'Restore purchases';

  @override
  String paywallActiveBanner(String plan) {
    return 'You are an active Mupy Premium member ($plan).';
  }

  @override
  String get paywallUnknownGuardBanner =>
      'Purchases are temporarily paused to prevent duplicate billing while status is verified.';

  @override
  String get paywallPurchaseSuccess => 'Welcome to Mupy Premium!';

  @override
  String get paywallRestoreSuccess => 'Your Premium access has been restored.';

  @override
  String get paywallRestoreNone => 'No active Premium subscription found.';

  @override
  String get paywallPurchaseFailed =>
      'Purchase could not be completed. Please try again.';

  @override
  String get paywallLegalNote =>
      'Billing is managed by your app store. You can cancel renewal anytime in account settings.';

  @override
  String get profilePlanTitle => 'Plan & AI Quotas';

  @override
  String get profilePlanFree => 'Free';

  @override
  String get profilePlanPremium => 'Premium';

  @override
  String get profileQuotaScan => 'AI Food Scan';

  @override
  String get profileQuotaRecipe => 'Recipe AI';

  @override
  String profileQuotaRemaining(int remaining, int limit) {
    return '$remaining/$limit left';
  }

  @override
  String get profileComparePlansCta => 'Compare & upgrade plans';

  @override
  String get profileManagePlanCta => 'View Premium benefits';

  @override
  String get profileGoalsTitle => 'Current nutrition goals';

  @override
  String get profilePreferencesTitle => 'App preferences';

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

  @override
  String get microFiberShort => 'Fiber';

  @override
  String get diaryCalendarTooltip => 'Open monthly calendar';

  @override
  String get diaryCalendarUnder => 'Under goal';

  @override
  String get diaryCalendarOnTarget => 'On target';

  @override
  String get diaryCalendarOver => 'Over goal';

  @override
  String diaryOfflinePendingBanner(int count) {
    return '$count diary change(s) queued to sync when online.';
  }

  @override
  String get diarySyncNow => 'Sync now';

  @override
  String get diaryScanCta => 'Scan meals with AI';

  @override
  String diaryAddSheetTitle(String meal) {
    return 'Add to $meal';
  }

  @override
  String get diaryTabSearch => 'Search';

  @override
  String get diaryTabManual => 'Manual';

  @override
  String get diarySearchHint => 'Search Vietnamese, USDA or custom foods...';

  @override
  String get diarySearchEmpty => 'No matching foods found.';

  @override
  String get diarySearchFailed => 'Could not search foods. Please try again.';

  @override
  String get diaryChangeFood => 'Change';

  @override
  String get diaryPortionGramsLabel => 'Portion';

  @override
  String get diaryServingsLabel => 'Servings';

  @override
  String get diaryNoteLabel => 'Note (optional)';

  @override
  String diaryEstimatedTotal(int kcal) {
    return 'Estimated: $kcal kcal';
  }

  @override
  String get diaryAddConfirm => 'Add to diary';

  @override
  String get diaryFoodNameLabel => 'Food name';

  @override
  String get diaryCalPer100gLabel => 'Calories / 100g';

  @override
  String get diaryFiberPer100gLabel => 'Fiber / 100g';

  @override
  String get diaryMissingFoodName => 'Please enter a food name.';

  @override
  String get diaryInvalidGrams => 'Please enter a portion greater than 0.';

  @override
  String get diaryInvalidCalories => 'Please enter valid calories (>= 0).';

  @override
  String get diaryInvalidMacros => 'Macro and fiber values must be >= 0.';

  @override
  String get diarySaveFailed => 'Could not save changes. Please try again.';

  @override
  String get diaryAddedSuccess => 'Food added to diary.';

  @override
  String get diaryUpdatedSuccess => 'Food log updated.';

  @override
  String get diaryDeletedSuccess => 'Food log removed.';

  @override
  String get diaryQueuedOfflineNotice =>
      'Offline — queued locally to sync automatically later.';

  @override
  String get diaryEditTitle => 'Edit food log';

  @override
  String get diaryEditSave => 'Save changes';

  @override
  String get diaryMealLabel => 'Meal';

  @override
  String get diaryDeleteTitle => 'Delete this entry?';

  @override
  String diaryDeleteBody(String name) {
    return 'Remove \"$name\" from your diary?';
  }

  @override
  String get diaryDeleteConfirm => 'Delete';

  @override
  String get diaryFoodUnit => 'Food item';

  @override
  String get diaryMicroLockedHint =>
      '11 Vitamins & Minerals are unlocked with Mupy Premium.';

  @override
  String get scanCameraAction => 'Camera';

  @override
  String get scanGalleryAction => 'Gallery (1–5)';

  @override
  String get scanViewfinderPrompt => 'Capture or pick up to 5 meal photos';

  @override
  String scanReadyCount(int count) {
    return '$count photo(s) ready for AI scan';
  }

  @override
  String get scanAnalyzingTitle => 'AI is analyzing your meals...';

  @override
  String scanAnalyzingProgress(int percent) {
    return 'Uploading & recognizing ($percent%)';
  }

  @override
  String get scanHonestEstimateNote =>
      '2D image estimates are approximate — adjust portion grams before saving.';

  @override
  String scanQueueTitle(int count, int max) {
    return 'Queue ($count/$max photos)';
  }

  @override
  String get scanClearQueue => 'Clear all';

  @override
  String get scanSubmitEmpty => 'Select photos to start scanning';

  @override
  String scanSubmitCount(int count) {
    return 'Scan $count photo(s) with AI';
  }

  @override
  String get scanResultsTitle => 'AI results';

  @override
  String get scanSavedBadge => 'Saved';

  @override
  String scanConfidenceBadge(int percent) {
    return '$percent% confidence';
  }

  @override
  String get scanLowConfidenceNotice =>
      'Low confidence — please review dish name and portion before saving.';

  @override
  String get scanAdjustPortionTitle => 'Adjust portion & meal';

  @override
  String get scanMicronutrientsTitle => '11 Micronutrients (estimated)';

  @override
  String get scanIngredientsTitle => 'Detected ingredients';

  @override
  String get scanItemFailedTitle => 'Could not process this image';

  @override
  String get scanRetryItem => 'Retry this image';

  @override
  String get scanErrNotRecognized =>
      'No clear food item was recognized in this image.';

  @override
  String get scanErrUpload => 'Unsupported image format or empty file.';

  @override
  String get scanErrIncomplete =>
      'Returned nutrition data is incomplete. Please try another photo.';

  @override
  String get scanErrGeneric =>
      'AI could not process the request. Please try again.';

  @override
  String get scanErrPermission =>
      'Please enable Camera or Photos permission in device settings.';

  @override
  String get scanErrFileTooLarge =>
      'Image exceeds the 10 MB limit. Please select a smaller photo.';

  @override
  String get scanDeleteTitle => 'Delete this result?';

  @override
  String get scanDeleteBody =>
      'Remove this result from the list? Used scan quota will not be refunded.';

  @override
  String get scanNoResultsLeft => 'No results left';

  @override
  String get scanNoRefundNote => 'Used scan quota is not refunded.';

  @override
  String get scanChooseNewPhotos => 'Choose new photos';

  @override
  String scanSaveAllCount(int count) {
    return 'Save all ($count)';
  }

  @override
  String get scanAllSaved => 'All results saved';

  @override
  String scanPartialSaveError(int saved, int failed) {
    return 'Saved $saved item(s); $failed failed and remain unsaved.';
  }

  @override
  String get scanSaveSuccessTitle => 'Saved to diary';

  @override
  String scanSaveSuccessBody(int count) {
    return '$count meal(s) added to your Diary and Dashboard.';
  }

  @override
  String get scanStayHere => 'Stay';

  @override
  String get scanGoToDiary => 'Go to diary';

  @override
  String get recipesTitle => 'Recipes';

  @override
  String get recipesCreateTitle => 'Create new recipe';

  @override
  String get recipesSearchHint => 'Search saved recipes...';

  @override
  String get recipesFilterAll => 'All';

  @override
  String get recipesFilterPinned => 'Pinned';

  @override
  String get recipesAddCollectionChip => '+ Collection';

  @override
  String get recipesNewCollectionTitle => 'New collection';

  @override
  String get recipesCollectionHint => 'e.g., High Protein, Quick Breakfast...';

  @override
  String get recipesCreateCollectionCta => 'Create';

  @override
  String get recipesEmptyTitle => 'No recipes yet';

  @override
  String get recipesEmptySubtitle =>
      'Generate from dish name, YouTube/TikTok/web URL, or enter manually for 1-tap logging.';

  @override
  String get recipesModeAiName => 'AI by name';

  @override
  String get recipesModeAiUrl => 'AI from URL';

  @override
  String get recipesModeManual => 'Manual';

  @override
  String get recipesDishNameLabel => 'Dish name';

  @override
  String get recipesDishNameHint => 'e.g., Grilled chicken quinoa bowl';

  @override
  String get recipesUrlLabel => 'Recipe / YouTube / TikTok URL';

  @override
  String get recipesGenerateCta => 'Generate with AI';

  @override
  String get recipesInputRequired => 'Please enter a dish name or URL.';

  @override
  String get recipesGenerateFailed =>
      'Could not generate recipe right now. Please try again.';

  @override
  String recipesAiDraftBadge(String level) {
    return 'AI draft · Reliability $level';
  }

  @override
  String get recipesCookTimeLabel => 'Cook time';

  @override
  String get recipesInstructionsLabel => 'Ingredients & instructions';

  @override
  String get recipesSaveCta => 'Save recipe';

  @override
  String get recipesSavedSuccess => 'Recipe saved to your library.';

  @override
  String get recipesValidationError =>
      'Please enter title, instructions, servings > 0, and kcal >= 0.';

  @override
  String get recipesPinTooltip => 'Pin recipe';

  @override
  String get recipesUnpinTooltip => 'Unpin recipe';

  @override
  String get recipesQuickLog => 'Log meal';

  @override
  String get recipesLoggedSuccess => 'Recipe logged to Diary and Dashboard.';

  @override
  String recipesTranslateCta(String lang) {
    return 'Translate to $lang';
  }

  @override
  String recipesLocalizedReady(String lang) {
    return 'Loaded $lang version.';
  }

  @override
  String get recipesOptimizeCta => 'Optimize with AI';

  @override
  String recipesOptimizeDone(int kcal) {
    return 'Suggested healthier version (~$kcal kcal / serving).';
  }

  @override
  String get recipesLogSectionTitle => 'Log to today\'s Diary';

  @override
  String get insightsTitle => 'Nutrition Insights';

  @override
  String get insightsShortTitle => 'Insights';

  @override
  String insightsRangeDays(int days) {
    return '$days days';
  }

  @override
  String insightsPremiumLockTitle(int days) {
    return 'Unlock $days-day trends';
  }

  @override
  String get insightsPremiumLockBody =>
      'Free includes 7-day trends. Upgrade to Mupy Premium for 30 & 90-day analytics, weekly reports, and micronutrient coverage.';

  @override
  String get insightsAvgCalories => 'Avg kcal / day';

  @override
  String get insightsGoalHitRate => 'Goal hit days';

  @override
  String get insightsCaloriesChartTitle => 'Calorie Trend';

  @override
  String get insightsCaloriesChartQuestion =>
      'Is your daily intake tracking closely against your calorie target?';

  @override
  String get insightsMacroChartTitle => 'Macro Trends (g)';

  @override
  String get insightsWeeklyReportTitle => 'Weekly Report (Premium)';

  @override
  String insightsMicroCoverage(int percent) {
    return 'Micronutrient coverage $percent%';
  }

  @override
  String get coachTitle => 'AI Coach';

  @override
  String get coachOpenCta => 'Ask AI Nutrition Coach';

  @override
  String get coachGateTitle => 'Personalized Nutrition Coach';

  @override
  String get coachGateBody =>
      'Multi-turn coaching grounded in your diary, allergies, and goals with safe next-meal suggestions.';

  @override
  String get coachSafetyNotice =>
      'Nutrition tips are informational only — not a substitute for medical diagnosis or care.';

  @override
  String get coachStarterTitle => 'What would you like to ask today?';

  @override
  String get coachStarterPrompt1 => 'Suggest a high-protein dinner';

  @override
  String get coachStarterPrompt2 => 'What nutrients am I short on today?';

  @override
  String get coachStarterPrompt3 => 'Balance my remaining calories';

  @override
  String get coachThinking => 'AI Coach is reviewing your diary...';

  @override
  String get coachInputHint => 'Ask a nutrition question...';

  @override
  String get coachBusyError =>
      'Previous request is still running. Please retry in a second.';

  @override
  String get coachMedicalDisclaimer =>
      'Safety note: Health-related guidance is informational only. Please consult a doctor when needed.';

  @override
  String get profilePreferencesSectionTitle => 'Personalization & Settings';

  @override
  String get profilePersonalizationTile => 'Personalization & Allergies';

  @override
  String get profilePersonalizationSubtitle =>
      'Allergies, diets, cuisines & health conditions';

  @override
  String get profileSettingsTile => 'Settings & Security';

  @override
  String get profileSettingsSubtitle =>
      'Password, privacy, version & delete account';

  @override
  String get profileExplore3dTile => 'Explore 3D Food Models';

  @override
  String get profileExplore3dSubtitle =>
      'Orbit interactive 360° nutrition layers';

  @override
  String get prefsTitle => 'Personalization & Allergies';

  @override
  String get prefsSubtitle =>
      'Mupy uses these preferences to tailor recipes and AI Coach guidance.';

  @override
  String get prefsAllergiesTitle => 'Food allergies';

  @override
  String get prefsDietaryTitle => 'Dietary preferences';

  @override
  String get prefsCuisinesTitle => 'Favorite cuisines';

  @override
  String get prefsHealthTitle => 'Health conditions (optional)';

  @override
  String get prefsAddCustom => 'Add';

  @override
  String get prefsCustomHint => 'Enter custom item...';

  @override
  String get prefsSavedSuccess => 'Personalization preferences saved.';

  @override
  String get prefsSaveCta => 'Save preferences';

  @override
  String get prefsHealthDisclaimer =>
      'Used strictly for nutrition context, not medical diagnosis.';

  @override
  String get changePwTitle => 'Change password';

  @override
  String get createPwTitle => 'Create password';

  @override
  String get changePwSubtitle =>
      'Verify your current password before setting a new one.';

  @override
  String get createPwSubtitle =>
      'Signed in via Google. Create a password to also sign in with email.';

  @override
  String get changePwCurrentLabel => 'Current password';

  @override
  String get changePwCurrentRequired => 'Please enter your current password.';

  @override
  String get changePwSubmit => 'Update password';

  @override
  String get createPwSubmit => 'Create password';

  @override
  String get changePwSuccess => 'Password updated successfully.';

  @override
  String get changePwWrongCurrent =>
      'Current password is incorrect. Please try again.';

  @override
  String get changePwFailed => 'Could not update password. Please try again.';

  @override
  String get settingsTitle => 'Settings & Security';

  @override
  String get settingsAccountSection => 'Account & Sign-in Methods';

  @override
  String get settingsPhoneLabel => 'Phone number';

  @override
  String get settingsPhoneMissing => 'Not added';

  @override
  String get settingsPasswordTile => 'Change password';

  @override
  String get settingsCreatePasswordTile => 'Create login password';

  @override
  String get settingsAppSection => 'App';

  @override
  String get settingsLegalSection => 'Legal & Privacy';

  @override
  String get settingsTermsTile => 'Terms of Use';

  @override
  String get settingsPrivacyTile => 'Privacy Policy';

  @override
  String get settingsUrlCopied => 'Link copied.';

  @override
  String get settingsCopyUrl => 'Copy URL';

  @override
  String get settingsVersionLabel => 'App version';

  @override
  String get settingsDangerSection => 'Danger Zone';

  @override
  String get settingsDeleteAccountCta => 'Delete account';

  @override
  String get settingsDeleteStep1Title => 'Delete Mupy account permanently?';

  @override
  String get settingsDeleteStep1Body =>
      'Your profile, food diary, recipes, and Garden progress will be permanently deleted and cannot be recovered.\n\nIf you have an active Premium subscription, cancel renewal separately in Google Play or the App Store.';

  @override
  String get settingsDeleteContinue => 'Continue';

  @override
  String get settingsDeleteStep2Title => 'Final confirmation';

  @override
  String get settingsDeleteStep2Body =>
      'Are you sure you want to permanently delete all Mupy account data now?';

  @override
  String get settingsDeleteConfirm => 'Confirm delete';

  @override
  String get settingsDeleteFailed =>
      'Could not delete account right now. You remain signed in.';

  @override
  String get settingsDeleteSuccess => 'Your Mupy account has been deleted.';

  @override
  String get settingsUpdateCheckTile => 'Check for updates';

  @override
  String get settingsUpToDate => 'You are on the latest version.';

  @override
  String settingsOptionalUpdate(String version) {
    return 'Update available ($version).';
  }

  @override
  String settingsForceUpdate(String version) {
    return 'Please update to at least $version.';
  }

  @override
  String get gardenOpen3dCta => 'Explore 3D Models';

  @override
  String get food3dTitle => '3D Food Explorer';

  @override
  String get food3dSubtitle =>
      'Drag to orbit 360°, tap hotspots to inspect nutrition layers.';

  @override
  String get food3dDisclaimer =>
      'Illustrative nutrition structure model — not a 2D-to-3D volume scan.';

  @override
  String get food3dResetBtn => 'Reset view';

  @override
  String get food3dAutoRotateOn => 'Auto-orbit';

  @override
  String get food3dAutoRotateOff => 'Pause';

  @override
  String get food3dHotspotHint =>
      'Tap pins on the model to inspect layer nutrition.';

  @override
  String get food3dReducedMotionNote =>
      'Auto-orbit paused due to device Reduced Motion settings.';

  @override
  String get food3dOpenScannerCta => 'Scan real meal with AI';

  @override
  String scanDetectedItemsBadge(int count) {
    return '$count dishes detected';
  }

  @override
  String scanMultiLockedTitle(int count) {
    return '$count dishes detected on this plate';
  }

  @override
  String get scanMultiLockedBody =>
      'Upgrade to Mupy Premium to tap each dish pin on the photo, inspect individual calories & 11 micronutrients, adjust piece counts, and save separate diary rows.';

  @override
  String get scanItemIncludeToggle => 'Include this dish';

  @override
  String scanPerUnitCalories(int kcal, String unit) {
    return '≈ $kcal kcal / $unit';
  }

  @override
  String scanMultiSelectedCount(int selected, int total) {
    return '$selected/$total dishes selected';
  }

  @override
  String scanMultiSaveSeparateNote(int count) {
    return 'Saving logs each of the $count selected dishes as a separate Food Diary entry.';
  }

  @override
  String get scanTapPinHint =>
      'Tap a numbered pin on the photo or a dish chip below to inspect details.';

  @override
  String get scanCountLabel => 'Quantity';

  @override
  String get gardenVitalityRadiant => 'Radiant & thriving';

  @override
  String get gardenVitalityHealthy => 'Healthy & steady';

  @override
  String get gardenVitalityThirsty => 'A bit thirsty · log a meal';

  @override
  String get gardenTimeDawn => 'Dawn';

  @override
  String get gardenTimeDay => 'Daylight';

  @override
  String get gardenTimeSunset => 'Sunset';

  @override
  String get gardenTimeNight => 'Night';

  @override
  String gardenNourishCta(int count) {
    return 'Nourish Garden ($count orbs)';
  }

  @override
  String gardenNourishDone(int claimed, int total) {
    return 'Nourished $claimed/$total orbs today';
  }

  @override
  String get gardenNourishEmptyHint =>
      'Log a meal today to spawn glowing Nutrient Orbs for your sanctuary.';

  @override
  String gardenOrbAbsorbedToast(String label, int points) {
    return 'Absorbed $label! (+$points vitality)';
  }

  @override
  String get gardenOrbMealSpark => 'Meal Spark';

  @override
  String get gardenOrbProteinDrop => 'Protein Drop';

  @override
  String get gardenOrbFiberLeaf => 'Fiber Leaf';

  @override
  String get gardenOrbBalanceSun => 'Balance Sun';
}
