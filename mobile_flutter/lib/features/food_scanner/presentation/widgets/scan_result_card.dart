import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/scan_models.dart';
import 'interactive_scan_photo.dart';

class ScanResultCard extends StatefulWidget {
  const ScanResultCard({
    required this.card,
    required this.isPremium,
    required this.onUpdatePortion,
    required this.onUpdateMealType,
    required this.onRetry,
    required this.onUnlockPremium,
    this.onSelectItem,
    this.onToggleItem,
    this.onUpdateItemCount,
    this.onUpdateItemPortion,
    super.key,
  });

  final BatchResultCard card;
  final bool isPremium;
  final ValueChanged<double> onUpdatePortion;
  final ValueChanged<MealType> onUpdateMealType;
  final VoidCallback onRetry;
  final VoidCallback onUnlockPremium;
  final ValueChanged<String>? onSelectItem;
  final void Function(String itemId, bool included)? onToggleItem;
  final void Function(String itemId, int count)? onUpdateItemCount;
  final void Function(String itemId, double quantityG)? onUpdateItemPortion;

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
          if (result != null && result.items.isNotEmpty)
            InteractiveScanPhoto(
              imageBytes: widget.card.draft.bytes,
              items: result.items,
              overrides: widget.card.itemOverrides,
              selectedItemId: widget.card.selectedItemId,
              isPremium: widget.isPremium,
              saved: widget.card.saved,
              confidence: result.confidence,
              isLowConfidence: result.isLowConfidence,
              cardImageIndex: widget.card.imageIndex,
              onSelectItem: (itemId) => widget.onSelectItem?.call(itemId),
              onUnlockPremium: widget.onUnlockPremium,
            )
          else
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
    final meals = <(MealType, String)>[
      (MealType.breakfast, l10n.mealBreakfast),
      (MealType.lunch, l10n.mealLunch),
      (MealType.dinner, l10n.mealDinner),
      (MealType.snack, l10n.mealSnack),
    ];

    // Branch A: Multi-item plate in Premium mode.
    if (widget.isPremium && widget.card.hasMultiItems) {
      return _buildMultiItemPremiumBody(
        context: context,
        l10n: l10n,
        locale: locale,
        result: result,
        meals: meals,
      );
    }

    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final singleCountable =
        widget.isPremium &&
        result.items.length == 1 &&
        result.items.first.count > 1;
    final singleItem = singleCountable ? result.items.first : null;
    final singleOv = singleItem == null
        ? null
        : widget.card.overrideFor(singleItem);
    final effectiveQty = singleOv?.quantityG ?? widget.card.quantityG;
    final scale = effectiveQty / 100.0;

    final kcal = (result.caloriesPer100g * scale).round();
    final p = (result.proteinG * scale).round();
    final c = (result.carbsG * scale).round();
    final f = (result.fatG * scale).round();
    final fiber = result.fiberG * scale;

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
              if (singleItem != null && singleOv != null) ...<Widget>[
                SizedBox(height: spacing.xs),
                Wrap(
                  spacing: spacing.xs,
                  runSpacing: spacing.xs,
                  children: <Widget>[
                    _InfoPill(
                      label:
                          '${singleOv.count} ${singleItem.unitLabelForLocale(locale)} · ~${singleOv.quantityG.round()} g',
                      bgColor: colors.surfaceElevated,
                      fgColor: colors.textPrimary,
                    ),
                    _InfoPill(
                      label: l10n.scanPerUnitCalories(
                        ((singleItem.caloriesPer100g *
                                (singleItem.gramsPerUnit / 100.0)))
                            .round(),
                        singleItem.unitLabelForLocale(locale),
                      ),
                      bgColor: colors.brandAccent.withValues(alpha: 0.22),
                      fgColor: colors.textPrimary,
                    ),
                  ],
                ),
              ],
              SizedBox(height: spacing.xs),
              Text(l10n.scanHonestEstimateNote, style: typography.caption),
              if (result.isLowConfidence) ...<Widget>[
                SizedBox(height: spacing.sm),
                _LowConfidenceNotice(text: l10n.scanLowConfidenceNotice),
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
        if (!widget.isPremium && widget.card.hasMultiItems) ...<Widget>[
          SizedBox(height: spacing.md),
          GreenhouseCard(
            key: ValueKey<String>(
              'scan_multi_locked_banner_${widget.card.imageIndex}',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.auto_awesome_mosaic_rounded,
                      size: 18,
                      color: colors.brandPrimary,
                    ),
                    SizedBox(width: spacing.xs),
                    Expanded(
                      child: Text(
                        l10n.scanMultiLockedTitle(
                          widget.card.detectedItems.length,
                        ),
                        style: typography.title,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacing.xs),
                Text(l10n.scanMultiLockedBody, style: typography.bodyMuted),
                SizedBox(height: spacing.sm),
                GreenhouseButton(
                  key: ValueKey<String>(
                    'scan_unlock_multi_${widget.card.imageIndex}',
                  ),
                  label: l10n.microUnlockCta,
                  variant: GreenhouseButtonVariant.accent,
                  onPressed: widget.onUnlockPremium,
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: spacing.md),
        GreenhouseCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.scanAdjustPortionTitle, style: typography.title),
              if (singleItem != null && singleOv != null) ...<Widget>[
                SizedBox(height: spacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${l10n.scanCountLabel} (${singleItem.unitLabelForLocale(locale)})',
                        style: typography.label,
                      ),
                    ),
                    IconButton.outlined(
                      key: ValueKey<String>(
                        'scan_item_count_minus_${widget.card.imageIndex}_${singleItem.itemId}',
                      ),
                      onPressed: widget.card.saved || singleOv.count <= 1
                          ? null
                          : () => widget.onUpdateItemCount?.call(
                              singleItem.itemId,
                              singleOv.count - 1,
                            ),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                      child: Text(
                        '${singleOv.count}',
                        style: typography.metricSmall,
                      ),
                    ),
                    IconButton.outlined(
                      key: ValueKey<String>(
                        'scan_item_count_plus_${widget.card.imageIndex}_${singleItem.itemId}',
                      ),
                      onPressed: widget.card.saved || singleOv.count >= 50
                          ? null
                          : () => widget.onUpdateItemCount?.call(
                              singleItem.itemId,
                              singleOv.count + 1,
                            ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                SizedBox(height: spacing.sm),
              ],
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
              _MealTypeSelector(
                label: l10n.diaryMealLabel,
                meals: meals,
                selected: widget.card.mealType,
                enabled: !widget.card.saved,
                onSelected: widget.onUpdateMealType,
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
              ] else if (singleItem != null)
                _CanonicalMicroGrid(
                  vitamins: singleItem.vitamins,
                  minerals: singleItem.minerals,
                  scale: scale,
                )
              else if (!hasMicro)
                Text(l10n.microEmpty, style: typography.bodyMuted)
              else
                _CanonicalMicroGrid(
                  vitamins: vitMap,
                  minerals: minMap,
                  scale: scale,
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

  Widget _buildMultiItemPremiumBody({
    required BuildContext context,
    required AppLocalizations l10n,
    required String locale,
    required AiScanResultModel result,
    required List<(MealType, String)> meals,
  }) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final card = widget.card;
    final activeItem = card.activeDetectedItem!;
    final activeIndex = card.detectedItems.indexOf(activeItem);
    final activeOv = card.overrideFor(activeItem);
    final itemScale = activeOv.quantityG / 100.0;
    final itemUnit = activeItem.unitLabelForLocale(locale);
    final itemKcal = (activeItem.caloriesPer100g * itemScale).round();
    final perUnitKcal =
        (activeItem.caloriesPer100g * (activeItem.gramsPerUnit / 100.0))
            .round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Plate Totals Header Card
        GreenhouseCard(
          key: ValueKey<String>('scan_plate_total_card_${card.imageIndex}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: spacing.xs,
                runSpacing: spacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    result.displayNameForLocale(locale),
                    style: typography.headline,
                  ),
                  _InfoPill(
                    label: l10n.scanMultiSelectedCount(
                      card.includedItems.length,
                      card.detectedItems.length,
                    ),
                    bgColor: colors.brandPrimary.withValues(alpha: 0.14),
                    fgColor: colors.brandPrimary,
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              Text(l10n.scanTapPinHint, style: typography.caption),
              if (result.isLowConfidence) ...<Widget>[
                SizedBox(height: spacing.sm),
                _LowConfidenceNotice(text: l10n.scanLowConfidenceNotice),
              ],
              SizedBox(height: spacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _MacroMetric(
                      label: 'kcal',
                      value: '${card.multiItemTotalCalories.round()}',
                      color: colors.brandPrimary,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Protein',
                      value: '${card.multiItemTotalProteinG.round()}g',
                      color: colors.macroProtein,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Carbs',
                      value: '${card.multiItemTotalCarbsG.round()}g',
                      color: colors.macroCarbs,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Fat',
                      value: '${card.multiItemTotalFatG.round()}g',
                      color: colors.macroFat,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              Text(
                '${l10n.microFiberShort}: ${card.multiItemTotalFiberG.toStringAsFixed(1)} g · ~${card.multiItemTotalGrams.round()} g',
                style: typography.caption.copyWith(
                  color: colors.macroFiber,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        // Active Dish Inspector Card
        GreenhouseCard(
          key: ValueKey<String>('scan_item_detail_${card.imageIndex}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.brandAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${activeIndex + 1}',
                      style: typography.label.copyWith(
                        color: colors.onBrandAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          activeItem.displayNameForLocale(locale),
                          style: typography.title,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activeOv.count} $itemUnit · ~${activeOv.quantityG.round()} g · ${(activeItem.confidence * 100).round()}%',
                          style: typography.caption,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Checkbox(
                        key: ValueKey<String>(
                          'scan_item_include_${card.imageIndex}_${activeItem.itemId}',
                        ),
                        value: activeOv.included,
                        onChanged: card.saved
                            ? null
                            : (next) => widget.onToggleItem?.call(
                                activeItem.itemId,
                                next ?? true,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                l10n.scanItemIncludeToggle,
                textAlign: TextAlign.right,
                style: typography.caption.copyWith(fontSize: 11),
              ),
              if (activeOv.count > 1) ...<Widget>[
                SizedBox(height: spacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _InfoPill(
                    label: l10n.scanPerUnitCalories(perUnitKcal, itemUnit),
                    bgColor: colors.brandAccent.withValues(alpha: 0.2),
                    fgColor: colors.textPrimary,
                  ),
                ),
              ],
              SizedBox(height: spacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _MacroMetric(
                      label: 'kcal',
                      value: '$itemKcal',
                      color: colors.brandPrimary,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Protein',
                      value: '${(activeItem.proteinG * itemScale).round()}g',
                      color: colors.macroProtein,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Carbs',
                      value: '${(activeItem.carbsG * itemScale).round()}g',
                      color: colors.macroCarbs,
                    ),
                  ),
                  Expanded(
                    child: _MacroMetric(
                      label: 'Fat',
                      value: '${(activeItem.fatG * itemScale).round()}g',
                      color: colors.macroFat,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              Text(
                '${l10n.microFiberShort}: ${(activeItem.fiberG * itemScale).toStringAsFixed(1)} g',
                style: typography.caption.copyWith(
                  color: colors.macroFiber,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: spacing.md),
              Divider(color: colors.borderSubtle),
              SizedBox(height: spacing.sm),
              // Unit count stepper (-1 / +1)
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${l10n.scanCountLabel} ($itemUnit)',
                      style: typography.label,
                    ),
                  ),
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_item_count_minus_${card.imageIndex}_${activeItem.itemId}',
                    ),
                    onPressed: card.saved || activeOv.count <= 1
                        ? null
                        : () => widget.onUpdateItemCount?.call(
                            activeItem.itemId,
                            activeOv.count - 1,
                          ),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                    child: Text(
                      '${activeOv.count}',
                      key: ValueKey<String>(
                        'scan_item_count_val_${card.imageIndex}_${activeItem.itemId}',
                      ),
                      style: typography.metricSmall,
                    ),
                  ),
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_item_count_plus_${card.imageIndex}_${activeItem.itemId}',
                    ),
                    onPressed: card.saved || activeOv.count >= 50
                        ? null
                        : () => widget.onUpdateItemCount?.call(
                            activeItem.itemId,
                            activeOv.count + 1,
                          ),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              // Gram stepper (-25g / +25g)
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.scanAdjustPortionTitle,
                      style: typography.label,
                    ),
                  ),
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_item_grams_minus_${card.imageIndex}_${activeItem.itemId}',
                    ),
                    onPressed: card.saved || activeOv.quantityG <= 25
                        ? null
                        : () => widget.onUpdateItemPortion?.call(
                            activeItem.itemId,
                            (activeOv.quantityG - 25).clamp(5.0, 5000.0),
                          ),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                    child: Text(
                      '${activeOv.quantityG.round()}g',
                      style: typography.label,
                    ),
                  ),
                  IconButton.outlined(
                    key: ValueKey<String>(
                      'scan_item_grams_plus_${card.imageIndex}_${activeItem.itemId}',
                    ),
                    onPressed: card.saved || activeOv.quantityG >= 5000
                        ? null
                        : () => widget.onUpdateItemPortion?.call(
                            activeItem.itemId,
                            (activeOv.quantityG + 25).clamp(5.0, 5000.0),
                          ),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              Divider(color: colors.borderSubtle),
              SizedBox(height: spacing.sm),
              Text(l10n.scanMicronutrientsTitle, style: typography.title),
              SizedBox(height: spacing.sm),
              _CanonicalMicroGrid(
                key: ValueKey<String>('scan_micro_panel_${card.imageIndex}'),
                vitamins: activeItem.vitamins,
                minerals: activeItem.minerals,
                scale: itemScale,
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        GreenhouseCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _MealTypeSelector(
                label: l10n.diaryMealLabel,
                meals: meals,
                selected: card.mealType,
                enabled: !card.saved,
                onSelected: widget.onUpdateMealType,
              ),
              SizedBox(height: spacing.sm),
              Text(
                l10n.scanMultiSaveSeparateNote(card.includedItems.length),
                style: typography.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LowConfidenceNotice extends StatelessWidget {
  const _LowConfidenceNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      padding: EdgeInsets.all(spacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusSm),
        border: Border.all(color: colors.warning),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, size: 16, color: colors.warning),
          SizedBox(width: spacing.xs),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.ghSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(context.ghSpacing.radiusPill),
      ),
      child: Text(
        label,
        style: context.ghTypography.caption.copyWith(
          color: fgColor,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
        ),
      ),
    );
  }
}

class _MealTypeSelector extends StatelessWidget {
  const _MealTypeSelector({
    required this.label,
    required this.meals,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final String label;
  final List<(MealType, String)> meals;
  final MealType selected;
  final bool enabled;
  final ValueChanged<MealType> onSelected;

  @override
  Widget build(BuildContext context) {
    final spacing = context.ghSpacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(label, style: context.ghTypography.label),
        SizedBox(height: spacing.xs),
        Wrap(
          spacing: spacing.xs,
          runSpacing: spacing.xs,
          children: <Widget>[
            for (final (type, text) in meals)
              ChoiceChip(
                label: Text(text),
                selected: selected == type,
                onSelected: enabled ? (_) => onSelected(type) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _CanonicalMicroGrid extends StatelessWidget {
  const _CanonicalMicroGrid({
    required this.vitamins,
    required this.minerals,
    required this.scale,
    super.key,
  });

  final Map<String, double>? vitamins;
  final Map<String, double>? minerals;
  final double scale;

  String _shortLabel(String key) => switch (key) {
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

  @override
  Widget build(BuildContext context) {
    final spacing = context.ghSpacing;
    final vitMap = vitamins ?? const <String, double>{};
    final minMap = minerals ?? const <String, double>{};

    return Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.xs,
      children: <Widget>[
        for (final key in kCanonicalVitaminKeys)
          _MicroValuePill(
            label: _shortLabel(key),
            value: vitMap[key] != null
                ? (vitMap[key]! * scale).toStringAsFixed(1)
                : '—',
            hasValue: vitMap[key] != null,
          ),
        for (final key in kCanonicalMineralKeys)
          _MicroValuePill(
            label: _shortLabel(key),
            value: minMap[key] != null
                ? (minMap[key]! * scale).toStringAsFixed(1)
                : '—',
            hasValue: minMap[key] != null,
          ),
      ],
    );
  }
}

class _MicroValuePill extends StatelessWidget {
  const _MicroValuePill({
    required this.label,
    required this.value,
    required this.hasValue,
  });

  final String label;
  final String value;
  final bool hasValue;

  @override
  Widget build(BuildContext context) {
    final ghColors = context.ghColors;
    final ghTypography = context.ghTypography;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: ghColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ghColors.borderSubtle),
      ),
      child: Text(
        '$label: $value',
        style: ghTypography.caption.copyWith(
          color: hasValue ? ghColors.textPrimary : ghColors.textSecondary,
          fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
          fontSize: 11.5,
        ),
      ),
    );
  }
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
