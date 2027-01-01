import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/garden_models.dart';
import '../../domain/living_garden_physics.dart';

/// Rendering engine seam so future `.riv` Rive state machines can plug into
/// [GreenhouseStageArt] without rewriting callers.
enum GardenVisualEngine { livingProcedural, riveAdapter }

/// 60 FPS procedural living botanical conservatory painter covering:
/// - 4 time-of-day atmospheric skies (`dawn`, `day`, `sunset`, `night`)
/// - 3 distinct biomes (`classic`, `zenBonsai`, `tropicalOrchid`)
/// - 5 distinct organic evolution stages (`1..5`)
/// - Spring-driven canopy sway + thirsty droop / radiant dew shimmer
/// - Animated fluttering butterflies (day) & glowing fireflies (night)
/// - Nourish Ritual curved energy beam + concentric petal bloom burst
class LivingBotanicalPainter extends CustomPainter {
  const LivingBotanicalPainter({
    required this.biome,
    required this.stage,
    required this.timeOfDay,
    required this.vitality,
    required this.ambientPhase,
    required this.swayAngle,
    this.nourishProgress = 0.0,
    this.nourishOriginNormalized,
    this.bloomBurstProgress = 0.0,
    this.compact = false,
    this.reducedMotion = false,
  });

  final GardenBiome biome;
  final int stage;
  final GardenTimeOfDay timeOfDay;
  final GardenVitalityMood vitality;
  final double ambientPhase;
  final double swayAngle;
  final double nourishProgress;
  final Offset? nourishOriginNormalized;
  final double bloomBurstProgress;
  final bool compact;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final clampedStage = stage.clamp(1, 5);
    final rect = Offset.zero & size;
    final t = ambientPhase * 2 * math.pi;

    // 1. Atmospheric sky, celestial body, stars / clouds.
    _paintAtmosphere(canvas, size, rect, t);

    // 2. Volumetric light shafts behind the plant.
    _paintLightShafts(canvas, size, t);

    // 3. Conservatory back botanical silhouettes for depth.
    _paintBackgroundFoliage(canvas, size, t);

    // 4. Living botanical vessel + flora with spring sway & vitality droop.
    final vesselTopY = size.height * (compact ? 0.77 : 0.76);
    final centerX = size.width * 0.5;
    final scale = math.min(size.width, size.height) / (compact ? 140.0 : 280.0);

    _paintFloorShadowAndGround(canvas, size, centerX, vesselTopY, scale);
    _paintPlantStage(
      canvas: canvas,
      size: size,
      origin: Offset(centerX, vesselTopY + 4 * scale),
      scale: scale,
      stage: clampedStage,
      t: t,
    );
    _paintVessel(canvas, centerX, vesselTopY, scale);

    // 5. Drifting biome petals / spores, butterflies, fireflies.
    _paintLivingCompanions(canvas, size, t, clampedStage);

    // 6. Nourish Ritual beam & bloom burst.
    if (nourishProgress > 0 && nourishProgress < 1) {
      _paintNourishBeam(canvas, size, Offset(centerX, size.height * 0.48));
    }
    if (bloomBurstProgress > 0 && bloomBurstProgress < 1) {
      _paintBloomBurst(
        canvas,
        size,
        Offset(centerX, size.height * 0.46),
        scale,
      );
    }

    // 7. Glass conservatory arch mullions & subtle specular highlight.
    _paintConservatoryGlass(canvas, size, rect);
  }

  void _paintAtmosphere(Canvas canvas, Size size, Rect rect, double t) {
    final colors = switch (timeOfDay) {
      GardenTimeOfDay.dawn => const <Color>[
        Color(0xFF3E4A63),
        Color(0xFF8C6E6E),
        Color(0xFF476A58),
        Color(0xFF1A3126),
      ],
      GardenTimeOfDay.day => const <Color>[
        Color(0xFF1B5246),
        Color(0xFF2B7A63),
        Color(0xFF1E4E3D),
        Color(0xFF12271D),
      ],
      GardenTimeOfDay.sunset => const <Color>[
        Color(0xFF3B2848),
        Color(0xFF9C5447),
        Color(0xFF4A4B3D),
        Color(0xFF14241C),
      ],
      GardenTimeOfDay.night => const <Color>[
        Color(0xFF0A1424),
        Color(0xFF10242E),
        Color(0xFF0F2622),
        Color(0xFF091410),
      ],
    };
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const <double>[0.0, 0.34, 0.72, 1.0],
          colors: colors,
        ).createShader(rect),
    );

    // Subtle biome atmospheric tint glow near canopy center.
    final haloColor = switch (biome) {
      GardenBiome.classic => const Color(0xFF86D3A0),
      GardenBiome.zenBonsai => const Color(0xFFF6C2C7),
      GardenBiome.tropicalOrchid => const Color(0xFF9AE6FF),
    };
    final haloAlpha = vitality == GardenVitalityMood.radiant
        ? 0.24
        : vitality == GardenVitalityMood.thirsty
        ? 0.08
        : 0.16;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.42),
      math.min(size.width, size.height) * 0.44,
      Paint()
        ..shader =
            RadialGradient(
              colors: <Color>[
                haloColor.withValues(alpha: haloAlpha),
                haloColor.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.5, size.height * 0.42),
                radius: math.min(size.width, size.height) * 0.44,
              ),
            ),
    );

    // Stars at night / twilight.
    if (timeOfDay == GardenTimeOfDay.night ||
        timeOfDay == GardenTimeOfDay.sunset) {
      final starCount = compact ? 10 : 22;
      for (var i = 0; i < starCount; i++) {
        final seed = (i + 1) * 1.91;
        final x = ((seed * 0.73) % 0.88 + 0.06) * size.width;
        final y = ((seed * 0.41) % 0.42 + 0.05) * size.height;
        final twinkle = 0.35 + 0.65 * math.sin(t * 2 + seed * 4).abs();
        final baseAlpha = timeOfDay == GardenTimeOfDay.night ? 0.75 : 0.32;
        canvas.drawCircle(
          Offset(x, y),
          (compact ? 0.9 : 1.3) + (i % 3 == 0 ? 0.5 : 0),
          Paint()
            ..color = const Color(0xFFF5F8FF)
                .withValues(alpha: twinkle * baseAlpha),
        );
      }
    }

    // Celestial orb: crescent moon at night, sun glow otherwise.
    final orbPos = Offset(size.width * 0.78, size.height * 0.2);
    final orbR = math.min(size.width, size.height) * (compact ? 0.08 : 0.075);
    if (timeOfDay == GardenTimeOfDay.night) {
      canvas.drawCircle(
        orbPos,
        orbR * 2.4,
        Paint()..color = const Color(0xFFB7E4FF).withValues(alpha: 0.12),
      );
      canvas.drawCircle(orbPos, orbR, Paint()..color = const Color(0xFFE9F4FF));
      canvas.drawCircle(
        orbPos.translate(orbR * 0.38, -orbR * 0.14),
        orbR * 0.88,
        Paint()..color = const Color(0xFF0E1D28),
      );
    } else {
      final sunColor = switch (timeOfDay) {
        GardenTimeOfDay.dawn => const Color(0xFFFFCF9E),
        GardenTimeOfDay.sunset => const Color(0xFFFFAE70),
        _ => const Color(0xFFFFF1B8),
      };
      canvas.drawCircle(
        orbPos,
        orbR * 3.0,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              sunColor.withValues(alpha: 0.34),
              sunColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: orbPos, radius: orbR * 3.0)),
      );
      canvas.drawCircle(
        orbPos,
        orbR * 0.78,
        Paint()..color = sunColor.withValues(alpha: 0.78),
      );
    }

    // Soft drifting mist / cloud ribbons.
    final drift = math.sin(t) * size.width * 0.05;
    final mistColor = switch (timeOfDay) {
      GardenTimeOfDay.night => const Color(0xFF56B8A5).withValues(alpha: 0.07),
      GardenTimeOfDay.sunset => const Color(0xFFFFC194).withValues(alpha: 0.10),
      GardenTimeOfDay.dawn => const Color(0xFFFFDFC8).withValues(alpha: 0.12),
      GardenTimeOfDay.day => const Color(0xFFD2F5E1).withValues(alpha: 0.11),
    };
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.28 + drift, size.height * 0.24),
        width: size.width * 0.42,
        height: size.height * 0.09,
      ),
      Paint()..color = mistColor,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.66 - drift * 0.6, size.height * 0.34),
        width: size.width * 0.38,
        height: size.height * 0.075,
      ),
      Paint()..color = mistColor,
    );
  }

  void _paintLightShafts(Canvas canvas, Size size, double t) {
    final shift = math.sin(t) * size.width * 0.03;
    final beamTint = switch (timeOfDay) {
      GardenTimeOfDay.dawn => const Color(0xFFFFD8B5),
      GardenTimeOfDay.sunset => const Color(0xFFFFB27D),
      GardenTimeOfDay.night => const Color(0xFF8ED6C4),
      GardenTimeOfDay.day => const Color(0xFFFFF4C7),
    };
    final alpha = timeOfDay == GardenTimeOfDay.night
        ? 0.07
        : vitality == GardenVitalityMood.radiant
        ? 0.17
        : 0.12;

    final p1 = Path()
      ..moveTo(size.width * 0.52 + shift, 0)
      ..lineTo(size.width * 0.78 + shift, 0)
      ..lineTo(size.width * 0.42 + shift * 0.4, size.height * 0.92)
      ..lineTo(size.width * 0.16 + shift * 0.4, size.height * 0.92)
      ..close();
    canvas.drawPath(
      p1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[
            beamTint.withValues(alpha: alpha),
            beamTint.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  void _paintBackgroundFoliage(Canvas canvas, Size size, double t) {
    final sway = math.sin(t + 0.5) * 4.0;
    final silhouetteColor = const Color(0xFF0B2219).withValues(alpha: 0.36);
    final leftBush = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.54)
      ..quadraticBezierTo(
        size.width * 0.14 + sway,
        size.height * 0.58,
        size.width * 0.24,
        size.height * 0.85,
      )
      ..lineTo(size.width * 0.3, size.height)
      ..close();
    canvas.drawPath(leftBush, Paint()..color = silhouetteColor);

    final rightBush = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width, size.height * 0.58)
      ..quadraticBezierTo(
        size.width * 0.85 - sway,
        size.height * 0.62,
        size.width * 0.75,
        size.height * 0.86,
      )
      ..lineTo(size.width * 0.7, size.height)
      ..close();
    canvas.drawPath(rightBush, Paint()..color = silhouetteColor);
  }

  void _paintFloorShadowAndGround(
    Canvas canvas,
    Size size,
    double centerX,
    double vesselTopY,
    double scale,
  ) {
    // Rich greenhouse mossy floor band.
    final floorRect = Rect.fromLTWH(
      0,
      vesselTopY + 34 * scale,
      size.width,
      size.height - (vesselTopY + 34 * scale),
    );
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF173527), Color(0xFF0C1C15)],
        ).createShader(floorRect),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, vesselTopY + 46 * scale),
        width: 120 * scale,
        height: 22 * scale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );
  }

  void _paintVessel(Canvas canvas, double cx, double topY, double s) {
    if (biome == GardenBiome.zenBonsai) {
      // Shallow celadon-slate suiban tray with raked sand.
      final tray = RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(cx, topY + 24 * s),
          width: 128 * s,
          height: 30 * s,
        ),
        topLeft: Radius.circular(6 * s),
        topRight: Radius.circular(6 * s),
        bottomLeft: Radius.circular(20 * s),
        bottomRight: Radius.circular(20 * s),
      );
      canvas.drawRRect(
        tray,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF4A5D63), Color(0xFF28373C)],
          ).createShader(tray.outerRect),
      );
      // Tray rim & mossy sand mound.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, topY + 9 * s),
          width: 124 * s,
          height: 16 * s,
        ),
        Paint()..color = const Color(0xFF3E6346),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + 22 * s, topY + 8 * s),
          width: 18 * s,
          height: 10 * s,
        ),
        Paint()..color = const Color(0xFF7B8587),
      );
      return;
    }

    if (biome == GardenBiome.tropicalOrchid) {
      // Sculptural smoked-cedar planter with brass band.
      final pot = Path()
        ..moveTo(cx - 46 * s, topY + 2 * s)
        ..lineTo(cx + 46 * s, topY + 2 * s)
        ..lineTo(cx + 34 * s, topY + 46 * s)
        ..lineTo(cx - 34 * s, topY + 46 * s)
        ..close();
      canvas.drawPath(
        pot,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              Color(0xFF362436),
              Color(0xFF563A4D),
              Color(0xFF261826),
            ],
          ).createShader(Rect.fromLTWH(cx - 46 * s, topY, 92 * s, 46 * s)),
      );
      // Metallic accent stripe.
      canvas.drawLine(
        Offset(cx - 42 * s, topY + 14 * s),
        Offset(cx + 42 * s, topY + 14 * s),
        Paint()
          ..color = const Color(0xFF8BE8E5).withValues(alpha: 0.45)
          ..strokeWidth = 2.0 * s,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, topY + 3 * s),
          width: 92 * s,
          height: 16 * s,
        ),
        Paint()..color = const Color(0xFF284733),
      );
      return;
    }

    // Classic warm terracotta ceramic pot with sculpted rim.
    final body = Path()
      ..moveTo(cx - 44 * s, topY + 8 * s)
      ..lineTo(cx + 44 * s, topY + 8 * s)
      ..lineTo(cx + 31 * s, topY + 48 * s)
      ..quadraticBezierTo(cx, topY + 53 * s, cx - 31 * s, topY + 48 * s)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: <double>[0.0, 0.35, 0.8, 1.0],
          colors: <Color>[
            Color(0xFF8E4D36),
            Color(0xFFC87654),
            Color(0xFFA25A40),
            Color(0xFF6B3726),
          ],
        ).createShader(Rect.fromLTWH(cx - 45 * s, topY, 90 * s, 52 * s)),
    );
    final rim = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, topY + 6 * s),
        width: 98 * s,
        height: 14 * s,
      ),
      Radius.circular(7 * s),
    );
    canvas.drawRRect(
      rim,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            Color(0xFF9F583E),
            Color(0xFFD88864),
            Color(0xFF7B412D),
          ],
        ).createShader(rim.outerRect),
    );
    // Rich dark organic soil mound.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, topY + 2 * s),
        width: 84 * s,
        height: 13 * s,
      ),
      Paint()..color = const Color(0xFF2D231C),
    );
  }

  void _paintPlantStage({
    required Canvas canvas,
    required Size size,
    required Offset origin,
    required double scale,
    required int stage,
    required double t,
  }) {
    final droop = vitality == GardenVitalityMood.thirsty ? 0.14 : 0.0;
    final wind = reducedMotion ? 0.0 : math.sin(t * 1.0) * 0.032;
    final effectiveSway = swayAngle + wind;

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(effectiveSway);

    switch (biome) {
      case GardenBiome.classic:
        _paintClassicMonstera(canvas, scale, stage, droop, t);
      case GardenBiome.zenBonsai:
        _paintZenSakuraBonsai(canvas, scale, stage, droop, t);
      case GardenBiome.tropicalOrchid:
        _paintTropicalOrchid(canvas, scale, stage, droop, t);
    }

    canvas.restore();
  }

  void _paintClassicMonstera(
    Canvas canvas,
    double s,
    int stage,
    double droop,
    double t,
  ) {
    final stemDark = const Color(0xFF2B6E43);
    final stemBright = const Color(0xFF4CA86B);
    final leafRich = const Color(0xFF2F8B57);
    final leafBright = const Color(0xFF86D3A0);
    final radiant = vitality == GardenVitalityMood.radiant;

    if (stage == 1) {
      // Glowing seed mound + tender curled sprout.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -6 * s),
          width: 22 * s,
          height: 14 * s,
        ),
        Paint()..color = const Color(0xFFC59B6D),
      );
      _drawCurvedStem(
        canvas,
        Offset(0, -10 * s),
        Offset(10 * s, -44 * s),
        4 * s,
        stemBright,
      );
      _drawVeinedLeaf(
        canvas,
        Offset(4 * s, -42 * s),
        28 * s,
        16 * s,
        -0.7 + droop,
        leafBright,
        leafRich,
        radiant,
      );
      _drawVeinedLeaf(
        canvas,
        Offset(12 * s, -34 * s),
        22 * s,
        13 * s,
        0.55 + droop,
        const Color(0xFF66BE83),
        stemDark,
        false,
      );
      return;
    }

    // Main curved stems growing with stage.
    final stemHeight = (58 + stage * 22) * s;
    final branches =
        <
          ({Offset end, double len, double wid, double ang, Color c1, Color c2})
        >[
          (
            end: Offset(-46 * s, -stemHeight * 0.58),
            len: (42 + stage * 4) * s,
            wid: 26 * s,
            ang: -2.25 + droop,
            c1: leafRich,
            c2: const Color(0xFF1C6B42),
          ),
          (
            end: Offset(44 * s, -stemHeight * 0.62),
            len: (44 + stage * 4) * s,
            wid: 28 * s,
            ang: -0.75 + droop,
            c1: const Color(0xFF48A569),
            c2: const Color(0xFF1E6E44),
          ),
          if (stage >= 3) ...<
            ({
              Offset end,
              double len,
              double wid,
              double ang,
              Color c1,
              Color c2,
            })
          >[
            (
              end: Offset(-68 * s, -stemHeight * 0.36),
              len: 42 * s,
              wid: 26 * s,
              ang: -2.65 + droop,
              c1: const Color(0xFF3E9B61),
              c2: stemDark,
            ),
            (
              end: Offset(66 * s, -stemHeight * 0.4),
              len: 40 * s,
              wid: 24 * s,
              ang: -0.35 + droop,
              c1: const Color(0xFF5DC27E),
              c2: stemDark,
            ),
            (
              end: Offset(0, -stemHeight * 0.92),
              len: 50 * s,
              wid: 32 * s,
              ang: -1.57 + math.sin(t) * 0.05,
              c1: leafBright,
              c2: leafRich,
            ),
          ],
          if (stage >= 4) ...<
            ({
              Offset end,
              double len,
              double wid,
              double ang,
              Color c1,
              Color c2,
            })
          >[
            (
              end: Offset(-30 * s, -stemHeight * 0.96),
              len: 44 * s,
              wid: 28 * s,
              ang: -1.98 + droop,
              c1: const Color(0xFF70CA8D),
              c2: leafRich,
            ),
            (
              end: Offset(32 * s, -stemHeight * 0.94),
              len: 44 * s,
              wid: 28 * s,
              ang: -1.16 + droop,
              c1: const Color(0xFF7CD198),
              c2: leafRich,
            ),
          ],
          if (stage >= 5) ...<
            ({
              Offset end,
              double len,
              double wid,
              double ang,
              Color c1,
              Color c2,
            })
          >[
            (
              end: Offset(-62 * s, -stemHeight * 0.78),
              len: 46 * s,
              wid: 28 * s,
              ang: -2.4,
              c1: const Color(0xFF86D3A0),
              c2: leafRich,
            ),
            (
              end: Offset(62 * s, -stemHeight * 0.76),
              len: 46 * s,
              wid: 28 * s,
              ang: -0.7,
              c1: const Color(0xFF91DEB0),
              c2: leafRich,
            ),
          ],
        ];

    // Primary trunk/central stem.
    _drawCurvedStem(
      canvas,
      Offset.zero,
      Offset(2 * s, -stemHeight * 0.85),
      (4.5 + stage * 0.7) * s,
      stemDark,
    );
    for (final b in branches) {
      _drawCurvedStem(
        canvas,
        Offset(0, -10 * s),
        b.end,
        (2.8 + stage * 0.35) * s,
        stemBright,
      );
      _drawVeinedLeaf(canvas, b.end, b.len, b.wid, b.ang, b.c1, b.c2, radiant);
    }
    if (stage == 2) {
      _drawVeinedLeaf(
        canvas,
        Offset(0, -stemHeight * 0.88),
        34 * s,
        21 * s,
        -1.55,
        leafBright,
        leafRich,
        radiant,
      );
    }

    // Creamy-gold botanical blossoms for Stage 4–5.
    if (stage >= 4) {
      _drawBotanicalBlossom(
        canvas,
        Offset(-26 * s, -stemHeight * 0.76),
        11 * s,
        const Color(0xFFFFF2C7),
        const Color(0xFFFFC15E),
      );
      _drawBotanicalBlossom(
        canvas,
        Offset(30 * s, -stemHeight * 0.72),
        10 * s,
        const Color(0xFFFFF2C7),
        const Color(0xFFFFC15E),
      );
      if (stage == 5) {
        _drawBotanicalBlossom(
          canvas,
          Offset(0, -stemHeight * 1.12),
          14 * s,
          const Color(0xFFFFFFFF),
          const Color(0xFFFFD166),
        );
      }
    }
  }

  void _paintZenSakuraBonsai(
    Canvas canvas,
    double s,
    int stage,
    double droop,
    double t,
  ) {
    final bark = const Color(0xFF4F3830);
    final barkLight = const Color(0xFF705246);
    final petalLight = const Color(0xFFFFD9E1);
    final petalRich = const Color(0xFFF296AD);

    if (stage == 1) {
      _drawCurvedStem(
        canvas,
        Offset.zero,
        Offset(8 * s, -34 * s),
        4.5 * s,
        bark,
      );
      _drawVeinedLeaf(
        canvas,
        Offset(8 * s, -34 * s),
        20 * s,
        11 * s,
        -0.8 + droop,
        const Color(0xFFA7D996),
        const Color(0xFF4F874E),
        false,
      );
      return;
    }

    // Sculptural S-curve bonsai trunk.
    final h = (64 + stage * 21) * s;
    final trunk = Path()
      ..moveTo(-10 * s, 0)
      ..cubicTo(-32 * s, -h * 0.34, 34 * s, -h * 0.56, -4 * s, -h * 0.88)
      ..lineTo(6 * s, -h * 0.88)
      ..cubicTo(42 * s, -h * 0.56, -16 * s, -h * 0.34, 12 * s, 0)
      ..close();
    canvas.drawPath(
      trunk,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[bark, barkLight, const Color(0xFF36241E)],
        ).createShader(Rect.fromLTWH(-36 * s, -h, 80 * s, h)),
    );

    final pads = <({Offset pos, double rx, double ry})>[
      (pos: Offset(-46 * s, -h * 0.6), rx: (30 + stage * 4) * s, ry: 18 * s),
      (pos: Offset(44 * s, -h * 0.56), rx: (28 + stage * 4) * s, ry: 17 * s),
      (pos: Offset(-4 * s, -h * 0.94), rx: (36 + stage * 5) * s, ry: 22 * s),
      if (stage >= 4) ...<({Offset pos, double rx, double ry})>[
        (pos: Offset(-68 * s, -h * 0.78), rx: 32 * s, ry: 18 * s),
        (pos: Offset(64 * s, -h * 0.76), rx: 34 * s, ry: 19 * s),
      ],
      if (stage == 5) (pos: Offset(2 * s, -h * 1.14), rx: 40 * s, ry: 24 * s),
    ];

    for (final p in pads) {
      // Branch reaching the canopy pad.
      canvas.drawLine(
        Offset(0, -h * 0.5),
        p.pos.translate(0, 8 * s),
        Paint()
          ..color = bark
          ..strokeWidth = 4.2 * s
          ..strokeCap = StrokeCap.round,
      );
      final isBloom = stage >= 3;
      final c1 = isBloom ? petalLight : const Color(0xFF9EE0A5);
      final c2 = isBloom ? petalRich : const Color(0xFF428B5B);
      canvas.drawOval(
        Rect.fromCenter(
          center: p.pos.translate(0, 4 * s),
          width: p.rx * 2.04,
          height: p.ry * 1.9,
        ),
        Paint()..color = c2.withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: p.pos.translate(-4 * s, -3 * s),
          width: p.rx * 1.72,
          height: p.ry * 1.56,
        ),
        Paint()..color = c1,
      );
      if (isBloom) {
        _drawBotanicalBlossom(
          canvas,
          p.pos.translate(-p.rx * 0.35, -p.ry * 0.2),
          6.5 * s,
          Colors.white,
          const Color(0xFFF06D93),
        );
        _drawBotanicalBlossom(
          canvas,
          p.pos.translate(p.rx * 0.28, -p.ry * 0.1),
          5.5 * s,
          const Color(0xFFFFE5EC),
          const Color(0xFFE05780),
        );
      }
    }

    // Falling sakura petals for Stage 3+.
    if (stage >= 3) {
      for (var i = 0; i < (compact ? 4 : 8); i++) {
        final progress = (ambientPhase + i * 0.13) % 1.0;
        final px =
            math.sin(progress * math.pi * 3 + i) * 65 * s +
            (i.isEven ? -22 : 26) * s;
        final py = -h * 0.95 + progress * (h * 1.05);
        canvas.save();
        canvas.translate(px, py);
        canvas.rotate(progress * math.pi * 2 + i);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 6.5 * s, height: 3.4 * s),
          Paint()
            ..color = petalLight.withValues(alpha: (1 - progress * 0.7) * 0.9),
        );
        canvas.restore();
      }
    }
  }

  void _paintTropicalOrchid(
    Canvas canvas,
    double s,
    int stage,
    double droop,
    double t,
  ) {
    final baseLeaf = const Color(0xFF1F6E58);
    final baseHighlight = const Color(0xFF49B895);
    final spike = const Color(0xFF398C6A);
    final petalOuter = const Color(0xFFD9B6FF);
    final petalCore = const Color(0xFF7B3FB5);
    final bioCyan = const Color(0xFF78F2E6);
    final radiant = vitality == GardenVitalityMood.radiant;

    // Glossy arching basal leaves.
    _drawVeinedLeaf(
      canvas,
      Offset(-8 * s, -6 * s),
      48 * s,
      20 * s,
      -2.55 + droop,
      baseHighlight,
      baseLeaf,
      radiant,
    );
    _drawVeinedLeaf(
      canvas,
      Offset(8 * s, -6 * s),
      48 * s,
      20 * s,
      -0.58 + droop,
      baseHighlight,
      baseLeaf,
      radiant,
    );
    if (stage >= 2) {
      _drawVeinedLeaf(
        canvas,
        Offset(-2 * s, -10 * s),
        40 * s,
        18 * s,
        -2.15 + droop,
        const Color(0xFF69CEAA),
        baseLeaf,
        false,
      );
      _drawVeinedLeaf(
        canvas,
        Offset(2 * s, -10 * s),
        40 * s,
        18 * s,
        -0.98 + droop,
        const Color(0xFF69CEAA),
        baseLeaf,
        false,
      );
    }

    if (stage == 1) {
      canvas.drawCircle(
        Offset(0, -16 * s),
        9 * s,
        Paint()..color = bioCyan.withValues(alpha: 0.75),
      );
      return;
    }

    // Graceful arching orchid flower spikes.
    final spikeHeight = (62 + stage * 22) * s;
    final leftArc = Path()
      ..moveTo(0, -8 * s)
      ..quadraticBezierTo(
        -18 * s,
        -spikeHeight * 0.95,
        -56 * s,
        -spikeHeight * 0.65,
      );
    canvas.drawPath(
      leftArc,
      Paint()
        ..color = spike
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * s
        ..strokeCap = StrokeCap.round,
    );

    if (stage >= 3) {
      final rightArc = Path()
        ..moveTo(0, -8 * s)
        ..quadraticBezierTo(
          22 * s,
          -spikeHeight * 1.05,
          58 * s,
          -spikeHeight * 0.72,
        );
      canvas.drawPath(
        rightArc,
        Paint()
          ..color = spike
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * s
          ..strokeCap = StrokeCap.round,
      );
    }

    // Bioluminescent orchid blossoms along the spikes.
    final blooms = <Offset>[
      Offset(-22 * s, -spikeHeight * 0.72),
      Offset(-42 * s, -spikeHeight * 0.76),
      if (stage >= 3) ...<Offset>[
        Offset(24 * s, -spikeHeight * 0.8),
        Offset(46 * s, -spikeHeight * 0.82),
      ],
      if (stage >= 4) ...<Offset>[
        Offset(-56 * s, -spikeHeight * 0.64),
        Offset(58 * s, -spikeHeight * 0.72),
        Offset(0, -spikeHeight * 0.98),
      ],
      if (stage == 5) ...<Offset>[
        Offset(-18 * s, -spikeHeight * 1.06),
        Offset(20 * s, -spikeHeight * 1.08),
      ],
    ];
    for (var i = 0; i < blooms.length; i++) {
      final b = blooms[i];
      final pulse = 0.25 + 0.14 * math.sin(t * 2 + i);
      canvas.drawCircle(
        b,
        18 * s,
        Paint()..color = bioCyan.withValues(alpha: pulse),
      );
      _drawBotanicalBlossom(
        canvas,
        b,
        (stage >= 4 ? 13 : 10.5) * s,
        petalOuter,
        petalCore,
      );
      canvas.drawCircle(b, 3.2 * s, Paint()..color = const Color(0xFFFFE66D));
    }
  }

  void _drawCurvedStem(
    Canvas canvas,
    Offset start,
    Offset end,
    double width,
    Color color,
  ) {
    final control = Offset(
      (start.dx + end.dx) * 0.5 + (end.dx < start.dx ? 12 : -12),
      (start.dy + end.dy) * 0.5 - 10,
    );
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawVeinedLeaf(
    Canvas canvas,
    Offset base,
    double length,
    double width,
    double angle,
    Color tipColor,
    Color baseColor,
    bool drawDew,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);

    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(length * 0.3, -width, length * 0.78, -width * 0.72, length, 0)
      ..cubicTo(length * 0.78, width * 0.72, length * 0.3, width, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[baseColor, tipColor],
        ).createShader(Rect.fromLTWH(0, -width, length, width * 2)),
    );
    // Midrib vein & subtle side veins.
    final vein = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 1.1;
    canvas.drawLine(const Offset(2, 0), Offset(length * 0.9, 0), vein);
    for (var i = 1; i <= 2; i++) {
      final vx = length * (0.28 * i);
      canvas.drawLine(Offset(vx, 0), Offset(vx + 7, -width * 0.42), vein);
      canvas.drawLine(Offset(vx, 0), Offset(vx + 7, width * 0.42), vein);
    }

    if (drawDew) {
      canvas.drawCircle(
        Offset(length * 0.62, -width * 0.18),
        2.3,
        Paint()..color = const Color(0xFFEFFFF6).withValues(alpha: 0.85),
      );
    }
    canvas.restore();
  }

  void _drawBotanicalBlossom(
    Canvas canvas,
    Offset center,
    double radius,
    Color petalColor,
    Color centerColor,
  ) {
    const petals = 5;
    for (var i = 0; i < petals; i++) {
      final a = (i / petals) * 2 * math.pi - math.pi / 2;
      final px = center.dx + math.cos(a) * radius * 0.62;
      final py = center.dy + math.sin(a) * radius * 0.62;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 0.96,
          height: radius * 0.64,
        ),
        Paint()..color = petalColor,
      );
      canvas.restore();
    }
    canvas.drawCircle(center, radius * 0.3, Paint()..color = centerColor);
  }

  void _paintLivingCompanions(Canvas canvas, Size size, double t, int stage) {
    final accent = switch (biome) {
      GardenBiome.classic => const Color(0xFF86D3A0),
      GardenBiome.zenBonsai => const Color(0xFFF6C2C7),
      GardenBiome.tropicalOrchid => const Color(0xFF8BE8E5),
    };
    const warmGold = Color(0xFFFFE6A7);

    // Floating fireflies (prominent at night/sunset) or sunlit pollen.
    final moteCount = compact ? 5 : (stage >= 4 ? 14 : 10);
    for (var i = 0; i < moteCount; i++) {
      final seed = (i + 1) * 1.618;
      final x =
          ((seed * 0.67) % 0.78 + 0.11) * size.width +
          math.sin(t + seed * 3) * 8;
      final y =
          ((seed * 0.43) % 0.62 + 0.14) * size.height +
          math.cos(t + seed * 2) * 10;
      final twinkle = 0.3 + 0.7 * math.sin(t * 2 + seed).abs();
      final c = i.isEven ? warmGold : accent;
      final r =
          (compact ? 1.4 : 2.1) +
          (timeOfDay == GardenTimeOfDay.night ? 0.6 : 0);
      canvas.drawCircle(
        Offset(x, y),
        r * 2.8,
        Paint()..color = c.withValues(alpha: twinkle * 0.18),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = c.withValues(alpha: twinkle * 0.8),
      );
    }

    // Animated butterflies during dawn/day (skip tiny compact thumbnails).
    if (!compact &&
        (timeOfDay == GardenTimeOfDay.day ||
            timeOfDay == GardenTimeOfDay.dawn)) {
      final bCount = vitality == GardenVitalityMood.radiant ? 2 : 1;
      for (var i = 0; i < bCount; i++) {
        final phase = t + i * 2.3;
        final bx = size.width * (0.5 + math.sin(phase * 0.9) * 0.28);
        final by = size.height * (0.3 + math.cos(phase * 1.3) * 0.11);
        final flap = 0.32 + 0.68 * math.sin(phase * 6.5).abs();
        final wingColor = i == 0
            ? const Color(0xFFFFD89B)
            : const Color(0xFFA8F0D8);
        canvas.save();
        canvas.translate(bx, by);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(-4 * flap, -2),
            width: 10 * flap,
            height: 6,
          ),
          Paint()..color = wingColor.withValues(alpha: 0.92),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(4 * flap, -2),
            width: 10 * flap,
            height: 6,
          ),
          Paint()..color = wingColor.withValues(alpha: 0.92),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 2.2, height: 6.5),
          Paint()..color = const Color(0xFF28372F),
        );
        canvas.restore();
      }
    }
  }

  void _paintNourishBeam(Canvas canvas, Size size, Offset heart) {
    final originNorm = nourishOriginNormalized ?? const Offset(0.5, 0.9);
    final start = Offset(
      originNorm.dx * size.width,
      originNorm.dy * size.height,
    );
    final ctrl = Offset(
      (start.dx + heart.dx) * 0.5,
      math.min(start.dy, heart.dy) - 42,
    );
    final p = nourishProgress.clamp(0.0, 1.0);
    // Quadratic Bezier point along progress `p`.
    final inv = 1 - p;
    final head = Offset(
      inv * inv * start.dx + 2 * inv * p * ctrl.dx + p * p * heart.dx,
      inv * inv * start.dy + 2 * inv * p * ctrl.dy + p * p * heart.dy,
    );
    final trail = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, heart.dx, heart.dy);
    canvas.drawPath(
      trail,
      Paint()
        ..color = const Color(0xFF86D3A0).withValues(alpha: (1 - p) * 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    canvas.drawCircle(
      head,
      14,
      Paint()
        ..color = const Color(0xFFFFF2B2)
            .withValues(alpha: (1 - p * 0.4) * 0.45),
    );
    canvas.drawCircle(head, 6, Paint()..color = Colors.white);
  }

  void _paintBloomBurst(Canvas canvas, Size size, Offset center, double scale) {
    final p = bloomBurstProgress.clamp(0.0, 1.0);
    final fade = (1 - p).clamp(0.0, 1.0);
    final maxR = math.min(size.width, size.height) * 0.42;
    canvas.drawCircle(
      center,
      maxR * p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * fade
        ..color = const Color(0xFF86D3A0).withValues(alpha: fade * 0.72),
    );
    for (var i = 0; i < 12; i++) {
      final a = (i / 12) * 2 * math.pi;
      final d = maxR * (0.18 + 0.8 * p);
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * d, center.dy + math.sin(a) * d),
        3.6 * fade * scale.clamp(0.6, 1.2),
        Paint()
          ..color =
              (i.isEven ? const Color(0xFFFFE6A7) : const Color(0xFF86D3A0))
                  .withValues(alpha: fade * 0.92),
      );
    }
  }

  void _paintConservatoryGlass(Canvas canvas, Size size, Rect rect) {
    final archRect = Rect.fromLTWH(
      size.width * 0.05,
      size.height * 0.04,
      size.width * 0.9,
      size.height * 0.92,
    );
    final arch = RRect.fromRectAndCorners(
      archRect,
      topLeft: Radius.circular(size.width * 0.45),
      topRight: Radius.circular(size.width * 0.45),
      bottomLeft: Radius.circular(compact ? 14 : 20),
      bottomRight: Radius.circular(compact ? 14 : 20),
    );
    canvas.drawRRect(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.0 : 1.5
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.28),
            const Color(0xFF86D3A0).withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant LivingBotanicalPainter oldDelegate) =>
      oldDelegate.biome != biome ||
      oldDelegate.stage != stage ||
      oldDelegate.timeOfDay != timeOfDay ||
      oldDelegate.vitality != vitality ||
      oldDelegate.ambientPhase != ambientPhase ||
      oldDelegate.swayAngle != swayAngle ||
      oldDelegate.nourishProgress != nourishProgress ||
      oldDelegate.nourishOriginNormalized != nourishOriginNormalized ||
      oldDelegate.bloomBurstProgress != bloomBurstProgress ||
      oldDelegate.compact != compact ||
      oldDelegate.reducedMotion != reducedMotion;
}
