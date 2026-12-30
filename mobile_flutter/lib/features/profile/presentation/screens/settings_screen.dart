import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../authentication/domain/auth_methods.dart';
import '../../domain/profile_models.dart';

const String kMupyDisplayVersion = '2.0.0';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _checkingUpdate = false;
  bool _deletingAccount = false;

  Future<void> _showLegalDialog({
    required String title,
    required String url,
  }) async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SelectableText(url),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: url)));
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(SnackBar(content: Text(l10n.settingsUrlCopied)));
            },
            child: Text(l10n.settingsCopyUrl),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.actionCancel),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCheckUpdate() async {
    if (_checkingUpdate) return;
    final l10n = AppLocalizations.of(context);
    final env = ref.read(appEnvProvider);
    setState(() => _checkingUpdate = true);
    try {
      final info = await ref.read(profileRepositoryProvider).checkAppVersion();
      if (!mounted) return;
      final status = evaluateAppVersion(
        currentVersion: kMupyDisplayVersion,
        serverInfo: info,
        featureEnabled: env.enableInAppUpdateCheck,
      );
      final msg = switch (status) {
        AppUpdateStatus.upToDate => l10n.settingsUpToDate,
        AppUpdateStatus.optionalUpdate => l10n.settingsOptionalUpdate(
          info.latestVersion,
        ),
        AppUpdateStatus.forceUpdate => l10n.settingsForceUpdate(
          info.minVersion,
        ),
      };
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.errorNetwork)));
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _handleDeleteAccountFlow() async {
    final l10n = AppLocalizations.of(context);
    final step1 = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey<String>('settings_delete_dialog_step1'),
        title: Text(l10n.settingsDeleteStep1Title),
        content: Text(l10n.settingsDeleteStep1Body),
        actions: <Widget>[
          TextButton(
            key: const ValueKey<String>('settings_delete_cancel_1'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            key: const ValueKey<String>('settings_delete_continue_1'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.settingsDeleteContinue,
              style: TextStyle(color: context.ghColors.error),
            ),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey<String>('settings_delete_dialog_step2'),
        title: Text(l10n.settingsDeleteStep2Title),
        content: Text(l10n.settingsDeleteStep2Body),
        actions: <Widget>[
          TextButton(
            key: const ValueKey<String>('settings_delete_cancel_2'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('settings_delete_confirm_2'),
            style: FilledButton.styleFrom(
              backgroundColor: context.ghColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsDeleteConfirm),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) return;

    setState(() => _deletingAccount = true);
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.settingsDeleteSuccess)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.settingsDeleteFailed)));
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);
    final env = ref.watch(appEnvProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = ref.watch(localeProvider);

    final providers = getSupabaseAuthProviders(auth.session);
    final googleOnly =
        isGoogleOnlyUser(auth.session) && !auth.passwordAuthEnabled;
    final maskedPhone = auth.backendUser?.phone?.trim();
    final phoneDisplay = (maskedPhone != null && maskedPhone.isNotEmpty)
        ? maskedPhone
        : l10n.settingsPhoneMissing;

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.settingsTitle, style: typography.headline),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.sm,
          spacing.lg,
          spacing.xxl,
        ),
        children: <Widget>[
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.settingsAccountSection, style: typography.title),
                  SizedBox(height: spacing.sm),
                  if (providers.isNotEmpty) ...<Widget>[
                    Wrap(
                      spacing: spacing.xs,
                      runSpacing: spacing.xs,
                      children: <Widget>[
                        for (final p in providers)
                          Chip(
                            label: Text(p.toUpperCase()),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    SizedBox(height: spacing.xs),
                  ],
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.phone_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.settingsPhoneLabel),
                    trailing: Text(phoneDisplay, style: typography.bodyMuted),
                  ),
                  ListTile(
                    key: const ValueKey<String>(
                      'settings_change_password_tile',
                    ),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.lock_outline_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(
                      googleOnly
                          ? l10n.settingsCreatePasswordTile
                          : l10n.settingsPasswordTile,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.changePassword),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.settingsAppSection, style: typography.title),
                  SizedBox(height: spacing.xs),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isDark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.actionSwitchTheme),
                    trailing: Switch(
                      value: isDark,
                      onChanged: (_) =>
                          ref.read(themeModeProvider.notifier).toggle(),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.translate_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.actionSwitchLanguage),
                    trailing: Text(
                      locale.languageCode.toUpperCase(),
                      style: typography.label.copyWith(
                        color: colors.brandPrimary,
                      ),
                    ),
                    onTap: () => ref.read(localeProvider.notifier).toggle(),
                  ),
                  ListTile(
                    key: const ValueKey<String>('settings_check_update_tile'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.system_update_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.settingsUpdateCheckTile),
                    subtitle: Text(
                      '${l10n.settingsVersionLabel}: v$kMupyDisplayVersion',
                      style: typography.caption,
                    ),
                    trailing: _checkingUpdate
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: _checkingUpdate ? null : _handleCheckUpdate,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.settingsLegalSection, style: typography.title),
                  SizedBox(height: spacing.xs),
                  ListTile(
                    key: const ValueKey<String>('settings_terms_tile'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.description_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.settingsTermsTile),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => _showLegalDialog(
                      title: l10n.settingsTermsTile,
                      url: env.termsOfUseUrl,
                    ),
                  ),
                  ListTile(
                    key: const ValueKey<String>('settings_privacy_tile'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.privacy_tip_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.settingsPrivacyTile),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => _showLegalDialog(
                      title: l10n.settingsPrivacyTile,
                      url: env.privacyPolicyUrl,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            key: const ValueKey<String>('settings_danger_zone_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.settingsDangerSection,
                  style: typography.title.copyWith(color: colors.error),
                ),
                SizedBox(height: spacing.sm),
                GreenhouseButton(
                  key: const ValueKey<String>('settings_delete_account_btn'),
                  label: l10n.settingsDeleteAccountCta,
                  variant: GreenhouseButtonVariant.secondary,
                  icon: Icons.delete_forever_outlined,
                  isLoading: _deletingAccount,
                  onPressed: _deletingAccount ? null : _handleDeleteAccountFlow,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
