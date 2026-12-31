import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/garden_models.dart';

/// Multi-layer 60fps botanical conservatory stage powered by curated painterly
/// illustrations (`assets/garden/*.jpg`) with volumetric sunbeams, floating
/// pollen/fireflies, breathing sway, glass dome sheen, and interactive tap
/// energy bursts.
///
/// Designed as a clean drop-in seam for interactive Rive `.riv` state machines
/// in Phase 5A (`rive ^0.15.0`).
class GreenhouseStageArt extends StatefulWidget {
  const GreenhouseStageArt({
    required this.biome,
    required this.stage,
    super.key,
    this.compact = false,
    this.celebrationSignal = 0,
    this.onTap,
  });

  final GardenBiome biome;
  final int stage;
  final bool compact;
  final int celebrationSignal;
  final VoidCallback? onTap;

  @override
  State<GreenhouseStageArt> createState() => _GreenhouseStageArtState();
}

class _GreenhouseStageArtState extends State<GreenhouseStageArt>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6200),
  );
  late final AnimationController _sparkController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.shouldReduceMotion;
    if (_reduceMotion) {
      _ambientController.stop();
      _sparkController.value = 0;
    } else if (!_ambientController.isAnimating) {
      unawaited(_ambientController.repeat());
    }
  }

  @override
  void didUpdateWidget(covariant GreenhouseStageArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.celebrationSignal != oldWidget.celebrationSignal &&
        !_reduceMotion) {
      unawaited(_sparkController.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _sparkController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!_reduceMotion) {
      unawaited(HapticFeedback.lightImpact());
      unawaited(_sparkController.forward(from: 0));
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = widget.biome.assetPathForStage(widget.stage);
    final accentTint = switch (widget.biome) {
      GardenBiome.classic => const Color(0xFF86D3A0),
      GardenBiome.zenBonsai => const Color(0xFFF6C2C7),
      GardenBiome.tropicalOrchid => const Color(0xFFD6B4FC),
    };
    final glowWarm = const Color(0xFFFFE6A7);

    final langCode = Localizations.localeOf(context).languageCode;
    final biomeLabel = switch (widget.biome) {
      GardenBiome.classic => langCode == 'en' ? 'Classic' : 'Cổ điển',
      GardenBiome.zenBonsai => langCode == 'en' ? 'Zen Bonsai' : 'Bonsai Zen',
      GardenBiome.tropicalOrchid =>
        langCode == 'en' ? 'Tropical Orchid' : 'Phong lan nhiệt đới',
    };
    final semanticLabel = langCode == 'en'
        ? 'Greenhouse $biomeLabel plant stage ${widget.stage.clamp(1, 5)} of 5'
        : 'Cây Greenhouse $biomeLabel giai đoạn ${widget.stage.clamp(1, 5)} trên 5';

    final stageWidget = Semantics(
      image: true,
      button: !(widget.onTap == null && widget.compact),
      label: semanticLabel,
      child: RepaintBoundary(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap == null && widget.compact ? null : _handleTap,
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[
              _ambientController,
              _sparkController,
            ]),
            builder: (context, child) {
              final phase = _reduceMotion ? 0.0 : _ambientController.value;
              final spark = _reduceMotion ? 0.0 : _sparkController.value;
              final breath = math.sin(phase * 2 * math.pi);
              final sparkPulse = spark > 0 && spark < 1
                  ? math.sin(spark * math.pi)
                  : 0.0;
              final scale = 1.0 + (breath * 0.018) + (sparkPulse * 0.045);
              final tilt = breath * 0.012;

              return ClipRRect(
                borderRadius: BorderRadius.circular(widget.compact ? 22 : 28),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1B14),
                    border: Border.all(
                      color: accentTint.withValues(
                        alpha: widget.compact ? 0.28 : 0.35,
                      ),
                      width: 1.2,
                    ),
                    borderRadius: BorderRadius.circular(
                      widget.compact ? 22 : 28,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      // Ambient radial canopy halo matching active biome.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.08),
                            radius: 0.85,
                            colors: <Color>[
                              accentTint.withValues(
                                alpha: 0.14 + sparkPulse * 0.16,
                              ),
                              const Color(0xFF0E1B14),
                            ],
                          ),
                        ),
                      ),
                      // Volumetric sunlit shafts behind the plant.
                      CustomPaint(
                        painter: _SunbeamPainter(
                          phase: phase,
                          tint: glowWarm,
                          intensity: widget.compact ? 0.55 : 0.9,
                        ),
                      ),
                      // Breathing, swaying painterly botanical artwork seamlessly masked.
                      Center(
                        child: Transform.rotate(
                          angle: tilt,
                          child: Transform.scale(
                            scale: scale,
                            child: AnimatedSwitcher(
                              duration: _reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 520),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: ShaderMask(
                                key: ValueKey<String>(assetPath),
                                shaderCallback: (rect) => const RadialGradient(
                                  radius: 0.52,
                                  stops: <double>[0.58, 1.0],
                                  colors: <Color>[
                                    Colors.white,
                                    Colors.transparent,
                                  ],
                                ).createShader(rect),
                                blendMode: BlendMode.dstIn,
                                child: Image.asset(
                                  assetPath,
                                  cacheWidth: widget.compact ? 480 : 960,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.park_rounded,
                                    size: widget.compact ? 54 : 96,
                                    color: accentTint,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Floating pollen / fireflies & interactive tap burst particles.
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _FireflyAndBurstPainter(
                            phase: phase,
                            sparkProgress: spark,
                            accent: accentTint,
                            warm: glowWarm,
                            compact: widget.compact,
                          ),
                        ),
                      ),
                      // Subtle glass conservatory arch highlight.
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _ConservatoryRimPainter(
                            compact: widget.compact,
                            tint: accentTint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    return stageWidget;
  }
}

class _SunbeamPainter extends CustomPainter {
  const _SunbeamPainter({
    required this.phase,
    required this.tint,
    required this.intensity,
  });

  final double phase;
  final Color tint;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final sway = math.sin(phase * 2 * math.pi) * size.width * 0.04;
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          tint.withValues(alpha: 0.13 * intensity),
          tint.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);

    final path1 = Path()
      ..moveTo(size.width * 0.12 + sway, 0)
      ..lineTo(size.width * 0.36 + sway, 0)
      ..lineTo(size.width * 0.72 + sway * 0.5, size.height)
      ..lineTo(size.width * 0.42 + sway * 0.5, size.height)
      ..close();
    canvas.drawPath(path1, beamPaint);

    final path2 = Path()
      ..moveTo(size.width * 0.48 - sway * 0.4, 0)
      ..lineTo(size.width * 0.64 - sway * 0.4, 0)
      ..lineTo(size.width * 0.96, size.height * 0.85)
      ..lineTo(size.width * 0.74, size.height * 0.85)
      ..close();
    canvas.drawPath(
      path2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: <Color>[
            tint.withValues(alpha: 0.08 * intensity),
            tint.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _SunbeamPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.tint != tint ||
      oldDelegate.intensity != intensity;
}

class _FireflyAndBurstPainter extends CustomPainter {
  const _FireflyAndBurstPainter({
    required this.phase,
    required this.sparkProgress,
    required this.accent,
    required this.warm,
    required this.compact,
  });

  final double phase;
  final double sparkProgress;
  final Color accent;
  final Color warm;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final count = compact ? 6 : 12;
    for (var i = 0; i < count; i++) {
      final seed = (i + 1) * 1.618;
      final baseX = (0.14 + ((seed * 0.67) % 0.72)) * size.width;
      final baseY = (0.18 + ((seed * 0.43) % 0.64)) * size.height;
      final driftX = math.sin((phase * 2 * math.pi) + seed * 3) * 8;
      final driftY = math.cos((phase * 2 * math.pi) + seed * 2.1) * 10;
      final twinkle = (0.35 + 0.65 * math.sin((phase * 4 * math.pi) + seed))
          .clamp(0.0, 1.0);
      final center = Offset(baseX + driftX, baseY + driftY);
      final radius = (compact ? 1.5 : 2.1) + twinkle * 0.8;
      final color = i.isEven ? warm : accent;

      canvas.drawCircle(
        center,
        radius * 2.6,
        Paint()..color = color.withValues(alpha: twinkle * 0.14),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = color.withValues(alpha: twinkle * 0.72),
      );
    }

    if (sparkProgress > 0 && sparkProgress < 1) {
      final center = Offset(size.width * 0.5, size.height * 0.46);
      final fade = (1.0 - sparkProgress).clamp(0.0, 1.0);
      final maxR = math.min(size.width, size.height) * 0.42;
      canvas.drawCircle(
        center,
        maxR * sparkProgress,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * fade
          ..color = accent.withValues(alpha: fade * 0.55),
      );
      const burstCount = 10;
      for (var i = 0; i < burstCount; i++) {
        final angle = (i / burstCount) * 2 * math.pi;
        final dist = (maxR * 0.28) + maxR * 0.72 * sparkProgress;
        final p = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy + math.sin(angle) * dist,
        );
        canvas.drawCircle(
          p,
          3.2 * fade,
          Paint()..color = warm.withValues(alpha: fade * 0.9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FireflyAndBurstPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.sparkProgress != sparkProgress ||
      oldDelegate.accent != accent;
}

class _ConservatoryRimPainter extends CustomPainter {
  const _ConservatoryRimPainter({required this.compact, required this.tint});

  final bool compact;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.3
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          tint.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    final archRect = Rect.fromLTWH(
      size.width * 0.06,
      size.height * 0.05,
      size.width * 0.88,
      size.height * 0.9,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        archRect,
        topLeft: Radius.circular(size.width * 0.44),
        topRight: Radius.circular(size.width * 0.44),
        bottomLeft: const Radius.circular(18),
        bottomRight: const Radius.circular(18),
      ),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _ConservatoryRimPainter oldDelegate) =>
      oldDelegate.compact != compact || oldDelegate.tint != tint;
}
