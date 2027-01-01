import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/greenhouse_colors.dart';
import '../../../../core/theme/greenhouse_typography.dart';
import '../../../virtual_garden/domain/garden_models.dart';
import '../../../virtual_garden/domain/living_garden_physics.dart';
import '../../../virtual_garden/presentation/widgets/greenhouse_stage_art.dart';
import '../../domain/home_metrics.dart';
import 'calorie_progress_ring.dart';

/// Signature **Mupy Greenhouse** hero card displaying the user's real living
/// botanical sanctuary ([GreenhouseStageArt]) synced to their active garden
/// stage, biome & vitality mood alongside today's calorie arc.
class GreenhouseTerrariumHero extends StatelessWidget {
  const GreenhouseTerrariumHero({
    required this.calorieState,
    required this.nutritionBalanceProgress,
    required this.gardenStage,
    required this.gardenBiome,
    this.vitality = GardenVitalityMood.healthy,
    super.key,
    this.onTapGarden,
  });

  final CalorieState calorieState;
  final double nutritionBalanceProgress;
  final int gardenStage;
  final GardenBiome gardenBiome;
  final GardenVitalityMood vitality;
  final VoidCallback? onTapGarden;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final dark = GreenhouseColors.dark;

    final clampedStage = gardenStage.clamp(1, 5);
    final stageLabel = switch (clampedStage) {
      1 => l10n.ghStageSeed,
      2 => l10n.ghStageSprout,
      3 => l10n.ghStageLush,
      4 => l10n.ghStageBloom,
      _ => l10n.ghStageSanctuary,
    };

    final balancePct = (nutritionBalanceProgress.clamp(0.0, 1.0) * 100).round();
    final consumed = calorieState.consumed.round();

    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusXl),
      onTap: onTapGarden,
      child: Container(
        key: const ValueKey<String>('greenhouse_terrarium_hero'),
        padding: EdgeInsets.all(spacing.lg),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF0E1B14),
              Color(0xFF173124),
              Color(0xFF1C6B42),
            ],
            stops: <double>[0.0, 0.56, 1.0],
          ),
          borderRadius: BorderRadius.circular(spacing.radiusXl),
          border: Border.all(color: const Color(0xFF2D5941), width: 1.2),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x2814231B),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.md,
                    vertical: spacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: dark.brandAccent,
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.eco_rounded,
                        size: 14,
                        color: dark.onBrandAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Lv.$clampedStage · $stageLabel',
                        style: typography.caption.copyWith(
                          color: dark.onBrandAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.md,
                    vertical: spacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF163226),
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                    border: Border.all(color: const Color(0xFF397057)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.auto_graph_rounded,
                        size: 13,
                        color: dark.macroFiber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.ghBalanceLabel(balancePct),
                        style: typography.caption.copyWith(
                          color: dark.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  flex: 5,
                  child: AspectRatio(
                    aspectRatio: 0.94,
                    child: GreenhouseStageArt(
                      biome: gardenBiome,
                      stage: clampedStage,
                      compact: true,
                      vitality: vitality,
                    ),
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  flex: 5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Theme(
                        data: Theme.of(context).copyWith(
                          extensions: <ThemeExtension<dynamic>>[
                            dark,
                            GreenhouseTypography.fromColors(
                              primaryText: dark.textPrimary,
                              secondaryText: dark.textSecondary,
                            ),
                            context.ghSpacing,
                            context.ghMotion,
                          ],
                        ),
                        child: CalorieProgressRing(
                          calorieState: calorieState,
                          size: 138,
                          strokeWidth: 11,
                        ),
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        l10n.ghConsumedLabel(consumed),
                        textAlign: TextAlign.center,
                        style: typography.caption.copyWith(
                          color: dark.brandAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
