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
  /// **'Hệ thống dinh dưỡng thông minh Greenhouse'**
  String get homeSubtitle;

  /// No description provided for @homeCaloriesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Calories hôm nay'**
  String get homeCaloriesLabel;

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

  /// No description provided for @homeMacroFiber.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ'**
  String get homeMacroFiber;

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
  /// **'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 4B.'**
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

  /// No description provided for @onboardingStep4Label.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả'**
  String get onboardingStep4Label;

  /// No description provided for @onboardingStepInfoLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin'**
  String get onboardingStepInfoLabel;

  /// No description provided for @onboardingStepGoalLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu'**
  String get onboardingStepGoalLabel;

  /// No description provided for @onboardingStepActivityLabel.
  ///
  /// In vi, this message translates to:
  /// **'Vận động'**
  String get onboardingStepActivityLabel;

  /// No description provided for @onboardingLiveBmrLabel.
  ///
  /// In vi, this message translates to:
  /// **'BMR ước tính: {kcal} kcal/ngày'**
  String onboardingLiveBmrLabel(int kcal);

  /// No description provided for @onboardingSuggestButton.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất'**
  String get onboardingSuggestButton;

  /// No description provided for @onboardingWeeklySpeedLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ mỗi tuần'**
  String get onboardingWeeklySpeedLabel;

  /// No description provided for @onboardingTargetDateLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ngày mục tiêu'**
  String get onboardingTargetDateLabel;

  /// No description provided for @onboardingDatePresetWeeks.
  ///
  /// In vi, this message translates to:
  /// **'+{weeks} tuần'**
  String onboardingDatePresetWeeks(int weeks);

  /// No description provided for @onboardingPickDate.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get onboardingPickDate;

  /// No description provided for @onboardingMaintainHint.
  ///
  /// In vi, this message translates to:
  /// **'Ở chế độ duy trì, Mupy giữ lượng calo cân bằng quanh TDEE của bạn.'**
  String get onboardingMaintainHint;

  /// No description provided for @onboardingDeadlineSafeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lộ trình an toàn & bền vững'**
  String get onboardingDeadlineSafeTitle;

  /// No description provided for @onboardingDeadlineSafeBody.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ {rate} kg/tuần trong {weeks} tuần (mốc an toàn từ {minDate}).'**
  String onboardingDeadlineSafeBody(String rate, String weeks, String minDate);

  /// No description provided for @onboardingDeadlineWarningTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ khá nhanh'**
  String get onboardingDeadlineWarningTitle;

  /// No description provided for @onboardingDeadlineWarningBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang chọn {rate} kg/tuần (vượt ngưỡng khuyến nghị {maxRate} kg/tuần).'**
  String onboardingDeadlineWarningBody(String rate, String maxRate);

  /// No description provided for @onboardingDeadlineAcceptRisk.
  ///
  /// In vi, this message translates to:
  /// **'Tôi hiểu rủi ro và vẫn muốn tiếp tục tốc độ này'**
  String get onboardingDeadlineAcceptRisk;

  /// No description provided for @onboardingDeadlineDangerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thời hạn chưa an toàn'**
  String get onboardingDeadlineDangerTitle;

  /// No description provided for @onboardingDeadlineDangerBody.
  ///
  /// In vi, this message translates to:
  /// **'Chênh lệch {delta} kg cần tối thiểu {minWeeks} tuần (từ ngày {minDate}).'**
  String onboardingDeadlineDangerBody(
    String delta,
    int minWeeks,
    String minDate,
  );

  /// No description provided for @onboardingDeadlineChooseSafe.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày an toàn ({date})'**
  String onboardingDeadlineChooseSafe(String date);

  /// No description provided for @onboardingActivityPickTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoạt động chính của bạn'**
  String get onboardingActivityPickTitle;

  /// No description provided for @onboardingActivitySedentaryNote.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ ít vận động tính TDEE = BMR × 1.2 (nền tảng sinh hoạt hằng ngày).'**
  String get onboardingActivitySedentaryNote;

  /// No description provided for @onboardingSessionsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số buổi mỗi tuần'**
  String get onboardingSessionsLabel;

  /// No description provided for @onboardingMinutesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thời lượng mỗi buổi'**
  String get onboardingMinutesLabel;

  /// No description provided for @onboardingIntensityLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cường độ cảm nhận'**
  String get onboardingIntensityLabel;

  /// No description provided for @onboardingIntensityLight.
  ///
  /// In vi, this message translates to:
  /// **'Nhẹ · Sảng khoái (0.75×)'**
  String get onboardingIntensityLight;

  /// No description provided for @onboardingIntensityModerate.
  ///
  /// In vi, this message translates to:
  /// **'Vừa · Hơi mệt nhưng ổn (1.0×)'**
  String get onboardingIntensityModerate;

  /// No description provided for @onboardingIntensityHard.
  ///
  /// In vi, this message translates to:
  /// **'Nặng · Cần nghỉ ngơi (1.3×)'**
  String get onboardingIntensityHard;

  /// No description provided for @onboardingIntensityIntense.
  ///
  /// In vi, this message translates to:
  /// **'Rất nặng · Kiệt sức (1.6×)'**
  String get onboardingIntensityIntense;

  /// No description provided for @onboardingTdeePreviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'TDEE ước tính trực tiếp'**
  String get onboardingTdeePreviewTitle;

  /// No description provided for @onboardingTdeeWeeklyHours.
  ///
  /// In vi, this message translates to:
  /// **'{hours} giờ/tuần · {level}'**
  String onboardingTdeeWeeklyHours(String hours, String level);

  /// No description provided for @onboardingTdeeEeeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu hao luyện tập (EEE)'**
  String get onboardingTdeeEeeLabel;

  /// No description provided for @onboardingTdeeBaselineLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nền sinh hoạt (BMR × 1.2)'**
  String get onboardingTdeeBaselineLabel;

  /// No description provided for @onboardingBmrTooltip.
  ///
  /// In vi, this message translates to:
  /// **'BMR (Basal Metabolic Rate) là lượng calo cơ thể cần để duy trì sự sống khi nghỉ ngơi hoàn toàn.'**
  String get onboardingBmrTooltip;

  /// No description provided for @onboardingTdeeTooltip.
  ///
  /// In vi, this message translates to:
  /// **'TDEE (Total Daily Energy Expenditure) là tổng calo tiêu hao thực tế mỗi ngày gồm BMR × 1.2 + năng lượng tập luyện (MET).'**
  String get onboardingTdeeTooltip;

  /// No description provided for @onboardingWeeklyRateRow.
  ///
  /// In vi, this message translates to:
  /// **'Tốc độ mục tiêu'**
  String get onboardingWeeklyRateRow;

  /// No description provided for @onboardingFastGoalTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ý: Mục tiêu hơi nhanh'**
  String get onboardingFastGoalTitle;

  /// No description provided for @onboardingFastGoalBody.
  ///
  /// In vi, this message translates to:
  /// **'Mupy đã giữ mức sàn an toàn để bảo vệ sức khỏe và trao đổi chất.'**
  String get onboardingFastGoalBody;

  /// No description provided for @actWalking.
  ///
  /// In vi, this message translates to:
  /// **'Đi bộ'**
  String get actWalking;

  /// No description provided for @actGym.
  ///
  /// In vi, this message translates to:
  /// **'Gym / Tạ'**
  String get actGym;

  /// No description provided for @actRunning.
  ///
  /// In vi, this message translates to:
  /// **'Chạy bộ'**
  String get actRunning;

  /// No description provided for @actCycling.
  ///
  /// In vi, this message translates to:
  /// **'Đạp xe'**
  String get actCycling;

  /// No description provided for @actSwimming.
  ///
  /// In vi, this message translates to:
  /// **'Bơi lội'**
  String get actSwimming;

  /// No description provided for @actYoga.
  ///
  /// In vi, this message translates to:
  /// **'Yoga'**
  String get actYoga;

  /// No description provided for @actSports.
  ///
  /// In vi, this message translates to:
  /// **'Thể thao'**
  String get actSports;

  /// No description provided for @actMartialArts.
  ///
  /// In vi, this message translates to:
  /// **'Võ thuật'**
  String get actMartialArts;

  /// No description provided for @actHomeWorkout.
  ///
  /// In vi, this message translates to:
  /// **'Tập tại nhà'**
  String get actHomeWorkout;

  /// No description provided for @actOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get actOther;

  /// No description provided for @actSedentary.
  ///
  /// In vi, this message translates to:
  /// **'Ít vận động'**
  String get actSedentary;

  /// No description provided for @onboardingSubActivityLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chọn môn cụ thể'**
  String get onboardingSubActivityLabel;

  /// No description provided for @subFootball.
  ///
  /// In vi, this message translates to:
  /// **'Bóng đá'**
  String get subFootball;

  /// No description provided for @subBasketball.
  ///
  /// In vi, this message translates to:
  /// **'Bóng rổ'**
  String get subBasketball;

  /// No description provided for @subBadminton.
  ///
  /// In vi, this message translates to:
  /// **'Cầu lông'**
  String get subBadminton;

  /// No description provided for @subPickleball.
  ///
  /// In vi, this message translates to:
  /// **'Pickleball'**
  String get subPickleball;

  /// No description provided for @subVolleyball.
  ///
  /// In vi, this message translates to:
  /// **'Bóng chuyền'**
  String get subVolleyball;

  /// No description provided for @subTableTennis.
  ///
  /// In vi, this message translates to:
  /// **'Bóng bàn'**
  String get subTableTennis;

  /// No description provided for @subBoxing.
  ///
  /// In vi, this message translates to:
  /// **'Boxing'**
  String get subBoxing;

  /// No description provided for @subMuayThai.
  ///
  /// In vi, this message translates to:
  /// **'Muay Thai'**
  String get subMuayThai;

  /// No description provided for @subJudo.
  ///
  /// In vi, this message translates to:
  /// **'Judo'**
  String get subJudo;

  /// No description provided for @subTaekwondo.
  ///
  /// In vi, this message translates to:
  /// **'Taekwondo'**
  String get subTaekwondo;

  /// No description provided for @subJiuJitsu.
  ///
  /// In vi, this message translates to:
  /// **'Jiu-Jitsu'**
  String get subJiuJitsu;

  /// No description provided for @ghStageSeed.
  ///
  /// In vi, this message translates to:
  /// **'Hạt mầm'**
  String get ghStageSeed;

  /// No description provided for @ghStageSprout.
  ///
  /// In vi, this message translates to:
  /// **'Chồi non'**
  String get ghStageSprout;

  /// No description provided for @ghStageLush.
  ///
  /// In vi, this message translates to:
  /// **'Tán xanh'**
  String get ghStageLush;

  /// No description provided for @ghStageBloom.
  ///
  /// In vi, this message translates to:
  /// **'Trổ hoa'**
  String get ghStageBloom;

  /// No description provided for @ghStageSanctuary.
  ///
  /// In vi, this message translates to:
  /// **'Cổ thụ'**
  String get ghStageSanctuary;

  /// No description provided for @ghBalanceLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cân bằng {percent}%'**
  String ghBalanceLabel(int percent);

  /// No description provided for @ghConsumedLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đã nạp {kcal} kcal'**
  String ghConsumedLabel(int kcal);

  /// No description provided for @ghInsightBalanced.
  ///
  /// In vi, this message translates to:
  /// **'Nhà kính của bạn đang cân bằng tốt. Giữ vững nhịp protein và chất xơ hôm nay nhé.'**
  String get ghInsightBalanced;

  /// No description provided for @ghInsightProteinGap.
  ///
  /// In vi, this message translates to:
  /// **'Còn thiếu {grams} g protein hôm nay — thử bổ sung ức gà, trứng hoặc sữa chua Hy Lạp.'**
  String ghInsightProteinGap(int grams);

  /// No description provided for @ghInsightFiberGap.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ hôm nay còn thiếu {grams} g — thêm rau xanh, yến mạch hoặc trái cây nguyên vỏ.'**
  String ghInsightFiberGap(int grams);

  /// No description provided for @ghInsightOver.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay đã vượt {kcal} kcal so với mục tiêu. Ưu tiên bữa nhẹ và đi bộ thư giãn nhé.'**
  String ghInsightOver(int kcal);

  /// No description provided for @gardenSanctuaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhà kính Mupy'**
  String get gardenSanctuaryTitle;

  /// No description provided for @gardenSanctuarySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Duy trì chuỗi ghi nhận bữa ăn, protein & chất xơ để mở khóa 5 cấp sinh trưởng.'**
  String get gardenSanctuarySubtitle;

  /// No description provided for @gardenStreakDays.
  ///
  /// In vi, this message translates to:
  /// **'{days} ngày streak'**
  String gardenStreakDays(int days);

  /// No description provided for @gardenLevelBadge.
  ///
  /// In vi, this message translates to:
  /// **'Cấp {stage}/5 · {xp} XP'**
  String gardenLevelBadge(int stage, int xp);

  /// No description provided for @gardenXpProgressLabel.
  ///
  /// In vi, this message translates to:
  /// **'{current} / {next} XP tới cấp tiếp theo'**
  String gardenXpProgressLabel(int current, int next);

  /// No description provided for @gardenMaxStageLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đã đạt đỉnh Cổ thụ Nhà kính ({xp} XP)'**
  String gardenMaxStageLabel(int xp);

  /// No description provided for @gardenTapHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm vào cây để tiếp năng lượng ánh sáng'**
  String get gardenTapHint;

  /// No description provided for @gardenTapCheer.
  ///
  /// In vi, this message translates to:
  /// **'Nhà kính đang rạng rỡ! Tiếp tục giữ vững dinh dưỡng hôm nay nhé.'**
  String get gardenTapCheer;

  /// No description provided for @gardenLevelPreviewLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xem thử 5 giai đoạn sinh trưởng (sẵn sàng cắm Rive .riv ở Phase 5A)'**
  String get gardenLevelPreviewLabel;

  /// No description provided for @gardenBiomeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chủ đề & Loài cây'**
  String get gardenBiomeTitle;

  /// No description provided for @gardenBiomeClassic.
  ///
  /// In vi, this message translates to:
  /// **'Nhà kính Cổ điển'**
  String get gardenBiomeClassic;

  /// No description provided for @gardenBiomeClassicSub.
  ///
  /// In vi, this message translates to:
  /// **'Miễn phí · 5 giai đoạn'**
  String get gardenBiomeClassicSub;

  /// No description provided for @gardenBiomeZenBonsai.
  ///
  /// In vi, this message translates to:
  /// **'Bonsai Thiền Nhật'**
  String get gardenBiomeZenBonsai;

  /// No description provided for @gardenBiomeZenBonsaiSub.
  ///
  /// In vi, this message translates to:
  /// **'Premium · Độc quyền'**
  String get gardenBiomeZenBonsaiSub;

  /// No description provided for @gardenBiomeTropicalOrchid.
  ///
  /// In vi, this message translates to:
  /// **'Lan Rừng Nhiệt Đới'**
  String get gardenBiomeTropicalOrchid;

  /// No description provided for @gardenBiomeTropicalOrchidSub.
  ///
  /// In vi, this message translates to:
  /// **'Premium · Độc quyền'**
  String get gardenBiomeTropicalOrchidSub;

  /// No description provided for @gardenMilestoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cột mốc nhận thưởng XP'**
  String get gardenMilestoneTitle;

  /// No description provided for @gardenClaimXp.
  ///
  /// In vi, this message translates to:
  /// **'Nhận +{xp} XP'**
  String gardenClaimXp(int xp);

  /// No description provided for @gardenClaimed.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get gardenClaimed;

  /// No description provided for @gardenLocked.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở khóa'**
  String get gardenLocked;

  /// No description provided for @gardenMilestoneFirstLog.
  ///
  /// In vi, this message translates to:
  /// **'Ghi nhận bữa ăn đầu tiên'**
  String get gardenMilestoneFirstLog;

  /// No description provided for @gardenMilestoneStreak3.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi 3 ngày liên tiếp'**
  String get gardenMilestoneStreak3;

  /// No description provided for @gardenMilestoneStreak7.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi 7 ngày bền bỉ'**
  String get gardenMilestoneStreak7;

  /// No description provided for @gardenMilestoneBalance3.
  ///
  /// In vi, this message translates to:
  /// **'3 ngày đạt Protein / Chất xơ'**
  String get gardenMilestoneBalance3;

  /// No description provided for @gardenMilestoneBalanceProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đã đạt {days}/3 ngày cân bằng dinh dưỡng'**
  String gardenMilestoneBalanceProgress(int days);

  /// No description provided for @gardenClaimCelebration.
  ///
  /// In vi, this message translates to:
  /// **'+{xp} XP! Cây của bạn đang vươn mình tới Cấp {stage}.'**
  String gardenClaimCelebration(int xp, int stage);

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

  /// No description provided for @homeUpgradePill.
  ///
  /// In vi, this message translates to:
  /// **'PRO'**
  String get homeUpgradePill;

  /// No description provided for @microTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ & Thành phần vi lượng'**
  String get microTitle;

  /// No description provided for @microFiberLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ hôm nay'**
  String get microFiberLabel;

  /// No description provided for @microFiberGoal.
  ///
  /// In vi, this message translates to:
  /// **'{value} / {goal} g'**
  String microFiberGoal(String value, int goal);

  /// No description provided for @microTabVitamins.
  ///
  /// In vi, this message translates to:
  /// **'5 Vitamin'**
  String get microTabVitamins;

  /// No description provided for @microTabMinerals.
  ///
  /// In vi, this message translates to:
  /// **'6 Khoáng chất'**
  String get microTabMinerals;

  /// No description provided for @microPremiumLockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa 11 Thành phần vi lượng'**
  String get microPremiumLockedTitle;

  /// No description provided for @microPremiumLockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi Vitamin A, C, D, E, B12 cùng Canxi, Sắt, Magie, Kali, Kẽm, Phốt pho tổng hợp từ cả AI Scan lẫn CSDL dinh dưỡng.'**
  String get microPremiumLockedBody;

  /// No description provided for @microUnlockCta.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa Premium'**
  String get microUnlockCta;

  /// No description provided for @microSourceBadge.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn: {sources} ({covered}/{total} món)'**
  String microSourceBadge(String sources, int covered, int total);

  /// No description provided for @microDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Giá trị vi lượng mang tính tham khảo, không thay thế tư vấn y tế.'**
  String get microDisclaimer;

  /// No description provided for @microEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dữ liệu vi lượng cho ngày này.'**
  String get microEmpty;

  /// No description provided for @paywallTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mupy Premium'**
  String get paywallTitle;

  /// No description provided for @paywallSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa toàn bộ trí tuệ dinh dưỡng, 11 vi chất và Khu vườn độc quyền.'**
  String get paywallSubtitle;

  /// No description provided for @paywallBadgeRecommended.
  ///
  /// In vi, this message translates to:
  /// **'Tiết kiệm nhất'**
  String get paywallBadgeRecommended;

  /// No description provided for @paywallPlanAnnual.
  ///
  /// In vi, this message translates to:
  /// **'Gói Năm'**
  String get paywallPlanAnnual;

  /// No description provided for @paywallPlanMonthly.
  ///
  /// In vi, this message translates to:
  /// **'Gói Tháng'**
  String get paywallPlanMonthly;

  /// No description provided for @paywallPlanLifetime.
  ///
  /// In vi, this message translates to:
  /// **'Trọn đời'**
  String get paywallPlanLifetime;

  /// No description provided for @paywallPeriodAnnual.
  ///
  /// In vi, this message translates to:
  /// **'/ năm · linh hoạt nhất'**
  String get paywallPeriodAnnual;

  /// No description provided for @paywallPeriodMonthly.
  ///
  /// In vi, this message translates to:
  /// **'/ tháng'**
  String get paywallPeriodMonthly;

  /// No description provided for @paywallPeriodLifetime.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán một lần'**
  String get paywallPeriodLifetime;

  /// No description provided for @paywallBenefitScansTitle.
  ///
  /// In vi, this message translates to:
  /// **'300 lượt AI Food Scan / tháng'**
  String get paywallBenefitScansTitle;

  /// No description provided for @paywallBenefitScansSub.
  ///
  /// In vi, this message translates to:
  /// **'Bản Free giới hạn 5 lượt quét mỗi ngày.'**
  String get paywallBenefitScansSub;

  /// No description provided for @paywallBenefitRecipesTitle.
  ///
  /// In vi, this message translates to:
  /// **'30 lượt AI Công thức / tháng'**
  String get paywallBenefitRecipesTitle;

  /// No description provided for @paywallBenefitRecipesSub.
  ///
  /// In vi, this message translates to:
  /// **'Sáng tạo và tối ưu thực đơn cá nhân hóa.'**
  String get paywallBenefitRecipesSub;

  /// No description provided for @paywallBenefitMicroTitle.
  ///
  /// In vi, this message translates to:
  /// **'11 Thành phần vi lượng đầy đủ'**
  String get paywallBenefitMicroTitle;

  /// No description provided for @paywallBenefitMicroSub.
  ///
  /// In vi, this message translates to:
  /// **'Tổng hợp cả AI Scan và CSDL USDA / VN.'**
  String get paywallBenefitMicroSub;

  /// No description provided for @paywallBenefitGardenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chủ đề Khu vườn độc quyền'**
  String get paywallBenefitGardenTitle;

  /// No description provided for @paywallBenefitGardenSub.
  ///
  /// In vi, this message translates to:
  /// **'Bonsai Thiền Nhật & Lan Rừng Nhiệt Đới.'**
  String get paywallBenefitGardenSub;

  /// No description provided for @paywallBenefitCoachTitle.
  ///
  /// In vi, this message translates to:
  /// **'AI Coach & Biểu đồ 90 ngày'**
  String get paywallBenefitCoachTitle;

  /// No description provided for @paywallBenefitCoachSub.
  ///
  /// In vi, this message translates to:
  /// **'Phân tích xu hướng dài hạn không quảng cáo.'**
  String get paywallBenefitCoachSub;

  /// No description provided for @paywallCtaSubscribe.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký Mupy Premium'**
  String get paywallCtaSubscribe;

  /// No description provided for @paywallCtaManage.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý gói hiện tại'**
  String get paywallCtaManage;

  /// No description provided for @paywallCtaRestore.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục giao dịch'**
  String get paywallCtaRestore;

  /// No description provided for @paywallActiveBanner.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang là thành viên Mupy Premium ({plan}).'**
  String paywallActiveBanner(String plan);

  /// No description provided for @paywallUnknownGuardBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đang tạm khóa nút mua để tránh mua trùng vì chưa xác minh được trạng thái gói.'**
  String get paywallUnknownGuardBanner;

  /// No description provided for @paywallPurchaseSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Chào mừng bạn đến với Mupy Premium!'**
  String get paywallPurchaseSuccess;

  /// No description provided for @paywallRestoreSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục quyền lợi Premium của bạn.'**
  String get paywallRestoreSuccess;

  /// No description provided for @paywallRestoreNone.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy gói Premium còn hiệu lực.'**
  String get paywallRestoreNone;

  /// No description provided for @paywallPurchaseFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể hoàn tất giao dịch. Vui lòng thử lại sau.'**
  String get paywallPurchaseFailed;

  /// No description provided for @paywallLegalNote.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán do cửa hàng ứng dụng xử lý. Bạn có thể hủy gia hạn bất cứ lúc nào trong phần Cài đặt tài khoản.'**
  String get paywallLegalNote;

  /// No description provided for @profilePlanTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ & Hạn mức AI'**
  String get profilePlanTitle;

  /// No description provided for @profilePlanFree.
  ///
  /// In vi, this message translates to:
  /// **'Miễn phí'**
  String get profilePlanFree;

  /// No description provided for @profilePlanPremium.
  ///
  /// In vi, this message translates to:
  /// **'Premium'**
  String get profilePlanPremium;

  /// No description provided for @profileQuotaScan.
  ///
  /// In vi, this message translates to:
  /// **'AI Food Scan'**
  String get profileQuotaScan;

  /// No description provided for @profileQuotaRecipe.
  ///
  /// In vi, this message translates to:
  /// **'AI Công thức'**
  String get profileQuotaRecipe;

  /// No description provided for @profileQuotaRemaining.
  ///
  /// In vi, this message translates to:
  /// **'Còn {remaining}/{limit}'**
  String profileQuotaRemaining(int remaining, int limit);

  /// No description provided for @profileComparePlansCta.
  ///
  /// In vi, this message translates to:
  /// **'So sánh & nâng cấp gói'**
  String get profileComparePlansCta;

  /// No description provided for @profileManagePlanCta.
  ///
  /// In vi, this message translates to:
  /// **'Xem quyền lợi Premium'**
  String get profileManagePlanCta;

  /// No description provided for @profileGoalsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu dinh dưỡng hiện tại'**
  String get profileGoalsTitle;

  /// No description provided for @profilePreferencesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn ứng dụng'**
  String get profilePreferencesTitle;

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

  /// No description provided for @microFiberShort.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ'**
  String get microFiberShort;

  /// No description provided for @diaryCalendarTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Mở lịch tháng'**
  String get diaryCalendarTooltip;

  /// No description provided for @diaryCalendarUnder.
  ///
  /// In vi, this message translates to:
  /// **'Dưới mục tiêu'**
  String get diaryCalendarUnder;

  /// No description provided for @diaryCalendarOnTarget.
  ///
  /// In vi, this message translates to:
  /// **'Đạt mục tiêu'**
  String get diaryCalendarOnTarget;

  /// No description provided for @diaryCalendarOver.
  ///
  /// In vi, this message translates to:
  /// **'Vượt mục tiêu'**
  String get diaryCalendarOver;

  /// No description provided for @diaryOfflinePendingBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ đồng bộ {count} thao tác nhật ký khi có mạng.'**
  String diaryOfflinePendingBanner(int count);

  /// No description provided for @diarySyncNow.
  ///
  /// In vi, this message translates to:
  /// **'Đồng bộ ngay'**
  String get diarySyncNow;

  /// No description provided for @diaryScanCta.
  ///
  /// In vi, this message translates to:
  /// **'Quét món ăn bằng AI'**
  String get diaryScanCta;

  /// No description provided for @diaryAddSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào {meal}'**
  String diaryAddSheetTitle(String meal);

  /// No description provided for @diaryTabSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm món'**
  String get diaryTabSearch;

  /// No description provided for @diaryTabManual.
  ///
  /// In vi, this message translates to:
  /// **'Nhập thủ công'**
  String get diaryTabManual;

  /// No description provided for @diarySearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm món Việt, USDA hoặc thực phẩm...'**
  String get diarySearchHint;

  /// No description provided for @diarySearchEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy món ăn phù hợp.'**
  String get diarySearchEmpty;

  /// No description provided for @diarySearchFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể tìm kiếm món ăn. Vui lòng thử lại.'**
  String get diarySearchFailed;

  /// No description provided for @diaryChangeFood.
  ///
  /// In vi, this message translates to:
  /// **'Đổi món'**
  String get diaryChangeFood;

  /// No description provided for @diaryPortionGramsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Khẩu phần'**
  String get diaryPortionGramsLabel;

  /// No description provided for @diaryServingsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số khẩu phần'**
  String get diaryServingsLabel;

  /// No description provided for @diaryNoteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú (tùy chọn)'**
  String get diaryNoteLabel;

  /// No description provided for @diaryEstimatedTotal.
  ///
  /// In vi, this message translates to:
  /// **'Ước tính: {kcal} kcal'**
  String diaryEstimatedTotal(int kcal);

  /// No description provided for @diaryAddConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào nhật ký'**
  String get diaryAddConfirm;

  /// No description provided for @diaryFoodNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên món ăn'**
  String get diaryFoodNameLabel;

  /// No description provided for @diaryCalPer100gLabel.
  ///
  /// In vi, this message translates to:
  /// **'Calo / 100g'**
  String get diaryCalPer100gLabel;

  /// No description provided for @diaryFiberPer100gLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chất xơ / 100g'**
  String get diaryFiberPer100gLabel;

  /// No description provided for @diaryMissingFoodName.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập tên món ăn.'**
  String get diaryMissingFoodName;

  /// No description provided for @diaryInvalidGrams.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập khẩu phần lớn hơn 0.'**
  String get diaryInvalidGrams;

  /// No description provided for @diaryInvalidCalories.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập calories hợp lệ (>= 0).'**
  String get diaryInvalidCalories;

  /// No description provided for @diaryInvalidMacros.
  ///
  /// In vi, this message translates to:
  /// **'Các chỉ số macro/chất xơ phải >= 0.'**
  String get diaryInvalidMacros;

  /// No description provided for @diarySaveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu thay đổi. Vui lòng thử lại.'**
  String get diarySaveFailed;

  /// No description provided for @diaryAddedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm món ăn vào nhật ký.'**
  String get diaryAddedSuccess;

  /// No description provided for @diaryUpdatedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật món ăn.'**
  String get diaryUpdatedSuccess;

  /// No description provided for @diaryDeletedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa món ăn khỏi nhật ký.'**
  String get diaryDeletedSuccess;

  /// No description provided for @diaryQueuedOfflineNotice.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối — đã lưu hàng đợi ngoại tuyến để đồng bộ sau.'**
  String get diaryQueuedOfflineNotice;

  /// No description provided for @diaryEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa món ăn'**
  String get diaryEditTitle;

  /// No description provided for @diaryEditSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get diaryEditSave;

  /// No description provided for @diaryMealLabel.
  ///
  /// In vi, this message translates to:
  /// **'Bữa ăn'**
  String get diaryMealLabel;

  /// No description provided for @diaryDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa món ăn này?'**
  String get diaryDeleteTitle;

  /// No description provided for @diaryDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc muốn xóa \"{name}\" khỏi nhật ký?'**
  String diaryDeleteBody(String name);

  /// No description provided for @diaryDeleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get diaryDeleteConfirm;

  /// No description provided for @diaryFoodUnit.
  ///
  /// In vi, this message translates to:
  /// **'Món ăn'**
  String get diaryFoodUnit;

  /// No description provided for @diaryMicroLockedHint.
  ///
  /// In vi, this message translates to:
  /// **'11 Vitamin & Khoáng chất dành riêng cho Mupy Premium.'**
  String get diaryMicroLockedHint;

  /// No description provided for @scanCameraAction.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ảnh'**
  String get scanCameraAction;

  /// No description provided for @scanGalleryAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh (1–5)'**
  String get scanGalleryAction;

  /// No description provided for @scanViewfinderPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Chụp hoặc chọn tối đa 5 ảnh món ăn'**
  String get scanViewfinderPrompt;

  /// No description provided for @scanReadyCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã sẵn sàng {count} ảnh để quét AI'**
  String scanReadyCount(int count);

  /// No description provided for @scanAnalyzingTitle.
  ///
  /// In vi, this message translates to:
  /// **'AI đang phân tích món ăn...'**
  String get scanAnalyzingTitle;

  /// No description provided for @scanAnalyzingProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải & nhận diện ({percent}%)'**
  String scanAnalyzingProgress(int percent);

  /// No description provided for @scanHonestEstimateNote.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả từ ảnh 2D chỉ là ước tính tham khảo — bạn có thể chỉnh khẩu phần trước khi lưu.'**
  String get scanHonestEstimateNote;

  /// No description provided for @scanQueueTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hàng chờ ({count}/{max} ảnh)'**
  String scanQueueTitle(int count, int max);

  /// No description provided for @scanClearQueue.
  ///
  /// In vi, this message translates to:
  /// **'Xóa hết'**
  String get scanClearQueue;

  /// No description provided for @scanSubmitEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh để bắt đầu quét'**
  String get scanSubmitEmpty;

  /// No description provided for @scanSubmitCount.
  ///
  /// In vi, this message translates to:
  /// **'Quét {count} ảnh bằng AI'**
  String scanSubmitCount(int count);

  /// No description provided for @scanResultsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả AI'**
  String get scanResultsTitle;

  /// No description provided for @scanSavedBadge.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get scanSavedBadge;

  /// No description provided for @scanConfidenceBadge.
  ///
  /// In vi, this message translates to:
  /// **'Độ tin cậy {percent}%'**
  String scanConfidenceBadge(int percent);

  /// No description provided for @scanLowConfidenceNotice.
  ///
  /// In vi, this message translates to:
  /// **'Độ tin cậy thấp — vui lòng kiểm tra tên món và khẩu phần trước khi lưu.'**
  String get scanLowConfidenceNotice;

  /// No description provided for @scanAdjustPortionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh khẩu phần & bữa ăn'**
  String get scanAdjustPortionTitle;

  /// No description provided for @scanMicronutrientsTitle.
  ///
  /// In vi, this message translates to:
  /// **'11 Thành phần vi lượng (ước tính)'**
  String get scanMicronutrientsTitle;

  /// No description provided for @scanIngredientsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thành phần nhận diện'**
  String get scanIngredientsTitle;

  /// No description provided for @scanItemFailedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xử lý ảnh này'**
  String get scanItemFailedTitle;

  /// No description provided for @scanRetryItem.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại ảnh này'**
  String get scanRetryItem;

  /// No description provided for @scanErrNotRecognized.
  ///
  /// In vi, this message translates to:
  /// **'Không nhận diện được món ăn rõ ràng trong ảnh.'**
  String get scanErrNotRecognized;

  /// No description provided for @scanErrUpload.
  ///
  /// In vi, this message translates to:
  /// **'Định dạng ảnh không hợp lệ hoặc tệp rỗng.'**
  String get scanErrUpload;

  /// No description provided for @scanErrIncomplete.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu dinh dưỡng trả về chưa đầy đủ. Vui lòng thử ảnh khác.'**
  String get scanErrIncomplete;

  /// No description provided for @scanErrGeneric.
  ///
  /// In vi, this message translates to:
  /// **'AI chưa thể xử lý yêu cầu. Vui lòng thử lại.'**
  String get scanErrGeneric;

  /// No description provided for @scanErrPermission.
  ///
  /// In vi, this message translates to:
  /// **'Hãy cấp quyền Camera hoặc Thư viện ảnh trong Cài đặt thiết bị.'**
  String get scanErrPermission;

  /// No description provided for @scanErrFileTooLarge.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh vượt quá giới hạn 10 MB. Vui lòng chọn ảnh nhẹ hơn.'**
  String get scanErrFileTooLarge;

  /// No description provided for @scanDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa kết quả này?'**
  String get scanDeleteTitle;

  /// No description provided for @scanDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc muốn bỏ kết quả này khỏi danh sách? Lượt quét đã dùng sẽ không được hoàn lại.'**
  String get scanDeleteBody;

  /// No description provided for @scanNoResultsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Không còn kết quả nào'**
  String get scanNoResultsLeft;

  /// No description provided for @scanNoRefundNote.
  ///
  /// In vi, this message translates to:
  /// **'Các lượt quét đã dùng sẽ không được hoàn lại.'**
  String get scanNoRefundNote;

  /// No description provided for @scanChooseNewPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh mới'**
  String get scanChooseNewPhotos;

  /// No description provided for @scanSaveAllCount.
  ///
  /// In vi, this message translates to:
  /// **'Lưu tất cả ({count})'**
  String scanSaveAllCount(int count);

  /// No description provided for @scanAllSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu hết kết quả'**
  String get scanAllSaved;

  /// No description provided for @scanPartialSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu {saved} món; {failed} món bị lỗi và vẫn chưa lưu.'**
  String scanPartialSaveError(int saved, int failed);

  /// No description provided for @scanSaveSuccessTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu vào nhật ký'**
  String get scanSaveSuccessTitle;

  /// No description provided for @scanSaveSuccessBody.
  ///
  /// In vi, this message translates to:
  /// **'{count} món ăn đã được thêm vào Nhật ký và cập nhật Dashboard.'**
  String scanSaveSuccessBody(int count);

  /// No description provided for @scanStayHere.
  ///
  /// In vi, this message translates to:
  /// **'Ở lại'**
  String get scanStayHere;

  /// No description provided for @scanGoToDiary.
  ///
  /// In vi, this message translates to:
  /// **'Về nhật ký'**
  String get scanGoToDiary;

  /// No description provided for @recipesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Công thức'**
  String get recipesTitle;

  /// No description provided for @recipesCreateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo công thức mới'**
  String get recipesCreateTitle;

  /// No description provided for @recipesSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm công thức đã lưu...'**
  String get recipesSearchHint;

  /// No description provided for @recipesFilterAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get recipesFilterAll;

  /// No description provided for @recipesFilterPinned.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghim'**
  String get recipesFilterPinned;

  /// No description provided for @recipesAddCollectionChip.
  ///
  /// In vi, this message translates to:
  /// **'+ Bộ sưu tập'**
  String get recipesAddCollectionChip;

  /// No description provided for @recipesNewCollectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bộ sưu tập mới'**
  String get recipesNewCollectionTitle;

  /// No description provided for @recipesCollectionHint.
  ///
  /// In vi, this message translates to:
  /// **'VD: Eat Clean, Bữa sáng nhanh...'**
  String get recipesCollectionHint;

  /// No description provided for @recipesCreateCollectionCta.
  ///
  /// In vi, this message translates to:
  /// **'Tạo'**
  String get recipesCreateCollectionCta;

  /// No description provided for @recipesEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có công thức nào'**
  String get recipesEmptyTitle;

  /// No description provided for @recipesEmptySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo công thức từ tên món, đường dẫn YouTube/TikTok/web hoặc tự nhập để ghi nhật ký 1 chạm.'**
  String get recipesEmptySubtitle;

  /// No description provided for @recipesModeAiName.
  ///
  /// In vi, this message translates to:
  /// **'AI theo tên'**
  String get recipesModeAiName;

  /// No description provided for @recipesModeAiUrl.
  ///
  /// In vi, this message translates to:
  /// **'AI từ URL'**
  String get recipesModeAiUrl;

  /// No description provided for @recipesModeManual.
  ///
  /// In vi, this message translates to:
  /// **'Tự nhập'**
  String get recipesModeManual;

  /// No description provided for @recipesDishNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên món ăn'**
  String get recipesDishNameLabel;

  /// No description provided for @recipesDishNameHint.
  ///
  /// In vi, this message translates to:
  /// **'VD: Bún chả Hà Nội eat clean'**
  String get recipesDishNameHint;

  /// No description provided for @recipesUrlLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đường dẫn công thức / YouTube / TikTok'**
  String get recipesUrlLabel;

  /// No description provided for @recipesGenerateCta.
  ///
  /// In vi, this message translates to:
  /// **'Tạo bằng AI'**
  String get recipesGenerateCta;

  /// No description provided for @recipesInputRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập tên món hoặc đường dẫn.'**
  String get recipesInputRequired;

  /// No description provided for @recipesGenerateFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể tạo công thức lúc này. Vui lòng thử lại.'**
  String get recipesGenerateFailed;

  /// No description provided for @recipesAiDraftBadge.
  ///
  /// In vi, this message translates to:
  /// **'Bản nháp AI · Độ tin cậy {level}'**
  String recipesAiDraftBadge(String level);

  /// No description provided for @recipesCookTimeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian nấu'**
  String get recipesCookTimeLabel;

  /// No description provided for @recipesInstructionsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nguyên liệu & cách làm'**
  String get recipesInstructionsLabel;

  /// No description provided for @recipesSaveCta.
  ///
  /// In vi, this message translates to:
  /// **'Lưu công thức'**
  String get recipesSaveCta;

  /// No description provided for @recipesSavedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu công thức vào thư viện.'**
  String get recipesSavedSuccess;

  /// No description provided for @recipesValidationError.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập đủ tên món, nội dung, khẩu phần > 0 và calo >= 0.'**
  String get recipesValidationError;

  /// No description provided for @recipesPinTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Ghim công thức'**
  String get recipesPinTooltip;

  /// No description provided for @recipesUnpinTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ghim'**
  String get recipesUnpinTooltip;

  /// No description provided for @recipesQuickLog.
  ///
  /// In vi, this message translates to:
  /// **'Ghi nhật ký'**
  String get recipesQuickLog;

  /// No description provided for @recipesLoggedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghi nhận công thức vào Nhật ký và Dashboard.'**
  String get recipesLoggedSuccess;

  /// No description provided for @recipesTranslateCta.
  ///
  /// In vi, this message translates to:
  /// **'Dịch sang {lang}'**
  String recipesTranslateCta(String lang);

  /// No description provided for @recipesLocalizedReady.
  ///
  /// In vi, this message translates to:
  /// **'Đã nạp bản {lang}.'**
  String recipesLocalizedReady(String lang);

  /// No description provided for @recipesOptimizeCta.
  ///
  /// In vi, this message translates to:
  /// **'Tối ưu dinh dưỡng bằng AI'**
  String get recipesOptimizeCta;

  /// No description provided for @recipesOptimizeDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã đề xuất phiên bản tối ưu (~{kcal} kcal / phần).'**
  String recipesOptimizeDone(int kcal);

  /// No description provided for @recipesLogSectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ghi vào Nhật ký hôm nay'**
  String get recipesLogSectionTitle;

  /// No description provided for @insightsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phân tích dinh dưỡng'**
  String get insightsTitle;

  /// No description provided for @insightsShortTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phân tích'**
  String get insightsShortTitle;

  /// No description provided for @insightsRangeDays.
  ///
  /// In vi, this message translates to:
  /// **'{days} ngày'**
  String insightsRangeDays(int days);

  /// No description provided for @insightsPremiumLockTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa báo cáo {days} ngày'**
  String insightsPremiumLockTitle(int days);

  /// No description provided for @insightsPremiumLockBody.
  ///
  /// In vi, this message translates to:
  /// **'Gói Free xem xu hướng 7 ngày. Nâng cấp Mupy Premium để mở rộng 30 & 90 ngày, báo cáo tuần và độ phủ vi chất.'**
  String get insightsPremiumLockBody;

  /// No description provided for @insightsAvgCalories.
  ///
  /// In vi, this message translates to:
  /// **'TB Calo / ngày'**
  String get insightsAvgCalories;

  /// No description provided for @insightsGoalHitRate.
  ///
  /// In vi, this message translates to:
  /// **'Ngày đạt mục tiêu'**
  String get insightsGoalHitRate;

  /// No description provided for @insightsCaloriesChartTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xu hướng Calories'**
  String get insightsCaloriesChartTitle;

  /// No description provided for @insightsCaloriesChartQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Mức nạp năng lượng có bám sát đường mục tiêu mỗi ngày không?'**
  String get insightsCaloriesChartQuestion;

  /// No description provided for @insightsMacroChartTitle.
  ///
  /// In vi, this message translates to:
  /// **'Biến động Macro (g)'**
  String get insightsMacroChartTitle;

  /// No description provided for @insightsWeeklyReportTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tổng kết tuần (Premium)'**
  String get insightsWeeklyReportTitle;

  /// No description provided for @insightsMicroCoverage.
  ///
  /// In vi, this message translates to:
  /// **'Độ phủ vi chất {percent}%'**
  String insightsMicroCoverage(int percent);

  /// No description provided for @coachTitle.
  ///
  /// In vi, this message translates to:
  /// **'AI Coach'**
  String get coachTitle;

  /// No description provided for @coachOpenCta.
  ///
  /// In vi, this message translates to:
  /// **'Hỏi AI Nutrition Coach'**
  String get coachOpenCta;

  /// No description provided for @coachGateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trợ lý Dinh dưỡng Cá nhân hóa'**
  String get coachGateTitle;

  /// No description provided for @coachGateBody.
  ///
  /// In vi, this message translates to:
  /// **'Trò chuyện nhiều lượt dựa trên nhật ký, dị ứng và mục tiêu của bạn kèm gợi ý bữa tiếp theo an toàn.'**
  String get coachGateBody;

  /// No description provided for @coachSafetyNotice.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý dinh dưỡng mang tính tham khảo — không thay thế chẩn đoán hoặc điều trị y khoa.'**
  String get coachSafetyNotice;

  /// No description provided for @coachStarterTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn muốn hỏi gì hôm nay?'**
  String get coachStarterTitle;

  /// No description provided for @coachStarterPrompt1.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý bữa tối giàu đạm'**
  String get coachStarterPrompt1;

  /// No description provided for @coachStarterPrompt2.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay tôi còn thiếu chất gì?'**
  String get coachStarterPrompt2;

  /// No description provided for @coachStarterPrompt3.
  ///
  /// In vi, this message translates to:
  /// **'Cân bằng calo phần còn lại'**
  String get coachStarterPrompt3;

  /// No description provided for @coachThinking.
  ///
  /// In vi, this message translates to:
  /// **'AI Coach đang phân tích nhật ký của bạn...'**
  String get coachThinking;

  /// No description provided for @coachInputHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập câu hỏi dinh dưỡng...'**
  String get coachInputHint;

  /// No description provided for @coachBusyError.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu trước đang xử lý. Vui lòng thử lại sau 1 giây.'**
  String get coachBusyError;

  /// No description provided for @coachMedicalDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ý an toàn: Nội dung liên quan sức khỏe/bệnh lý chỉ mang tính tham khảo. Hãy trao đổi trực tiếp với bác sĩ khi cần.'**
  String get coachMedicalDisclaimer;

  /// No description provided for @profilePreferencesSectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân hóa & Cài đặt'**
  String get profilePreferencesSectionTitle;

  /// No description provided for @profilePersonalizationTile.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân hóa & Dị ứng'**
  String get profilePersonalizationTile;

  /// No description provided for @profilePersonalizationSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Dị ứng, chế độ ăn, ẩm thực & tình trạng sức khỏe'**
  String get profilePersonalizationSubtitle;

  /// No description provided for @profileSettingsTile.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt & Bảo mật'**
  String get profileSettingsTile;

  /// No description provided for @profileSettingsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu, quyền riêng tư, phiên bản & xóa tài khoản'**
  String get profileSettingsSubtitle;

  /// No description provided for @profileExplore3dTile.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá món ăn 3D'**
  String get profileExplore3dTile;

  /// No description provided for @profileExplore3dSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoay mô hình dinh dưỡng trực quan 360°'**
  String get profileExplore3dSubtitle;

  /// No description provided for @prefsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân hóa & Dị ứng'**
  String get prefsTitle;

  /// No description provided for @prefsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mupy dùng thông tin này để cá nhân hóa gợi ý công thức và AI Coach.'**
  String get prefsSubtitle;

  /// No description provided for @prefsAllergiesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dị ứng thực phẩm'**
  String get prefsAllergiesTitle;

  /// No description provided for @prefsDietaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ ăn ưu tiên'**
  String get prefsDietaryTitle;

  /// No description provided for @prefsCuisinesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ẩm thực yêu thích'**
  String get prefsCuisinesTitle;

  /// No description provided for @prefsHealthTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tình trạng sức khỏe (tùy chọn)'**
  String get prefsHealthTitle;

  /// No description provided for @prefsAddCustom.
  ///
  /// In vi, this message translates to:
  /// **'Thêm'**
  String get prefsAddCustom;

  /// No description provided for @prefsCustomHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mục tùy chỉnh...'**
  String get prefsCustomHint;

  /// No description provided for @prefsSavedSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thiết lập cá nhân hóa.'**
  String get prefsSavedSuccess;

  /// No description provided for @prefsSaveCta.
  ///
  /// In vi, this message translates to:
  /// **'Lưu cá nhân hóa'**
  String get prefsSaveCta;

  /// No description provided for @prefsHealthDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ dùng để AI tham khảo dinh dưỡng, không thay thế tư vấn bác sĩ.'**
  String get prefsHealthDisclaimer;

  /// No description provided for @changePwTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mật khẩu'**
  String get changePwTitle;

  /// No description provided for @createPwTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mật khẩu'**
  String get createPwTitle;

  /// No description provided for @changePwSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh mật khẩu hiện tại trước khi cập nhật mật khẩu mới.'**
  String get changePwSubtitle;

  /// No description provided for @createPwSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đang đăng nhập qua Google. Tạo mật khẩu để có thể đăng nhập bằng email.'**
  String get createPwSubtitle;

  /// No description provided for @changePwCurrentLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu hiện tại'**
  String get changePwCurrentLabel;

  /// No description provided for @changePwCurrentRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mật khẩu hiện tại.'**
  String get changePwCurrentRequired;

  /// No description provided for @changePwSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật mật khẩu'**
  String get changePwSubmit;

  /// No description provided for @createPwSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mật khẩu'**
  String get createPwSubmit;

  /// No description provided for @changePwSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật mật khẩu thành công.'**
  String get changePwSuccess;

  /// No description provided for @changePwWrongCurrent.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu hiện tại không đúng. Vui lòng thử lại.'**
  String get changePwWrongCurrent;

  /// No description provided for @changePwFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật mật khẩu. Vui lòng thử lại.'**
  String get changePwFailed;

  /// No description provided for @settingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt & Bảo mật'**
  String get settingsTitle;

  /// No description provided for @settingsAccountSection.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản & Phương thức đăng nhập'**
  String get settingsAccountSection;

  /// No description provided for @settingsPhoneLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get settingsPhoneLabel;

  /// No description provided for @settingsPhoneMissing.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thêm'**
  String get settingsPhoneMissing;

  /// No description provided for @settingsPasswordTile.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mật khẩu'**
  String get settingsPasswordTile;

  /// No description provided for @settingsCreatePasswordTile.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mật khẩu đăng nhập'**
  String get settingsCreatePasswordTile;

  /// No description provided for @settingsAppSection.
  ///
  /// In vi, this message translates to:
  /// **'Ứng dụng'**
  String get settingsAppSection;

  /// No description provided for @settingsLegalSection.
  ///
  /// In vi, this message translates to:
  /// **'Pháp lý & Quyền riêng tư'**
  String get settingsLegalSection;

  /// No description provided for @settingsTermsTile.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng'**
  String get settingsTermsTile;

  /// No description provided for @settingsPrivacyTile.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách quyền riêng tư'**
  String get settingsPrivacyTile;

  /// No description provided for @settingsUrlCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết.'**
  String get settingsUrlCopied;

  /// No description provided for @settingsCopyUrl.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép URL'**
  String get settingsCopyUrl;

  /// No description provided for @settingsVersionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản ứng dụng'**
  String get settingsVersionLabel;

  /// No description provided for @settingsDangerSection.
  ///
  /// In vi, this message translates to:
  /// **'Vùng nguy hiểm'**
  String get settingsDangerSection;

  /// No description provided for @settingsDeleteAccountCta.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài khoản'**
  String get settingsDeleteAccountCta;

  /// No description provided for @settingsDeleteStep1Title.
  ///
  /// In vi, this message translates to:
  /// **'Xóa vĩnh viễn tài khoản Mupy?'**
  String get settingsDeleteStep1Title;

  /// No description provided for @settingsDeleteStep1Body.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ, nhật ký bữa ăn, công thức và tiến trình Khu vườn sẽ bị xóa vĩnh viễn và không thể khôi phục.\n\nNếu bạn đang có gói Premium, hãy hủy gia hạn trực tiếp trên Google Play hoặc App Store riêng.'**
  String get settingsDeleteStep1Body;

  /// No description provided for @settingsDeleteContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục xóa'**
  String get settingsDeleteContinue;

  /// No description provided for @settingsDeleteStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận lần cuối'**
  String get settingsDeleteStep2Title;

  /// No description provided for @settingsDeleteStep2Body.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chắc chắn muốn xóa toàn bộ dữ liệu tài khoản Mupy ngay bây giờ?'**
  String get settingsDeleteStep2Body;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận xóa'**
  String get settingsDeleteConfirm;

  /// No description provided for @settingsDeleteFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xóa tài khoản lúc này. Tài khoản của bạn vẫn được giữ nguyên.'**
  String get settingsDeleteFailed;

  /// No description provided for @settingsDeleteSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản Mupy đã được xóa.'**
  String get settingsDeleteSuccess;

  /// No description provided for @settingsUpdateCheckTile.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra cập nhật'**
  String get settingsUpdateCheckTile;

  /// No description provided for @settingsUpToDate.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang dùng phiên bản mới nhất.'**
  String get settingsUpToDate;

  /// No description provided for @settingsOptionalUpdate.
  ///
  /// In vi, this message translates to:
  /// **'Đã có phiên bản mới ({version}).'**
  String settingsOptionalUpdate(String version);

  /// No description provided for @settingsForceUpdate.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng cập nhật lên tối thiểu {version}.'**
  String settingsForceUpdate(String version);

  /// No description provided for @gardenOpen3dCta.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá mô hình 3D'**
  String get gardenOpen3dCta;

  /// No description provided for @food3dTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá món ăn 3D'**
  String get food3dTitle;

  /// No description provided for @food3dSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Kéo để xoay 360°, chạm điểm nổi bật để xem cấu trúc dinh dưỡng từng lớp.'**
  String get food3dSubtitle;

  /// No description provided for @food3dDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Mô hình 3D minh họa cấu trúc dinh dưỡng tham khảo, không phải phép quét thể tích từ ảnh 2D.'**
  String get food3dDisclaimer;

  /// No description provided for @food3dResetBtn.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại góc'**
  String get food3dResetBtn;

  /// No description provided for @food3dAutoRotateOn.
  ///
  /// In vi, this message translates to:
  /// **'Tự xoay'**
  String get food3dAutoRotateOn;

  /// No description provided for @food3dAutoRotateOff.
  ///
  /// In vi, this message translates to:
  /// **'Dừng xoay'**
  String get food3dAutoRotateOff;

  /// No description provided for @food3dHotspotHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm các điểm tròn trên mô hình để khám phá dinh dưỡng từng thành phần.'**
  String get food3dHotspotHint;

  /// No description provided for @food3dReducedMotionNote.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạm dừng tự xoay theo cài đặt Giảm chuyển động của thiết bị.'**
  String get food3dReducedMotionNote;

  /// No description provided for @food3dOpenScannerCta.
  ///
  /// In vi, this message translates to:
  /// **'Quét món thật bằng AI'**
  String get food3dOpenScannerCta;

  /// No description provided for @scanDetectedItemsBadge.
  ///
  /// In vi, this message translates to:
  /// **'Phát hiện {count} món'**
  String scanDetectedItemsBadge(int count);

  /// No description provided for @scanMultiLockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phát hiện {count} món trên đĩa'**
  String scanMultiLockedTitle(int count);

  /// No description provided for @scanMultiLockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Nâng cấp Mupy Premium để chạm từng món trên ảnh, xem calo & 11 vi chất riêng, chỉnh số lượng từng miếng và lưu thành nhiều dòng nhật ký.'**
  String get scanMultiLockedBody;

  /// No description provided for @scanItemIncludeToggle.
  ///
  /// In vi, this message translates to:
  /// **'Có ăn món này'**
  String get scanItemIncludeToggle;

  /// No description provided for @scanPerUnitCalories.
  ///
  /// In vi, this message translates to:
  /// **'≈ {kcal} kcal / {unit}'**
  String scanPerUnitCalories(int kcal, String unit);

  /// No description provided for @scanMultiSelectedCount.
  ///
  /// In vi, this message translates to:
  /// **'{selected}/{total} món được chọn'**
  String scanMultiSelectedCount(int selected, int total);

  /// No description provided for @scanMultiSaveSeparateNote.
  ///
  /// In vi, this message translates to:
  /// **'Khi lưu, Mupy sẽ ghi {count} món đang chọn thành từng dòng riêng trong Nhật ký.'**
  String scanMultiSaveSeparateNote(int count);

  /// No description provided for @scanTapPinHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm số tròn trên ảnh hoặc thẻ bên dưới để xem chi tiết từng món.'**
  String get scanTapPinHint;

  /// No description provided for @scanCountLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số lượng'**
  String get scanCountLabel;

  /// No description provided for @gardenVitalityRadiant.
  ///
  /// In vi, this message translates to:
  /// **'Rực rỡ đầy sức sống'**
  String get gardenVitalityRadiant;

  /// No description provided for @gardenVitalityHealthy.
  ///
  /// In vi, this message translates to:
  /// **'Tươi tốt'**
  String get gardenVitalityHealthy;

  /// No description provided for @gardenVitalityThirsty.
  ///
  /// In vi, this message translates to:
  /// **'Hơi khát · hãy ghi 1 bữa ăn'**
  String get gardenVitalityThirsty;

  /// No description provided for @gardenTimeDawn.
  ///
  /// In vi, this message translates to:
  /// **'Bình minh'**
  String get gardenTimeDawn;

  /// No description provided for @gardenTimeDay.
  ///
  /// In vi, this message translates to:
  /// **'Ban ngày'**
  String get gardenTimeDay;

  /// No description provided for @gardenTimeSunset.
  ///
  /// In vi, this message translates to:
  /// **'Hoàng hôn'**
  String get gardenTimeSunset;

  /// No description provided for @gardenTimeNight.
  ///
  /// In vi, this message translates to:
  /// **'Ban đêm'**
  String get gardenTimeNight;

  /// No description provided for @gardenNourishCta.
  ///
  /// In vi, this message translates to:
  /// **'Tưới dinh dưỡng ({count} giọt)'**
  String gardenNourishCta(int count);

  /// No description provided for @gardenNourishDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã tưới {claimed}/{total} giọt hôm nay'**
  String gardenNourishDone(int claimed, int total);

  /// No description provided for @gardenNourishEmptyHint.
  ///
  /// In vi, this message translates to:
  /// **'Ghi 1 bữa ăn hôm nay để tạo giọt dinh dưỡng cho khu vườn.'**
  String get gardenNourishEmptyHint;

  /// No description provided for @gardenOrbAbsorbedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã tưới {label}! (+{points} sinh khí)'**
  String gardenOrbAbsorbedToast(String label, int points);

  /// No description provided for @gardenOrbMealSpark.
  ///
  /// In vi, this message translates to:
  /// **'Tia năng lượng bữa ăn'**
  String get gardenOrbMealSpark;

  /// No description provided for @gardenOrbProteinDrop.
  ///
  /// In vi, this message translates to:
  /// **'Giọt Đạm'**
  String get gardenOrbProteinDrop;

  /// No description provided for @gardenOrbFiberLeaf.
  ///
  /// In vi, this message translates to:
  /// **'Lá Chất xơ'**
  String get gardenOrbFiberLeaf;

  /// No description provided for @gardenOrbBalanceSun.
  ///
  /// In vi, this message translates to:
  /// **'Ánh sáng Cân bằng'**
  String get gardenOrbBalanceSun;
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
