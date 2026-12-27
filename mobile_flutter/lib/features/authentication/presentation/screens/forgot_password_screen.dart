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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  String? _emailError;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.info;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    if (!isValidEmail(email)) {
      setState(() {
        _emailError = l10n.authEmailInvalid;
        _bannerMessage = null;
      });
      return;
    }

    setState(() {
      _emailError = null;
      _bannerMessage = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.forgotPasswordSuccess;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.forgotPasswordFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );

    return AuthScaffold(
      title: l10n.forgotPasswordTitle,
      subtitle: l10n.forgotPasswordSubtitle,
      children: <Widget>[
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('forgot_password_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        AuthTextField(
          key: const ValueKey<String>('forgot_password_email_field'),
          controller: _emailController,
          label: l10n.authEmailLabel,
          hint: l10n.authEmailPlaceholder,
          errorText: _emailError,
          enabled: !isLoading,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          prefixIcon: Icons.mail_outline_rounded,
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
          onSubmitted: (_) => _handleSubmit(),
        ),
        SizedBox(height: spacing.xl),
        GreenhouseButton(
          key: const ValueKey<String>('forgot_password_submit_button'),
          label: l10n.forgotPasswordSubmit,
          onPressed: isLoading ? null : _handleSubmit,
        ),
        SizedBox(height: spacing.md),
        GreenhouseButton(
          label: l10n.authBackToLogin,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: () => context.go(RoutePaths.login),
        ),
      ],
    );
  }
}
