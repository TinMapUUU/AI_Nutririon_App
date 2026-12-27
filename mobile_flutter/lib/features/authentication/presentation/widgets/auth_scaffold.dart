import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';

enum AuthBannerKind { error, success, info }

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.showBrandBadge = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBrandBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return SafeScreen(
      avoidKeyboard: true,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.xl,
            vertical: spacing.xxl,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (showBrandBadge) ...<Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.brandPrimary,
                        borderRadius: BorderRadius.circular(spacing.radiusMd),
                      ),
                      child: Icon(
                        Icons.eco_rounded,
                        color: colors.onBrandPrimary,
                        size: 26,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                ],
                Text(title, style: typography.display),
                SizedBox(height: spacing.xs),
                Text(subtitle, style: typography.bodyMuted),
                SizedBox(height: spacing.xxl),
                GreenhouseCard(
                  padding: EdgeInsets.all(spacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthStatusBanner extends StatelessWidget {
  const AuthStatusBanner({
    required this.message,
    required this.kind,
    super.key,
  });

  final String message;
  final AuthBannerKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final (Color bg, Color fg, Color border, IconData icon) = switch (kind) {
      AuthBannerKind.error => (
        colors.surfaceElevated,
        colors.error,
        colors.error,
        Icons.error_outline_rounded,
      ),
      AuthBannerKind.success => (
        colors.surfaceElevated,
        colors.brandPrimary,
        colors.brandPrimary,
        Icons.check_circle_outline_rounded,
      ),
      AuthBannerKind.info => (
        colors.surfaceElevated,
        colors.textSecondary,
        colors.borderSubtle,
        Icons.info_outline_rounded,
      ),
    };

    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: fg),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Text(
              message,
              style: typography.bodyMuted.copyWith(
                color: kind == AuthBannerKind.info ? colors.textPrimary : fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    required this.controller,
    required this.label,
    super.key,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.autofillHints,
    this.prefixIcon,
    this.suffixIcon,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final borderRadius = BorderRadius.circular(spacing.radiusMd);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(label, style: typography.label),
        SizedBox(height: spacing.xs),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          style: typography.body,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: typography.bodyMuted,
            errorText: errorText,
            filled: true,
            fillColor: colors.surfaceElevated,
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: 18, color: colors.textSecondary),
            suffixIcon: suffixIcon,
            contentPadding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.md,
            ),
            border: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: colors.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: colors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: colors.brandPrimary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: colors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: colors.error, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
