import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../domain/password_validation.dart';
import '../widgets/auth_scaffold.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _preparing = false;
  bool _ready = false;
  bool _completed = false;
  bool _obscurePassword = true;
  String? _passwordError;
  String? _confirmError;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.info;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_prepareRecoverySession);
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _prepareRecoverySession() async {
    final pendingUrl = ref
        .read(pendingAuthCallbackBufferProvider)
        .consumePasswordRecovery();
    if (pendingUrl == null) {
      final hasSession = ref.read(authControllerProvider).hasSession;
      if (!mounted) return;
      setState(() {
        _ready = hasSession;
        if (!hasSession) {
          _bannerKind = AuthBannerKind.info;
          _bannerMessage = AppLocalizations.of(context).resetPasswordWaiting;
        }
      });
      return;
    }

    setState(() {
      _preparing = true;
      _bannerMessage = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .preparePasswordRecovery(pendingUrl);
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ready = false;
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = AppLocalizations.of(context).resetPasswordInvalidLink;
      });
    } finally {
      if (mounted) {
        setState(() => _preparing = false);
      }
    }
  }

  Future<void> _handleUpdatePassword() async {
    final l10n = AppLocalizations.of(context);
    final password = _passwordController.text;
    final confirmation = _confirmController.text;

    final issue = validateNewPassword(password, confirmation);
    setState(() {
      _passwordError = issue == NewPasswordIssue.tooShort
          ? l10n.authPasswordTooShort
          : null;
      _confirmError = issue == NewPasswordIssue.mismatch
          ? l10n.resetPasswordMismatch
          : null;
      _bannerMessage = null;
    });

    if (issue != null) return;

    try {
      await ref.read(authControllerProvider.notifier).updatePassword(password);
      if (!mounted) return;
      setState(() {
        _completed = true;
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.resetPasswordSuccess;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.resetPasswordFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );
    final hasSession = ref.watch(
      authControllerProvider.select((s) => s.hasSession),
    );
    final canSubmit = (_ready || hasSession) && !_completed && !isLoading;

    return AuthScaffold(
      title: l10n.resetPasswordTitle,
      subtitle: l10n.resetPasswordSubtitle,
      children: <Widget>[
        if (_preparing) ...<Widget>[
          const Center(child: CircularProgressIndicator()),
          SizedBox(height: spacing.lg),
        ],
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('reset_password_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        if (!_completed) ...<Widget>[
          AuthTextField(
            key: const ValueKey<String>('reset_password_new_field'),
            controller: _passwordController,
            label: l10n.resetPasswordNewLabel,
            hint: l10n.authPasswordPlaceholder,
            errorText: _passwordError,
            enabled: canSubmit,
            obscureText: _obscurePassword,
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
          ),
          SizedBox(height: spacing.lg),
          AuthTextField(
            key: const ValueKey<String>('reset_password_confirm_field'),
            controller: _confirmController,
            label: l10n.resetPasswordConfirmLabel,
            hint: l10n.authPasswordPlaceholder,
            errorText: _confirmError,
            enabled: canSubmit,
            obscureText: _obscurePassword,
            prefixIcon: Icons.lock_outline_rounded,
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
            onSubmitted: (_) => _handleUpdatePassword(),
          ),
          SizedBox(height: spacing.xl),
          GreenhouseButton(
            key: const ValueKey<String>('reset_password_submit_button'),
            label: l10n.resetPasswordSubmit,
            onPressed: canSubmit ? _handleUpdatePassword : null,
          ),
          SizedBox(height: spacing.md),
          GreenhouseButton(
            label: l10n.resetPasswordRequestNewLink,
            variant: GreenhouseButtonVariant.secondary,
            onPressed: () => context.go(RoutePaths.forgotPassword),
          ),
        ] else ...<Widget>[
          GreenhouseButton(
            label: l10n.actionSignIn,
            onPressed: () => context.go(RoutePaths.login),
          ),
        ],
      ],
    );
  }
}
