import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../data/auth_gateway.dart';
import '../../domain/password_validation.dart';
import '../widgets/auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phoneRaw = _phoneController.text.trim();
    final password = _passwordController.text;

    final nameErr = name.length < 2 ? l10n.registerNameRequired : null;
    final emailErr = isValidEmail(email) ? null : l10n.authEmailInvalid;
    final phoneErr = phoneRaw.isNotEmpty && !isValidVietnamPhone(phoneRaw)
        ? l10n.registerPhoneInvalid
        : null;
    final passwordErr =
        validateNewPassword(password) == NewPasswordIssue.tooShort
        ? l10n.authPasswordTooShort
        : null;

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _phoneError = phoneErr;
      _passwordError = passwordErr;
      _bannerMessage = null;
    });

    if (nameErr != null ||
        emailErr != null ||
        phoneErr != null ||
        passwordErr != null) {
      return;
    }

    try {
      final hasSession = await ref
          .read(authControllerProvider.notifier)
          .signUp(
            email: email,
            password: password,
            name: name,
            phone: phoneRaw.isEmpty ? null : normalizePhoneNumber(phoneRaw),
          );
      if (!mounted) return;
      if (!hasSession) {
        final encodedEmail = Uri.encodeQueryComponent(email);
        context.go('${RoutePaths.verifyEmail}?email=$encodedEmail');
      }
    } on AuthGatewayException catch (error) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = error.code == 'supabase_unconfigured'
            ? l10n.authSupabaseUnconfigured
            : l10n.registerFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.registerFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );

    return AuthScaffold(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      children: <Widget>[
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('register_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        AuthTextField(
          key: const ValueKey<String>('register_name_field'),
          controller: _nameController,
          label: l10n.registerNameLabel,
          hint: l10n.registerNamePlaceholder,
          errorText: _nameError,
          enabled: !isLoading,
          textInputAction: TextInputAction.next,
          prefixIcon: Icons.person_outline_rounded,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('register_email_field'),
          controller: _emailController,
          label: l10n.authEmailLabel,
          hint: l10n.authEmailPlaceholder,
          errorText: _emailError,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          prefixIcon: Icons.mail_outline_rounded,
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('register_phone_field'),
          controller: _phoneController,
          label: l10n.registerPhoneOptionalLabel,
          hint: l10n.registerPhonePlaceholder,
          errorText: _phoneError,
          enabled: !isLoading,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          prefixIcon: Icons.phone_outlined,
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('register_password_field'),
          controller: _passwordController,
          label: l10n.authPasswordLabel,
          hint: l10n.authPasswordPlaceholder,
          errorText: _passwordError,
          enabled: !isLoading,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          prefixIcon: Icons.lock_outline_rounded,
          suffixIcon: IconButton(
            tooltip: _obscurePassword
                ? l10n.authPasswordShow
                : l10n.authPasswordHide,
            onPressed: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 18,
              color: colors.textSecondary,
            ),
          ),
          onChanged: (_) {
            if (_passwordError != null) setState(() => _passwordError = null);
          },
          onSubmitted: (_) => _handleRegister(),
        ),
        SizedBox(height: spacing.xl),
        GreenhouseButton(
          key: const ValueKey<String>('register_submit_button'),
          label: l10n.registerSubmit,
          onPressed: isLoading ? null : _handleRegister,
        ),
        SizedBox(height: spacing.lg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(l10n.authHasAccount, style: typography.bodyMuted),
            TextButton(
              onPressed: isLoading ? null : () => context.go(RoutePaths.login),
              child: Text(
                l10n.authBackToLogin,
                style: typography.label.copyWith(color: colors.brandPrimary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
