import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/recipe_models.dart';
import '../widgets/create_recipe_sheet.dart';

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(recipesControllerProvider.notifier).loadLibrary());
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateSheet() async {
    final controller = ref.read(recipesControllerProvider.notifier);
    final created = await showModalBottomSheet<RecipeModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ghColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CreateRecipeSheet(
        onGenerateFromName: controller.generateFromName,
        onGenerateFromUrl: controller.generateFromUrl,
        onSave: controller.saveRecipe,
        onOpenPaywall: () {
          Navigator.of(context).pop();
          context.push(RoutePaths.paywall);
        },
      ),
    );
    if (!mounted || created == null) return;
    unawaited(GreenhouseHaptics.light(context));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).recipesSavedSuccess),
        ),
      );
  }

  Future<void> _openCreateCollectionDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateCollectionDialog(),
    );
    if (name == null || name.isEmpty || !mounted) return;
    await ref.read(recipesControllerProvider.notifier).createCollection(name);
  }

  Future<void> _openRecipeDetail(RecipeModel recipe) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ghColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RecipeDetailSheet(
        initialRecipe: recipe,
        onOpenPaywall: () {
          Navigator.of(context).pop();
          context.push(RoutePaths.paywall);
        },
      ),
    );
  }

  Future<void> _quickLogRecipe(RecipeModel recipe) async {
    final l10n = AppLocalizations.of(context);
    final ok = await ref
        .read(recipesControllerProvider.notifier)
        .logToDiary(recipe: recipe, servings: 1.0, mealType: MealType.lunch);
    if (!mounted) return;
    if (ok) {
      unawaited(GreenhouseHaptics.selection(context));
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(ok ? l10n.recipesLoggedSuccess : l10n.diarySaveFailed),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final langCode = Localizations.localeOf(context).languageCode;
    final state = ref.watch(recipesControllerProvider);
    final sub = ref.watch(subscriptionControllerProvider);
    final controller = ref.read(recipesControllerProvider.notifier);
    final items = state.filteredRecipes(langCode);
    final recipeQuota = sub.usage?.recipeAi;

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.recipesTitle, style: typography.headline),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('recipes_create_btn'),
            tooltip: l10n.recipesCreateTitle,
            onPressed: _openCreateSheet,
            icon: Icon(Icons.add_circle_rounded, color: colors.brandPrimary),
          ),
        ],
      ),
      child: RefreshIndicator(
        color: colors.brandPrimary,
        onRefresh: controller.loadLibrary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.sm,
            spacing.lg,
            spacing.xxl,
          ),
          children: <Widget>[
            if (recipeQuota != null) ...<Widget>[
              Wrap(
                spacing: spacing.sm,
                runSpacing: spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.sm,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(spacing.radiusPill),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Text(
                      '${l10n.profileQuotaRecipe}: ${l10n.profileQuotaRemaining(recipeQuota.remaining, recipeQuota.limit)}',
                      style: typography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.sm),
            ],
            TextField(
              key: const ValueKey<String>('recipes_search_input'),
              controller: _searchCtrl,
              onChanged: controller.setSearchQuery,
              decoration: InputDecoration(
                hintText: l10n.recipesSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            SizedBox(height: spacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  ChoiceChip(
                    label: Text(l10n.recipesFilterAll),
                    selected:
                        !state.pinnedOnly && state.selectedCollectionId == null,
                    onSelected: (_) {
                      controller.setCollectionFilter(null);
                    },
                  ),
                  SizedBox(width: spacing.xs),
                  ChoiceChip(
                    key: const ValueKey<String>('recipes_filter_pinned'),
                    label: Text(l10n.recipesFilterPinned),
                    selected: state.pinnedOnly,
                    onSelected: (_) => controller.togglePinnedOnly(),
                  ),
                  for (final col in state.collections) ...<Widget>[
                    SizedBox(width: spacing.xs),
                    ChoiceChip(
                      label: Text(col.name),
                      selected: state.selectedCollectionId == col.id,
                      onSelected: (_) => controller.setCollectionFilter(col.id),
                    ),
                  ],
                  SizedBox(width: spacing.xs),
                  ActionChip(
                    avatar: const Icon(
                      Icons.create_new_folder_outlined,
                      size: 16,
                    ),
                    label: Text(l10n.recipesAddCollectionChip),
                    onPressed: _openCreateCollectionDialog,
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.md),
            if (state.isLoading && state.recipes.isEmpty) ...<Widget>[
              const GreenhouseSkeleton(height: 112),
              SizedBox(height: spacing.sm),
              const GreenhouseSkeleton(height: 112),
            ] else if (items.isEmpty)
              GreenhouseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.menu_book_outlined,
                      size: 40,
                      color: colors.brandPrimary,
                    ),
                    SizedBox(height: spacing.sm),
                    Text(
                      l10n.recipesEmptyTitle,
                      textAlign: TextAlign.center,
                      style: typography.title,
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      l10n.recipesEmptySubtitle,
                      textAlign: TextAlign.center,
                      style: typography.bodyMuted,
                    ),
                    SizedBox(height: spacing.md),
                    GreenhouseButton(
                      label: l10n.recipesCreateTitle,
                      variant: GreenhouseButtonVariant.accent,
                      onPressed: _openCreateSheet,
                    ),
                  ],
                ),
              )
            else
              for (final recipe in items) ...<Widget>[
                _RecipeCard(
                  recipe: recipe,
                  langCode: langCode,
                  onTap: () => _openRecipeDetail(recipe),
                  onTogglePin: () => controller.togglePin(recipe),
                  onQuickLog: () => _quickLogRecipe(recipe),
                ),
                SizedBox(height: spacing.sm),
              ],
          ],
        ),
      ),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({
    required this.recipe,
    required this.langCode,
    required this.onTap,
    required this.onTogglePin,
    required this.onQuickLog,
  });

  final RecipeModel recipe;
  final String langCode;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onQuickLog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return InkWell(
      key: ValueKey<String>('recipe_card_${recipe.id}'),
      borderRadius: BorderRadius.circular(spacing.radiusLg),
      onTap: onTap,
      child: GreenhouseCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        recipe.displayTitle(langCode),
                        style: typography.title,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${recipe.kcal.round()} kcal / phần · ${recipe.servings} phần${recipe.cookTimeMinutes != null ? ' · ${recipe.cookTimeMinutes}p' : ''}',
                        style: typography.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('recipe_pin_${recipe.id}'),
                  tooltip: recipe.pinned
                      ? l10n.recipesUnpinTooltip
                      : l10n.recipesPinTooltip,
                  onPressed: onTogglePin,
                  icon: Icon(
                    recipe.pinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    color: recipe.pinned
                        ? colors.brandPrimary
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.sm),
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'P${(recipe.proteinG ?? 0).round()} · C${(recipe.carbsG ?? 0).round()} · F${(recipe.fatG ?? 0).round()}${recipe.fiberG != null ? ' · Xơ ${recipe.fiberG!.toStringAsFixed(1)}g' : ''}',
                  style: typography.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton.icon(
                  key: ValueKey<String>('recipe_quick_log_${recipe.id}'),
                  onPressed: onQuickLog,
                  icon: const Icon(Icons.add_task_rounded, size: 16),
                  label: Text(l10n.recipesQuickLog),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateCollectionDialog extends StatefulWidget {
  const _CreateCollectionDialog();

  @override
  State<_CreateCollectionDialog> createState() =>
      _CreateCollectionDialogState();
}

class _CreateCollectionDialogState extends State<_CreateCollectionDialog> {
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
      title: Text(l10n.recipesNewCollectionTitle),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.recipesCollectionHint),
        onSubmitted: (raw) => Navigator.of(context).pop(raw.trim()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(l10n.recipesCreateCollectionCta),
        ),
      ],
    );
  }
}

class _RecipeDetailSheet extends ConsumerStatefulWidget {
  const _RecipeDetailSheet({
    required this.initialRecipe,
    required this.onOpenPaywall,
  });

  final RecipeModel initialRecipe;
  final VoidCallback onOpenPaywall;

  @override
  ConsumerState<_RecipeDetailSheet> createState() => _RecipeDetailSheetState();
}

class _RecipeDetailSheetState extends ConsumerState<_RecipeDetailSheet> {
  double _servings = 1.0;
  MealType _mealType = MealType.lunch;
  RecipeOptimizeResult? _optimized;
  bool _busy = false;
  String? _statusMsg;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final langCode = Localizations.localeOf(context).languageCode;
    final targetLang = langCode.startsWith('en') ? 'vi' : 'en';
    final isPremium = ref.watch(subscriptionControllerProvider).isPremium;
    final recipesState = ref.watch(recipesControllerProvider);
    final recipe =
        recipesState.recipes
            .where((r) => r.id == widget.initialRecipe.id)
            .firstOrNull ??
        widget.initialRecipe;
    final controller = ref.read(recipesControllerProvider.notifier);

    final meals = <(MealType, String)>[
      (MealType.breakfast, l10n.mealBreakfast),
      (MealType.lunch, l10n.mealLunch),
      (MealType.dinner, l10n.mealDinner),
      (MealType.snack, l10n.mealSnack),
    ];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.md,
            spacing.lg,
            spacing.lg,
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
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                  ),
                ),
              ),
              SizedBox(height: spacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      recipe.displayTitle(langCode),
                      style: typography.headline,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.diaryDeleteConfirm,
                    onPressed: () async {
                      final ok = await controller.deleteRecipe(recipe.id);
                      if (!mounted || !ok) return;
                      Navigator.of(this.context).pop();
                    },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.error,
                    ),
                  ),
                ],
              ),
              Text(
                '${recipe.kcal.round()} kcal / phần · P${(recipe.proteinG ?? 0).round()} · C${(recipe.carbsG ?? 0).round()} · F${(recipe.fatG ?? 0).round()}',
                style: typography.bodyMuted,
              ),
              SizedBox(height: spacing.sm),
              Wrap(
                spacing: spacing.xs,
                runSpacing: spacing.xs,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            final text = await controller.localizeRecipe(
                              recipe,
                              targetLang,
                            );
                            if (!mounted) return;
                            setState(() {
                              _busy = false;
                              _statusMsg = text != null
                                  ? l10n.recipesLocalizedReady(
                                      targetLang.toUpperCase(),
                                    )
                                  : l10n.errorUnknown;
                            });
                          },
                    icon: const Icon(Icons.translate_rounded, size: 16),
                    label: Text(
                      l10n.recipesTranslateCta(targetLang.toUpperCase()),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    key: ValueKey<String>('recipe_optimize_${recipe.id}'),
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!isPremium) {
                              widget.onOpenPaywall();
                              return;
                            }
                            setState(() => _busy = true);
                            final res = await controller.optimizeRecipe(recipe);
                            if (!mounted) return;
                            final err = ref
                                .read(recipesControllerProvider)
                                .errorFailure;
                            if (err is PremiumRequiredFailure) {
                              setState(() => _busy = false);
                              widget.onOpenPaywall();
                              return;
                            }
                            setState(() {
                              _busy = false;
                              _optimized = res;
                              _statusMsg = res != null
                                  ? l10n.recipesOptimizeDone(res.kcal.round())
                                  : l10n.recipesGenerateFailed;
                            });
                          },
                    icon: Icon(
                      isPremium
                          ? Icons.auto_awesome_rounded
                          : Icons.lock_outline_rounded,
                      size: 16,
                    ),
                    label: Text(
                      isPremium
                          ? l10n.recipesOptimizeCta
                          : '${l10n.recipesOptimizeCta} (PRO)',
                    ),
                  ),
                ],
              ),
              if (_statusMsg != null) ...<Widget>[
                SizedBox(height: spacing.xs),
                Text(
                  _statusMsg!,
                  style: typography.caption.copyWith(
                    color: colors.brandPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              SizedBox(height: spacing.md),
              Container(
                padding: EdgeInsets.all(spacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(spacing.radiusMd),
                ),
                child: Text(
                  _optimized?.recipeText ?? recipe.displayBody(langCode),
                  style: typography.body,
                ),
              ),
              if (_optimized != null &&
                  _optimized!.changes.isNotEmpty) ...<Widget>[
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.xs,
                  runSpacing: spacing.xs,
                  children: <Widget>[
                    for (final c in _optimized!.changes) Chip(label: Text(c)),
                  ],
                ),
              ],
              SizedBox(height: spacing.lg),
              Text(l10n.recipesLogSectionTitle, style: typography.title),
              SizedBox(height: spacing.xs),
              Row(
                children: <Widget>[
                  IconButton.outlined(
                    onPressed: _servings <= 0.5
                        ? null
                        : () => setState(() => _servings -= 0.5),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${_servings.toStringAsFixed(1)} phần (${(recipe.kcal * _servings).round()} kcal)',
                      textAlign: TextAlign.center,
                      style: typography.label,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: () => setState(() => _servings += 0.5),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              Wrap(
                spacing: spacing.xs,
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
              GreenhouseButton(
                key: ValueKey<String>('recipe_detail_log_${recipe.id}'),
                label: l10n.diaryAddConfirm,
                isLoading: _busy,
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        final ok = await controller.logToDiary(
                          recipe: recipe,
                          servings: _servings,
                          mealType: _mealType,
                        );
                        if (!mounted) return;
                        setState(() => _busy = false);
                        if (ok) {
                          Navigator.of(this.context).pop();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(l10n.recipesLoggedSuccess)),
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
