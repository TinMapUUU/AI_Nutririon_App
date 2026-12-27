import 'package:flutter/widgets.dart';

/// Reads the OS-level Reduced Motion / Disable Animations accessibility setting.
///
/// When `true`, continuous Rive animations, shimmer loops, and complex slide
/// transitions degrade to minimal crossfades or static frames.
extension ReducedMotionContext on BuildContext {
  bool get shouldReduceMotion => MediaQuery.disableAnimationsOf(this);
}
