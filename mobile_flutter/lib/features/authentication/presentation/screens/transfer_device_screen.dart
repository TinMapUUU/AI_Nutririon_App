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

class TransferDeviceScreen extends ConsumerStatefulWidget {
  const TransferDeviceScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<TransferDeviceScreen> createState() =>
      _TransferDeviceScreenState();
}

class _TransferDeviceScreenState extends ConsumerState<TransferDeviceScreen> {
  String? _bannerMessage;
  AuthBannerKind _bannerKind = AuthBannerKind.info;
  bool _sent = false;
  bool _completing = false;

  String get _effectiveEmail {
    final fromParam = widget.initialEmail.trim();
    if (fromParam.isNotEmpty) return fromParam;
    return ref.read(authControllerProvider).session?.email.trim() ?? '';
  }

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_consumePendingCallback);
  }

  Future<void> _consumePendingCallback() async {
    final pendingUrl = ref
        .read(pendingAuthCallbackBufferProvider)
        .consumeDeviceTransfer();
    if (pendingUrl == null || !mounted) return;

    final l10n = AppLocalizations.of(context);
    setState(() {
      _completing = true;
      _bannerMessage = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .completeDeviceTransfer(pendingUrl);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.transferDeviceFailed;
      });
    } finally {
      if (mounted) {
        setState(() => _completing = false);
      }
    }
  }

  Future<void> _sendVerification() async {
    final l10n = AppLocalizations.of(context);
    final email = _effectiveEmail;
    if (!isValidEmail(email)) {
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.authEmailInvalid;
      });
      return;
    }

    setState(() => _bannerMessage = null);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestDeviceTransferOtp(email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _bannerKind = AuthBannerKind.success;
        _bannerMessage = l10n.transferDeviceSent;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerKind = AuthBannerKind.error;
        _bannerMessage = l10n.transferDeviceFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );
    final email = _effectiveEmail;

    return AuthScaffold(
      title: l10n.transferDeviceTitle,
      subtitle: l10n.transferDeviceSubtitle,
      children: <Widget>[
        if (_completing) ...<Widget>[
          const Center(child: CircularProgressIndicator()),
          SizedBox(height: spacing.lg),
        ],
        if (email.isNotEmpty) ...<Widget>[
          Text(
            email,
            key: const ValueKey<String>('transfer_device_email'),
            style: typography.title,
          ),
          SizedBox(height: spacing.lg),
        ],
        if (_bannerMessage != null) ...<Widget>[
          AuthStatusBanner(
            key: const ValueKey<String>('transfer_device_banner'),
            message: _bannerMessage!,
            kind: _bannerKind,
          ),
          SizedBox(height: spacing.lg),
        ],
        GreenhouseButton(
          key: const ValueKey<String>('transfer_device_send_button'),
          label: l10n.transferDeviceSend,
          onPressed: (!isValidEmail(email) || isLoading || _completing || _sent)
              ? null
              : _sendVerification,
        ),
        SizedBox(height: spacing.md),
        GreenhouseButton(
          label: l10n.authBackToLogin,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: () async {
            await ref.read(authControllerProvider.notifier).signOut();
            if (context.mounted) {
              context.go(RoutePaths.login);
            }
          },
        ),
      ],
    );
  }
}
