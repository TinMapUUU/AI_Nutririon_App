import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Edge-to-edge screen wrapper honoring dynamic system insets (`BUG-2026-058` /
/// `BUG-2026-059`).
///
/// Uses `MediaQuery.viewPaddingOf(context)` and optional keyboard
/// `viewInsetsOf(context).bottom` so content never collides with Android
/// 3-button navigation bars, gesture pills, or software keyboards.
class SafeScreen extends StatelessWidget {
  const SafeScreen({
    required this.child,
    super.key,
    this.appBar,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.applyTopInset = true,
    this.applyBottomInset = true,
    this.avoidKeyboard = true,
    this.padding,
  });

  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  final bool applyTopInset;
  final bool applyBottomInset;
  final bool avoidKeyboard;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final keyboardInset = avoidKeyboard
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;

    final effectiveBottomInset = bottomNavigationBar != null
        ? 0.0
        : (applyBottomInset ? viewPadding.bottom : 0.0);

    final effectiveTopInset = appBar != null
        ? 0.0
        : (applyTopInset ? viewPadding.top : 0.0);

    // In Flutter, `viewInsets.bottom` (keyboard height) already overlaps the
    // bottom system nav bar (`viewPadding.bottom`), so use `max` instead of `+`.
    final resolvedBottomPadding = math.max(effectiveBottomInset, keyboardInset);

    final Widget body = Padding(
      padding: EdgeInsets.only(
        top: effectiveTopInset,
        bottom: resolvedBottomPadding,
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    return Scaffold(
      backgroundColor: backgroundColor ?? colors.background,
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: false,
      body: body,
    );
  }
}
