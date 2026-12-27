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
  String get actionSwitchTheme => 'Toggle theme';

  @override
  String get actionSwitchLanguage => 'Switch language';

  @override
  String get homeGreeting => 'Welcome to Mupy';

  @override
  String get homeSubtitle => 'Greenhouse smart nutrition foundation (Phase 3A)';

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
      'Live camera viewfinder, batch scan (1–5 photos), and barcode lookup arrive in Phase 3C.';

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
      'Connect your account to sync your nutrition diary on this device.';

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
