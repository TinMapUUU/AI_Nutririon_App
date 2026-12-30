import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

enum GreenhouseButtonVariant { primary, accent, secondary }

/// Accessible button primitive with WCAG-locked color pairs.
///
/// Guarantees `onBrandAccent` (`#122018`, 9.51:1) is always used over
/// `brandAccent` (`#86D3A0`) — never white text.
class GreenhouseButton extends StatelessWidget {
  const GreenhouseButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.variant = GreenhouseButtonVariant.primary,
    this.expanded = true,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GreenhouseButtonVariant variant;
  final bool expanded;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      GreenhouseButtonVariant.primary => (
        colors.brandPrimary,
        colors.onBrandPrimary,
        BorderSide.none,
      ),
      GreenhouseButtonVariant.accent => (
        colors.brandAccent,
        colors.onBrandAccent,
        BorderSide.none,
      ),
      GreenhouseButtonVariant.secondary => (
        colors.surfaceElevated,
        colors.textPrimary,
        BorderSide(color: colors.borderSubtle),
      ),
    };

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading) ...<Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          SizedBox(width: spacing.sm),
        ] else if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: fg),
          SizedBox(width: spacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.label.copyWith(color: fg, fontSize: 15),
          ),
        ),
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          side: side,
          elevation: 0,
          padding: EdgeInsets.symmetric(
            horizontal: spacing.xl,
            vertical: spacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(spacing.radiusMd),
          ),
        ),
        child: child,
      ),
    );
  }
}
