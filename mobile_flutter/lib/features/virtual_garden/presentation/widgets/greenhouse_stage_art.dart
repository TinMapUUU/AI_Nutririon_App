import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/garden_models.dart';
import '../../domain/living_garden_physics.dart';
import 'living_botanical_painter.dart';

/// Interactive **Living Botanical Virtual Garden 2.0** stage powered by
/// [LivingBotanicalPainter] (60 FPS procedural vector flora, time-of-day skies,
/// butterflies/fireflies, elastic damped spring sway physics, and Nourish
/// Ritual energy orbs).
///
/// Keeps a clean [engine] seam for future `.riv` Rive state machines while
/// strictly respecting Reduced Motion, `RepaintBoundary`, and `Semantics`.
class GreenhouseStageArt extends StatefulWidget {
  const GreenhouseStageArt({
    required this.biome,
    required this.stage,
    super.key,
    this.compact = false,
    this.staticPreview = false,
    this.celebrationSignal = 0,
    this.vitality = GardenVitalityMood.healthy,
    this.timeOfDayOverride,
    this.orbs = const <NutrientOrb>[],
    this.engine = GardenVisualEngine.livingProcedural,
    this.onTap,
    this.onNourishOrb,
  });

  final GardenBiome biome;
  final int stage;
  final bool compact;
  final bool staticPreview;
  final int celebrationSignal;
  final GardenVitalityMood vitality;
  final GardenTimeOfDay? timeOfDayOverride;
  final List<NutrientOrb> orbs;
  final GardenVisualEngine engine;
  final VoidCallback? onTap;
  final ValueChanged<NutrientOrb>? onNourishOrb;

  @override
  State<GreenhouseStageArt> createState() => _GreenhouseStageArtState();
}

class _GreenhouseStageArtState extends State<GreenhouseStageArt>
    with TickerProviderStateMixin {
  final SpringSwayState _spring = SpringSwayState();
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  double _ambientPhase = 0.0;
  bool _reduceMotion = false;

  late final AnimationController _bloomController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _nourishController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  Offset? _nourishOriginNormalized;
  String? _floatingPointsLabel;
  Offset? _floatingPointsNormalized;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;
    setState(() {
      _ambientPhase = (_ambientPhase + dt / 12.0) % 1.0;
      _spring.step(dt);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.shouldReduceMotion;
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant GreenhouseStageArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.staticPreview != widget.staticPreview) {
      _syncTicker();
    }
    if (widget.celebrationSignal != oldWidget.celebrationSignal &&
        !_reduceMotion &&
        !widget.staticPreview) {
      _spring.impulse(2.8);
      unawaited(_bloomController.forward(from: 0));
    }
  }

  void _syncTicker() {
    if (_reduceMotion || widget.staticPreview) {
      _ticker?.stop();
      _lastTick = Duration.zero;
      _spring
        ..angle = 0
        ..velocity = 0;
      _bloomController.value = 0;
      _nourishController.value = 0;
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      unawaited(_ticker?.start());
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _bloomController.dispose();
    _nourishController.dispose();
    super.dispose();
  }

  void _handleCanvasTap(TapDownDetails details, double width) {
    final normX = width > 0 ? (details.localPosition.dx / width) : 0.5;
    final impulseDir = normX < 0.5 ? 2.4 : -2.4;
    if (!_reduceMotion && !widget.staticPreview) {
      _spring.impulse(impulseDir);
      unawaited(GreenhouseHaptics.selection(context));
      unawaited(_bloomController.forward(from: 0));
    }
    widget.onTap?.call();
  }

  void _handleOrbTap(NutrientOrb orb, Offset normalizedPos) {
    if (!_reduceMotion && !widget.staticPreview) {
      _spring.impulse(normalizedPos.dx < 0.5 ? 3.2 : -3.2);
      setState(() {
        _nourishOriginNormalized = normalizedPos;
        _floatingPointsLabel = '+${orb.vitalityPoints}';
        _floatingPointsNormalized = normalizedPos;
      });
      unawaited(GreenhouseHaptics.medium(context));
      unawaited(_nourishController.forward(from: 0));
      unawaited(_bloomController.forward(from: 0));
    }
    widget.onNourishOrb?.call(orb);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final timeOfDay =
        widget.timeOfDayOverride ?? resolveGardenTimeOfDay(DateTime.now().hour);
    final accentTint = switch (widget.biome) {
      GardenBiome.classic => const Color(0xFF86D3A0),
      GardenBiome.zenBonsai => const Color(0xFFF6C2C7),
      GardenBiome.tropicalOrchid => const Color(0xFF8BE8E5),
    };
    final langCode = Localizations.localeOf(context).languageCode;
    final biomeLabel = switch (widget.biome) {
      GardenBiome.classic => langCode == 'en' ? 'Classic' : 'Cổ điển',
      GardenBiome.zenBonsai => langCode == 'en' ? 'Zen Bonsai' : 'Bonsai Zen',
      GardenBiome.tropicalOrchid =>
        langCode == 'en' ? 'Tropical Orchid' : 'Phong lan nhiệt đới',
    };
    final semanticLabel = langCode == 'en'
        ? 'Greenhouse $biomeLabel living plant stage ${widget.stage.clamp(1, 5)} of 5'
        : 'Cây sống Greenhouse $biomeLabel giai đoạn ${widget.stage.clamp(1, 5)} trên 5';

    final unclaimedOrbs = (!widget.compact && !widget.staticPreview)
        ? widget.orbs.where((o) => !o.claimed).toList(growable: false)
        : const <NutrientOrb>[];

    return Semantics(
      image: true,
      button: !(widget.onTap == null && widget.compact),
      label: semanticLabel,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            return ClipRRect(
              borderRadius: BorderRadius.circular(widget.compact ? 20 : 28),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1B14),
                  border: Border.all(
                    color: accentTint.withValues(
                      alpha: widget.compact ? 0.28 : 0.38,
                    ),
                    width: 1.2,
                  ),
                  borderRadius: BorderRadius.circular(widget.compact ? 20 : 28),
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: widget.compact && widget.onTap == null
                      ? null
                      : (details) => _handleCanvasTap(details, width),
                  onHorizontalDragUpdate: widget.staticPreview || widget.compact
                      ? null
                      : (details) {
                          if (!_reduceMotion) {
                            _spring.impulse(details.delta.dx * 0.08);
                          }
                        },
                  child: AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[
                      _bloomController,
                      _nourishController,
                    ]),
                    builder: (context, _) {
                      return Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          CustomPaint(
                            painter: LivingBotanicalPainter(
                              biome: widget.biome,
                              stage: widget.stage,
                              timeOfDay: timeOfDay,
                              vitality: widget.vitality,
                              ambientPhase:
                                  _reduceMotion || widget.staticPreview
                                  ? 0.25
                                  : _ambientPhase,
                              swayAngle: _spring.angle,
                              nourishProgress: _nourishController.value,
                              nourishOriginNormalized: _nourishOriginNormalized,
                              bloomBurstProgress: _bloomController.value,
                              compact: widget.compact,
                              reducedMotion: _reduceMotion,
                            ),
                          ),
                          if (unclaimedOrbs.isNotEmpty &&
                              width > 80 &&
                              height > 80)
                            for (final orb in unclaimedOrbs)
                              _buildOrbButton(
                                context: context,
                                l10n: l10n,
                                orb: orb,
                                width: width,
                                height: height,
                              ),
                          if (_floatingPointsLabel != null &&
                              _floatingPointsNormalized != null &&
                              _bloomController.isAnimating)
                            Positioned(
                              left: (_floatingPointsNormalized!.dx * width - 24)
                                  .clamp(8.0, math.max(8.0, width - 56.0)),
                              top:
                                  (_floatingPointsNormalized!.dy * height -
                                          12 -
                                          _bloomController.value * 36)
                                      .clamp(8.0, math.max(8.0, height - 28.0)),
                              child: IgnorePointer(
                                child: Opacity(
                                  opacity: (1 - _bloomController.value).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  child: Text(
                                    _floatingPointsLabel!,
                                    style: const TextStyle(
                                      color: Color(0xFFFFF2B2),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      shadows: <Shadow>[
                                        Shadow(
                                          color: Color(0xCC000000),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrbButton({
    required BuildContext context,
    required AppLocalizations l10n,
    required NutrientOrb orb,
    required double width,
    required double height,
  }) {
    final bob = _reduceMotion
        ? 0.0
        : math.sin(_ambientPhase * 2 * math.pi * 2 + orb.orbitAngle) * 5.0;
    final normX = (0.5 + math.cos(orb.orbitAngle) * orb.orbitRadius).clamp(
      0.12,
      0.88,
    );
    final normY = (0.46 + math.sin(orb.orbitAngle) * 0.22).clamp(0.18, 0.72);
    final cx = normX * width;
    final cy = normY * height + bob;

    final (icon, color, label) = switch (orb.kind) {
      NutrientOrbKind.mealSpark => (
        Icons.bolt_rounded,
        const Color(0xFFFFD166),
        l10n.gardenOrbMealSpark,
      ),
      NutrientOrbKind.proteinDrop => (
        Icons.egg_alt_outlined,
        const Color(0xFF7CE8FF),
        l10n.gardenOrbProteinDrop,
      ),
      NutrientOrbKind.fiberLeaf => (
        Icons.eco_rounded,
        const Color(0xFF86D3A0),
        l10n.gardenOrbFiberLeaf,
      ),
      NutrientOrbKind.balanceSun => (
        Icons.wb_sunny_rounded,
        const Color(0xFFFFB27D),
        l10n.gardenOrbBalanceSun,
      ),
    };

    return Positioned(
      left: cx - 22,
      top: cy - 22,
      child: Semantics(
        button: true,
        label: '$label (+${orb.vitalityPoints})',
        child: GestureDetector(
          key: ValueKey<String>('garden_orb_${orb.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _handleOrbTap(orb, Offset(normX, normY)),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xD914231B),
              border: Border.all(color: color, width: 1.8),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}
