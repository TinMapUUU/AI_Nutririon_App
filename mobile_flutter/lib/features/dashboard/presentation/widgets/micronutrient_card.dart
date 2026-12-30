import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../domain/dashboard_models.dart';

class _NutrientSpec {
  const _NutrientSpec(
    this.key,
    this.label,
    this.unit, {
    this.isVitamin = false,
  });

  final String key;
  final String label;
  final String unit;
  final bool isVitamin;
}

const List<_NutrientSpec> _kVitaminSpecs = <_NutrientSpec>[
  _NutrientSpec('vitamin_a_mcg', 'Vitamin A', 'mcg', isVitamin: true),
  _NutrientSpec('vitamin_c_mg', 'Vitamin C', 'mg', isVitamin: true),
  _NutrientSpec('vitamin_d_mcg', 'Vitamin D', 'mcg', isVitamin: true),
  _NutrientSpec('vitamin_e_mg', 'Vitamin E', 'mg', isVitamin: true),
  _NutrientSpec('vitamin_b12_mcg', 'Vitamin B12', 'mcg', isVitamin: true),
];

const List<_NutrientSpec> _kMineralSpecs = <_NutrientSpec>[
  _NutrientSpec('calcium_mg', 'Canxi', 'mg'),
  _NutrientSpec('iron_mg', 'Sắt', 'mg'),
  _NutrientSpec('magnesium_mg', 'Magie', 'mg'),
  _NutrientSpec('potassium_mg', 'Kali', 'mg'),
  _NutrientSpec('zinc_mg', 'Kẽm', 'mg'),
  _NutrientSpec('phosphorus_mg', 'Phốt pho', 'mg'),
];

/// Dashboard **Fiber (Free) + 11 Micronutrients (Premium)** card replacing the
/// removed Water Tracker.
class MicronutrientCard extends StatefulWidget {
  const MicronutrientCard({
    required this.summary,
    required this.isPremium,
    required this.onUnlockPremium,
    super.key,
    this.fiberGoalG = kDefaultFiberGoalG,
  });

  final DailySummaryModel summary;
  final bool isPremium;
  final VoidCallback onUnlockPremium;
  final double fiberGoalG;

  @override
  State<MicronutrientCard> createState() => _MicronutrientCardState();
}

class _MicronutrientCardState extends State<MicronutrientCard> {
  bool _showVitamins = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final fiberValue = widget.summary.totalFiberG.clamp(0.0, 999.0);
    final fiberProgress = widget.fiberGoalG <= 0
        ? 0.0
        : (fiberValue / widget.fiberGoalG).clamp(0.0, 1.0);
    final totalLogs = widget.summary.logs.length;

    return GreenhouseCard(
      key: const ValueKey<String>('micronutrient_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.grass_rounded, size: 18, color: colors.macroFiber),
              SizedBox(width: spacing.xs),
              Expanded(child: Text(l10n.microTitle, style: typography.title)),
              if (widget.isPremium)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.brandAccent,
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                  ),
                  child: Text(
                    'PRO',
                    style: typography.caption.copyWith(
                      color: colors.onBrandAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: spacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l10n.microFiberLabel, style: typography.label),
              ),
              Text(
                l10n.microFiberGoal(
                  fiberValue.toStringAsFixed(1),
                  widget.fiberGoalG.round(),
                ),
                key: const ValueKey<String>('fiber_value_label'),
                style: typography.metricSmall.copyWith(
                  color: colors.macroFiber,
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(spacing.radiusPill),
            child: LinearProgressIndicator(
              value: fiberProgress,
              minHeight: 8,
              backgroundColor: colors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(colors.macroFiber),
            ),
          ),
          SizedBox(height: spacing.md),
          Divider(color: colors.borderSubtle, height: 1),
          SizedBox(height: spacing.md),
          if (!widget.isPremium) ...<Widget>[
            Container(
              key: const ValueKey<String>('micro_locked_teaser'),
              padding: EdgeInsets.all(spacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(spacing.radiusMd),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: spacing.xs,
                    runSpacing: spacing.xs,
                    children: const <Widget>[
                      _LockedPill(label: 'Vitamin C'),
                      _LockedPill(label: 'Vitamin D'),
                      _LockedPill(label: 'Sắt'),
                      _LockedPill(label: 'Canxi'),
                      _LockedPill(label: 'Magie'),
                      _LockedPill(label: '+6'),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: colors.brandPrimary,
                      ),
                      SizedBox(width: spacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.microPremiumLockedTitle,
                              style: typography.label.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.microPremiumLockedBody,
                              style: typography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  GreenhouseButton(
                    key: const ValueKey<String>('micro_unlock_button'),
                    label: l10n.microUnlockCta,
                    variant: GreenhouseButtonVariant.accent,
                    onPressed: widget.onUnlockPremium,
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.xs,
              children: <Widget>[
                ChoiceChip(
                  key: const ValueKey<String>('micro_tab_vitamins'),
                  label: Text(l10n.microTabVitamins),
                  selected: _showVitamins,
                  onSelected: (_) => setState(() => _showVitamins = true),
                ),
                ChoiceChip(
                  key: const ValueKey<String>('micro_tab_minerals'),
                  label: Text(l10n.microTabMinerals),
                  selected: !_showVitamins,
                  onSelected: (_) => setState(() => _showVitamins = false),
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            if (!widget.summary.hasMicronutrientData)
              Text(l10n.microEmpty, style: typography.bodyMuted)
            else
              _NutrientGrid(
                specs: _showVitamins ? _kVitaminSpecs : _kMineralSpecs,
                values: _showVitamins
                    ? (widget.summary.totalVitamins ?? const <String, double>{})
                    : (widget.summary.totalMinerals ??
                          const <String, double>{}),
                goals: widget.summary.referenceGoals,
              ),
            if (widget.summary.micronutrientSources.isNotEmpty) ...<Widget>[
              SizedBox(height: spacing.md),
              Text(
                l10n.microSourceBadge(
                  widget.summary.micronutrientSources
                      .map(_formatSourceLabel)
                      .join(', '),
                  widget.summary.micronutrientCoveredLogs,
                  totalLogs,
                ),
                style: typography.caption.copyWith(color: colors.brandPrimary),
              ),
            ],
            SizedBox(height: spacing.xs),
            Text(l10n.microDisclaimer, style: typography.caption),
          ],
        ],
      ),
    );
  }

  String _formatSourceLabel(String raw) => switch (raw) {
    'ai_estimated' => 'AI',
    'usda' => 'USDA',
    'vn_database' => 'VN DB',
    'recipe' => 'Recipe',
    _ => raw,
  };
}

class _LockedPill extends StatelessWidget {
  const _LockedPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: spacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(spacing.radiusPill),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.lock_rounded, size: 11, color: colors.textSecondary),
          const SizedBox(width: 4),
          Text(label, style: typography.caption.copyWith(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _NutrientGrid extends StatelessWidget {
  const _NutrientGrid({
    required this.specs,
    required this.values,
    required this.goals,
  });

  final List<_NutrientSpec> specs;
  final Map<String, double> values;
  final Map<String, double> goals;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return Column(
      children: <Widget>[
        for (final spec in specs) ...<Widget>[
          Builder(
            builder: (context) {
              final value = values[spec.key] ?? 0.0;
              final goal = goals[spec.key];
              final ratio = (goal != null && goal > 0)
                  ? (value / goal).clamp(0.0, 1.0)
                  : null;
              final color = spec.isVitamin
                  ? colors.brandPrimary
                  : colors.macroFiber;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: Text(spec.label, style: typography.body)),
                      Text(
                        goal != null
                            ? '${_fmt(value)} / ${_fmt(goal)} ${spec.unit}'
                            : '${_fmt(value)} ${spec.unit}',
                        style: typography.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (ratio != null) ...<Widget>[
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(spacing.radiusPill),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: colors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          SizedBox(height: spacing.sm),
        ],
      ],
    );
  }

  String _fmt(double v) =>
      v >= 100 ? v.round().toString() : v.toStringAsFixed(1);
}
