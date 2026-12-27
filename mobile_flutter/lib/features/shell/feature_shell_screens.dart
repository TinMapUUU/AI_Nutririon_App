import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/safe_screen.dart';
import '../../../shared/widgets/state_views.dart';

class FeatureShellPlaceholder extends StatelessWidget {
  const FeatureShellPlaceholder({
    required this.title,
    required this.subtitle,
    required this.icon,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final typography = context.ghTypography;

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(title: Text(title, style: typography.headline)),
      child: EmptyStateView(icon: icon, title: title, message: subtitle),
    );
  }
}

class DiaryShellScreen extends StatelessWidget {
  const DiaryShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FeatureShellPlaceholder(
      title: l10n.diaryTitle,
      subtitle: l10n.diaryEmpty,
      icon: Icons.restaurant_menu_rounded,
    );
  }
}

class ScanShellScreen extends StatelessWidget {
  const ScanShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FeatureShellPlaceholder(
      title: l10n.scanTitle,
      subtitle: l10n.scanSubtitle,
      icon: Icons.center_focus_weak_rounded,
    );
  }
}

class GardenShellScreen extends StatelessWidget {
  const GardenShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FeatureShellPlaceholder(
      title: l10n.gardenTitle,
      subtitle: l10n.gardenSubtitle,
      icon: Icons.eco_rounded,
    );
  }
}

class ProfileShellScreen extends StatelessWidget {
  const ProfileShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FeatureShellPlaceholder(
      title: l10n.profileTitle,
      subtitle: l10n.profileSubtitle,
      icon: Icons.person_outline_rounded,
    );
  }
}

class LoginShellScreen extends StatelessWidget {
  const LoginShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FeatureShellPlaceholder(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      icon: Icons.lock_outline_rounded,
    );
  }
}
