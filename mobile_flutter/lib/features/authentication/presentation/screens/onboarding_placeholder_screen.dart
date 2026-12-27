import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../widgets/auth_scaffold.dart';

/// Temporary Phase 3B placeholder for authenticated users whose 5-field
/// onboarding profile is incomplete. Replaced by the full Onboarding flow in
/// Phase 4.
class OnboardingPlaceholderScreen extends ConsumerWidget {
  const OnboardingPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;

    return AuthScaffold(
      title: l10n.onboardingPlaceholderTitle,
      subtitle: l10n.onboardingPlaceholderSubtitle,
      children: <Widget>[
        AuthStatusBanner(
          message: l10n.onboardingPlaceholderSubtitle,
          kind: AuthBannerKind.info,
        ),
        SizedBox(height: spacing.xl),
        GreenhouseButton(
          key: const ValueKey<String>('onboarding_sign_out_button'),
          label: l10n.actionSignOut,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
        ),
      ],
    );
  }
}
