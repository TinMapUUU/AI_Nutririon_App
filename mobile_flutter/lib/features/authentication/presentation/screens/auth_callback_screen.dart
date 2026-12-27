import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../domain/google_oauth_completion.dart';
import '../widgets/auth_scaffold.dart';

class AuthCallbackScreen extends ConsumerStatefulWidget {
  const AuthCallbackScreen({super.key});

  @override
  ConsumerState<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends ConsumerState<AuthCallbackScreen> {
  bool _processing = true;
  bool _succeeded = false;
  bool _backendPending = false;
  String? _pendingUrl;
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.info;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_processCallback);
  }

  Future<void> _processCallback() async {
    final l10n = AppLocalizations.of(context);
    final url =
        _pendingUrl ??
        ref.read(pendingAuthCallbackBufferProvider).consumeGoogleOAuth();
    _pendingUrl = url;

    if (url == null) {
      setState(() {
        _processing = false;
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authCallbackInvalidLink;
      });
      return;
    }

    setState(() {
      _processing = true;
      _backendPending = false;
      _bannerMessage = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).completeGoogleOAuth(url);
      if (!mounted) return;
      setState(() {
        _succeeded = true;
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.authCallbackSuccess;
      });
    } on GoogleOAuthCallbackException {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authCallbackInvalidLink;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _backendPending = ref.read(authControllerProvider).hasSession;
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = _backendPending
            ? l10n.authCallbackBackendPending
            : l10n.authCallbackInvalidLink;
      });
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;

    return AuthScaffold(
      title: l10n.authCallbackTitle,
      subtitle: _succeeded ? l10n.authCallbackSuccess : l10n.loginSubtitle,
      children: <Widget>[
        if (_processing) ...<Widget>[
          const Center(child: CircularProgressIndicator()),
          SizedBox(height: spacing.lg),
        ],
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('auth_callback_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        if (_backendPending) ...<Widget>[
          GreenhouseButton(
            label: l10n.authCallbackRetryBackend,
            onPressed: _processing ? null : _processCallback,
          ),
          SizedBox(height: spacing.md),
        ],
        GreenhouseButton(
          label: l10n.authBackToLogin,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: () => context.go(RoutePaths.login),
        ),
      ],
    );
  }
}
