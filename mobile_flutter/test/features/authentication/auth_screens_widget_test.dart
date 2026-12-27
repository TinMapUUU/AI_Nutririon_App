import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/presentation/screens/forgot_password_screen.dart';
import 'package:mupy/features/authentication/presentation/screens/login_screen.dart';
import 'package:mupy/features/authentication/presentation/screens/register_screen.dart';
import 'package:mupy/features/authentication/presentation/screens/reset_password_screen.dart';
import 'package:mupy/features/authentication/presentation/screens/transfer_device_screen.dart';
import 'package:mupy/features/authentication/presentation/screens/verify_email_screen.dart';

Widget _wrapScreen(
  Widget child, {
  ThemeData? theme,
  Locale locale = const Locale('vi'),
}) {
  return ProviderScope(
    overrides: [secureStoreProvider.overrideWithValue(InMemorySecureStore())],
    child: MaterialApp(
      theme: theme ?? GreenhouseTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    ),
  );
}

void main() {
  group('Auth screens widget tests', () {
    testWidgets('LoginScreen validates email and password length', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapScreen(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('login_email_field')),
        'invalid',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('login_password_field')),
        '123',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('login_submit_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng nhập email hợp lệ.'), findsOneWidget);
      expect(find.text('Mật khẩu phải có ít nhất 8 ký tự.'), findsOneWidget);
    });

    testWidgets('LoginScreen renders in English Dark Greenhouse mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          const LoginScreen(),
          theme: GreenhouseTheme.dark(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in to Mupy'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets(
      'RegisterScreen validates name, email, VN phone, and password',
      (tester) async {
        await tester.pumpWidget(_wrapScreen(const RegisterScreen()));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('register_phone_field')),
          '1234',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('register_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Vui lòng nhập họ tên của bạn.'), findsOneWidget);
        expect(find.text('Vui lòng nhập email hợp lệ.'), findsOneWidget);
        expect(find.text('Số điện thoại không hợp lệ.'), findsOneWidget);
        expect(find.text('Mật khẩu phải có ít nhất 8 ký tự.'), findsOneWidget);
      },
    );

    testWidgets('ForgotPasswordScreen validates invalid email', (tester) async {
      await tester.pumpWidget(_wrapScreen(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('forgot_password_submit_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng nhập email hợp lệ.'), findsOneWidget);
    });

    testWidgets('VerifyEmailScreen shows email field and resend button', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(const VerifyEmailScreen(initialEmail: 'a@mupy.app')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kiểm tra email của bạn'), findsOneWidget);
      expect(find.text('Gửi lại email xác nhận'), findsOneWidget);
    });

    testWidgets('ResetPasswordScreen waits for recovery link without session', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapScreen(const ResetPasswordScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Đặt mật khẩu mới'), findsOneWidget);
      expect(
        find.text('Đang chờ xác thực liên kết đặt lại mật khẩu từ email...'),
        findsOneWidget,
      );
    });

    testWidgets('TransferDeviceScreen renders locked email and send button', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(const TransferDeviceScreen(initialEmail: 'owner@mupy.app')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Xác minh thiết bị mới'), findsOneWidget);
      expect(find.text('owner@mupy.app'), findsOneWidget);
      expect(find.text('Gửi email xác minh'), findsOneWidget);
    });
  });
}
