import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/scan_models.dart';

class ScanResultCard extends StatefulWidget {
  const ScanResultCard({
    required this.card,
    required this.isPremium,
    required this.onUpdatePortion,
    required this.onUpdateMealType,
    required this.onRetry,
    required this.onUnlockPremium,
    super.key,
  });

  final BatchResultCard card;
  final bool isPremium;
  final ValueChanged<double> onUpdatePortion;
  final ValueChanged<MealType> onUpdateMealType;
  final VoidCallback onRetry;
  final VoidCallback onUnlockPremium;

  @override
  State<ScanResultCard> createState() => _ScanResultCardState();
}

class _ScanResultCardState extends State<ScanResultCard> {
  late TextEditingController _gramsController;

  @override
  void initState() {
    super.initState();
    _gramsController = TextEditingController(
      text: widget.card.quantityG.round().toString(),
    );
  }

  @override
  void didUpdateWidget(covariant ScanResultCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.key != widget.card.key ||
        oldWidget.card.quantityG.round() != widget.card.quantityG.round()) {
      final next = widget.card.quantityG.round().toString();
      if (_gramsController.text != next) {
        _gramsController.text = next;
      }
    }
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  void _bumpGrams(double delta) {
    final next = (widget.card.quantityG + delta).clamp(10.0, 5000.0);
    widget.onUpdatePortion(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final locale = Localizations.localeOf(context).languageCode;
    final result = widget.card.result;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        spacing.lg,
        spacing.sm,
        spacing.lg,
        spacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(spacing.radiusLg),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.memory(
                    widget.card.draft.bytes,
                    cacheWidth: 960,
                    fit: BoxFit.cover,
                    errorBuilder: (context, _, _) => ColoredBox(
                      color: colors.surfaceElevated,
                      child: Icon(
                        Icons.restaurant_rounded,
                        size: 48,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  if (widget.card.saved)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.brandAccent,
                          borderRadius: BorderRadius.circular(
                            spacing.radiusPill,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: colors.onBrandAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.scanSavedBadge,
                              style: typography.caption.copyWith(
                                color: colors.onBrandAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (result != null)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC14231B),
                          borderRadius: BorderRadius.circular(
                            spacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          l10n.scanConfidenceBadge(
                            (result.confidence * 100).round(),
                          ),
                          style: typography.caption.copyWith(
                            color: result.isLowConfidence
                                ? const Color(0xFFFFD166)
                                : colors.brandAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.md),
          if (widget.card.status != BatchScanStatus.success || result == null)
            _buildErrorCard(context, l10n)
          else
            _buildSuccessBody(context, l10n, locale, result),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, AppLocalizations l10n) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final isQuota = widget.card.status == BatchScanStatus.quotaExceeded;
    final message = switch (widget.card.status) {
      BatchScanStatus.notRecognized => l10n.scanErrNotRecognized,
      BatchScanStatus.uploadError => l10n.scanErrUpload,
      BatchScanStatus.aiError => l10n.scanErrIncomplete,
      BatchScanStatus.timeout => l10n.errorTimeout,
      BatchScanStatus.networkError => l10n.errorNetwork,
      BatchScanStatus.quotaExceeded => l10n.errorQuotaExhausted,
      _ => widget.card.backendErrorMessage ?? l10n.scanErrGeneric,
    };

    return GreenhouseCard(
      key: ValueKey<String>('scan_error_card_${widget.card.imageIndex}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.error_outline_rounded, color: colors.error),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(l10n.scanItemFailedTitle, style: typography.title),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          Text(message, style: typography.bodyMuted),
          SizedBox(height: spacing.md),
          GreenhouseButton(
            key: ValueKey<String>('scan_retry_item_${widget.card.imageIndex}'),
            label: isQuota ? l10n.microUnlockCta : l10n.scanRetryItem,
            variant: isQuota
                ? GreenhouseButtonVariant.accent
                : GreenhouseButtonVariant.secondary,
            isLoading: widget.card.isRetrying,
            onPressed: isQuota
                ? widget.onUnlockPremium
                : (widget.card.isRetrying ? null : widget.onRetry),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessBody(
    BuildContext context,
    AppLocalizations l10n,
    String locale,
    AiScanResultModel result,
  ) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final scale = widget.card.quantityG / 100.0;

    final kcal = (result.caloriesPer100g * scale).round();
    final p = (result.proteinG * scale).round();
    final c = (result.carbsG * scale).round();
    final f = (result.fatG * scale).round();
    final fiber = result.fiberG * scale;

    final meals = <(MealType, String)>[
      (MealType.breakfast, l10n.mealBreakfast),
      (MealType.lunch, l10n.mealLunch),
      (MealType.dinner, l10n.mealDinner),
      (MealType.snack, l10n.mealSnack),
    ];

    final vitMap = result.vitamins ?? const <String, double>{};
    final minMap = result.minerals ?? const <String, double>{};
    final hasMicro = vitMap.isNotEmpty || minMap.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GreenhouseCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                result.displayNameForLocale(locale),
                style: typography.headline,
              ),
              SizedBox(height: spacing.xs),
              Text(l10n.scanHonestEstimateNote, style: typography.caption),
              if (result.isLowConfidence) ...<Widget>[
                SizedBox(height: spacing.sm),
                Container(
                  padding: EdgeInsets.all(spacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(spacing.radiusSm),
                    border: Border.all(color: colors.warning),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: colors.warning,
                      ),
                      SizedBox(width: spacing.xs),
                      Expanded(
                        child: Text(
                          l10n.scanLowConfidenceNotice,
                          style: typography.caption.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: spacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _MacroMetric(
                      label: 'kcal',
                      value: '$kcal',
                      color: colors.brandPrimary,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Protein',
                      value: '${p}g',
                      color: colors.macroProtein,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Carbs',
                      value: '${c}g',
                      color: colors.macroCarbs,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Fat',
                      value: '${f}g',
                      color: colors.macroFat,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.sm),
              Text(
                '${l10n.microFiberShort}: ${fiber.toStringAsFixed(1)} g',
                style: typography.caption.copyWith(
                  color: colors.macroFiber,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        GreenhouseCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.scanAdjustPortionTitle, style: typography.title),
              SizedBox(height: spacing.sm),
              Row(
                children: <Widget>[
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_portion_minus_${widget.card.imageIndex}',
                    ),
                    onPressed: widget.card.saved ? null : () => _bumpGrams(-25),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(width: spacing.sm),
                  Expanded(
                    child: TextField(
                      key: ValueKey<String>(
                        'scan_portion_input_${widget.card.imageIndex}',
                      ),
                      controller: _gramsController,
                      enabled: !widget.card.saved,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: false,
                      ),
                      decoration: const InputDecoration(suffixText: 'g'),
                      onChanged: (raw) {
                        final parsed = double.tryParse(raw.trim());
                        if (parsed != null && parsed >= 1 && parsed <= 5000) {
                          widget.onUpdatePortion(parsed);
                        }
                      },
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_portion_plus_${widget.card.imageIndex}',
                    ),
                    onPressed: widget.card.saved ? null : () => _bumpGrams(25),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              Text(l10n.diaryMealLabel, style: typography.label),
              SizedBox(height: spacing.xs),
              Wrap(
                spacing: spacing.xs,
                runSpacing: spacing.xs,
                children: <Widget>[
                  for (final (type, label) in meals)
                    ChoiceChip(
                      label: Text(label),
                      selected: widget.card.mealType == type,
                      onSelected: widget.card.saved
                          ? null
                          : (_) => widget.onUpdateMealType(type),
                    ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        GreenhouseCard(
          key: ValueKey<String>('scan_micro_panel_${widget.card.imageIndex}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.scanMicronutrientsTitle, style: typography.title),
              SizedBox(height: spacing.sm),
              if (!widget.isPremium) ...<Widget>[
                Text(l10n.diaryMicroLockedHint, style: typography.bodyMuted),
                SizedBox(height: spacing.sm),
                GreenhouseButton(
                  key: ValueKey<String>(
                    'scan_unlock_micro_${widget.card.imageIndex}',
                  ),
                  label: l10n.microUnlockCta,
                  variant: GreenhouseButtonVariant.accent,
                  onPressed: widget.onUnlockPremium,
                ),
              ] else if (!hasMicro)
                Text(l10n.microEmpty, style: typography.bodyMuted)
              else
                Wrap(
                  spacing: spacing.md,
                  runSpacing: spacing.xs,
                  children: <Widget>[
                    for (final kv in <MapEntry<String, double>>[
                      ...vitMap.entries,
                      ...minMap.entries,
                    ])
                      Text(
                        '${_shortMicroLabel(kv.key)}: ${(kv.value * scale).toStringAsFixed(1)}',
                        style: typography.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (result.ingredients.isNotEmpty) ...<Widget>[
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.scanIngredientsTitle, style: typography.title),
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.xs,
                  runSpacing: spacing.xs,
                  children: <Widget>[
                    for (final ing in result.ingredients)
                      Chip(label: Text(ing)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _shortMicroLabel(String key) => switch (key) {
    'vitamin_a_mcg' => 'Vit A (mcg)',
    'vitamin_c_mg' => 'Vit C (mg)',
    'vitamin_d_mcg' => 'Vit D (mcg)',
    'vitamin_e_mg' => 'Vit E (mg)',
    'vitamin_b12_mcg' => 'Vit B12 (mcg)',
    'calcium_mg' => 'Ca (mg)',
    'iron_mg' => 'Fe (mg)',
    'magnesium_mg' => 'Mg (mg)',
    'potassium_mg' => 'K (mg)',
    'zinc_mg' => 'Zn (mg)',
    'phosphorus_mg' => 'P (mg)',
    _ => key,
  };
}

class _MacroMetric extends StatelessWidget {
  const _MacroMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final typography = context.ghTypography;
    return Column(
      children: <Widget>[
        Text(value, style: typography.metricSmall.copyWith(color: color)),
        Text(label, style: typography.caption),
      ],
    );
  }
}
