// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'Mupy';

  @override
  String get tabHome => 'Trang chủ';

  @override
  String get tabDiary => 'Nhật ký';

  @override
  String get tabScan => 'Scan';

  @override
  String get tabGarden => 'Khu vườn';

  @override
  String get tabProfile => 'Hồ sơ';

  @override
  String get actionRetry => 'Thử lại';

  @override
  String get actionCancel => 'Hủy';

  @override
  String get actionSave => 'Lưu';

  @override
  String get actionContinue => 'Tiếp tục';

  @override
  String get actionSignIn => 'Đăng nhập';

  @override
  String get actionSignOut => 'Đăng xuất';

  @override
  String get actionSwitchTheme => 'Đổi giao diện';

  @override
  String get actionSwitchLanguage => 'Đổi ngôn ngữ';

  @override
  String get homeGreeting => 'Chào mừng đến Mupy';

  @override
  String get homeSubtitle =>
      'Hệ thống dinh dưỡng thông minh Greenhouse (Phase 3 Foundation)';

  @override
  String get homeCaloriesLabel => 'Calories hôm nay';

  @override
  String get homeWaterLabel => 'Nước uống';

  @override
  String get homeMacroProtein => 'Protein';

  @override
  String get homeMacroCarbs => 'Carbs';

  @override
  String get homeMacroFat => 'Chất béo';

  @override
  String get homeRecipesCta => 'Mở Recipe Studio';

  @override
  String get diaryTitle => 'Nhật ký bữa ăn';

  @override
  String get diaryEmpty =>
      'Chưa có bữa ăn nào hôm nay. Hãy quét hoặc thêm món để bắt đầu.';

  @override
  String get scanTitle => 'AI Food Scanner';

  @override
  String get scanSubtitle =>
      'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 4.';

  @override
  String get gardenTitle => 'Khu vườn ảo';

  @override
  String get gardenSubtitle =>
      'Chuỗi ngày duy trì và thành tựu của bạn sẽ sinh trưởng tại đây.';

  @override
  String get profileTitle => 'Hồ sơ & Mục tiêu';

  @override
  String get profileSubtitle =>
      'Quản lý mục tiêu cân nặng, ngôn ngữ, giao diện và gói Premium.';

  @override
  String get loginTitle => 'Đăng nhập Mupy';

  @override
  String get loginSubtitle =>
      'Đăng nhập để scan món ăn và quản lý macro mỗi ngày.';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authEmailPlaceholder => 'you@example.com';

  @override
  String get authEmailInvalid => 'Vui lòng nhập email hợp lệ.';

  @override
  String get authPasswordLabel => 'Mật khẩu';

  @override
  String get authPasswordPlaceholder => 'Tối thiểu 8 ký tự';

  @override
  String get authPasswordTooShort => 'Mật khẩu phải có ít nhất 8 ký tự.';

  @override
  String get authPasswordShow => 'Hiện mật khẩu';

  @override
  String get authPasswordHide => 'Ẩn mật khẩu';

  @override
  String get authOrDivider => 'hoặc';

  @override
  String get authGoogleContinue => 'Tiếp tục với Google';

  @override
  String get authAppleContinue => 'Tiếp tục với Apple';

  @override
  String get authForgotPasswordLink => 'Quên mật khẩu?';

  @override
  String get authNoAccount => 'Chưa có tài khoản?';

  @override
  String get authRegisterLink => 'Đăng ký';

  @override
  String get authHasAccount => 'Đã có tài khoản?';

  @override
  String get authBackToLogin => 'Quay lại đăng nhập';

  @override
  String get authLoginFailed =>
      'Đăng nhập thất bại. Vui lòng kiểm tra email và mật khẩu.';

  @override
  String get authBackendUnavailable =>
      'Đăng nhập thành công nhưng Mupy chưa kết nối được dịch vụ. Vui lòng thử lại.';

  @override
  String get authGoogleFailed =>
      'Không thể đăng nhập bằng Google. Vui lòng thử lại.';

  @override
  String get authGoogleCancelled => 'Đã hủy đăng nhập Google.';

  @override
  String get authGooglePlayServices =>
      'Thiết bị chưa cập nhật Google Play Services. Vui lòng cập nhật và thử lại.';

  @override
  String get authGoogleDeveloperError =>
      'Cấu hình Google Sign-In chưa khớp (SHA-1/Client ID).';

  @override
  String get authAppleFailed =>
      'Không thể đăng nhập bằng Apple. Vui lòng thử lại.';

  @override
  String get authAppleCancelled => 'Đã hủy đăng nhập Apple.';

  @override
  String get authSupabaseUnconfigured =>
      'Chưa cấu hình SUPABASE_URL / SUPABASE_ANON_KEY. Hãy chạy kèm --dart-define-from-file.';

  @override
  String get registerTitle => 'Tạo tài khoản';

  @override
  String get registerSubtitle =>
      'Bắt đầu với mục tiêu calo và scan bữa ăn bằng AI.';

  @override
  String get registerNameLabel => 'Họ tên';

  @override
  String get registerNamePlaceholder => 'Nguyễn Văn A';

  @override
  String get registerNameRequired => 'Vui lòng nhập họ tên của bạn.';

  @override
  String get registerPhoneOptionalLabel => 'Số điện thoại (tùy chọn)';

  @override
  String get registerPhonePlaceholder => '0xxxxxxxxx hoặc +84xxxxxxxxx';

  @override
  String get registerPhoneInvalid => 'Số điện thoại không hợp lệ.';

  @override
  String get registerSubmit => 'Đăng ký';

  @override
  String get registerFailed =>
      'Đăng ký thất bại. Vui lòng kiểm tra thông tin và thử lại.';

  @override
  String get registerCheckEmail =>
      'Mupy đã gửi email xác nhận. Hãy mở email và xác nhận tài khoản trước khi đăng nhập.';

  @override
  String get verifyEmailTitle => 'Kiểm tra email của bạn';

  @override
  String get verifyEmailSubtitle =>
      'Mở liên kết xác nhận trong hộp thư để kích hoạt tài khoản Mupy.';

  @override
  String get verifyEmailResend => 'Gửi lại email xác nhận';

  @override
  String verifyEmailResendCountdown(int seconds) {
    return 'Gửi lại sau ${seconds}s';
  }

  @override
  String get verifyEmailResendSuccess =>
      'Email xác nhận đã được gửi lại. Vui lòng kiểm tra hộp thư.';

  @override
  String get verifyEmailResendRateLimitUser =>
      'Vui lòng đợi 60 giây trước khi yêu cầu gửi lại email xác nhận.';

  @override
  String get verifyEmailResendRateLimitProject =>
      'Bạn đã gửi yêu cầu quá nhanh. Vui lòng thử lại sau ít phút.';

  @override
  String get verifyEmailAlreadyConfirmed =>
      'Email này đã được xác nhận. Vui lòng quay lại đăng nhập.';

  @override
  String get verifyEmailNotConfirmedYet =>
      'Email chưa được xác nhận. Vui lòng kiểm tra hộp thư hoặc gửi lại.';

  @override
  String get verifyEmailSmtpError =>
      'Lỗi máy chủ gửi email. Vui lòng thử lại sau.';

  @override
  String get verifyEmailResendFailed =>
      'Không thể gửi lại email xác nhận. Vui lòng thử lại sau.';

  @override
  String get verifyEmailSuccess =>
      'Email đã được xác minh. Mupy đang chuẩn bị tài khoản của bạn.';

  @override
  String get verifyEmailInvalidLink =>
      'Liên kết xác nhận không hợp lệ hoặc đã hết hạn.';

  @override
  String get verifyEmailBackendPending =>
      'Email đã được xác minh nhưng Mupy chưa tải xong tài khoản.';

  @override
  String get verifyEmailRetryBackend => 'Thử tải lại tài khoản';

  @override
  String get forgotPasswordTitle => 'Quên mật khẩu';

  @override
  String get forgotPasswordSubtitle =>
      'Nhập email tài khoản để nhận liên kết đặt lại mật khẩu.';

  @override
  String get forgotPasswordSubmit => 'Gửi liên kết đặt lại mật khẩu';

  @override
  String get forgotPasswordSuccess => 'Kiểm tra email để đặt lại mật khẩu.';

  @override
  String get forgotPasswordFailed =>
      'Không thể gửi email đặt lại mật khẩu. Vui lòng thử lại sau.';

  @override
  String get resetPasswordTitle => 'Đặt mật khẩu mới';

  @override
  String get resetPasswordSubtitle =>
      'Mở liên kết từ email và nhập mật khẩu mới cho tài khoản.';

  @override
  String get resetPasswordNewLabel => 'Mật khẩu mới';

  @override
  String get resetPasswordConfirmLabel => 'Xác nhận mật khẩu mới';

  @override
  String get resetPasswordMismatch => 'Mật khẩu xác nhận không khớp.';

  @override
  String get resetPasswordWaiting =>
      'Đang chờ xác thực liên kết đặt lại mật khẩu từ email...';

  @override
  String get resetPasswordInvalidLink =>
      'Liên kết đặt lại mật khẩu không hợp lệ hoặc đã hết hạn.';

  @override
  String get resetPasswordSubmit => 'Cập nhật mật khẩu';

  @override
  String get resetPasswordSuccess =>
      'Mật khẩu đã được thay đổi. Vui lòng đăng nhập lại.';

  @override
  String get resetPasswordFailed =>
      'Không thể cập nhật mật khẩu. Vui lòng yêu cầu liên kết mới.';

  @override
  String get resetPasswordRequestNewLink => 'Yêu cầu liên kết mới';

  @override
  String get transferDeviceTitle => 'Xác minh thiết bị mới';

  @override
  String get transferDeviceSubtitle =>
      'Tài khoản đang hoạt động trên một thiết bị khác. Xác minh email để chuyển phiên sang thiết bị này.';

  @override
  String get transferDeviceSend => 'Gửi email xác minh';

  @override
  String get transferDeviceSent =>
      'Đã gửi email xác minh chuyển thiết bị. Hãy mở liên kết trong email.';

  @override
  String get transferDeviceFailed =>
      'Không thể xác minh chuyển thiết bị. Vui lòng thử lại.';

  @override
  String get authCallbackTitle => 'Đang hoàn tất đăng nhập';

  @override
  String get authCallbackSuccess =>
      'Đăng nhập thành công. Mupy đang chuẩn bị tài khoản của bạn.';

  @override
  String get authCallbackInvalidLink =>
      'Liên kết đăng nhập không hợp lệ hoặc đã hết hạn.';

  @override
  String get authCallbackBackendPending =>
      'Đăng nhập thành công nhưng Mupy chưa tải xong tài khoản.';

  @override
  String get authCallbackRetryBackend => 'Thử tải lại tài khoản';

  @override
  String get onboardingPlaceholderTitle => 'Hoàn tất hồ sơ sức khỏe';

  @override
  String get onboardingPlaceholderSubtitle =>
      'Luồng Onboarding chi tiết sẽ được nối ở Phase 4. Bạn có thể đăng xuất để kiểm thử tài khoản khác.';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Bước $current / $total';
  }

  @override
  String get onboardingStep1Title => 'Thông tin cơ bản';

  @override
  String get onboardingStep1Subtitle =>
      'Mupy sử dụng thông tin này để tính nhu cầu năng lượng cá nhân hóa.';

  @override
  String get onboardingStep2Title => 'Chỉ số & vận động';

  @override
  String get onboardingStep2Subtitle =>
      'Nhập chiều cao, cân nặng hiện tại và mức độ vận động hằng tuần.';

  @override
  String get onboardingStep3Title => 'Mục tiêu sức khỏe';

  @override
  String get onboardingStep3Subtitle =>
      'Chọn mục tiêu phù hợp nhất với hành trình của bạn.';

  @override
  String get onboardingAgeLabel => 'Tuổi';

  @override
  String get onboardingAgeHint => '10 – 100';

  @override
  String get onboardingAgeInvalid => 'Vui lòng nhập tuổi hợp lệ (10–100).';

  @override
  String get onboardingGenderLabel => 'Giới tính';

  @override
  String get onboardingGenderMale => 'Nam';

  @override
  String get onboardingGenderFemale => 'Nữ';

  @override
  String get onboardingGenderOther => 'Khác';

  @override
  String get onboardingHeightLabel => 'Chiều cao (cm)';

  @override
  String get onboardingHeightInvalid => 'Vui lòng nhập chiều cao hợp lệ (> 0).';

  @override
  String get onboardingWeightLabel => 'Cân nặng (kg)';

  @override
  String get onboardingWeightInvalid => 'Vui lòng nhập cân nặng hợp lệ (> 0).';

  @override
  String get onboardingTargetWeightLabel => 'Cân nặng mục tiêu (kg, tùy chọn)';

  @override
  String get onboardingActivityLabel => 'Mức độ vận động';

  @override
  String get onboardingActivitySedentary => 'Ít vận động';

  @override
  String get onboardingActivityLight => 'Nhẹ nhàng (1–3 ngày/tuần)';

  @override
  String get onboardingActivityModerate => 'Vừa phải (3–5 ngày/tuần)';

  @override
  String get onboardingActivityActive => 'Năng động (6–7 ngày/tuần)';

  @override
  String get onboardingActivityVeryActive => 'Rất năng động';

  @override
  String get onboardingGoalLose => 'Giảm cân';

  @override
  String get onboardingGoalMaintain => 'Duy trì cân nặng';

  @override
  String get onboardingGoalGain => 'Tăng cơ';

  @override
  String get onboardingUnderageTitle => 'Lưu ý sức khỏe vị thành niên';

  @override
  String get onboardingUnderageMessage =>
      'Người dưới 18 tuổi đang trong giai đoạn phát triển, không nên áp dụng chế độ ăn thâm hụt calo giảm cân. Hãy chuyển sang mục tiêu Duy trì để phát triển khỏe mạnh.';

  @override
  String get onboardingSwitchToMaintain => 'Chuyển sang Duy trì';

  @override
  String get onboardingBack => 'Quay lại';

  @override
  String get onboardingCalculateGoal => 'Tính mục tiêu';

  @override
  String get onboardingSubmitFailed =>
      'Không thể lưu hồ sơ onboarding. Vui lòng kiểm tra thông tin và thử lại.';

  @override
  String get onboardingSummaryTitle => 'Mục tiêu cá nhân của bạn';

  @override
  String get onboardingSummarySubtitle =>
      'Mupy đã tính sẵn mục tiêu dinh dưỡng mỗi ngày dựa trên hồ sơ của bạn.';

  @override
  String get onboardingEnterApp => 'Vào ứng dụng';

  @override
  String get onboardingDailyCaloriesUnit => 'kcal / ngày';

  @override
  String get onboardingDailyWaterUnit => 'ml / ngày';

  @override
  String get homeGreetingMorning => 'Chào buổi sáng';

  @override
  String get homeGreetingAfternoon => 'Chào buổi chiều';

  @override
  String get homeGreetingEvening => 'Chào buổi tối';

  @override
  String get homeRemainingCalories => 'Còn lại';

  @override
  String get homeOverCalories => 'Vượt mục tiêu';

  @override
  String homeTargetLabel(int kcal) {
    return 'Mục tiêu $kcal kcal';
  }

  @override
  String get homeMacrosTitle => 'Chất dinh dưỡng đa lượng';

  @override
  String get homeWaterTitle => 'Theo dõi nước uống';

  @override
  String homeWaterPendingBadge(int count) {
    return '$count chờ đồng bộ';
  }

  @override
  String get homeWaterAdd250 => '+250 ml';

  @override
  String get homeWaterAdd500 => '+500 ml';

  @override
  String get homeCacheNotice => 'Đang hiển thị dữ liệu lưu cục bộ';

  @override
  String get homeMealsTitle => 'Tóm tắt bữa ăn';

  @override
  String get mealBreakfast => 'Bữa sáng';

  @override
  String get mealLunch => 'Bữa trưa';

  @override
  String get mealDinner => 'Bữa tối';

  @override
  String get mealSnack => 'Bữa phụ';

  @override
  String get homeMealEmpty => 'Chưa ghi nhận';

  @override
  String get homeQuickActionsTitle => 'Thao tác nhanh';

  @override
  String get homeQuickScan => 'Quét món ăn';

  @override
  String get homeQuickDiary => 'Xem nhật ký';

  @override
  String homeMealCount(int count) {
    return '$count món';
  }

  @override
  String get errorNetwork =>
      'Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại.';

  @override
  String get errorTimeout => 'Kết nối quá thời gian chờ. Vui lòng thử lại.';

  @override
  String get errorUnauthorized =>
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get errorPremiumRequired =>
      'Tính năng này dành cho thành viên Mupy Premium.';

  @override
  String get errorDeviceTransfer =>
      'Tài khoản đang hoạt động trên thiết bị khác. Cần xác minh chuyển thiết bị.';

  @override
  String get errorQuotaExhausted =>
      'Bạn đã dùng hết lượt AI trong chu kỳ hiện tại.';

  @override
  String get errorRateLimited =>
      'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít giây.';

  @override
  String get errorServiceUnavailable =>
      'Dịch vụ tạm thời gián đoạn. Vui lòng thử lại sau.';

  @override
  String get errorUnderageWeightLoss =>
      'Chế độ giảm cân không áp dụng cho người dùng dưới 18 tuổi.';

  @override
  String get errorUnknown => 'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.';
}
