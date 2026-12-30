import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../domain/recipe_models.dart';

enum _CreateMode { aiName, aiUrl, manual }

class CreateRecipeSheet extends StatefulWidget {
  const CreateRecipeSheet({
    required this.onGenerateFromName,
    required this.onGenerateFromUrl,
    required this.onSave,
    required this.onOpenPaywall,
    super.key,
  });

  final Future<GeneratedRecipeDraft?> Function(String dishName)
  onGenerateFromName;
  final Future<GeneratedRecipeDraft?> Function(String url) onGenerateFromUrl;
  final Future<RecipeModel?> Function(RecipeCreatePayload payload) onSave;
  final VoidCallback onOpenPaywall;

  @override
  State<CreateRecipeSheet> createState() => _CreateRecipeSheetState();
}

class _CreateRecipeSheetState extends State<CreateRecipeSheet> {
  _CreateMode _mode = _CreateMode.aiName;
  final TextEditingController _dishNameCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _servingsCtrl = TextEditingController(text: '2');
  final TextEditingController _kcalCtrl = TextEditingController(text: '420');
  final TextEditingController _proteinCtrl = TextEditingController();
  final TextEditingController _carbsCtrl = TextEditingController();
  final TextEditingController _fatCtrl = TextEditingController();
  final TextEditingController _fiberCtrl = TextEditingController();
  final TextEditingController _cookTimeCtrl = TextEditingController(text: '25');
  final TextEditingController _bodyCtrl = TextEditingController();

  GeneratedRecipeDraft? _draft;
  bool _isGenerating = false;
  bool _isSaving = false;
  bool _quotaHit = false;
  String? _errorText;

  @override
  void dispose() {
    _dishNameCtrl.dispose();
    _urlCtrl.dispose();
    _labelCtrl.dispose();
    _servingsCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _fiberCtrl.dispose();
    _cookTimeCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  void _applyDraft(GeneratedRecipeDraft draft) {
    _draft = draft;
    _labelCtrl.text = draft.label;
    _servingsCtrl.text = draft.servings.toString();
    _kcalCtrl.text = draft.kcal.round().toString();
    _proteinCtrl.text = draft.proteinG?.round().toString() ?? '';
    _carbsCtrl.text = draft.carbsG?.round().toString() ?? '';
    _fatCtrl.text = draft.fatG?.round().toString() ?? '';
    _fiberCtrl.text = draft.fiberG?.toStringAsFixed(1) ?? '';
    _cookTimeCtrl.text = draft.cookTimeMinutes?.toString() ?? '';
    _bodyCtrl.text = draft.recipeText;
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    final input = _mode == _CreateMode.aiName
        ? _dishNameCtrl.text.trim()
        : _urlCtrl.text.trim();
    if (input.isEmpty) {
      setState(() => _errorText = l10n.recipesInputRequired);
      return;
    }
    setState(() {
      _isGenerating = true;
      _errorText = null;
      _quotaHit = false;
    });
    try {
      final result = _mode == _CreateMode.aiName
          ? await widget.onGenerateFromName(input)
          : await widget.onGenerateFromUrl(input);
      if (!mounted) return;
      if (result == null) {
        setState(() {
          _isGenerating = false;
          _errorText = l10n.recipesGenerateFailed;
        });
        return;
      }
      setState(() {
        _isGenerating = false;
        _applyDraft(result);
      });
    } on AiQuotaExhaustedFailure {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _quotaHit = true;
        _errorText = l10n.errorQuotaExhausted;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorText = l10n.recipesGenerateFailed;
      });
    }
  }

  double? _parseOptDouble(String raw) {
    if (raw.trim().isEmpty) return null;
    final val = double.tryParse(raw.trim().replaceAll(',', '.'));
    return (val != null && val.isFinite && val >= 0) ? val : null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final label = _labelCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    final servings = int.tryParse(_servingsCtrl.text.trim()) ?? 0;
    final kcal = _parseOptDouble(_kcalCtrl.text) ?? -1;

    if (label.isEmpty || body.isEmpty || servings <= 0 || kcal < 0) {
      setState(() => _errorText = l10n.recipesValidationError);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    final locale = Localizations.localeOf(context).languageCode;
    final normLocale = locale.startsWith('en') ? 'en' : 'vi';

    final created = await widget.onSave(
      RecipeCreatePayload(
        label: label,
        originalName: _draft?.originalName ?? label,
        localizedNames: _draft?.localizedNames ?? <String, String>{},
        nameSource: _draft?.nameSource ?? 'USER',
        localizedRecipeTexts: <String, String>{normLocale: body},
        imageUrl: _draft?.imageUrl,
        cookTimeMinutes: int.tryParse(_cookTimeCtrl.text.trim()),
        servings: servings,
        kcal: kcal,
        proteinG: _parseOptDouble(_proteinCtrl.text),
        carbsG: _parseOptDouble(_carbsCtrl.text),
        fatG: _parseOptDouble(_fatCtrl.text),
        fiberG: _parseOptDouble(_fiberCtrl.text),
        recipeText: body,
        // Backend RecipeCreate.source accepts strictly 'url' or 'image'.
        source: 'url',
      ),
    );
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else {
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
    final showEditor = _mode == _CreateMode.manual || _draft != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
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
                            l10n.recipesCreateTitle,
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
                      spacing: spacing.xs,
                      runSpacing: spacing.xs,
                      children: <Widget>[
                        ChoiceChip(
                          key: const ValueKey<String>('recipe_mode_ai_name'),
                          label: Text(l10n.recipesModeAiName),
                          selected: _mode == _CreateMode.aiName,
                          onSelected: (_) => setState(() {
                            _mode = _CreateMode.aiName;
                            _draft = null;
                            _errorText = null;
                          }),
                        ),
                        ChoiceChip(
                          key: const ValueKey<String>('recipe_mode_ai_url'),
                          label: Text(l10n.recipesModeAiUrl),
                          selected: _mode == _CreateMode.aiUrl,
                          onSelected: (_) => setState(() {
                            _mode = _CreateMode.aiUrl;
                            _draft = null;
                            _errorText = null;
                          }),
                        ),
                        ChoiceChip(
                          key: const ValueKey<String>('recipe_mode_manual'),
                          label: Text(l10n.recipesModeManual),
                          selected: _mode == _CreateMode.manual,
                          onSelected: (_) => setState(() {
                            _mode = _CreateMode.manual;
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
                      if (_mode == _CreateMode.aiName &&
                          _draft == null) ...<Widget>[
                        TextField(
                          key: const ValueKey<String>('recipe_ai_name_input'),
                          controller: _dishNameCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.recipesDishNameLabel,
                            hintText: l10n.recipesDishNameHint,
                          ),
                        ),
                        SizedBox(height: spacing.md),
                        GreenhouseButton(
                          key: const ValueKey<String>('recipe_generate_btn'),
                          label: l10n.recipesGenerateCta,
                          icon: Icons.auto_awesome_rounded,
                          variant: GreenhouseButtonVariant.accent,
                          isLoading: _isGenerating,
                          onPressed: _isGenerating ? null : _generate,
                        ),
                      ] else if (_mode == _CreateMode.aiUrl &&
                          _draft == null) ...<Widget>[
                        TextField(
                          key: const ValueKey<String>('recipe_ai_url_input'),
                          controller: _urlCtrl,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: l10n.recipesUrlLabel,
                            hintText: 'https://...',
                          ),
                        ),
                        SizedBox(height: spacing.md),
                        GreenhouseButton(
                          key: const ValueKey<String>('recipe_generate_btn'),
                          label: l10n.recipesGenerateCta,
                          icon: Icons.link_rounded,
                          variant: GreenhouseButtonVariant.accent,
                          isLoading: _isGenerating,
                          onPressed: _isGenerating ? null : _generate,
                        ),
                      ],
                      if (showEditor) ...<Widget>[
                        if (_draft != null) ...<Widget>[
                          Container(
                            padding: EdgeInsets.all(spacing.sm),
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                              borderRadius: BorderRadius.circular(
                                spacing.radiusSm,
                              ),
                              border: Border.all(color: colors.brandPrimary),
                            ),
                            child: Text(
                              l10n.recipesAiDraftBadge(
                                _draft!.sourceReliability.toUpperCase(),
                              ),
                              style: typography.caption.copyWith(
                                color: colors.brandPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(height: spacing.sm),
                        ],
                        TextField(
                          key: const ValueKey<String>('recipe_label_input'),
                          controller: _labelCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.diaryFoodNameLabel,
                          ),
                        ),
                        SizedBox(height: spacing.sm),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _kcalCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'kcal / serving',
                                ),
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _servingsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: l10n.diaryServingsLabel,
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
                                controller: _proteinCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Protein (g)',
                                ),
                              ),
                            ),
                            SizedBox(width: spacing.xs),
                            Expanded(
                              child: TextField(
                                controller: _carbsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Carbs (g)',
                                ),
                              ),
                            ),
                            SizedBox(width: spacing.xs),
                            Expanded(
                              child: TextField(
                                controller: _fatCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Fat (g)',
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
                                controller: _fiberCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: '${l10n.microFiberShort} (g)',
                                ),
                              ),
                            ),
                            SizedBox(width: spacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _cookTimeCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: l10n.recipesCookTimeLabel,
                                  suffixText: 'phút',
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: spacing.sm),
                        TextField(
                          key: const ValueKey<String>('recipe_body_input'),
                          controller: _bodyCtrl,
                          minLines: 4,
                          maxLines: 8,
                          decoration: InputDecoration(
                            labelText: l10n.recipesInstructionsLabel,
                          ),
                        ),
                        SizedBox(height: spacing.md),
                        GreenhouseButton(
                          key: const ValueKey<String>('recipe_save_btn'),
                          label: l10n.recipesSaveCta,
                          isLoading: _isSaving,
                          onPressed: _isSaving ? null : _save,
                        ),
                      ],
                      if (_errorText != null) ...<Widget>[
                        SizedBox(height: spacing.sm),
                        Text(
                          _errorText!,
                          style: typography.caption.copyWith(
                            color: colors.error,
                          ),
                        ),
                        if (_quotaHit) ...<Widget>[
                          SizedBox(height: spacing.sm),
                          GreenhouseButton(
                            label: l10n.microUnlockCta,
                            variant: GreenhouseButtonVariant.accent,
                            onPressed: widget.onOpenPaywall,
                          ),
                        ],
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
}
