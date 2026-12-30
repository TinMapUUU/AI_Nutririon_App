import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/diary_models.dart';

enum _AddFoodTab { search, manual }

/// Bottom sheet allowing search against USDA / Vietnamese food DB (with Drift
/// cache fallback) OR manual food entry.
class AddFoodSheet extends StatefulWidget {
  const AddFoodSheet({
    required this.mealType,
    required this.mealLabel,
    required this.dateIso,
    required this.onSearch,
    required this.onSubmitSearchFood,
    required this.onSubmitManualFood,
    super.key,
  });

  final MealType mealType;
  final String mealLabel;
  final String dateIso;
  final Future<FoodSearchOutcome> Function(String query, String langCode)
  onSearch;
  final Future<DiaryMutationOutcome?> Function({
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    String? note,
  })
  onSubmitSearchFood;
  final Future<DiaryMutationOutcome?> Function(ManualFoodDraft draft)
  onSubmitManualFood;

  @override
  State<AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<AddFoodSheet> {
  _AddFoodTab _tab = _AddFoodTab.search;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '100',
  );
  final TextEditingController _noteController = TextEditingController();

  final TextEditingController _manualNameController = TextEditingController();
  final TextEditingController _manualCalController = TextEditingController();
  final TextEditingController _manualProteinController =
      TextEditingController();
  final TextEditingController _manualCarbsController = TextEditingController();
  final TextEditingController _manualFatController = TextEditingController();
  final TextEditingController _manualFiberController = TextEditingController();

  Timer? _debounce;
  List<FoodSearchItem> _results = const <FoodSearchItem>[];
  FoodSearchItem? _selectedFood;
  bool _isSearching = false;
  bool _isFromCache = false;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _quantityController.dispose();
    _noteController.dispose();
    _manualNameController.dispose();
    _manualCalController.dispose();
    _manualProteinController.dispose();
    _manualCarbsController.dispose();
    _manualFatController.dispose();
    _manualFiberController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _debounce?.cancel();
    final query = raw.trim();
    if (query.isEmpty) {
      setState(() {
        _results = const <FoodSearchItem>[];
        _isSearching = false;
        _isFromCache = false;
        _errorText = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runSearch(query);
    });
  }

  Future<void> _runSearch(String query) async {
    final langCode = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isSearching = true;
      _errorText = null;
    });
    try {
      final outcome = await widget.onSearch(query, langCode);
      if (!mounted) return;
      setState(() {
        _results = outcome.items;
        _isFromCache = outcome.isFromCache;
        _isSearching = false;
      });
    } on AppFailure {
      if (!mounted) return;
      setState(() {
        _results = const <FoodSearchItem>[];
        _isSearching = false;
        _errorText = l10n.diarySearchFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _results = const <FoodSearchItem>[];
        _isSearching = false;
        _errorText = l10n.diarySearchFailed;
      });
    }
  }

  double? _parsePositive(String raw) {
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  double? _parseNonNegative(String raw) {
    if (raw.trim().isEmpty) return 0;
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value < 0) return null;
    return value;
  }

  Future<void> _submitSelected() async {
    final l10n = AppLocalizations.of(context);
    final food = _selectedFood;
    if (food == null) return;
    final qty = _parsePositive(_quantityController.text);
    if (qty == null) {
      setState(() => _errorText = l10n.diaryInvalidGrams);
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final outcome = await widget.onSubmitSearchFood(
        food: food,
        quantityG: qty,
        mealType: widget.mealType,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(outcome);
    } on AppFailure {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = l10n.diarySaveFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = l10n.diarySaveFailed;
      });
    }
  }

  Future<void> _submitManual() async {
    final l10n = AppLocalizations.of(context);
    final name = _manualNameController.text.trim();
    final qty = _parsePositive(_quantityController.text);
    final cal = _parseNonNegative(_manualCalController.text);
    final protein = _parseNonNegative(_manualProteinController.text);
    final carbs = _parseNonNegative(_manualCarbsController.text);
    final fat = _parseNonNegative(_manualFatController.text);
    final fiber = _parseNonNegative(_manualFiberController.text);

    if (name.isEmpty) {
      setState(() => _errorText = l10n.diaryMissingFoodName);
      return;
    }
    if (qty == null) {
      setState(() => _errorText = l10n.diaryInvalidGrams);
      return;
    }
    if (cal == null) {
      setState(() => _errorText = l10n.diaryInvalidCalories);
      return;
    }
    if (protein == null || carbs == null || fat == null || fiber == null) {
      setState(() => _errorText = l10n.diaryInvalidMacros);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final outcome = await widget.onSubmitManualFood(
        ManualFoodDraft(
          name: name,
          caloriesPer100g: cal,
          proteinG: protein,
          carbsG: carbs,
          fatG: fat,
          fiberG: fiber,
          quantityG: qty,
          mealType: widget.mealType,
          loggedAtIso: loggedAtUtcForDateIso(widget.dateIso),
          note: _noteController.text,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(outcome);
    } on AppFailure {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = l10n.diarySaveFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = l10n.diarySaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final locale = Localizations.localeOf(context).languageCode;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.lg,
                  spacing.md,
                  spacing.lg,
                  spacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.borderSubtle,
                          borderRadius: BorderRadius.circular(
                            spacing.radiusPill,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: spacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.diaryAddSheetTitle(widget.mealLabel),
                            style: typography.title,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: spacing.sm),
                    Wrap(
                      spacing: spacing.sm,
                      children: <Widget>[
                        ChoiceChip(
                          key: const ValueKey<String>('diary_tab_search'),
                          label: Text(l10n.diaryTabSearch),
                          selected: _tab == _AddFoodTab.search,
                          onSelected: (_) => setState(() {
                            _tab = _AddFoodTab.search;
                            _errorText = null;
                          }),
                        ),
                        ChoiceChip(
                          key: const ValueKey<String>('diary_tab_manual'),
                          label: Text(l10n.diaryTabManual),
                          selected: _tab == _AddFoodTab.manual,
                          onSelected: (_) => setState(() {
                            _tab = _AddFoodTab.manual;
                            _errorText = null;
                          }),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.sm,
                    spacing.lg,
                    spacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_tab == _AddFoodTab.search) ...<Widget>[
                        _buildSearchBody(context, l10n, locale),
                      ] else ...<Widget>[_buildManualBody(context, l10n)],
                      if (_errorText != null) ...<Widget>[
                        SizedBox(height: spacing.sm),
                        Text(
                          _errorText!,
                          style: typography.caption.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBody(
    BuildContext context,
    AppLocalizations l10n,
    String locale,
  ) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final selected = _selectedFood;

    if (selected != null) {
      final qty = _parsePositive(_quantityController.text) ?? 0;
      final ratio = qty / 100.0;
      final previewKcal = (selected.caloriesPer100g * ratio).round();
      final previewP = (selected.proteinG * ratio).round();
      final previewC = (selected.carbsG * ratio).round();
      final previewF = (selected.fatG * ratio).round();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  selected.displayNameForLocale(locale),
                  style: typography.title,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedFood = null),
                child: Text(l10n.diaryChangeFood),
              ),
            ],
          ),
          Text(
            '${selected.caloriesPer100g.round()} kcal / 100g · P${selected.proteinG.round()} · C${selected.carbsG.round()} · F${selected.fatG.round()}',
            style: typography.caption,
          ),
          SizedBox(height: spacing.md),
          TextField(
            key: const ValueKey<String>('diary_search_qty_input'),
            controller: _quantityController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.diaryPortionGramsLabel,
              suffixText: 'g',
            ),
          ),
          SizedBox(height: spacing.sm),
          TextField(
            controller: _noteController,
            maxLength: 500,
            decoration: InputDecoration(labelText: l10n.diaryNoteLabel),
          ),
          SizedBox(height: spacing.sm),
          Container(
            padding: EdgeInsets.all(spacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(spacing.radiusMd),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.diaryEstimatedTotal(previewKcal),
                    style: typography.metricSmall.copyWith(
                      color: colors.brandPrimary,
                    ),
                  ),
                ),
                Text(
                  'P$previewP · C$previewC · F$previewF',
                  style: typography.caption,
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseButton(
            key: const ValueKey<String>('diary_search_submit_btn'),
            label: l10n.diaryAddConfirm,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submitSelected,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('diary_search_input'),
          controller: _searchController,
          onChanged: _onSearchChanged,
          decoration: InputDecoration(
            hintText: l10n.diarySearchHint,
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        if (_isFromCache) ...<Widget>[
          SizedBox(height: spacing.xs),
          Text(
            l10n.homeCacheNotice,
            style: typography.caption.copyWith(color: colors.warning),
          ),
        ],
        SizedBox(height: spacing.md),
        if (_isSearching)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_results.isEmpty && _searchController.text.trim().isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: spacing.lg),
            child: Text(
              l10n.diarySearchEmpty,
              textAlign: TextAlign.center,
              style: typography.bodyMuted,
            ),
          )
        else
          Material(
            type: MaterialType.transparency,
            child: Column(
              children: <Widget>[
                for (final item in _results)
                  ListTile(
                    key: ValueKey<String>('diary_search_item_${item.id}'),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: spacing.sm,
                      vertical: 2,
                    ),
                    title: Text(
                      item.displayNameForLocale(locale),
                      style: typography.label,
                    ),
                    subtitle: Text(
                      '${item.caloriesPer100g.round()} kcal/100g · P${item.proteinG.round()} · C${item.carbsG.round()} · F${item.fatG.round()}${item.isVnDatabaseEntry ? ' · VN DB' : ''}',
                      style: typography.caption,
                    ),
                    trailing: Icon(
                      Icons.add_circle_outline_rounded,
                      color: colors.brandPrimary,
                    ),
                    onTap: () => setState(() {
                      _selectedFood = item;
                      _quantityController.text = item.servingSizeG
                          .round()
                          .toString();
                      _errorText = null;
                    }),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildManualBody(BuildContext context, AppLocalizations l10n) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final qty = _parsePositive(_quantityController.text) ?? 0;
    final cal = _parseNonNegative(_manualCalController.text) ?? 0;
    final totalKcal = (cal * qty / 100.0).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('diary_manual_name_input'),
          controller: _manualNameController,
          decoration: InputDecoration(labelText: l10n.diaryFoodNameLabel),
        ),
        SizedBox(height: spacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const ValueKey<String>('diary_manual_cal_input'),
                controller: _manualCalController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.diaryCalPer100gLabel,
                  suffixText: 'kcal',
                ),
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: TextField(
                key: const ValueKey<String>('diary_manual_qty_input'),
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.diaryPortionGramsLabel,
                  suffixText: 'g',
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _manualProteinController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Protein',
                  suffixText: 'g',
                ),
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: TextField(
                controller: _manualCarbsController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Carbs',
                  suffixText: 'g',
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _manualFatController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Fat',
                  suffixText: 'g',
                ),
              ),
            ),
            SizedBox(width: spacing.sm),
            Expanded(
              child: TextField(
                controller: _manualFiberController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.diaryFiberPer100gLabel,
                  suffixText: 'g',
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.sm),
        TextField(
          controller: _noteController,
          maxLength: 500,
          decoration: InputDecoration(labelText: l10n.diaryNoteLabel),
        ),
        SizedBox(height: spacing.sm),
        Text(
          l10n.diaryEstimatedTotal(totalKcal),
          style: typography.metricSmall.copyWith(color: colors.brandPrimary),
        ),
        SizedBox(height: spacing.md),
        GreenhouseButton(
          key: const ValueKey<String>('diary_manual_submit_btn'),
          label: l10n.diaryAddConfirm,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submitManual,
        ),
      ],
    );
  }
}
