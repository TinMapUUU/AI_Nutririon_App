import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appName.
  ///
  /// In vi, this message translates to:
  /// **'Mupy'**
  String get appName;

  /// No description provided for @tabHome.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get tabHome;

  /// No description provided for @tabDiary.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký'**
  String get tabDiary;

  /// No description provided for @tabScan.
  ///
  /// In vi, this message translates to:
  /// **'Scan'**
  String get tabScan;

  /// No description provided for @tabGarden.
  ///
  /// In vi, this message translates to:
  /// **'Khu vườn'**
  String get tabGarden;

  /// No description provided for @tabProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get tabProfile;

  /// No description provided for @actionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get actionRetry;

  /// No description provided for @actionCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get actionSave;

  /// No description provided for @actionContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get actionContinue;

  /// No description provided for @actionSignIn.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get actionSignIn;

  /// No description provided for @actionSwitchTheme.
  ///
  /// In vi, this message translates to:
  /// **'Đổi giao diện'**
  String get actionSwitchTheme;

  /// No description provided for @actionSwitchLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Đổi ngôn ngữ'**
  String get actionSwitchLanguage;

  /// No description provided for @homeGreeting.
  ///
  /// In vi, this message translates to:
  /// **'Chào mừng đến Mupy'**
  String get homeGreeting;

  /// No description provided for @homeSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống dinh dưỡng thông minh Greenhouse (Phase 3A Foundation)'**
  String get homeSubtitle;

  /// No description provided for @homeCaloriesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Calories hôm nay'**
  String get homeCaloriesLabel;

  /// No description provided for @homeWaterLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nước uống'**
  String get homeWaterLabel;

  /// No description provided for @homeMacroProtein.
  ///
  /// In vi, this message translates to:
  /// **'Protein'**
  String get homeMacroProtein;

  /// No description provided for @homeMacroCarbs.
  ///
  /// In vi, this message translates to:
  /// **'Carbs'**
  String get homeMacroCarbs;

  /// No description provided for @homeMacroFat.
  ///
  /// In vi, this message translates to:
  /// **'Chất béo'**
  String get homeMacroFat;

  /// No description provided for @homeRecipesCta.
  ///
  /// In vi, this message translates to:
  /// **'Mở Recipe Studio'**
  String get homeRecipesCta;

  /// No description provided for @diaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký bữa ăn'**
  String get diaryTitle;

  /// No description provided for @diaryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có bữa ăn nào hôm nay. Hãy quét hoặc thêm món để bắt đầu.'**
  String get diaryEmpty;

  /// No description provided for @scanTitle.
  ///
  /// In vi, this message translates to:
  /// **'AI Food Scanner'**
  String get scanTitle;

  /// No description provided for @scanSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 3C.'**
  String get scanSubtitle;

  /// No description provided for @gardenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khu vườn ảo'**
  String get gardenTitle;

  /// No description provided for @gardenSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi ngày duy trì và thành tựu của bạn sẽ sinh trưởng tại đây.'**
  String get gardenSubtitle;

  /// No description provided for @profileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ & Mục tiêu'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý mục tiêu cân nặng, ngôn ngữ, giao diện và gói Premium.'**
  String get profileSubtitle;

  /// No description provided for @loginTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập Mupy'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối tài khoản để đồng bộ nhật ký dinh dưỡng trên thiết bị của bạn.'**
  String get loginSubtitle;

  /// No description provided for @errorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối quá thời gian chờ. Vui lòng thử lại.'**
  String get errorTimeout;

  /// No description provided for @errorUnauthorized.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'**
  String get errorUnauthorized;

  /// No description provided for @errorPremiumRequired.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng này dành cho thành viên Mupy Premium.'**
  String get errorPremiumRequired;

  /// No description provided for @errorDeviceTransfer.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đang hoạt động trên thiết bị khác. Cần xác minh chuyển thiết bị.'**
  String get errorDeviceTransfer;

  /// No description provided for @errorQuotaExhausted.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã dùng hết lượt AI trong chu kỳ hiện tại.'**
  String get errorQuotaExhausted;

  /// No description provided for @errorRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít giây.'**
  String get errorRateLimited;

  /// No description provided for @errorServiceUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ tạm thời gián đoạn. Vui lòng thử lại sau.'**
  String get errorServiceUnavailable;

  /// No description provided for @errorUnderageWeightLoss.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ giảm cân không áp dụng cho người dùng dưới 18 tuổi.'**
  String get errorUnderageWeightLoss;

  /// No description provided for @errorUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.'**
  String get errorUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
