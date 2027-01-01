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
  String get homeSubtitle => 'Hệ thống dinh dưỡng thông minh Greenhouse';

  @override
  String get homeCaloriesLabel => 'Calories hôm nay';

  @override
  String get homeMacroProtein => 'Protein';

  @override
  String get homeMacroCarbs => 'Carbs';

  @override
  String get homeMacroFat => 'Chất béo';

  @override
  String get homeMacroFiber => 'Chất xơ';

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
      'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 4B.';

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
  String get onboardingStep4Label => 'Kết quả';

  @override
  String get onboardingStepInfoLabel => 'Thông tin';

  @override
  String get onboardingStepGoalLabel => 'Mục tiêu';

  @override
  String get onboardingStepActivityLabel => 'Vận động';

  @override
  String onboardingLiveBmrLabel(int kcal) {
    return 'BMR ước tính: $kcal kcal/ngày';
  }

  @override
  String get onboardingSuggestButton => 'Đề xuất';

  @override
  String get onboardingWeeklySpeedLabel => 'Tốc độ mỗi tuần';

  @override
  String get onboardingTargetDateLabel => 'Ngày mục tiêu';

  @override
  String onboardingDatePresetWeeks(int weeks) {
    return '+$weeks tuần';
  }

  @override
  String get onboardingPickDate => 'Chọn ngày';

  @override
  String get onboardingMaintainHint =>
      'Ở chế độ duy trì, Mupy giữ lượng calo cân bằng quanh TDEE của bạn.';

  @override
  String get onboardingDeadlineSafeTitle => 'Lộ trình an toàn & bền vững';

  @override
  String onboardingDeadlineSafeBody(String rate, String weeks, String minDate) {
    return 'Tốc độ $rate kg/tuần trong $weeks tuần (mốc an toàn từ $minDate).';
  }

  @override
  String get onboardingDeadlineWarningTitle => 'Tốc độ khá nhanh';

  @override
  String onboardingDeadlineWarningBody(String rate, String maxRate) {
    return 'Bạn đang chọn $rate kg/tuần (vượt ngưỡng khuyến nghị $maxRate kg/tuần).';
  }

  @override
  String get onboardingDeadlineAcceptRisk =>
      'Tôi hiểu rủi ro và vẫn muốn tiếp tục tốc độ này';

  @override
  String get onboardingDeadlineDangerTitle => 'Thời hạn chưa an toàn';

  @override
  String onboardingDeadlineDangerBody(
    String delta,
    int minWeeks,
    String minDate,
  ) {
    return 'Chênh lệch $delta kg cần tối thiểu $minWeeks tuần (từ ngày $minDate).';
  }

  @override
  String onboardingDeadlineChooseSafe(String date) {
    return 'Chọn ngày an toàn ($date)';
  }

  @override
  String get onboardingActivityPickTitle => 'Hoạt động chính của bạn';

  @override
  String get onboardingActivitySedentaryNote =>
      'Chế độ ít vận động tính TDEE = BMR × 1.2 (nền tảng sinh hoạt hằng ngày).';

  @override
  String get onboardingSessionsLabel => 'Số buổi mỗi tuần';

  @override
  String get onboardingMinutesLabel => 'Thời lượng mỗi buổi';

  @override
  String get onboardingIntensityLabel => 'Cường độ cảm nhận';

  @override
  String get onboardingIntensityLight => 'Nhẹ · Sảng khoái (0.75×)';

  @override
  String get onboardingIntensityModerate => 'Vừa · Hơi mệt nhưng ổn (1.0×)';

  @override
  String get onboardingIntensityHard => 'Nặng · Cần nghỉ ngơi (1.3×)';

  @override
  String get onboardingIntensityIntense => 'Rất nặng · Kiệt sức (1.6×)';

  @override
  String get onboardingTdeePreviewTitle => 'TDEE ước tính trực tiếp';

  @override
  String onboardingTdeeWeeklyHours(String hours, String level) {
    return '$hours giờ/tuần · $level';
  }

  @override
  String get onboardingTdeeEeeLabel => 'Tiêu hao luyện tập (EEE)';

  @override
  String get onboardingTdeeBaselineLabel => 'Nền sinh hoạt (BMR × 1.2)';

  @override
  String get onboardingBmrTooltip =>
      'BMR (Basal Metabolic Rate) là lượng calo cơ thể cần để duy trì sự sống khi nghỉ ngơi hoàn toàn.';

  @override
  String get onboardingTdeeTooltip =>
      'TDEE (Total Daily Energy Expenditure) là tổng calo tiêu hao thực tế mỗi ngày gồm BMR × 1.2 + năng lượng tập luyện (MET).';

  @override
  String get onboardingWeeklyRateRow => 'Tốc độ mục tiêu';

  @override
  String get onboardingFastGoalTitle => 'Lưu ý: Mục tiêu hơi nhanh';

  @override
  String get onboardingFastGoalBody =>
      'Mupy đã giữ mức sàn an toàn để bảo vệ sức khỏe và trao đổi chất.';

  @override
  String get actWalking => 'Đi bộ';

  @override
  String get actGym => 'Gym / Tạ';

  @override
  String get actRunning => 'Chạy bộ';

  @override
  String get actCycling => 'Đạp xe';

  @override
  String get actSwimming => 'Bơi lội';

  @override
  String get actYoga => 'Yoga';

  @override
  String get actSports => 'Thể thao';

  @override
  String get actMartialArts => 'Võ thuật';

  @override
  String get actHomeWorkout => 'Tập tại nhà';

  @override
  String get actOther => 'Khác';

  @override
  String get actSedentary => 'Ít vận động';

  @override
  String get onboardingSubActivityLabel => 'Chọn môn cụ thể';

  @override
  String get subFootball => 'Bóng đá';

  @override
  String get subBasketball => 'Bóng rổ';

  @override
  String get subBadminton => 'Cầu lông';

  @override
  String get subPickleball => 'Pickleball';

  @override
  String get subVolleyball => 'Bóng chuyền';

  @override
  String get subTableTennis => 'Bóng bàn';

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
  String get ghStageSeed => 'Hạt mầm';

  @override
  String get ghStageSprout => 'Chồi non';

  @override
  String get ghStageLush => 'Tán xanh';

  @override
  String get ghStageBloom => 'Trổ hoa';

  @override
  String get ghStageSanctuary => 'Cổ thụ';

  @override
  String ghBalanceLabel(int percent) {
    return 'Cân bằng $percent%';
  }

  @override
  String ghConsumedLabel(int kcal) {
    return 'Đã nạp $kcal kcal';
  }

  @override
  String get ghInsightBalanced =>
      'Nhà kính của bạn đang cân bằng tốt. Giữ vững nhịp protein và chất xơ hôm nay nhé.';

  @override
  String ghInsightProteinGap(int grams) {
    return 'Còn thiếu $grams g protein hôm nay — thử bổ sung ức gà, trứng hoặc sữa chua Hy Lạp.';
  }

  @override
  String ghInsightFiberGap(int grams) {
    return 'Chất xơ hôm nay còn thiếu $grams g — thêm rau xanh, yến mạch hoặc trái cây nguyên vỏ.';
  }

  @override
  String ghInsightOver(int kcal) {
    return 'Hôm nay đã vượt $kcal kcal so với mục tiêu. Ưu tiên bữa nhẹ và đi bộ thư giãn nhé.';
  }

  @override
  String get gardenSanctuaryTitle => 'Nhà kính Mupy';

  @override
  String get gardenSanctuarySubtitle =>
      'Duy trì chuỗi ghi nhận bữa ăn, protein & chất xơ để mở khóa 5 cấp sinh trưởng.';

  @override
  String gardenStreakDays(int days) {
    return '$days ngày streak';
  }

  @override
  String gardenLevelBadge(int stage, int xp) {
    return 'Cấp $stage/5 · $xp XP';
  }

  @override
  String gardenXpProgressLabel(int current, int next) {
    return '$current / $next XP tới cấp tiếp theo';
  }

  @override
  String gardenMaxStageLabel(int xp) {
    return 'Đã đạt đỉnh Cổ thụ Nhà kính ($xp XP)';
  }

  @override
  String get gardenTapHint => 'Chạm vào cây để tiếp năng lượng ánh sáng';

  @override
  String get gardenTapCheer =>
      'Nhà kính đang rạng rỡ! Tiếp tục giữ vững dinh dưỡng hôm nay nhé.';

  @override
  String get gardenLevelPreviewLabel =>
      'Xem thử 5 giai đoạn sinh trưởng (sẵn sàng cắm Rive .riv ở Phase 5A)';

  @override
  String get gardenBiomeTitle => 'Chủ đề & Loài cây';

  @override
  String get gardenBiomeClassic => 'Nhà kính Cổ điển';

  @override
  String get gardenBiomeClassicSub => 'Miễn phí · 5 giai đoạn';

  @override
  String get gardenBiomeZenBonsai => 'Bonsai Thiền Nhật';

  @override
  String get gardenBiomeZenBonsaiSub => 'Premium · Độc quyền';

  @override
  String get gardenBiomeTropicalOrchid => 'Lan Rừng Nhiệt Đới';

  @override
  String get gardenBiomeTropicalOrchidSub => 'Premium · Độc quyền';

  @override
  String get gardenMilestoneTitle => 'Cột mốc nhận thưởng XP';

  @override
  String gardenClaimXp(int xp) {
    return 'Nhận +$xp XP';
  }

  @override
  String get gardenClaimed => 'Đã nhận';

  @override
  String get gardenLocked => 'Chưa mở khóa';

  @override
  String get gardenMilestoneFirstLog => 'Ghi nhận bữa ăn đầu tiên';

  @override
  String get gardenMilestoneStreak3 => 'Chuỗi 3 ngày liên tiếp';

  @override
  String get gardenMilestoneStreak7 => 'Chuỗi 7 ngày bền bỉ';

  @override
  String get gardenMilestoneBalance3 => '3 ngày đạt Protein / Chất xơ';

  @override
  String gardenMilestoneBalanceProgress(int days) {
    return 'Đã đạt $days/3 ngày cân bằng dinh dưỡng';
  }

  @override
  String gardenClaimCelebration(int xp, int stage) {
    return '+$xp XP! Cây của bạn đang vươn mình tới Cấp $stage.';
  }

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
  String get homeUpgradePill => 'PRO';

  @override
  String get microTitle => 'Chất xơ & Thành phần vi lượng';

  @override
  String get microFiberLabel => 'Chất xơ hôm nay';

  @override
  String microFiberGoal(String value, int goal) {
    return '$value / $goal g';
  }

  @override
  String get microTabVitamins => '5 Vitamin';

  @override
  String get microTabMinerals => '6 Khoáng chất';

  @override
  String get microPremiumLockedTitle => 'Mở khóa 11 Thành phần vi lượng';

  @override
  String get microPremiumLockedBody =>
      'Theo dõi Vitamin A, C, D, E, B12 cùng Canxi, Sắt, Magie, Kali, Kẽm, Phốt pho tổng hợp từ cả AI Scan lẫn CSDL dinh dưỡng.';

  @override
  String get microUnlockCta => 'Mở khóa Premium';

  @override
  String microSourceBadge(String sources, int covered, int total) {
    return 'Nguồn: $sources ($covered/$total món)';
  }

  @override
  String get microDisclaimer =>
      'Giá trị vi lượng mang tính tham khảo, không thay thế tư vấn y tế.';

  @override
  String get microEmpty => 'Chưa có dữ liệu vi lượng cho ngày này.';

  @override
  String get paywallTitle => 'Mupy Premium';

  @override
  String get paywallSubtitle =>
      'Mở khóa toàn bộ trí tuệ dinh dưỡng, 11 vi chất và Khu vườn độc quyền.';

  @override
  String get paywallBadgeRecommended => 'Tiết kiệm nhất';

  @override
  String get paywallPlanAnnual => 'Gói Năm';

  @override
  String get paywallPlanMonthly => 'Gói Tháng';

  @override
  String get paywallPlanLifetime => 'Trọn đời';

  @override
  String get paywallPeriodAnnual => '/ năm · linh hoạt nhất';

  @override
  String get paywallPeriodMonthly => '/ tháng';

  @override
  String get paywallPeriodLifetime => 'Thanh toán một lần';

  @override
  String get paywallBenefitScansTitle => '300 lượt AI Food Scan / tháng';

  @override
  String get paywallBenefitScansSub =>
      'Bản Free giới hạn 5 lượt quét mỗi ngày.';

  @override
  String get paywallBenefitRecipesTitle => '30 lượt AI Công thức / tháng';

  @override
  String get paywallBenefitRecipesSub =>
      'Sáng tạo và tối ưu thực đơn cá nhân hóa.';

  @override
  String get paywallBenefitMicroTitle => '11 Thành phần vi lượng đầy đủ';

  @override
  String get paywallBenefitMicroSub => 'Tổng hợp cả AI Scan và CSDL USDA / VN.';

  @override
  String get paywallBenefitGardenTitle => 'Chủ đề Khu vườn độc quyền';

  @override
  String get paywallBenefitGardenSub =>
      'Bonsai Thiền Nhật & Lan Rừng Nhiệt Đới.';

  @override
  String get paywallBenefitCoachTitle => 'AI Coach & Biểu đồ 90 ngày';

  @override
  String get paywallBenefitCoachSub =>
      'Phân tích xu hướng dài hạn không quảng cáo.';

  @override
  String get paywallCtaSubscribe => 'Đăng ký Mupy Premium';

  @override
  String get paywallCtaManage => 'Quản lý gói hiện tại';

  @override
  String get paywallCtaRestore => 'Khôi phục giao dịch';

  @override
  String paywallActiveBanner(String plan) {
    return 'Bạn đang là thành viên Mupy Premium ($plan).';
  }

  @override
  String get paywallUnknownGuardBanner =>
      'Đang tạm khóa nút mua để tránh mua trùng vì chưa xác minh được trạng thái gói.';

  @override
  String get paywallPurchaseSuccess => 'Chào mừng bạn đến với Mupy Premium!';

  @override
  String get paywallRestoreSuccess => 'Đã khôi phục quyền lợi Premium của bạn.';

  @override
  String get paywallRestoreNone => 'Không tìm thấy gói Premium còn hiệu lực.';

  @override
  String get paywallPurchaseFailed =>
      'Chưa thể hoàn tất giao dịch. Vui lòng thử lại sau.';

  @override
  String get paywallLegalNote =>
      'Thanh toán do cửa hàng ứng dụng xử lý. Bạn có thể hủy gia hạn bất cứ lúc nào trong phần Cài đặt tài khoản.';

  @override
  String get profilePlanTitle => 'Gói dịch vụ & Hạn mức AI';

  @override
  String get profilePlanFree => 'Miễn phí';

  @override
  String get profilePlanPremium => 'Premium';

  @override
  String get profileQuotaScan => 'AI Food Scan';

  @override
  String get profileQuotaRecipe => 'AI Công thức';

  @override
  String profileQuotaRemaining(int remaining, int limit) {
    return 'Còn $remaining/$limit';
  }

  @override
  String get profileComparePlansCta => 'So sánh & nâng cấp gói';

  @override
  String get profileManagePlanCta => 'Xem quyền lợi Premium';

  @override
  String get profileGoalsTitle => 'Mục tiêu dinh dưỡng hiện tại';

  @override
  String get profilePreferencesTitle => 'Tùy chọn ứng dụng';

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

  @override
  String get microFiberShort => 'Chất xơ';

  @override
  String get diaryCalendarTooltip => 'Mở lịch tháng';

  @override
  String get diaryCalendarUnder => 'Dưới mục tiêu';

  @override
  String get diaryCalendarOnTarget => 'Đạt mục tiêu';

  @override
  String get diaryCalendarOver => 'Vượt mục tiêu';

  @override
  String diaryOfflinePendingBanner(int count) {
    return 'Đang chờ đồng bộ $count thao tác nhật ký khi có mạng.';
  }

  @override
  String get diarySyncNow => 'Đồng bộ ngay';

  @override
  String get diaryScanCta => 'Quét món ăn bằng AI';

  @override
  String diaryAddSheetTitle(String meal) {
    return 'Thêm vào $meal';
  }

  @override
  String get diaryTabSearch => 'Tìm món';

  @override
  String get diaryTabManual => 'Nhập thủ công';

  @override
  String get diarySearchHint => 'Tìm món Việt, USDA hoặc thực phẩm...';

  @override
  String get diarySearchEmpty => 'Không tìm thấy món ăn phù hợp.';

  @override
  String get diarySearchFailed => 'Chưa thể tìm kiếm món ăn. Vui lòng thử lại.';

  @override
  String get diaryChangeFood => 'Đổi món';

  @override
  String get diaryPortionGramsLabel => 'Khẩu phần';

  @override
  String get diaryServingsLabel => 'Số khẩu phần';

  @override
  String get diaryNoteLabel => 'Ghi chú (tùy chọn)';

  @override
  String diaryEstimatedTotal(int kcal) {
    return 'Ước tính: $kcal kcal';
  }

  @override
  String get diaryAddConfirm => 'Thêm vào nhật ký';

  @override
  String get diaryFoodNameLabel => 'Tên món ăn';

  @override
  String get diaryCalPer100gLabel => 'Calo / 100g';

  @override
  String get diaryFiberPer100gLabel => 'Chất xơ / 100g';

  @override
  String get diaryMissingFoodName => 'Vui lòng nhập tên món ăn.';

  @override
  String get diaryInvalidGrams => 'Vui lòng nhập khẩu phần lớn hơn 0.';

  @override
  String get diaryInvalidCalories => 'Vui lòng nhập calories hợp lệ (>= 0).';

  @override
  String get diaryInvalidMacros => 'Các chỉ số macro/chất xơ phải >= 0.';

  @override
  String get diarySaveFailed => 'Không thể lưu thay đổi. Vui lòng thử lại.';

  @override
  String get diaryAddedSuccess => 'Đã thêm món ăn vào nhật ký.';

  @override
  String get diaryUpdatedSuccess => 'Đã cập nhật món ăn.';

  @override
  String get diaryDeletedSuccess => 'Đã xóa món ăn khỏi nhật ký.';

  @override
  String get diaryQueuedOfflineNotice =>
      'Mất kết nối — đã lưu hàng đợi ngoại tuyến để đồng bộ sau.';

  @override
  String get diaryEditTitle => 'Chỉnh sửa món ăn';

  @override
  String get diaryEditSave => 'Lưu thay đổi';

  @override
  String get diaryMealLabel => 'Bữa ăn';

  @override
  String get diaryDeleteTitle => 'Xóa món ăn này?';

  @override
  String diaryDeleteBody(String name) {
    return 'Bạn có chắc muốn xóa \"$name\" khỏi nhật ký?';
  }

  @override
  String get diaryDeleteConfirm => 'Xóa';

  @override
  String get diaryFoodUnit => 'Món ăn';

  @override
  String get diaryMicroLockedHint =>
      '11 Vitamin & Khoáng chất dành riêng cho Mupy Premium.';

  @override
  String get scanCameraAction => 'Chụp ảnh';

  @override
  String get scanGalleryAction => 'Chọn ảnh (1–5)';

  @override
  String get scanViewfinderPrompt => 'Chụp hoặc chọn tối đa 5 ảnh món ăn';

  @override
  String scanReadyCount(int count) {
    return 'Đã sẵn sàng $count ảnh để quét AI';
  }

  @override
  String get scanAnalyzingTitle => 'AI đang phân tích món ăn...';

  @override
  String scanAnalyzingProgress(int percent) {
    return 'Đang tải & nhận diện ($percent%)';
  }

  @override
  String get scanHonestEstimateNote =>
      'Kết quả từ ảnh 2D chỉ là ước tính tham khảo — bạn có thể chỉnh khẩu phần trước khi lưu.';

  @override
  String scanQueueTitle(int count, int max) {
    return 'Hàng chờ ($count/$max ảnh)';
  }

  @override
  String get scanClearQueue => 'Xóa hết';

  @override
  String get scanSubmitEmpty => 'Chọn ảnh để bắt đầu quét';

  @override
  String scanSubmitCount(int count) {
    return 'Quét $count ảnh bằng AI';
  }

  @override
  String get scanResultsTitle => 'Kết quả AI';

  @override
  String get scanSavedBadge => 'Đã lưu';

  @override
  String scanConfidenceBadge(int percent) {
    return 'Độ tin cậy $percent%';
  }

  @override
  String get scanLowConfidenceNotice =>
      'Độ tin cậy thấp — vui lòng kiểm tra tên món và khẩu phần trước khi lưu.';

  @override
  String get scanAdjustPortionTitle => 'Chỉnh khẩu phần & bữa ăn';

  @override
  String get scanMicronutrientsTitle => '11 Thành phần vi lượng (ước tính)';

  @override
  String get scanIngredientsTitle => 'Thành phần nhận diện';

  @override
  String get scanItemFailedTitle => 'Không thể xử lý ảnh này';

  @override
  String get scanRetryItem => 'Thử lại ảnh này';

  @override
  String get scanErrNotRecognized =>
      'Không nhận diện được món ăn rõ ràng trong ảnh.';

  @override
  String get scanErrUpload => 'Định dạng ảnh không hợp lệ hoặc tệp rỗng.';

  @override
  String get scanErrIncomplete =>
      'Dữ liệu dinh dưỡng trả về chưa đầy đủ. Vui lòng thử ảnh khác.';

  @override
  String get scanErrGeneric => 'AI chưa thể xử lý yêu cầu. Vui lòng thử lại.';

  @override
  String get scanErrPermission =>
      'Hãy cấp quyền Camera hoặc Thư viện ảnh trong Cài đặt thiết bị.';

  @override
  String get scanErrFileTooLarge =>
      'Ảnh vượt quá giới hạn 10 MB. Vui lòng chọn ảnh nhẹ hơn.';

  @override
  String get scanDeleteTitle => 'Xóa kết quả này?';

  @override
  String get scanDeleteBody =>
      'Bạn có chắc muốn bỏ kết quả này khỏi danh sách? Lượt quét đã dùng sẽ không được hoàn lại.';

  @override
  String get scanNoResultsLeft => 'Không còn kết quả nào';

  @override
  String get scanNoRefundNote =>
      'Các lượt quét đã dùng sẽ không được hoàn lại.';

  @override
  String get scanChooseNewPhotos => 'Chọn ảnh mới';

  @override
  String scanSaveAllCount(int count) {
    return 'Lưu tất cả ($count)';
  }

  @override
  String get scanAllSaved => 'Đã lưu hết kết quả';

  @override
  String scanPartialSaveError(int saved, int failed) {
    return 'Đã lưu $saved món; $failed món bị lỗi và vẫn chưa lưu.';
  }

  @override
  String get scanSaveSuccessTitle => 'Đã lưu vào nhật ký';

  @override
  String scanSaveSuccessBody(int count) {
    return '$count món ăn đã được thêm vào Nhật ký và cập nhật Dashboard.';
  }

  @override
  String get scanStayHere => 'Ở lại';

  @override
  String get scanGoToDiary => 'Về nhật ký';

  @override
  String get recipesTitle => 'Công thức';

  @override
  String get recipesCreateTitle => 'Tạo công thức mới';

  @override
  String get recipesSearchHint => 'Tìm công thức đã lưu...';

  @override
  String get recipesFilterAll => 'Tất cả';

  @override
  String get recipesFilterPinned => 'Đã ghim';

  @override
  String get recipesAddCollectionChip => '+ Bộ sưu tập';

  @override
  String get recipesNewCollectionTitle => 'Bộ sưu tập mới';

  @override
  String get recipesCollectionHint => 'VD: Eat Clean, Bữa sáng nhanh...';

  @override
  String get recipesCreateCollectionCta => 'Tạo';

  @override
  String get recipesEmptyTitle => 'Chưa có công thức nào';

  @override
  String get recipesEmptySubtitle =>
      'Tạo công thức từ tên món, đường dẫn YouTube/TikTok/web hoặc tự nhập để ghi nhật ký 1 chạm.';

  @override
  String get recipesModeAiName => 'AI theo tên';

  @override
  String get recipesModeAiUrl => 'AI từ URL';

  @override
  String get recipesModeManual => 'Tự nhập';

  @override
  String get recipesDishNameLabel => 'Tên món ăn';

  @override
  String get recipesDishNameHint => 'VD: Bún chả Hà Nội eat clean';

  @override
  String get recipesUrlLabel => 'Đường dẫn công thức / YouTube / TikTok';

  @override
  String get recipesGenerateCta => 'Tạo bằng AI';

  @override
  String get recipesInputRequired => 'Vui lòng nhập tên món hoặc đường dẫn.';

  @override
  String get recipesGenerateFailed =>
      'Chưa thể tạo công thức lúc này. Vui lòng thử lại.';

  @override
  String recipesAiDraftBadge(String level) {
    return 'Bản nháp AI · Độ tin cậy $level';
  }

  @override
  String get recipesCookTimeLabel => 'Thời gian nấu';

  @override
  String get recipesInstructionsLabel => 'Nguyên liệu & cách làm';

  @override
  String get recipesSaveCta => 'Lưu công thức';

  @override
  String get recipesSavedSuccess => 'Đã lưu công thức vào thư viện.';

  @override
  String get recipesValidationError =>
      'Vui lòng nhập đủ tên món, nội dung, khẩu phần > 0 và calo >= 0.';

  @override
  String get recipesPinTooltip => 'Ghim công thức';

  @override
  String get recipesUnpinTooltip => 'Bỏ ghim';

  @override
  String get recipesQuickLog => 'Ghi nhật ký';

  @override
  String get recipesLoggedSuccess =>
      'Đã ghi nhận công thức vào Nhật ký và Dashboard.';

  @override
  String recipesTranslateCta(String lang) {
    return 'Dịch sang $lang';
  }

  @override
  String recipesLocalizedReady(String lang) {
    return 'Đã nạp bản $lang.';
  }

  @override
  String get recipesOptimizeCta => 'Tối ưu dinh dưỡng bằng AI';

  @override
  String recipesOptimizeDone(int kcal) {
    return 'Đã đề xuất phiên bản tối ưu (~$kcal kcal / phần).';
  }

  @override
  String get recipesLogSectionTitle => 'Ghi vào Nhật ký hôm nay';

  @override
  String get insightsTitle => 'Phân tích dinh dưỡng';

  @override
  String get insightsShortTitle => 'Phân tích';

  @override
  String insightsRangeDays(int days) {
    return '$days ngày';
  }

  @override
  String insightsPremiumLockTitle(int days) {
    return 'Mở khóa báo cáo $days ngày';
  }

  @override
  String get insightsPremiumLockBody =>
      'Gói Free xem xu hướng 7 ngày. Nâng cấp Mupy Premium để mở rộng 30 & 90 ngày, báo cáo tuần và độ phủ vi chất.';

  @override
  String get insightsAvgCalories => 'TB Calo / ngày';

  @override
  String get insightsGoalHitRate => 'Ngày đạt mục tiêu';

  @override
  String get insightsCaloriesChartTitle => 'Xu hướng Calories';

  @override
  String get insightsCaloriesChartQuestion =>
      'Mức nạp năng lượng có bám sát đường mục tiêu mỗi ngày không?';

  @override
  String get insightsMacroChartTitle => 'Biến động Macro (g)';

  @override
  String get insightsWeeklyReportTitle => 'Tổng kết tuần (Premium)';

  @override
  String insightsMicroCoverage(int percent) {
    return 'Độ phủ vi chất $percent%';
  }

  @override
  String get coachTitle => 'AI Coach';

  @override
  String get coachOpenCta => 'Hỏi AI Nutrition Coach';

  @override
  String get coachGateTitle => 'Trợ lý Dinh dưỡng Cá nhân hóa';

  @override
  String get coachGateBody =>
      'Trò chuyện nhiều lượt dựa trên nhật ký, dị ứng và mục tiêu của bạn kèm gợi ý bữa tiếp theo an toàn.';

  @override
  String get coachSafetyNotice =>
      'Gợi ý dinh dưỡng mang tính tham khảo — không thay thế chẩn đoán hoặc điều trị y khoa.';

  @override
  String get coachStarterTitle => 'Bạn muốn hỏi gì hôm nay?';

  @override
  String get coachStarterPrompt1 => 'Gợi ý bữa tối giàu đạm';

  @override
  String get coachStarterPrompt2 => 'Hôm nay tôi còn thiếu chất gì?';

  @override
  String get coachStarterPrompt3 => 'Cân bằng calo phần còn lại';

  @override
  String get coachThinking => 'AI Coach đang phân tích nhật ký của bạn...';

  @override
  String get coachInputHint => 'Nhập câu hỏi dinh dưỡng...';

  @override
  String get coachBusyError =>
      'Yêu cầu trước đang xử lý. Vui lòng thử lại sau 1 giây.';

  @override
  String get coachMedicalDisclaimer =>
      'Lưu ý an toàn: Nội dung liên quan sức khỏe/bệnh lý chỉ mang tính tham khảo. Hãy trao đổi trực tiếp với bác sĩ khi cần.';

  @override
  String get profilePreferencesSectionTitle => 'Cá nhân hóa & Cài đặt';

  @override
  String get profilePersonalizationTile => 'Cá nhân hóa & Dị ứng';

  @override
  String get profilePersonalizationSubtitle =>
      'Dị ứng, chế độ ăn, ẩm thực & tình trạng sức khỏe';

  @override
  String get profileSettingsTile => 'Cài đặt & Bảo mật';

  @override
  String get profileSettingsSubtitle =>
      'Mật khẩu, quyền riêng tư, phiên bản & xóa tài khoản';

  @override
  String get profileExplore3dTile => 'Khám phá món ăn 3D';

  @override
  String get profileExplore3dSubtitle =>
      'Xoay mô hình dinh dưỡng trực quan 360°';

  @override
  String get prefsTitle => 'Cá nhân hóa & Dị ứng';

  @override
  String get prefsSubtitle =>
      'Mupy dùng thông tin này để cá nhân hóa gợi ý công thức và AI Coach.';

  @override
  String get prefsAllergiesTitle => 'Dị ứng thực phẩm';

  @override
  String get prefsDietaryTitle => 'Chế độ ăn ưu tiên';

  @override
  String get prefsCuisinesTitle => 'Ẩm thực yêu thích';

  @override
  String get prefsHealthTitle => 'Tình trạng sức khỏe (tùy chọn)';

  @override
  String get prefsAddCustom => 'Thêm';

  @override
  String get prefsCustomHint => 'Nhập mục tùy chỉnh...';

  @override
  String get prefsSavedSuccess => 'Đã lưu thiết lập cá nhân hóa.';

  @override
  String get prefsSaveCta => 'Lưu cá nhân hóa';

  @override
  String get prefsHealthDisclaimer =>
      'Chỉ dùng để AI tham khảo dinh dưỡng, không thay thế tư vấn bác sĩ.';

  @override
  String get changePwTitle => 'Đổi mật khẩu';

  @override
  String get createPwTitle => 'Tạo mật khẩu';

  @override
  String get changePwSubtitle =>
      'Xác minh mật khẩu hiện tại trước khi cập nhật mật khẩu mới.';

  @override
  String get createPwSubtitle =>
      'Tài khoản đang đăng nhập qua Google. Tạo mật khẩu để có thể đăng nhập bằng email.';

  @override
  String get changePwCurrentLabel => 'Mật khẩu hiện tại';

  @override
  String get changePwCurrentRequired => 'Vui lòng nhập mật khẩu hiện tại.';

  @override
  String get changePwSubmit => 'Cập nhật mật khẩu';

  @override
  String get createPwSubmit => 'Tạo mật khẩu';

  @override
  String get changePwSuccess => 'Đã cập nhật mật khẩu thành công.';

  @override
  String get changePwWrongCurrent =>
      'Mật khẩu hiện tại không đúng. Vui lòng thử lại.';

  @override
  String get changePwFailed => 'Không thể cập nhật mật khẩu. Vui lòng thử lại.';

  @override
  String get settingsTitle => 'Cài đặt & Bảo mật';

  @override
  String get settingsAccountSection => 'Tài khoản & Phương thức đăng nhập';

  @override
  String get settingsPhoneLabel => 'Số điện thoại';

  @override
  String get settingsPhoneMissing => 'Chưa thêm';

  @override
  String get settingsPasswordTile => 'Đổi mật khẩu';

  @override
  String get settingsCreatePasswordTile => 'Tạo mật khẩu đăng nhập';

  @override
  String get settingsAppSection => 'Ứng dụng';

  @override
  String get settingsLegalSection => 'Pháp lý & Quyền riêng tư';

  @override
  String get settingsTermsTile => 'Điều khoản sử dụng';

  @override
  String get settingsPrivacyTile => 'Chính sách quyền riêng tư';

  @override
  String get settingsUrlCopied => 'Đã sao chép liên kết.';

  @override
  String get settingsCopyUrl => 'Sao chép URL';

  @override
  String get settingsVersionLabel => 'Phiên bản ứng dụng';

  @override
  String get settingsDangerSection => 'Vùng nguy hiểm';

  @override
  String get settingsDeleteAccountCta => 'Xóa tài khoản';

  @override
  String get settingsDeleteStep1Title => 'Xóa vĩnh viễn tài khoản Mupy?';

  @override
  String get settingsDeleteStep1Body =>
      'Hồ sơ, nhật ký bữa ăn, công thức và tiến trình Khu vườn sẽ bị xóa vĩnh viễn và không thể khôi phục.\n\nNếu bạn đang có gói Premium, hãy hủy gia hạn trực tiếp trên Google Play hoặc App Store riêng.';

  @override
  String get settingsDeleteContinue => 'Tiếp tục xóa';

  @override
  String get settingsDeleteStep2Title => 'Xác nhận lần cuối';

  @override
  String get settingsDeleteStep2Body =>
      'Bạn chắc chắn muốn xóa toàn bộ dữ liệu tài khoản Mupy ngay bây giờ?';

  @override
  String get settingsDeleteConfirm => 'Xác nhận xóa';

  @override
  String get settingsDeleteFailed =>
      'Không thể xóa tài khoản lúc này. Tài khoản của bạn vẫn được giữ nguyên.';

  @override
  String get settingsDeleteSuccess => 'Tài khoản Mupy đã được xóa.';

  @override
  String get settingsUpdateCheckTile => 'Kiểm tra cập nhật';

  @override
  String get settingsUpToDate => 'Bạn đang dùng phiên bản mới nhất.';

  @override
  String settingsOptionalUpdate(String version) {
    return 'Đã có phiên bản mới ($version).';
  }

  @override
  String settingsForceUpdate(String version) {
    return 'Vui lòng cập nhật lên tối thiểu $version.';
  }

  @override
  String get gardenOpen3dCta => 'Khám phá mô hình 3D';

  @override
  String get food3dTitle => 'Khám phá món ăn 3D';

  @override
  String get food3dSubtitle =>
      'Kéo để xoay 360°, chạm điểm nổi bật để xem cấu trúc dinh dưỡng từng lớp.';

  @override
  String get food3dDisclaimer =>
      'Mô hình 3D minh họa cấu trúc dinh dưỡng tham khảo, không phải phép quét thể tích từ ảnh 2D.';

  @override
  String get food3dResetBtn => 'Đặt lại góc';

  @override
  String get food3dAutoRotateOn => 'Tự xoay';

  @override
  String get food3dAutoRotateOff => 'Dừng xoay';

  @override
  String get food3dHotspotHint =>
      'Chạm các điểm tròn trên mô hình để khám phá dinh dưỡng từng thành phần.';

  @override
  String get food3dReducedMotionNote =>
      'Đã tạm dừng tự xoay theo cài đặt Giảm chuyển động của thiết bị.';

  @override
  String get food3dOpenScannerCta => 'Quét món thật bằng AI';

  @override
  String scanDetectedItemsBadge(int count) {
    return 'Phát hiện $count món';
  }

  @override
  String scanMultiLockedTitle(int count) {
    return 'Phát hiện $count món trên đĩa';
  }

  @override
  String get scanMultiLockedBody =>
      'Nâng cấp Mupy Premium để chạm từng món trên ảnh, xem calo & 11 vi chất riêng, chỉnh số lượng từng miếng và lưu thành nhiều dòng nhật ký.';

  @override
  String get scanItemIncludeToggle => 'Có ăn món này';

  @override
  String scanPerUnitCalories(int kcal, String unit) {
    return '≈ $kcal kcal / $unit';
  }

  @override
  String scanMultiSelectedCount(int selected, int total) {
    return '$selected/$total món được chọn';
  }

  @override
  String scanMultiSaveSeparateNote(int count) {
    return 'Khi lưu, Mupy sẽ ghi $count món đang chọn thành từng dòng riêng trong Nhật ký.';
  }

  @override
  String get scanTapPinHint =>
      'Chạm số tròn trên ảnh hoặc thẻ bên dưới để xem chi tiết từng món.';

  @override
  String get scanCountLabel => 'Số lượng';

  @override
  String get gardenVitalityRadiant => 'Rực rỡ đầy sức sống';

  @override
  String get gardenVitalityHealthy => 'Tươi tốt';

  @override
  String get gardenVitalityThirsty => 'Hơi khát · hãy ghi 1 bữa ăn';

  @override
  String get gardenTimeDawn => 'Bình minh';

  @override
  String get gardenTimeDay => 'Ban ngày';

  @override
  String get gardenTimeSunset => 'Hoàng hôn';

  @override
  String get gardenTimeNight => 'Ban đêm';

  @override
  String gardenNourishCta(int count) {
    return 'Tưới dinh dưỡng ($count giọt)';
  }

  @override
  String gardenNourishDone(int claimed, int total) {
    return 'Đã tưới $claimed/$total giọt hôm nay';
  }

  @override
  String get gardenNourishEmptyHint =>
      'Ghi 1 bữa ăn hôm nay để tạo giọt dinh dưỡng cho khu vườn.';

  @override
  String gardenOrbAbsorbedToast(String label, int points) {
    return 'Đã tưới $label! (+$points sinh khí)';
  }

  @override
  String get gardenOrbMealSpark => 'Tia năng lượng bữa ăn';

  @override
  String get gardenOrbProteinDrop => 'Giọt Đạm';

  @override
  String get gardenOrbFiberLeaf => 'Lá Chất xơ';

  @override
  String get gardenOrbBalanceSun => 'Ánh sáng Cân bằng';
}
