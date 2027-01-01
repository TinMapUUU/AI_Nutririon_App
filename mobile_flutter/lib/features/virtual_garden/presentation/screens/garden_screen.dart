import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/greenhouse_colors.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../domain/garden_models.dart';
import '../../domain/living_garden_physics.dart';
import '../garden_controller.dart';
import '../widgets/greenhouse_stage_art.dart';

/// Interactive **Living Botanical Greenhouse Sanctuary 2.0** powered by
/// procedural 60 FPS flora (`CustomPainter` + spring sway physics) across
/// **5 XP growth stages** (`0/50/150/300/500 XP`), **3 selectable Biomes**
/// (1 Free, 2 Premium), time-of-day atmosphere, and the daily Nourish Ritual,
/// synced to `/api/v1/garden/*`.
class GardenScreen extends ConsumerStatefulWidget {
  const GardenScreen({super.key});

  @override
  ConsumerState<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends ConsumerState<GardenScreen> {
  int? _previewStage;
  String? _statusToast;
  int _tapSignal = 0;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final current = ref.read(gardenControllerProvider);
      if (current.garden.achievements.isEmpty && !current.isLoading) {
        unawaited(ref.read(gardenControllerProvider.notifier).loadGarden());
      }
    });
  }

  Future<void> _handleSelectBiome(GardenBiome biome, bool isPremium) async {
    final result = await ref
        .read(gardenControllerProvider.notifier)
        .selectTheme(biome, isPremium: isPremium);
    if (!mounted) return;
    if (result == ThemeSelectResult.requiresPremium) {
      await context.push(RoutePaths.paywall);
    }
  }

  Future<void> _handleClaim(String code) async {
    final l10n = AppLocalizations.of(context);
    final res = await ref
        .read(gardenControllerProvider.notifier)
        .claimMilestone(code);
    if (!mounted || res == null) return;
    if (res.xpAwarded > 0) {
      setState(() {
        _previewStage = null;
        _tapSignal += 1;
        _statusToast = l10n.gardenClaimCelebration(
          res.xpAwarded,
          res.growthStage,
        );
      });
    }
  }

  Future<void> _handleAbsorbOrb(NutrientOrb orb) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(gardenControllerProvider.notifier).absorbNutrientOrb(orb);
    if (!mounted) return;
    final orbLabel = switch (orb.kind) {
      NutrientOrbKind.mealSpark => l10n.gardenOrbMealSpark,
      NutrientOrbKind.proteinDrop => l10n.gardenOrbProteinDrop,
      NutrientOrbKind.fiberLeaf => l10n.gardenOrbFiberLeaf,
      NutrientOrbKind.balanceSun => l10n.gardenOrbBalanceSun,
    };
    setState(() {
      _tapSignal += 1;
      _statusToast = l10n.gardenOrbAbsorbedToast(orbLabel, orb.vitalityPoints);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final dark = GreenhouseColors.dark;

    final viewState = ref.watch(gardenControllerProvider);
    final dashboard = ref.watch(dashboardControllerProvider);
    final sub = ref.watch(subscriptionControllerProvider);
    final garden = viewState.garden;
    final isPremium = sub.isPremium;

    final displayedStage = (_previewStage ?? garden.growthStage).clamp(1, 5);
    final displayedBiome = (!isPremium && garden.activeTheme.isPremium)
        ? GardenBiome.classic
        : garden.activeTheme;
    final nextXp = nextXpThresholdForStage(garden.growthStage);
    final orbs = deriveTodayNutrientOrbs(
      summary: dashboard.summary,
      claimedIds: viewState.claimedRitualOrbIds,
    );
    final claimedOrbCount = orbs.where((o) => o.claimed).length;
    final unclaimedOrbs = orbs.where((o) => !o.claimed).toList(growable: false);
    final vitality = resolveGardenVitality(
      summary: dashboard.summary,
      garden: garden,
      claimedOrbsToday: claimedOrbCount,
    );
    final timeOfDay = resolveGardenTimeOfDay(DateTime.now().hour);
    final (vitalityLabel, vitalityColor) = switch (vitality) {
      GardenVitalityMood.radiant => (
        l10n.gardenVitalityRadiant,
        dark.brandAccent,
      ),
      GardenVitalityMood.healthy => (
        l10n.gardenVitalityHealthy,
        const Color(0xFFA7E8C2),
      ),
      GardenVitalityMood.thirsty => (
        l10n.gardenVitalityThirsty,
        const Color(0xFFFFD166),
      ),
    };
    final (timeLabel, timeIcon) = switch (timeOfDay) {
      GardenTimeOfDay.dawn => (l10n.gardenTimeDawn, Icons.wb_twilight_rounded),
      GardenTimeOfDay.day => (l10n.gardenTimeDay, Icons.wb_sunny_rounded),
      GardenTimeOfDay.sunset => (
        l10n.gardenTimeSunset,
        Icons.nights_stay_outlined,
      ),
      GardenTimeOfDay.night => (l10n.gardenTimeNight, Icons.dark_mode_rounded),
    };

    final stageLabel = switch (displayedStage) {
      1 => l10n.ghStageSeed,
      2 => l10n.ghStageSprout,
      3 => l10n.ghStageLush,
      4 => l10n.ghStageBloom,
      _ => l10n.ghStageSanctuary,
    };

    const orderedCodes = <String>[
      'first_log',
      'streak_3',
      'nutrition_balance_3',
      'streak_7',
    ];
    final achMap = <String, GardenAchievementModel>{
      for (final item in garden.achievements) item.achievementCode: item,
    };

    return SafeScreen(
      applyBottomInset: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.md,
          spacing.lg,
          spacing.xxl,
        ),
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.gardenSanctuaryTitle, style: typography.display),
                    SizedBox(height: spacing.xs),
                    Text(
                      l10n.gardenSanctuarySubtitle,
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              SizedBox(width: spacing.sm),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.md,
                  vertical: spacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colors.brandPrimary,
                  borderRadius: BorderRadius.circular(spacing.radiusPill),
                ),
                child: Text(
                  l10n.gardenStreakDays(garden.currentStreak),
                  key: const ValueKey<String>('garden_streak_pill'),
                  style: typography.caption.copyWith(
                    color: colors.onBrandPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.lg),
          Container(
            key: const ValueKey<String>('garden_sanctuary_canvas'),
            padding: EdgeInsets.all(spacing.md),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFF0E1B14), Color(0xFF173124)],
              ),
              borderRadius: BorderRadius.circular(spacing.radiusXl),
              border: Border.all(color: const Color(0xFF2D5941), width: 1.4),
            ),
            child: Column(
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
                      child: Text(
                        stageLabel,
                        style: typography.label.copyWith(
                          color: dark.onBrandAccent,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.md,
                        vertical: spacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF173326),
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        border: Border.all(color: const Color(0xFF397057)),
                      ),
                      child: Text(
                        l10n.gardenLevelBadge(
                          garden.growthStage,
                          garden.xpPoints,
                        ),
                        key: const ValueKey<String>('garden_xp_badge'),
                        style: typography.caption.copyWith(
                          color: dark.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacing.md),
                SizedBox(
                  height: 292,
                  width: double.infinity,
                  child: GreenhouseStageArt(
                    biome: displayedBiome,
                    stage: displayedStage,
                    vitality: vitality,
                    orbs: orbs,
                    celebrationSignal: viewState.celebrationId + _tapSignal,
                    onNourishOrb: (orb) => unawaited(_handleAbsorbOrb(orb)),
                    onTap: () => setState(() {
                      _tapSignal += 1;
                      _statusToast = l10n.gardenTapCheer;
                    }),
                  ),
                ),
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.xs,
                  runSpacing: spacing.xs,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    Container(
                      key: const ValueKey<String>('garden_vitality_chip'),
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm + 2,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF173326),
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        border: Border.all(
                          color: vitalityColor.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.spa_rounded,
                            size: 13,
                            color: vitalityColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              vitalityLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.caption.copyWith(
                                color: vitalityColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm + 2,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF173326),
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        border: Border.all(color: const Color(0xFF397057)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(timeIcon, size: 13, color: dark.textSecondary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              timeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.caption.copyWith(
                                color: dark.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacing.sm),
                Text(
                  _statusToast ?? l10n.gardenTapHint,
                  key: const ValueKey<String>('garden_status_hint'),
                  textAlign: TextAlign.center,
                  style: typography.caption.copyWith(
                    color: _statusToast != null
                        ? dark.brandAccent
                        : dark.textSecondary,
                  ),
                ),
                SizedBox(height: spacing.sm),
                if (unclaimedOrbs.isNotEmpty)
                  GreenhouseButton(
                    key: const ValueKey<String>('garden_nourish_btn'),
                    label: l10n.gardenNourishCta(unclaimedOrbs.length),
                    icon: Icons.auto_awesome_rounded,
                    variant: GreenhouseButtonVariant.accent,
                    onPressed: () =>
                        unawaited(_handleAbsorbOrb(unclaimedOrbs.first)),
                  )
                else
                  Container(
                    key: const ValueKey<String>('garden_nourish_status'),
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.md,
                      vertical: spacing.xs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF132A1F),
                      borderRadius: BorderRadius.circular(spacing.radiusMd),
                      border: Border.all(color: const Color(0xFF284F3B)),
                    ),
                    child: Text(
                      orbs.isEmpty
                          ? l10n.gardenNourishEmptyHint
                          : l10n.gardenNourishDone(
                              claimedOrbCount,
                              orbs.length,
                            ),
                      textAlign: TextAlign.center,
                      style: typography.caption.copyWith(
                        color: orbs.isEmpty
                            ? dark.textSecondary
                            : dark.brandAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                SizedBox(height: spacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(spacing.radiusPill),
                  child: LinearProgressIndicator(
                    value: garden.progressToNextStage,
                    minHeight: 7,
                    backgroundColor: const Color(0xFF203A2D),
                    valueColor: AlwaysStoppedAnimation<Color>(dark.brandAccent),
                  ),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  nextXp != null
                      ? l10n.gardenXpProgressLabel(garden.xpPoints, nextXp)
                      : l10n.gardenMaxStageLabel(garden.xpPoints),
                  style: typography.caption.copyWith(color: dark.textSecondary),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.gardenLevelPreviewLabel, style: typography.caption),
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.sm,
                  children: <Widget>[
                    for (var stage = 1; stage <= 5; stage++)
                      ChoiceChip(
                        key: ValueKey<String>('garden_stage_chip_$stage'),
                        label: Text('Lv.$stage'),
                        selected: displayedStage == stage,
                        onSelected: (_) => setState(
                          () => _previewStage = stage == garden.growthStage
                              ? null
                              : stage,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          Text(l10n.gardenBiomeTitle, style: typography.title),
          SizedBox(height: spacing.sm),
          SizedBox(
            height: 158,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                for (final biome in GardenBiome.values) ...<Widget>[
                  _BiomeCard(
                    key: ValueKey<String>('garden_biome_${biome.wireValue}'),
                    biome: biome,
                    selected: displayedBiome == biome,
                    locked: biome.isPremium && !isPremium,
                    onTap: () =>
                        unawaited(_handleSelectBiome(biome, isPremium)),
                  ),
                  SizedBox(width: spacing.sm),
                ],
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseButton(
            key: const ValueKey<String>('garden_open_3d_btn'),
            label: l10n.gardenOpen3dCta,
            icon: Icons.view_in_ar_rounded,
            variant: GreenhouseButtonVariant.secondary,
            onPressed: () => context.push(RoutePaths.food3dViewer),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.gardenMilestoneTitle, style: typography.title),
                SizedBox(height: spacing.xs),
                Text(
                  l10n.gardenMilestoneBalanceProgress(
                    garden.balancedNutritionDays,
                  ),
                  style: typography.caption,
                ),
                SizedBox(height: spacing.md),
                for (final code in orderedCodes) ...<Widget>[
                  _MilestoneRow(
                    code: code,
                    achievement: achMap[code],
                    isClaiming: viewState.claimingCode == code,
                    onClaim: () => unawaited(_handleClaim(code)),
                  ),
                  if (code != orderedCodes.last)
                    Divider(color: colors.borderSubtle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BiomeCard extends StatelessWidget {
  const _BiomeCard({
    required this.biome,
    required this.selected,
    required this.locked,
    required this.onTap,
    super.key,
  });

  final GardenBiome biome;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final (title, subtitle) = switch (biome) {
      GardenBiome.classic => (
        l10n.gardenBiomeClassic,
        l10n.gardenBiomeClassicSub,
      ),
      GardenBiome.zenBonsai => (
        l10n.gardenBiomeZenBonsai,
        l10n.gardenBiomeZenBonsaiSub,
      ),
      GardenBiome.tropicalOrchid => (
        l10n.gardenBiomeTropicalOrchid,
        l10n.gardenBiomeTropicalOrchidSub,
      ),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusLg),
      onTap: onTap,
      child: Container(
        width: 146,
        padding: EdgeInsets.all(spacing.sm),
        decoration: BoxDecoration(
          color: selected ? colors.surfaceElevated : colors.surfaceCard,
          borderRadius: BorderRadius.circular(spacing.radiusLg),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(spacing.radiusMd),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    GreenhouseStageArt(
                      biome: biome,
                      stage: 4,
                      compact: true,
                      staticPreview: true,
                    ),
                    if (locked)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: colors.brandAccent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.lock_rounded,
                            size: 12,
                            color: colors.onBrandAccent,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.label.copyWith(fontSize: 12.5),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.code,
    required this.achievement,
    required this.isClaiming,
    required this.onClaim,
  });

  final String code;
  final GardenAchievementModel? achievement;
  final bool isClaiming;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final (label, fallbackXp) = switch (code) {
      'first_log' => (l10n.gardenMilestoneFirstLog, 50),
      'streak_3' => (l10n.gardenMilestoneStreak3, 100),
      'nutrition_balance_3' => (l10n.gardenMilestoneBalance3, 150),
      _ => (l10n.gardenMilestoneStreak7, 250),
    };
    final xp = achievement?.xpReward ?? fallbackXp;
    final canClaim = achievement?.canClaim ?? false;
    final claimed = achievement?.isClaimed ?? false;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.xs),
      child: Row(
        children: <Widget>[
          Icon(
            claimed
                ? Icons.check_circle_rounded
                : canClaim
                ? Icons.card_giftcard_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: claimed || canClaim
                ? colors.brandPrimary
                : colors.textSecondary,
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: typography.body),
                Text('+$xp XP', style: typography.caption),
              ],
            ),
          ),
          if (canClaim)
            GreenhouseButton(
              key: ValueKey<String>('garden_claim_$code'),
              label: l10n.gardenClaimXp(xp),
              variant: GreenhouseButtonVariant.accent,
              expanded: false,
              isLoading: isClaiming,
              onPressed: isClaiming ? null : onClaim,
            )
          else
            Text(
              claimed ? l10n.gardenClaimed : l10n.gardenLocked,
              style: typography.caption.copyWith(
                color: claimed ? colors.brandPrimary : colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
