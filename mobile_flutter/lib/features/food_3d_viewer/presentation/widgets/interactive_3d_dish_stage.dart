import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/food_3d_models.dart';

/// Pure 3D perspective projection helper (yaw around Y, pitch around X).
Offset projectFood3dPoint({
  required double x,
  required double y,
  required double z,
  required double yaw,
  required double pitch,
  required double scale,
  required Offset center,
  double cameraDistance = 4.2,
}) {
  final cosY = math.cos(yaw);
  final sinY = math.sin(yaw);
  final rx = x * cosY + z * sinY;
  final rz1 = -x * sinY + z * cosY;

  final cosP = math.cos(pitch);
  final sinP = math.sin(pitch);
  final ry = y * cosP - rz1 * sinP;
  final rz = y * sinP + rz1 * cosP;

  final perspective = cameraDistance / (cameraDistance - rz);
  return Offset(
    center.dx + rx * scale * perspective,
    center.dy - ry * scale * perspective,
  );
}

double projectFood3dDepth({
  required double x,
  required double y,
  required double z,
  required double yaw,
  required double pitch,
}) {
  final cosY = math.cos(yaw);
  final sinY = math.sin(yaw);
  final rz1 = -x * sinY + z * cosY;
  final cosP = math.cos(pitch);
  final sinP = math.sin(pitch);
  return y * sinP + rz1 * cosP;
}

class Interactive3dDishStage extends StatefulWidget {
  const Interactive3dDishStage({
    required this.specimen,
    required this.selectedHotspotId,
    required this.onSelectHotspot,
    this.autoRotate = true,
    this.zoom = 1.0,
    this.resetSignal = 0,
    super.key,
  });

  final Food3dSpecimen specimen;
  final String? selectedHotspotId;
  final ValueChanged<Food3dHotspot> onSelectHotspot;
  final bool autoRotate;
  final double zoom;
  final int resetSignal;

  @override
  State<Interactive3dDishStage> createState() => _Interactive3dDishStageState();
}

class _Interactive3dDishStageState extends State<Interactive3dDishStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turntableCtrl;
  double _yaw = -0.45;
  double _pitch = 0.56;
  bool _reduceMotion = false;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _turntableCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 24))
          ..addListener(() {
            if (!_isDragging && mounted) {
              setState(() {
                _yaw += 0.008;
              });
            }
          });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.shouldReduceMotion;
    _syncTurntable();
  }

  @override
  void didUpdateWidget(covariant Interactive3dDishStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetSignal != widget.resetSignal) {
      setState(() {
        _yaw = -0.45;
        _pitch = 0.56;
      });
    }
    if (oldWidget.autoRotate != widget.autoRotate) {
      _syncTurntable();
    }
  }

  void _syncTurntable() {
    final shouldRun = widget.autoRotate && !_reduceMotion && !_isDragging;
    if (shouldRun && !_turntableCtrl.isAnimating) {
      _turntableCtrl.repeat();
    } else if (!shouldRun && _turntableCtrl.isAnimating) {
      _turntableCtrl.stop();
    }
  }

  @override
  void dispose() {
    _turntableCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final center = Offset(size.width / 2, size.height * 0.54);
        final scale = math.min(size.width, size.height) * 0.34 * widget.zoom;

        final projectedPins =
            widget.specimen.hotspots
                .map((spot) {
                  final depth = projectFood3dDepth(
                    x: spot.x,
                    y: spot.y,
                    z: spot.z,
                    yaw: _yaw,
                    pitch: _pitch,
                  );
                  final pos = projectFood3dPoint(
                    x: spot.x,
                    y: spot.y,
                    z: spot.z,
                    yaw: _yaw,
                    pitch: _pitch,
                    scale: scale,
                    center: center,
                  );
                  return (spot: spot, pos: pos, depth: depth);
                })
                .toList(growable: false)
              ..sort((a, b) => a.depth.compareTo(b.depth));

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) {
            _isDragging = true;
            _syncTurntable();
          },
          onPanUpdate: (details) {
            setState(() {
              _yaw += details.delta.dx * 0.014;
              _pitch = (_pitch - details.delta.dy * 0.010).clamp(0.18, 1.18);
            });
          },
          onPanEnd: (_) {
            _isDragging = false;
            _syncTurntable();
          },
          onPanCancel: () {
            _isDragging = false;
            _syncTurntable();
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: Semantics(
                  label: widget.specimen.nameFor(langCode),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _Food3dDishPainter(
                        specimen: widget.specimen,
                        yaw: _yaw,
                        pitch: _pitch,
                        scale: scale,
                        center: center,
                      ),
                    ),
                  ),
                ),
              ),
              for (final pin in projectedPins)
                Positioned(
                  left: (pin.pos.dx - 18).clamp(4.0, size.width - 40.0),
                  top: (pin.pos.dy - 18).clamp(4.0, size.height - 40.0),
                  child: _HotspotPin(
                    key: ValueKey<String>('food3d_hotspot_${pin.spot.id}'),
                    selected: widget.selectedHotspotId == pin.spot.id,
                    color: pin.spot.accentColor,
                    semanticLabel: pin.spot.labelFor(langCode),
                    depthFactor: ((pin.depth + 1.2) / 2.4).clamp(0.75, 1.1),
                    onTap: () => widget.onSelectHotspot(pin.spot),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HotspotPin extends StatelessWidget {
  const _HotspotPin({
    required this.selected,
    required this.color,
    required this.semanticLabel,
    required this.depthFactor,
    required this.onTap,
    super.key,
  });

  final bool selected;
  final Color color;
  final String semanticLabel;
  final double depthFactor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 32.0 : 26.0;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Transform.scale(
          scale: depthFactor,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? color : const Color(0xFF14231B),
                border: Border.all(
                  color: selected ? Colors.white : color,
                  width: selected ? 2.5 : 2.0,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: color.withValues(alpha: selected ? 0.55 : 0.30),
                    blurRadius: selected ? 14 : 6,
                    spreadRadius: selected ? 2 : 0,
                  ),
                ],
              ),
              child: Icon(
                selected ? Icons.check_rounded : Icons.circle,
                size: selected ? 16 : 8,
                color: selected ? Colors.white : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Food3dDishPainter extends CustomPainter {
  _Food3dDishPainter({
    required this.specimen,
    required this.yaw,
    required this.pitch,
    required this.scale,
    required this.center,
  });

  final Food3dSpecimen specimen;
  final double yaw;
  final double pitch;
  final double scale;
  final Offset center;

  static const int _segments = 40;

  @override
  void paint(Canvas canvas, Size size) {
    // Ground ambient halo pedestal.
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: <Color>[
              const Color(0xFF86D3A0).withValues(alpha: 0.22),
              const Color(0xFF1C6B42).withValues(alpha: 0.08),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: center.translate(0, scale * 0.65),
              radius: scale * 1.65,
            ),
          );
    canvas.drawCircle(
      center.translate(0, scale * 0.65),
      scale * 1.65,
      haloPaint,
    );

    // Pedestal glass ring.
    _drawOrbitRing(
      canvas,
      y: -0.78,
      radius: 1.24,
      color: const Color(0xFF86D3A0).withValues(alpha: 0.24),
      strokeWidth: 1.2,
    );
    _drawOrbitRing(
      canvas,
      y: -0.78,
      radius: 1.05,
      color: const Color(0xFF86D3A0).withValues(alpha: 0.14),
      strokeWidth: 1.0,
    );

    // Depth-sort layers by projected center depth and elevation.
    final sortedLayers = specimen.layers.toList(growable: false)
      ..sort((a, b) {
        final dy = a.yOffset.compareTo(b.yOffset);
        if (dy != 0) return dy;
        final da = projectFood3dDepth(
          x: a.offsetX,
          y: a.yOffset,
          z: a.offsetZ,
          yaw: yaw,
          pitch: pitch,
        );
        final db = projectFood3dDepth(
          x: b.offsetX,
          y: b.yOffset,
          z: b.offsetZ,
          yaw: yaw,
          pitch: pitch,
        );
        return da.compareTo(db);
      });

    for (final layer in sortedLayers) {
      _drawLayer(canvas, layer);
    }
  }

  void _drawOrbitRing(
    Canvas canvas, {
    required double y,
    required double radius,
    required Color color,
    required double strokeWidth,
  }) {
    final path = Path();
    for (var i = 0; i <= _segments; i++) {
      final theta = (i / _segments) * math.pi * 2;
      final pt = projectFood3dPoint(
        x: math.cos(theta) * radius,
        y: y,
        z: math.sin(theta) * radius,
        yaw: yaw,
        pitch: pitch,
        scale: scale,
        center: center,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  void _drawLayer(Canvas canvas, Food3dLayer layer) {
    final topPts = <Offset>[];
    final botPts = <Offset>[];
    final topY = layer.yOffset + layer.thickness / 2;
    final botY = layer.yOffset - layer.thickness / 2;

    for (var i = 0; i < _segments; i++) {
      final theta = (i / _segments) * math.pi * 2;
      final lx = layer.offsetX + math.cos(theta) * layer.radiusX;
      final lz = layer.offsetZ + math.sin(theta) * layer.radiusZ;
      topPts.add(
        projectFood3dPoint(
          x: lx,
          y: topY,
          z: lz,
          yaw: yaw,
          pitch: pitch,
          scale: scale,
          center: center,
        ),
      );
      botPts.add(
        projectFood3dPoint(
          x: lx,
          y: botY,
          z: lz,
          yaw: yaw,
          pitch: pitch,
          scale: scale,
          center: center,
        ),
      );
    }

    // Build side extrusion hull from quads facing the viewer.
    final sidePath = Path();
    for (var i = 0; i < _segments; i++) {
      final next = (i + 1) % _segments;
      final a = topPts[i];
      final b = topPts[next];
      final c = botPts[next];
      final d = botPts[i];

      sidePath
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy)
        ..lineTo(d.dx, d.dy)
        ..close();
    }

    final sideShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        Color.lerp(layer.sideColor, Colors.black, 0.25)!,
        layer.sideColor,
        Color.lerp(layer.sideColor, Colors.white, 0.16)!,
        layer.sideColor,
      ],
    ).createShader(sidePath.getBounds());
    canvas.drawPath(sidePath, Paint()..shader = sideShader);

    // Draw top face with subtle directional specular gradient.
    final topPath = Path()..moveTo(topPts.first.dx, topPts.first.dy);
    for (var i = 1; i < topPts.length; i++) {
      topPath.lineTo(topPts[i].dx, topPts[i].dy);
    }
    topPath.close();

    final topBounds = topPath.getBounds();
    final topPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color.lerp(layer.topColor, Colors.white, 0.18)!,
          layer.topColor,
          Color.lerp(layer.topColor, Colors.black, 0.12)!,
        ],
      ).createShader(topBounds);
    canvas.drawPath(topPath, topPaint);

    if (layer.rimColor != null) {
      canvas.drawPath(
        topPath,
        Paint()
          ..color = layer.rimColor!.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Food3dDishPainter oldDelegate) {
    return oldDelegate.specimen.id != specimen.id ||
        oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.scale != scale ||
        oldDelegate.center != center;
  }
}
