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
  String get actionSwitchTheme => 'Đổi giao diện';

  @override
  String get actionSwitchLanguage => 'Đổi ngôn ngữ';

  @override
  String get homeGreeting => 'Chào mừng đến Mupy';

  @override
  String get homeSubtitle =>
      'Hệ thống dinh dưỡng thông minh Greenhouse (Phase 3A Foundation)';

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
      'Quét live camera, chụp nhiều ảnh (1–5) hoặc tra mã vạch sẽ được nối ở Phase 3C.';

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
      'Kết nối tài khoản để đồng bộ nhật ký dinh dưỡng trên thiết bị của bạn.';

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
