import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../motion/reduced_motion.dart';

/// Skeleton placeholder block that automatically becomes static when the user
/// enables OS-level Reduced Motion (`context.shouldReduceMotion`).
class GreenhouseSkeleton extends StatefulWidget {
  const GreenhouseSkeleton({
    required this.height,
    super.key,
    this.width = double.infinity,
    this.borderRadius,
  });

  final double height;
  final double width;
  final double? borderRadius;

  @override
  State<GreenhouseSkeleton> createState() => _GreenhouseSkeletonState();
}

class _GreenhouseSkeletonState extends State<GreenhouseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.shouldReduceMotion) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final radius = BorderRadius.circular(
      widget.borderRadius ?? spacing.radiusMd,
    );

    if (context.shouldReduceMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          colors.surfaceElevated,
          colors.borderSubtle,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(color: color, borderRadius: radius),
        );
      },
    );
  }
}
