import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';

/// Greenhouse-styled viewfinder card featuring a subtle botanical reticle and
/// Reduced-Motion-safe scanning sweep animation.
class ScannerViewfinderCard extends StatefulWidget {
  const ScannerViewfinderCard({
    required this.isScanning,
    required this.uploadProgress,
    required this.queuedCount,
    super.key,
  });

  final bool isScanning;
  final double uploadProgress;
  final int queuedCount;

  @override
  State<ScannerViewfinderCard> createState() => _ScannerViewfinderCardState();
}

class _ScannerViewfinderCardState extends State<ScannerViewfinderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _laserController;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.isScanning) {
      _laserController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ScannerViewfinderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning && !_laserController.isAnimating) {
      _laserController.repeat(reverse: true);
    } else if (!widget.isScanning && _laserController.isAnimating) {
      _laserController.stop();
      _laserController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final reduceMotion = context.shouldReduceMotion;

    return Container(
      key: const ValueKey<String>('scan_viewfinder_card'),
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF14231B), Color(0xFF1C6B42)],
        ),
        border: Border.all(
          color: widget.isScanning
              ? colors.brandAccent
              : const Color(0xFF2A4A39),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(spacing.radiusLg - 1),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ReticlePainter(color: colors.brandAccent),
                ),
              ),
            ),
            if (widget.isScanning && !reduceMotion)
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _laserController,
                  builder: (context, _) {
                    final top = 24 + (_laserController.value * 168);
                    return Positioned(
                      left: 20,
                      right: 20,
                      top: top,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: colors.brandAccent,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: colors.brandAccent.withValues(alpha: 0.7),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: spacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      widget.isScanning
                          ? Icons.auto_awesome_rounded
                          : Icons.center_focus_weak_rounded,
                      size: 46,
                      color: colors.brandAccent,
                    ),
                    SizedBox(height: spacing.sm),
                    Text(
                      widget.isScanning
                          ? l10n.scanAnalyzingTitle
                          : (widget.queuedCount > 0
                                ? l10n.scanReadyCount(widget.queuedCount)
                                : l10n.scanViewfinderPrompt),
                      textAlign: TextAlign.center,
                      style: typography.title.copyWith(color: Colors.white),
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      widget.isScanning
                          ? l10n.scanAnalyzingProgress(
                              (widget.uploadProgress * 100).round(),
                            )
                          : l10n.scanHonestEstimateNote,
                      textAlign: TextAlign.center,
                      style: typography.caption.copyWith(
                        color: const Color(0xFFD5E6DA),
                      ),
                    ),
                    if (widget.isScanning) ...<Widget>[
                      SizedBox(height: spacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        child: LinearProgressIndicator(
                          value:
                              widget.uploadProgress > 0 &&
                                  widget.uploadProgress < 1
                              ? widget.uploadProgress
                              : null,
                          minHeight: 5,
                          backgroundColor: const Color(0x33FFFFFF),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colors.brandAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReticlePainter extends CustomPainter {
  const _ReticlePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const pad = 20.0;
    const len = 22.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(pad, pad + len)
        ..lineTo(pad, pad)
        ..lineTo(pad + len, pad),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - pad - len, pad)
        ..lineTo(size.width - pad, pad)
        ..lineTo(size.width - pad, pad + len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(pad, size.height - pad - len)
        ..lineTo(pad, size.height - pad)
        ..lineTo(pad + len, size.height - pad),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - pad - len, size.height - pad)
        ..lineTo(size.width - pad, size.height - pad)
        ..lineTo(size.width - pad, size.height - pad - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter oldDelegate) =>
      oldDelegate.color != color;
}
