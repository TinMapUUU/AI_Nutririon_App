import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/greenhouse_colors.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../domain/food_3d_models.dart';
import '../widgets/interactive_3d_dish_stage.dart';

class Food3dViewerScreen extends StatefulWidget {
  const Food3dViewerScreen({super.key});

  @override
  State<Food3dViewerScreen> createState() => _Food3dViewerScreenState();
}

class _Food3dViewerScreenState extends State<Food3dViewerScreen> {
  Food3dSpecimen _selectedSpecimen = kShowcaseFood3dSpecimens.first;
  String? _selectedHotspotId = kShowcaseFood3dSpecimens.first.hotspots.first.id;
  bool _autoRotate = true;
  double _zoom = 1.0;
  int _resetSignal = 0;

  void _selectSpecimen(Food3dSpecimen specimen) {
    setState(() {
      _selectedSpecimen = specimen;
      _selectedHotspotId = specimen.hotspots.isNotEmpty
          ? specimen.hotspots.first.id
          : null;
      _resetSignal += 1;
      _zoom = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final dark = GreenhouseColors.dark;
    final langCode = Localizations.localeOf(context).languageCode;
    final reduceMotion = context.shouldReduceMotion;

    final activeHotspot = _selectedSpecimen.hotspots
        .cast<Food3dHotspot?>()
        .firstWhere(
          (spot) => spot?.id == _selectedHotspotId,
          orElse: () => null,
        );

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(title: Text(l10n.food3dTitle, style: typography.headline)),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.sm,
          spacing.lg,
          spacing.xxl,
        ),
        children: <Widget>[
          Text(l10n.food3dSubtitle, style: typography.bodyMuted),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.xs,
            runSpacing: spacing.xs,
            children: <Widget>[
              for (final specimen in kShowcaseFood3dSpecimens)
                ChoiceChip(
                  key: ValueKey<String>('food3d_chip_${specimen.id}'),
                  label: Text(specimen.nameFor(langCode)),
                  selected: _selectedSpecimen.id == specimen.id,
                  onSelected: (_) => _selectSpecimen(specimen),
                ),
            ],
          ),
          SizedBox(height: spacing.md),
          Container(
            key: const ValueKey<String>('food3d_stage'),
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
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _selectedSpecimen.nameFor(langCode),
                            style: typography.title.copyWith(
                              color: dark.textPrimary,
                            ),
                          ),
                          Text(
                            '${_selectedSpecimen.servingLabel} · ${_selectedSpecimen.calories} kcal',
                            style: typography.caption.copyWith(
                              color: dark.brandAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('food3d_zoom_out_btn'),
                      tooltip: 'Zoom out',
                      color: dark.textPrimary,
                      onPressed: () => setState(
                        () => _zoom = (_zoom - 0.15).clamp(0.75, 1.45),
                      ),
                      icon: const Icon(Icons.zoom_out_rounded),
                    ),
                    IconButton(
                      key: const ValueKey<String>('food3d_zoom_in_btn'),
                      tooltip: 'Zoom in',
                      color: dark.textPrimary,
                      onPressed: () => setState(
                        () => _zoom = (_zoom + 0.15).clamp(0.75, 1.45),
                      ),
                      icon: const Icon(Icons.zoom_in_rounded),
                    ),
                  ],
                ),
                SizedBox(
                  height: 270,
                  width: double.infinity,
                  child: Interactive3dDishStage(
                    specimen: _selectedSpecimen,
                    selectedHotspotId: _selectedHotspotId,
                    autoRotate: _autoRotate,
                    zoom: _zoom,
                    resetSignal: _resetSignal,
                    onSelectHotspot: (spot) =>
                        setState(() => _selectedHotspotId = spot.id),
                  ),
                ),
                if (reduceMotion)
                  Padding(
                    padding: EdgeInsets.only(bottom: spacing.xs),
                    child: Text(
                      l10n.food3dReducedMotionNote,
                      textAlign: TextAlign.center,
                      style: typography.caption.copyWith(
                        color: dark.textSecondary,
                      ),
                    ),
                  ),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.xs,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    TextButton.icon(
                      key: const ValueKey<String>('food3d_reset_btn'),
                      onPressed: () => setState(() {
                        _zoom = 1.0;
                        _resetSignal += 1;
                      }),
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: dark.brandAccent,
                        size: 18,
                      ),
                      label: Text(
                        l10n.food3dResetBtn,
                        style: TextStyle(color: dark.brandAccent),
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey<String>('food3d_orbit_toggle_btn'),
                      onPressed: reduceMotion
                          ? null
                          : () => setState(() => _autoRotate = !_autoRotate),
                      icon: Icon(
                        _autoRotate && !reduceMotion
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                        color: dark.textPrimary,
                        size: 18,
                      ),
                      label: Text(
                        _autoRotate && !reduceMotion
                            ? l10n.food3dAutoRotateOff
                            : l10n.food3dAutoRotateOn,
                        style: TextStyle(color: dark.textPrimary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            key: const ValueKey<String>('food3d_hotspot_card'),
            child: activeHotspot == null
                ? Text(l10n.food3dHotspotHint, style: typography.bodyMuted)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: activeHotspot.accentColor,
                            ),
                          ),
                          SizedBox(width: spacing.sm),
                          Expanded(
                            child: Text(
                              activeHotspot.labelFor(langCode),
                              style: typography.title,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.brandAccent,
                              borderRadius: BorderRadius.circular(
                                spacing.radiusPill,
                              ),
                            ),
                            child: Text(
                              activeHotspot.metric,
                              style: typography.caption.copyWith(
                                color: colors.onBrandAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        activeHotspot.noteFor(langCode),
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
          ),
          SizedBox(height: spacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: _MacroMiniCard(
                  label: 'Protein',
                  value: '${_selectedSpecimen.proteinG} g',
                  color: colors.macroProtein,
                ),
              ),
              SizedBox(width: spacing.xs),
              Expanded(
                child: _MacroMiniCard(
                  label: 'Carbs',
                  value: '${_selectedSpecimen.carbsG} g',
                  color: colors.macroCarbs,
                ),
              ),
              SizedBox(width: spacing.xs),
              Expanded(
                child: _MacroMiniCard(
                  label: 'Fat',
                  value: '${_selectedSpecimen.fatG} g',
                  color: colors.macroFat,
                ),
              ),
              SizedBox(width: spacing.xs),
              Expanded(
                child: _MacroMiniCard(
                  label: 'Fiber',
                  value: '${_selectedSpecimen.fiberG.toStringAsFixed(1)} g',
                  color: colors.macroFiber,
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(l10n.food3dDisclaimer, style: typography.caption),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseButton(
            key: const ValueKey<String>('food3d_open_scanner_btn'),
            label: l10n.food3dOpenScannerCta,
            icon: Icons.camera_alt_outlined,
            variant: GreenhouseButtonVariant.accent,
            onPressed: () => context.go(RoutePaths.scan),
          ),
        ],
      ),
    );
  }
}

class _MacroMiniCard extends StatelessWidget {
  const _MacroMiniCard({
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
    return GreenhouseCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        children: <Widget>[
          Text(label, style: typography.caption.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(value, style: typography.label),
        ],
      ),
    );
  }
}
