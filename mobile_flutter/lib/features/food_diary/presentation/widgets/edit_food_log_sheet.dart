import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/diary_models.dart';

/// Edit modal respecting backend `FoodLogUpdate(extra="forbid")` rules:
/// food-backed logs edit `quantity_g` only; recipe-backed logs edit
/// `servings_logged` only.
class EditFoodLogSheet extends StatefulWidget {
  const EditFoodLogSheet({
    required this.entry,
    required this.onSave,
    super.key,
  });

  final FoodLogEntryModel entry;
  final Future<bool> Function(FoodLogEditDraft draft) onSave;

  @override
  State<EditFoodLogSheet> createState() => _EditFoodLogSheetState();
}

class _EditFoodLogSheetState extends State<EditFoodLogSheet> {
  late MealType _mealType;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _mealType = widget.entry.mealType;
    final initialAmount = widget.entry.isRecipeBacked
        ? (widget.entry.servingsLogged ?? 1.0)
        : widget.entry.quantityG;
    _amountController = TextEditingController(
      text: initialAmount == initialAmount.roundToDouble()
          ? initialAmount.round().toString()
          : initialAmount.toStringAsFixed(1),
    );
    _noteController = TextEditingController(text: widget.entry.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final parsed = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(() => _errorText = l10n.diaryInvalidGrams);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      final draft = widget.entry.isRecipeBacked
          ? FoodLogEditDraft(
              logId: widget.entry.id,
              isRecipeBacked: true,
              servingsLogged: parsed,
              mealType: _mealType,
              note: _noteController.text,
            )
          : FoodLogEditDraft(
              logId: widget.entry.id,
              isRecipeBacked: false,
              quantityG: parsed,
              mealType: _mealType,
              note: _noteController.text,
            );
      final saved = await widget.onSave(draft);
      if (!mounted) return;
      if (saved) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSaving = false;
          _errorText = l10n.diarySaveFailed;
        });
      }
    } on AppFailure {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = l10n.diarySaveFailed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final meals = <(MealType, String)>[
      (MealType.breakfast, l10n.mealBreakfast),
      (MealType.lunch, l10n.mealLunch),
      (MealType.dinner, l10n.mealDinner),
      (MealType.snack, l10n.mealSnack),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.md,
            spacing.lg,
            spacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                  ),
                ),
              ),
              SizedBox(height: spacing.md),
              Text(l10n.diaryEditTitle, style: typography.title),
              if (widget.entry.displayName?.isNotEmpty == true) ...<Widget>[
                SizedBox(height: spacing.xs),
                Text(widget.entry.displayName!, style: typography.bodyMuted),
              ],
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
                      selected: _mealType == type,
                      onSelected: (_) => setState(() => _mealType = type),
                    ),
                ],
              ),
              SizedBox(height: spacing.md),
              TextField(
                key: const ValueKey<String>('diary_edit_qty_input'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: widget.entry.isRecipeBacked
                      ? l10n.diaryServingsLabel
                      : l10n.diaryPortionGramsLabel,
                  suffixText: widget.entry.isRecipeBacked ? 'phần' : 'g',
                ),
              ),
              SizedBox(height: spacing.sm),
              TextField(
                key: const ValueKey<String>('diary_edit_note_input'),
                controller: _noteController,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.diaryNoteLabel),
              ),
              if (_errorText != null) ...<Widget>[
                SizedBox(height: spacing.xs),
                Text(
                  _errorText!,
                  style: typography.caption.copyWith(color: colors.error),
                ),
              ],
              SizedBox(height: spacing.md),
              GreenhouseButton(
                key: const ValueKey<String>('diary_edit_save_btn'),
                label: l10n.diaryEditSave,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
