import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../data/auth_gateway.dart';
import '../../data/native_social_auth.dart';
import '../../domain/password_validation.dart';
import '../widgets/auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.error;
  bool _appleAvailable = false;

  @override
  void initState() {
    super.initState();
    unawaited(_checkAppleAvailability());
  }

  Future<void> _checkAppleAvailability() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final available = await ref
        .read(nativeAppleAuthAdapterProvider)
        .isAvailable();
    if (!mounted) return;
    setState(() => _appleAvailable = available);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailLogin() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final emailErr = isValidEmail(email) ? null : l10n.authEmailInvalid;
    final passwordErr = password.length >= kMinNewPasswordLength
        ? null
        : l10n.authPasswordTooShort;

    setState(() {
      _emailError = emailErr;
      _passwordError = passwordErr;
      _bannerMessage = null;
    });

    if (emailErr != null || passwordErr != null) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signIn(email: email, password: password);
    } on AuthGatewayException catch (error) {
      if (!mounted) return;
      final isUnconfigured = error.code == 'supabase_unconfigured';
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = isUnconfigured
            ? l10n.authSupabaseUnconfigured
            : l10n.authLoginFailed;
      });
    } catch (_) {
      if (!mounted) return;
      final syncCode = ref.read(authControllerProvider).syncErrorCode;
      if (syncCode == 'device_transfer_required') {
        return;
      }
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authBackendUnavailable;
      });
    }
  }

  Future<void> _handleGoogleLogin() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _bannerMessage = null);

    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWithGoogle();
      if (!mounted) return;
      if (result == 'cancelled') {
        setState(() {
          _bannerKind = AuthBannerKind.info;
          _bannerMessage = l10n.authGoogleCancelled;
        });
      }
    } on NativeGoogleSignInException catch (error) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = switch (error.kind) {
          GoogleSignInFailureKind.playServicesUnavailable =>
            l10n.authGooglePlayServices,
          GoogleSignInFailureKind.developerError =>
            l10n.authGoogleDeveloperError,
          GoogleSignInFailureKind.networkError => l10n.errorNetwork,
          _ => l10n.authGoogleFailed,
        };
      });
    } on AuthGatewayException catch (error) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = error.code == 'supabase_unconfigured'
            ? l10n.authSupabaseUnconfigured
            : l10n.authGoogleFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authGoogleFailed;
      });
    }
  }

  Future<void> _handleAppleLogin() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _bannerMessage = null);
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWithApple();
      if (!mounted) return;
      if (result == 'cancelled') {
        setState(() {
          _bannerKind = AuthBannerKind.info;
          _bannerMessage = l10n.authAppleCancelled;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authAppleFailed;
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
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      children: <Widget>[
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('login_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        AuthTextField(
          key: const ValueKey<String>('login_email_field'),
          controller: _emailController,
          label: l10n.authEmailLabel,
          hint: l10n.authEmailPlaceholder,
          errorText: _emailError,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.email],
          prefixIcon: Icons.mail_outline_rounded,
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('login_password_field'),
          controller: _passwordController,
          label: l10n.authPasswordLabel,
          hint: l10n.authPasswordPlaceholder,
          errorText: _passwordError,
          enabled: !isLoading,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.password],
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
          onSubmitted: (_) => _handleEmailLogin(),
        ),
        SizedBox(height: spacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const ValueKey<String>('login_forgot_password_button'),
            onPressed: isLoading
                ? null
                : () => context.go(RoutePaths.forgotPassword),
            child: Text(
              l10n.authForgotPasswordLink,
              style: typography.label.copyWith(color: colors.brandPrimary),
            ),
          ),
        ),
        SizedBox(height: spacing.sm),
        GreenhouseButton(
          key: const ValueKey<String>('login_submit_button'),
          label: l10n.actionSignIn,
          onPressed: isLoading ? null : _handleEmailLogin,
        ),
        SizedBox(height: spacing.lg),
        Row(
          children: <Widget>[
            Expanded(child: Divider(color: colors.borderSubtle)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.md),
              child: Text(l10n.authOrDivider, style: typography.caption),
            ),
            Expanded(child: Divider(color: colors.borderSubtle)),
          ],
        ),
        SizedBox(height: spacing.lg),
        GreenhouseButton(
          key: const ValueKey<String>('login_google_button'),
          label: l10n.authGoogleContinue,
          icon: Icons.account_circle_outlined,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: isLoading ? null : _handleGoogleLogin,
        ),
        if (_appleAvailable) ...<Widget>[
          SizedBox(height: spacing.md),
          GreenhouseButton(
            key: const ValueKey<String>('login_apple_button'),
            label: l10n.authAppleContinue,
            icon: Icons.apple,
            variant: GreenhouseButtonVariant.secondary,
            onPressed: isLoading ? null : _handleAppleLogin,
          ),
        ],
        SizedBox(height: spacing.lg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(l10n.authNoAccount, style: typography.bodyMuted),
            TextButton(
              key: const ValueKey<String>('login_register_button'),
              onPressed: isLoading
                  ? null
                  : () => context.go(RoutePaths.register),
              child: Text(
                l10n.authRegisterLink,
                style: typography.label.copyWith(color: colors.brandPrimary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
