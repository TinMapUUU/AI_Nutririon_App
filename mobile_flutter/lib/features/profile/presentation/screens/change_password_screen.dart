import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../authentication/domain/auth_methods.dart';
import '../../../authentication/domain/password_validation.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  String? _localError;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool isGoogleOnly}) async {
    final l10n = AppLocalizations.of(context);
    final current = _currentCtrl.text;
    final next = _newCtrl.text;
    final confirm = _confirmCtrl.text;

    if (!isGoogleOnly && current.isEmpty) {
      setState(() => _localError = l10n.changePwCurrentRequired);
      return;
    }

    final issue = validateNewPassword(next, confirm);
    if (issue == NewPasswordIssue.tooShort) {
      setState(() => _localError = l10n.authPasswordTooShort);
      return;
    }
    if (issue == NewPasswordIssue.mismatch) {
      setState(() => _localError = l10n.resetPasswordMismatch);
      return;
    }

    setState(() => _localError = null);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changeOrCreatePassword(
            currentPassword: isGoogleOnly ? null : current,
            newPassword: next,
          );
      if (!mounted) return;
      unawaited(GreenhouseHaptics.light(context));
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.changePwSuccess)));
      if (context.canPop()) {
        context.pop();
      }
    } on AuthGatewayException catch (error) {
      if (!mounted) return;
      final isWrongCreds =
          error.status == 400 ||
          error.code == 'invalid_credentials' ||
          error.code == 'invalid_grant';
      setState(
        () => _localError = isWrongCreds
            ? l10n.changePwWrongCurrent
            : l10n.changePwFailed,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _localError = l10n.changePwFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);

    final googleOnly =
        isGoogleOnlyUser(auth.session) && !auth.passwordAuthEnabled;

    return SafeScreen(
      applyBottomInset: true,
      appBar: AppBar(
        title: Text(
          googleOnly ? l10n.createPwTitle : l10n.changePwTitle,
          style: typography.headline,
        ),
      ),
      child: ListView(
        padding: EdgeInsets.all(spacing.lg),
        children: <Widget>[
          Text(
            googleOnly ? l10n.createPwSubtitle : l10n.changePwSubtitle,
            style: typography.bodyMuted,
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (!googleOnly) ...<Widget>[
                  TextField(
                    key: const ValueKey<String>('change_pw_current_field'),
                    controller: _currentCtrl,
                    obscureText: !_showCurrent,
                    autofillHints: const <String>[AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: l10n.changePwCurrentLabel,
                      suffixIcon: IconButton(
                        tooltip: _showCurrent
                            ? l10n.authPasswordHide
                            : l10n.authPasswordShow,
                        onPressed: () =>
                            setState(() => _showCurrent = !_showCurrent),
                        icon: Icon(
                          _showCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.md),
                ],
                TextField(
                  key: const ValueKey<String>('change_pw_new_field'),
                  controller: _newCtrl,
                  obscureText: !_showNew,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: l10n.resetPasswordNewLabel,
                    hintText: l10n.authPasswordPlaceholder,
                    suffixIcon: IconButton(
                      tooltip: _showNew
                          ? l10n.authPasswordHide
                          : l10n.authPasswordShow,
                      onPressed: () => setState(() => _showNew = !_showNew),
                      icon: Icon(
                        _showNew
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: spacing.md),
                TextField(
                  key: const ValueKey<String>('change_pw_confirm_field'),
                  controller: _confirmCtrl,
                  obscureText: !_showConfirm,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: l10n.resetPasswordConfirmLabel,
                    suffixIcon: IconButton(
                      tooltip: _showConfirm
                          ? l10n.authPasswordHide
                          : l10n.authPasswordShow,
                      onPressed: () =>
                          setState(() => _showConfirm = !_showConfirm),
                      icon: Icon(
                        _showConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                if (_localError != null) ...<Widget>[
                  SizedBox(height: spacing.md),
                  Text(
                    _localError!,
                    key: const ValueKey<String>('change_pw_error'),
                    style: typography.caption.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                SizedBox(height: spacing.lg),
                GreenhouseButton(
                  key: const ValueKey<String>('change_pw_submit_btn'),
                  label: googleOnly ? l10n.createPwSubmit : l10n.changePwSubmit,
                  isLoading: auth.isLoading,
                  onPressed: auth.isLoading
                      ? null
                      : () => unawaited(_submit(isGoogleOnly: googleOnly)),
                ),
                if (!googleOnly) ...<Widget>[
                  SizedBox(height: spacing.sm),
                  TextButton(
                    key: const ValueKey<String>('change_pw_forgot_link'),
                    onPressed: () => context.push(RoutePaths.forgotPassword),
                    child: Text(l10n.authForgotPasswordLink),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
