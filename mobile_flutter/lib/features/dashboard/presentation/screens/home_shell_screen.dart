import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';

class HomeShellScreen extends ConsumerWidget {
  const HomeShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return SafeScreen(
      applyBottomInset: false,
      child: ListView(
        padding: EdgeInsets.all(spacing.lg),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.homeGreeting, style: typography.headline),
                    SizedBox(height: spacing.xs),
                    Text(l10n.homeSubtitle, style: typography.bodyMuted),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey<String>('toggle_theme_button'),
                tooltip: l10n.actionSwitchTheme,
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  themeMode == ThemeMode.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  color: colors.brandPrimary,
                ),
              ),
              TextButton(
                key: const ValueKey<String>('toggle_locale_button'),
                onPressed: () => ref.read(localeProvider.notifier).toggle(),
                child: Text(
                  locale.languageCode.toUpperCase(),
                  style: typography.label.copyWith(color: colors.brandPrimary),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.xl),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.homeCaloriesLabel, style: typography.label),
                SizedBox(height: spacing.sm),
                Text('0 / 2,000 kcal', style: typography.metricLarge),
                SizedBox(height: spacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _MacroBadge(
                        label: l10n.homeMacroProtein,
                        value: '0 g',
                        accent: colors.macroProtein,
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: _MacroBadge(
                        label: l10n.homeMacroCarbs,
                        value: '0 g',
                        accent: colors.macroCarbs,
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: _MacroBadge(
                        label: l10n.homeMacroFat,
                        value: '0 g',
                        accent: colors.macroFat,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.water_drop_outlined,
                  color: colors.macroWater,
                  size: 28,
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.homeWaterLabel, style: typography.title),
                      SizedBox(height: spacing.xs),
                      Text(
                        '0 / 2,000 ml',
                        style: typography.metricSmall.copyWith(
                          color: colors.macroWater,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseButton(
            label: l10n.homeRecipesCta,
            icon: Icons.menu_book_rounded,
            variant: GreenhouseButtonVariant.accent,
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  const _MacroBadge({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: typography.caption.copyWith(color: accent)),
          SizedBox(height: spacing.xs),
          Text(value, style: typography.metricSmall),
        ],
      ),
    );
  }
}
