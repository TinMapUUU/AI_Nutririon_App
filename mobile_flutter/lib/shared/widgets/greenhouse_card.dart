import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Surface card primitive for Greenhouse Design System.
class GreenhouseCard extends StatelessWidget {
  const GreenhouseCard({
    required this.child,
    super.key,
    this.padding,
    this.onTap,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final radius = BorderRadius.circular(spacing.radiusLg);

    final content = Container(
      decoration: BoxDecoration(
        color: elevated ? colors.surfaceElevated : colors.surfaceCard,
        borderRadius: radius,
        border: Border.all(color: colors.borderSubtle),
      ),
      padding: padding ?? EdgeInsets.all(spacing.lg),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: content),
    );
  }
}
