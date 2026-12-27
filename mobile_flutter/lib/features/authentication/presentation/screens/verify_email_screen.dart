import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../data/auth_gateway.dart';
import '../../domain/email_verification.dart';
import '../../domain/password_validation.dart';
import '../widgets/auth_scaffold.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  Timer? _countdownTimer;
  int _secondsRemaining = 0;
  bool _verifyingCallback = false;
  bool _verified = false;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.info;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_consumePendingCallbackIfPresent);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _consumePendingCallbackIfPresent() async {
    final pendingUrl = ref
        .read(pendingAuthCallbackBufferProvider)
        .consumeEmailVerification();
    if (pendingUrl == null || !mounted) return;

    final l10n = AppLocalizations.of(context);
    setState(() {
      _verifyingCallback = true;
      _bannerMessage = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .completeEmailVerification(pendingUrl);
      if (!mounted) return;
      setState(() {
        _verified = true;
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.verifyEmailSuccess;
      });
    } on AuthGatewayException {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.verifyEmailInvalidLink;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verified = ref.read(authControllerProvider).hasSession;
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = _verified
            ? l10n.verifyEmailBackendPending
            : l10n.verifyEmailInvalidLink;
      });
    } finally {
      if (mounted) {
        setState(() => _verifyingCallback = false);
      }
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = kEmailResendCountdownSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  Future<void> _handleResend() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    if (!isValidEmail(email)) {
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authEmailInvalid;
      });
      return;
    }

    try {
      await ref
          .read(authControllerProvider.notifier)
          .resendSignUpConfirmation(email);
      if (!mounted) return;
      _startCountdown();
      setState(() {
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.verifyEmailResendSuccess;
      });
    } on AuthGatewayException catch (error) {
      if (!mounted) return;
      final kind = classifyEmailResendError(
        status: error.status,
        code: error.code,
        message: error.message,
      );
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = _messageForResendKind(kind, l10n);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.verifyEmailResendFailed;
      });
    }
  }

  Future<void> _retryBackendSync() async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(authControllerProvider.notifier).syncBackend(session);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.verifyEmailBackendPending;
      });
    }
  }

  String _messageForResendKind(
    EmailResendErrorKind kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    EmailResendErrorKind.rateLimitUser => l10n.verifyEmailResendRateLimitUser,
    EmailResendErrorKind.rateLimitProject =>
      l10n.verifyEmailResendRateLimitProject,
    EmailResendErrorKind.alreadyConfirmed => l10n.verifyEmailAlreadyConfirmed,
    EmailResendErrorKind.emailNotConfirmed => l10n.verifyEmailNotConfirmedYet,
    EmailResendErrorKind.networkError => l10n.errorNetwork,
    EmailResendErrorKind.smtpError => l10n.verifyEmailSmtpError,
    EmailResendErrorKind.unknown => l10n.verifyEmailResendFailed,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final hasSession = ref.watch(
      authControllerProvider.select((s) => s.hasSession),
    );
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );

    final resendLabel = _secondsRemaining > 0
        ? l10n.verifyEmailResendCountdown(_secondsRemaining)
        : l10n.verifyEmailResend;

    return AuthScaffold(
      title: l10n.verifyEmailTitle,
      subtitle: l10n.verifyEmailSubtitle,
      children: <Widget>[
        if (_verifyingCallback) ...<Widget>[
          const Center(child: CircularProgressIndicator()),
          SizedBox(height: spacing.lg),
        ],
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('verify_email_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        AuthTextField(
          key: const ValueKey<String>('verify_email_field'),
          controller: _emailController,
          label: l10n.authEmailLabel,
          hint: l10n.authEmailPlaceholder,
          keyboardType: TextInputType.emailAddress,
          enabled: !isLoading && !_verifyingCallback,
          prefixIcon: Icons.mail_outline_rounded,
        ),
        SizedBox(height: spacing.xl),
        if (_verified && hasSession) ...<Widget>[
          GreenhouseButton(
            label: l10n.verifyEmailRetryBackend,
            onPressed: isLoading ? null : _retryBackendSync,
          ),
          SizedBox(height: spacing.md),
        ],
        GreenhouseButton(
          key: const ValueKey<String>('verify_email_resend_button'),
          label: resendLabel,
          onPressed: (_secondsRemaining > 0 || isLoading || _verifyingCallback)
              ? null
              : _handleResend,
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
