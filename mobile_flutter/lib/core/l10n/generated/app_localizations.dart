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

  /// No description provided for @actionSignOut.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get actionSignOut;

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
  /// **'Hệ thống dinh dưỡng thông minh Greenhouse (Phase 3 Foundation)'**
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
  /// **'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 4.'**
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
  /// **'Đăng nhập để scan món ăn và quản lý macro mỗi ngày.'**
  String get loginSubtitle;

  /// No description provided for @authEmailLabel.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authEmailPlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'you@example.com'**
  String get authEmailPlaceholder;

  /// No description provided for @authEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập email hợp lệ.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordPlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'Tối thiểu 8 ký tự'**
  String get authPasswordPlaceholder;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu phải có ít nhất 8 ký tự.'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordShow.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get authPasswordShow;

  /// No description provided for @authPasswordHide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get authPasswordHide;

  /// No description provided for @authOrDivider.
  ///
  /// In vi, this message translates to:
  /// **'hoặc'**
  String get authOrDivider;

  /// No description provided for @authGoogleContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Google'**
  String get authGoogleContinue;

  /// No description provided for @authAppleContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Apple'**
  String get authAppleContinue;

  /// No description provided for @authForgotPasswordLink.
  ///
  /// In vi, this message translates to:
  /// **'Quên mật khẩu?'**
  String get authForgotPasswordLink;

  /// No description provided for @authNoAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản?'**
  String get authNoAccount;

  /// No description provided for @authRegisterLink.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get authRegisterLink;

  /// No description provided for @authHasAccount.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản?'**
  String get authHasAccount;

  /// No description provided for @authBackToLogin.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại đăng nhập'**
  String get authBackToLogin;

  /// No description provided for @authLoginFailed.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thất bại. Vui lòng kiểm tra email và mật khẩu.'**
  String get authLoginFailed;

  /// No description provided for @authBackendUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thành công nhưng Mupy chưa kết nối được dịch vụ. Vui lòng thử lại.'**
  String get authBackendUnavailable;

  /// No description provided for @authGoogleFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đăng nhập bằng Google. Vui lòng thử lại.'**
  String get authGoogleFailed;

  /// No description provided for @authGoogleCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy đăng nhập Google.'**
  String get authGoogleCancelled;

  /// No description provided for @authGooglePlayServices.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị chưa cập nhật Google Play Services. Vui lòng cập nhật và thử lại.'**
  String get authGooglePlayServices;

  /// No description provided for @authGoogleDeveloperError.
  ///
  /// In vi, this message translates to:
  /// **'Cấu hình Google Sign-In chưa khớp (SHA-1/Client ID).'**
  String get authGoogleDeveloperError;

  /// No description provided for @authAppleFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đăng nhập bằng Apple. Vui lòng thử lại.'**
  String get authAppleFailed;

  /// No description provided for @authAppleCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy đăng nhập Apple.'**
  String get authAppleCancelled;

  /// No description provided for @authSupabaseUnconfigured.
  ///
  /// In vi, this message translates to:
  /// **'Chưa cấu hình SUPABASE_URL / SUPABASE_ANON_KEY. Hãy chạy kèm --dart-define-from-file.'**
  String get authSupabaseUnconfigured;

  /// No description provided for @registerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu với mục tiêu calo và scan bữa ăn bằng AI.'**
  String get registerSubtitle;

  /// No description provided for @registerNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên'**
  String get registerNameLabel;

  /// No description provided for @registerNamePlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'Nguyễn Văn A'**
  String get registerNamePlaceholder;

  /// No description provided for @registerNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập họ tên của bạn.'**
  String get registerNameRequired;

  /// No description provided for @registerPhoneOptionalLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại (tùy chọn)'**
  String get registerPhoneOptionalLabel;

  /// No description provided for @registerPhonePlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'0xxxxxxxxx hoặc +84xxxxxxxxx'**
  String get registerPhonePlaceholder;

  /// No description provided for @registerPhoneInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại không hợp lệ.'**
  String get registerPhoneInvalid;

  /// No description provided for @registerSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get registerSubmit;

  /// No description provided for @registerFailed.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký thất bại. Vui lòng kiểm tra thông tin và thử lại.'**
  String get registerFailed;

  /// No description provided for @registerCheckEmail.
  ///
  /// In vi, this message translates to:
  /// **'Mupy đã gửi email xác nhận. Hãy mở email và xác nhận tài khoản trước khi đăng nhập.'**
  String get registerCheckEmail;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra email của bạn'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở liên kết xác nhận trong hộp thư để kích hoạt tài khoản Mupy.'**
  String get verifyEmailSubtitle;

  /// No description provided for @verifyEmailResend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại email xác nhận'**
  String get verifyEmailResend;

  /// No description provided for @verifyEmailResendCountdown.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại sau {seconds}s'**
  String verifyEmailResendCountdown(int seconds);

  /// No description provided for @verifyEmailResendSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Email xác nhận đã được gửi lại. Vui lòng kiểm tra hộp thư.'**
  String get verifyEmailResendSuccess;

  /// No description provided for @verifyEmailResendRateLimitUser.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng đợi 60 giây trước khi yêu cầu gửi lại email xác nhận.'**
  String get verifyEmailResendRateLimitUser;

  /// No description provided for @verifyEmailResendRateLimitProject.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã gửi yêu cầu quá nhanh. Vui lòng thử lại sau ít phút.'**
  String get verifyEmailResendRateLimitProject;

  /// No description provided for @verifyEmailAlreadyConfirmed.
  ///
  /// In vi, this message translates to:
  /// **'Email này đã được xác nhận. Vui lòng quay lại đăng nhập.'**
  String get verifyEmailAlreadyConfirmed;

  /// No description provided for @verifyEmailNotConfirmedYet.
  ///
  /// In vi, this message translates to:
  /// **'Email chưa được xác nhận. Vui lòng kiểm tra hộp thư hoặc gửi lại.'**
  String get verifyEmailNotConfirmedYet;

  /// No description provided for @verifyEmailSmtpError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi máy chủ gửi email. Vui lòng thử lại sau.'**
  String get verifyEmailSmtpError;

  /// No description provided for @verifyEmailResendFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể gửi lại email xác nhận. Vui lòng thử lại sau.'**
  String get verifyEmailResendFailed;

  /// No description provided for @verifyEmailSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Email đã được xác minh. Mupy đang chuẩn bị tài khoản của bạn.'**
  String get verifyEmailSuccess;

  /// No description provided for @verifyEmailInvalidLink.
  ///
  /// In vi, this message translates to:
  /// **'Liên kết xác nhận không hợp lệ hoặc đã hết hạn.'**
  String get verifyEmailInvalidLink;

  /// No description provided for @verifyEmailBackendPending.
  ///
  /// In vi, this message translates to:
  /// **'Email đã được xác minh nhưng Mupy chưa tải xong tài khoản.'**
  String get verifyEmailBackendPending;

  /// No description provided for @verifyEmailRetryBackend.
  ///
  /// In vi, this message translates to:
  /// **'Thử tải lại tài khoản'**
  String get verifyEmailRetryBackend;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quên mật khẩu'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập email tài khoản để nhận liên kết đặt lại mật khẩu.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @forgotPasswordSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi liên kết đặt lại mật khẩu'**
  String get forgotPasswordSubmit;

  /// No description provided for @forgotPasswordSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra email để đặt lại mật khẩu.'**
  String get forgotPasswordSuccess;

  /// No description provided for @forgotPasswordFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể gửi email đặt lại mật khẩu. Vui lòng thử lại sau.'**
  String get forgotPasswordFailed;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt mật khẩu mới'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở liên kết từ email và nhập mật khẩu mới cho tài khoản.'**
  String get resetPasswordSubtitle;

  /// No description provided for @resetPasswordNewLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu mới'**
  String get resetPasswordNewLabel;

  /// No description provided for @resetPasswordConfirmLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mật khẩu mới'**
  String get resetPasswordConfirmLabel;

  /// No description provided for @resetPasswordMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu xác nhận không khớp.'**
  String get resetPasswordMismatch;

  /// No description provided for @resetPasswordWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ xác thực liên kết đặt lại mật khẩu từ email...'**
  String get resetPasswordWaiting;

  /// No description provided for @resetPasswordInvalidLink.
  ///
  /// In vi, this message translates to:
  /// **'Liên kết đặt lại mật khẩu không hợp lệ hoặc đã hết hạn.'**
  String get resetPasswordInvalidLink;

  /// No description provided for @resetPasswordSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật mật khẩu'**
  String get resetPasswordSubmit;

  /// No description provided for @resetPasswordSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu đã được thay đổi. Vui lòng đăng nhập lại.'**
  String get resetPasswordSuccess;

  /// No description provided for @resetPasswordFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật mật khẩu. Vui lòng yêu cầu liên kết mới.'**
  String get resetPasswordFailed;

  /// No description provided for @resetPasswordRequestNewLink.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu liên kết mới'**
  String get resetPasswordRequestNewLink;

  /// No description provided for @transferDeviceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh thiết bị mới'**
  String get transferDeviceTitle;

  /// No description provided for @transferDeviceSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đang hoạt động trên một thiết bị khác. Xác minh email để chuyển phiên sang thiết bị này.'**
  String get transferDeviceSubtitle;

  /// No description provided for @transferDeviceSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi email xác minh'**
  String get transferDeviceSend;

  /// No description provided for @transferDeviceSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi email xác minh chuyển thiết bị. Hãy mở liên kết trong email.'**
  String get transferDeviceSent;

  /// No description provided for @transferDeviceFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xác minh chuyển thiết bị. Vui lòng thử lại.'**
  String get transferDeviceFailed;

  /// No description provided for @authCallbackTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoàn tất đăng nhập'**
  String get authCallbackTitle;

  /// No description provided for @authCallbackSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thành công. Mupy đang chuẩn bị tài khoản của bạn.'**
  String get authCallbackSuccess;

  /// No description provided for @authCallbackInvalidLink.
  ///
  /// In vi, this message translates to:
  /// **'Liên kết đăng nhập không hợp lệ hoặc đã hết hạn.'**
  String get authCallbackInvalidLink;

  /// No description provided for @authCallbackBackendPending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thành công nhưng Mupy chưa tải xong tài khoản.'**
  String get authCallbackBackendPending;

  /// No description provided for @authCallbackRetryBackend.
  ///
  /// In vi, this message translates to:
  /// **'Thử tải lại tài khoản'**
  String get authCallbackRetryBackend;

  /// No description provided for @onboardingPlaceholderTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất hồ sơ sức khỏe'**
  String get onboardingPlaceholderTitle;

  /// No description provided for @onboardingPlaceholderSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Luồng Onboarding chi tiết sẽ được nối ở Phase 4. Bạn có thể đăng xuất để kiểm thử tài khoản khác.'**
  String get onboardingPlaceholderSubtitle;

  /// No description provided for @onboardingStepOf.
  ///
  /// In vi, this message translates to:
  /// **'Bước {current} / {total}'**
  String onboardingStepOf(int current, int total);

  /// No description provided for @onboardingStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin cơ bản'**
  String get onboardingStep1Title;

  /// No description provided for @onboardingStep1Subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mupy sử dụng thông tin này để tính nhu cầu năng lượng cá nhân hóa.'**
  String get onboardingStep1Subtitle;

  /// No description provided for @onboardingStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ số & vận động'**
  String get onboardingStep2Title;

  /// No description provided for @onboardingStep2Subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập chiều cao, cân nặng hiện tại và mức độ vận động hằng tuần.'**
  String get onboardingStep2Subtitle;

  /// No description provided for @onboardingStep3Title.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu sức khỏe'**
  String get onboardingStep3Title;

  /// No description provided for @onboardingStep3Subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn mục tiêu phù hợp nhất với hành trình của bạn.'**
  String get onboardingStep3Subtitle;

  /// No description provided for @onboardingAgeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tuổi'**
  String get onboardingAgeLabel;

  /// No description provided for @onboardingAgeHint.
  ///
  /// In vi, this message translates to:
  /// **'10 – 100'**
  String get onboardingAgeHint;

  /// No description provided for @onboardingAgeInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập tuổi hợp lệ (10–100).'**
  String get onboardingAgeInvalid;

  /// No description provided for @onboardingGenderLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giới tính'**
  String get onboardingGenderLabel;

  /// No description provided for @onboardingGenderMale.
  ///
  /// In vi, this message translates to:
  /// **'Nam'**
  String get onboardingGenderMale;

  /// No description provided for @onboardingGenderFemale.
  ///
  /// In vi, this message translates to:
  /// **'Nữ'**
  String get onboardingGenderFemale;

  /// No description provided for @onboardingGenderOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get onboardingGenderOther;

  /// No description provided for @onboardingHeightLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chiều cao (cm)'**
  String get onboardingHeightLabel;

  /// No description provided for @onboardingHeightInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập chiều cao hợp lệ (> 0).'**
  String get onboardingHeightInvalid;

  /// No description provided for @onboardingWeightLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cân nặng (kg)'**
  String get onboardingWeightLabel;

  /// No description provided for @onboardingWeightInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập cân nặng hợp lệ (> 0).'**
  String get onboardingWeightInvalid;

  /// No description provided for @onboardingTargetWeightLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cân nặng mục tiêu (kg, tùy chọn)'**
  String get onboardingTargetWeightLabel;

  /// No description provided for @onboardingActivityLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mức độ vận động'**
  String get onboardingActivityLabel;

  /// No description provided for @onboardingActivitySedentary.
  ///
  /// In vi, this message translates to:
  /// **'Ít vận động'**
  String get onboardingActivitySedentary;

  /// No description provided for @onboardingActivityLight.
  ///
  /// In vi, this message translates to:
  /// **'Nhẹ nhàng (1–3 ngày/tuần)'**
  String get onboardingActivityLight;

  /// No description provided for @onboardingActivityModerate.
  ///
  /// In vi, this message translates to:
  /// **'Vừa phải (3–5 ngày/tuần)'**
  String get onboardingActivityModerate;

  /// No description provided for @onboardingActivityActive.
  ///
  /// In vi, this message translates to:
  /// **'Năng động (6–7 ngày/tuần)'**
  String get onboardingActivityActive;

  /// No description provided for @onboardingActivityVeryActive.
  ///
  /// In vi, this message translates to:
  /// **'Rất năng động'**
  String get onboardingActivityVeryActive;

  /// No description provided for @onboardingGoalLose.
  ///
  /// In vi, this message translates to:
  /// **'Giảm cân'**
  String get onboardingGoalLose;

  /// No description provided for @onboardingGoalMaintain.
  ///
  /// In vi, this message translates to:
  /// **'Duy trì cân nặng'**
  String get onboardingGoalMaintain;

  /// No description provided for @onboardingGoalGain.
  ///
  /// In vi, this message translates to:
  /// **'Tăng cơ'**
  String get onboardingGoalGain;

  /// No description provided for @onboardingUnderageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ý sức khỏe vị thành niên'**
  String get onboardingUnderageTitle;

  /// No description provided for @onboardingUnderageMessage.
  ///
  /// In vi, this message translates to:
  /// **'Người dưới 18 tuổi đang trong giai đoạn phát triển, không nên áp dụng chế độ ăn thâm hụt calo giảm cân. Hãy chuyển sang mục tiêu Duy trì để phát triển khỏe mạnh.'**
  String get onboardingUnderageMessage;

  /// No description provided for @onboardingSwitchToMaintain.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển sang Duy trì'**
  String get onboardingSwitchToMaintain;

  /// No description provided for @onboardingBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get onboardingBack;

  /// No description provided for @onboardingCalculateGoal.
  ///
  /// In vi, this message translates to:
  /// **'Tính mục tiêu'**
  String get onboardingCalculateGoal;

  /// No description provided for @onboardingSubmitFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu hồ sơ onboarding. Vui lòng kiểm tra thông tin và thử lại.'**
  String get onboardingSubmitFailed;

  /// No description provided for @onboardingSummaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu cá nhân của bạn'**
  String get onboardingSummaryTitle;

  /// No description provided for @onboardingSummarySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mupy đã tính sẵn mục tiêu dinh dưỡng mỗi ngày dựa trên hồ sơ của bạn.'**
  String get onboardingSummarySubtitle;

  /// No description provided for @onboardingEnterApp.
  ///
  /// In vi, this message translates to:
  /// **'Vào ứng dụng'**
  String get onboardingEnterApp;

  /// No description provided for @onboardingDailyCaloriesUnit.
  ///
  /// In vi, this message translates to:
  /// **'kcal / ngày'**
  String get onboardingDailyCaloriesUnit;

  /// No description provided for @onboardingDailyWaterUnit.
  ///
  /// In vi, this message translates to:
  /// **'ml / ngày'**
  String get onboardingDailyWaterUnit;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In vi, this message translates to:
  /// **'Chào buổi sáng'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In vi, this message translates to:
  /// **'Chào buổi chiều'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In vi, this message translates to:
  /// **'Chào buổi tối'**
  String get homeGreetingEvening;

  /// No description provided for @homeRemainingCalories.
  ///
  /// In vi, this message translates to:
  /// **'Còn lại'**
  String get homeRemainingCalories;

  /// No description provided for @homeOverCalories.
  ///
  /// In vi, this message translates to:
  /// **'Vượt mục tiêu'**
  String get homeOverCalories;

  /// No description provided for @homeTargetLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu {kcal} kcal'**
  String homeTargetLabel(int kcal);

  /// No description provided for @homeMacrosTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chất dinh dưỡng đa lượng'**
  String get homeMacrosTitle;

  /// No description provided for @homeWaterTitle.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi nước uống'**
  String get homeWaterTitle;

  /// No description provided for @homeWaterPendingBadge.
  ///
  /// In vi, this message translates to:
  /// **'{count} chờ đồng bộ'**
  String homeWaterPendingBadge(int count);

  /// No description provided for @homeWaterAdd250.
  ///
  /// In vi, this message translates to:
  /// **'+250 ml'**
  String get homeWaterAdd250;

  /// No description provided for @homeWaterAdd500.
  ///
  /// In vi, this message translates to:
  /// **'+500 ml'**
  String get homeWaterAdd500;

  /// No description provided for @homeCacheNotice.
  ///
  /// In vi, this message translates to:
  /// **'Đang hiển thị dữ liệu lưu cục bộ'**
  String get homeCacheNotice;

  /// No description provided for @homeMealsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tóm tắt bữa ăn'**
  String get homeMealsTitle;

  /// No description provided for @mealBreakfast.
  ///
  /// In vi, this message translates to:
  /// **'Bữa sáng'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In vi, this message translates to:
  /// **'Bữa trưa'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In vi, this message translates to:
  /// **'Bữa tối'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In vi, this message translates to:
  /// **'Bữa phụ'**
  String get mealSnack;

  /// No description provided for @homeMealEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ghi nhận'**
  String get homeMealEmpty;

  /// No description provided for @homeQuickActionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác nhanh'**
  String get homeQuickActionsTitle;

  /// No description provided for @homeQuickScan.
  ///
  /// In vi, this message translates to:
  /// **'Quét món ăn'**
  String get homeQuickScan;

  /// No description provided for @homeQuickDiary.
  ///
  /// In vi, this message translates to:
  /// **'Xem nhật ký'**
  String get homeQuickDiary;

  /// No description provided for @homeMealCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} món'**
  String homeMealCount(int count);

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
