import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'reduced_motion.dart';

/// Subtle tactile feedback helpers that no-op on Web and whenever the OS
/// Reduced Motion / Disable Animations preference is enabled.
abstract final class GreenhouseHaptics {
  static Future<void> light(BuildContext context) async {
    if (kIsWeb || context.shouldReduceMotion) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {
      // Ignore unsupported platform haptic channels.
    }
  }

  static Future<void> medium(BuildContext context) async {
    if (kIsWeb || context.shouldReduceMotion) return;
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {
      // Ignore unsupported platform haptic channels.
    }
  }

  static Future<void> selection(BuildContext context) async {
    if (kIsWeb || context.shouldReduceMotion) return;
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {
      // Ignore unsupported platform haptic channels.
    }
  }
}
