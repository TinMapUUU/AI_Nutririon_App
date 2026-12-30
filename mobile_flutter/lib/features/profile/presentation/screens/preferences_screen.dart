import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../domain/profile_models.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  static const List<String> _presetAllergies = <String>[
    'peanut',
    'shellfish',
    'dairy',
    'egg',
    'gluten',
    'soy',
    'sesame',
  ];

  static const List<String> _presetDiets = <String>[
    'eat_clean',
    'low_carb',
    'high_protein',
    'vegetarian',
    'vegan',
    'keto',
    'intermittent_fasting',
  ];

  static const List<String> _presetCuisines = <String>[
    'vietnamese',
    'japanese',
    'korean',
    'mediterranean',
    'thai',
    'western',
  ];

  static const List<String> _presetHealthConditions = <String>[
    'Hypertension',
    'Prediabetes',
    'High Cholesterol',
    'Gout',
    'Gastritis',
  ];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(preferencesControllerProvider.notifier).load());
    });
  }

  Future<void> _showAddCustomDialog({
    required String title,
    required ValueChanged<String> onAdd,
  }) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _CustomTagDialog(title: title),
    );
    if (value == null || value.isEmpty || !mounted) return;
    onAdd(value);
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    final ok = await ref.read(preferencesControllerProvider.notifier).save();
    if (!mounted) return;
    if (ok) {
      unawaited(GreenhouseHaptics.light(context));
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(ok ? l10n.prefsSavedSuccess : l10n.errorNetwork),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final state = ref.watch(preferencesControllerProvider);
    final controller = ref.read(preferencesControllerProvider.notifier);
    final data = state.data;

    final healthSelected = data.healthConditions
        .map((e) => e.condition)
        .toList(growable: false);

    return SafeScreen(
      applyBottomInset: true,
      appBar: AppBar(title: Text(l10n.prefsTitle, style: typography.headline)),
      child: Column(
        children: <Widget>[
          Expanded(
            child: state.isLoading
                ? ListView(
                    padding: EdgeInsets.all(spacing.lg),
                    children: <Widget>[
                      const GreenhouseSkeleton(height: 110),
                      SizedBox(height: spacing.md),
                      const GreenhouseSkeleton(height: 110),
                      SizedBox(height: spacing.md),
                      const GreenhouseSkeleton(height: 110),
                    ],
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      spacing.lg,
                      spacing.sm,
                      spacing.lg,
                      spacing.lg,
                    ),
                    children: <Widget>[
                      Text(l10n.prefsSubtitle, style: typography.bodyMuted),
                      if (state.errorFailure != null) ...<Widget>[
                        SizedBox(height: spacing.md),
                        GreenhouseCard(
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.error_outline_rounded,
                                color: colors.error,
                              ),
                              SizedBox(width: spacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.errorNetwork,
                                  style: typography.caption.copyWith(
                                    color: colors.error,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: controller.load,
                                child: Text(l10n.actionRetry),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: spacing.md),
                      _ChipSectionCard(
                        sectionKey: 'allergies',
                        title: l10n.prefsAllergiesTitle,
                        presets: _presetAllergies,
                        selected: data.allergies,
                        maxCount: UserPersonalizationModel.maxAllergies,
                        onToggle: controller.toggleAllergy,
                        onAddCustom: () => _showAddCustomDialog(
                          title: l10n.prefsAllergiesTitle,
                          onAdd: controller.toggleAllergy,
                        ),
                      ),
                      SizedBox(height: spacing.md),
                      _ChipSectionCard(
                        sectionKey: 'dietary',
                        title: l10n.prefsDietaryTitle,
                        presets: _presetDiets,
                        selected: data.dietaryPreferences,
                        maxCount: UserPersonalizationModel.maxDietary,
                        onToggle: controller.toggleDietary,
                        onAddCustom: () => _showAddCustomDialog(
                          title: l10n.prefsDietaryTitle,
                          onAdd: controller.toggleDietary,
                        ),
                      ),
                      SizedBox(height: spacing.md),
                      _ChipSectionCard(
                        sectionKey: 'cuisines',
                        title: l10n.prefsCuisinesTitle,
                        presets: _presetCuisines,
                        selected: data.cuisinePreferences,
                        maxCount: UserPersonalizationModel.maxCuisines,
                        onToggle: controller.toggleCuisine,
                        onAddCustom: () => _showAddCustomDialog(
                          title: l10n.prefsCuisinesTitle,
                          onAdd: controller.toggleCuisine,
                        ),
                      ),
                      SizedBox(height: spacing.md),
                      _ChipSectionCard(
                        sectionKey: 'health',
                        title: l10n.prefsHealthTitle,
                        subtitle: l10n.prefsHealthDisclaimer,
                        presets: _presetHealthConditions,
                        selected: healthSelected,
                        maxCount: UserPersonalizationModel.maxHealthConditions,
                        caseInsensitiveMatch: true,
                        onToggle: controller.toggleHealthCondition,
                        onAddCustom: () => _showAddCustomDialog(
                          title: l10n.prefsHealthTitle,
                          onAdd: controller.toggleHealthCondition,
                        ),
                      ),
                    ],
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.sm,
              spacing.lg,
              spacing.md,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              border: Border(top: BorderSide(color: colors.borderSubtle)),
            ),
            child: GreenhouseButton(
              key: const ValueKey<String>('prefs_save_btn'),
              label: l10n.prefsSaveCta,
              isLoading: state.isSaving,
              onPressed: state.isSaving || state.isLoading ? null : _handleSave,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipSectionCard extends StatelessWidget {
  const _ChipSectionCard({
    required this.sectionKey,
    required this.title,
    required this.presets,
    required this.selected,
    required this.maxCount,
    required this.onToggle,
    required this.onAddCustom,
    this.subtitle,
    this.caseInsensitiveMatch = false,
  });

  final String sectionKey;
  final String title;
  final String? subtitle;
  final List<String> presets;
  final List<String> selected;
  final int maxCount;
  final ValueChanged<String> onToggle;
  final VoidCallback onAddCustom;
  final bool caseInsensitiveMatch;

  String _prettyLabel(String raw) {
    final normalized = raw.replaceAll('_', ' ').trim();
    if (normalized.isEmpty) return raw;
    return normalized[0].toUpperCase() + normalized.substring(1);
  }

  bool _isSelected(String value) {
    if (caseInsensitiveMatch) {
      final lower = value.toLowerCase();
      return selected.any((item) => item.toLowerCase() == lower);
    }
    return selected.contains(value.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final presetSet = presets.map((e) => e.toLowerCase()).toSet();
    final extras = selected
        .where((item) => !presetSet.contains(item.toLowerCase()))
        .toList(growable: false);
    final allOptions = <String>[...presets, ...extras];

    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(title, style: typography.title)),
              Text(
                '${selected.length}/$maxCount',
                style: typography.caption.copyWith(color: colors.brandPrimary),
              ),
            ],
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(subtitle!, style: typography.caption),
          ],
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.xs,
            runSpacing: spacing.xs,
            children: <Widget>[
              for (final option in allOptions)
                FilterChip(
                  key: ValueKey<String>(
                    'prefs_${sectionKey}_${option.toLowerCase().replaceAll(' ', '_')}',
                  ),
                  label: Text(_prettyLabel(option)),
                  selected: _isSelected(option),
                  onSelected: (_) => onToggle(option),
                ),
              ActionChip(
                key: ValueKey<String>('prefs_add_$sectionKey'),
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: colors.brandPrimary,
                ),
                label: Text('+ ${l10n.prefsAddCustom}'),
                onPressed: selected.length >= maxCount ? null : onAddCustom,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomTagDialog extends StatefulWidget {
  const _CustomTagDialog({required this.title});

  final String title;

  @override
  State<_CustomTagDialog> createState() => _CustomTagDialogState();
}

class _CustomTagDialogState extends State<_CustomTagDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey<String>('prefs_custom_input'),
        controller: _ctrl,
        autofocus: true,
        maxLength: 64,
        decoration: InputDecoration(hintText: l10n.prefsCustomHint),
        onSubmitted: (raw) => Navigator.of(context).pop(raw.trim()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('prefs_custom_confirm_btn'),
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(l10n.prefsAddCustom),
        ),
      ],
    );
  }
}
