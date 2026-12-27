import 'dart:async';

import 'package:app_links/app_links.dart';

import '../../../core/router/route_paths.dart';
import '../domain/auth_callback_parser.dart';
import '../domain/auth_models.dart';

/// Listens to incoming `ainutrition://` deep links via `app_links`, stores the
/// raw URL in the transient in-memory [PendingAuthCallbackBuffer], and invokes
/// [onRouteRequested] so `GoRouter` navigates to the matching auth screen.
///
/// Android `flutter_deeplinking_enabled=false` and iOS
/// `FlutterDeepLinkingEnabled=false` ensure this service is the single owner
/// of incoming auth links and prevents double-routing or fragment stripping.
class DeepLinkService {
  DeepLinkService({
    required this.callbackBuffer,
    required this.onRouteRequested,
    AppLinks? appLinks,
  }) : _appLinks = appLinks ?? AppLinks();

  final PendingAuthCallbackBuffer callbackBuffer;
  final void Function(String routePath) onRouteRequested;
  final AppLinks _appLinks;

  StreamSubscription<Uri>? _subscription;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        handleIncomingUrl(initialUri.toString());
      }
    } catch (_) {
      // Ignore platform deep-link read errors during boot.
    }

    try {
      _subscription = _appLinks.uriLinkStream.listen(
        (uri) => handleIncomingUrl(uri.toString()),
        onError: (Object _) {
          // Ignore malformed platform link events.
        },
      );
    } catch (_) {
      // Ignore missing platform stream channel (e.g., headless widget tests).
    }
  }

  /// Processes one incoming URL; returns the resolved route path or `null`.
  String? handleIncomingUrl(String rawUrl) {
    final flow = callbackBuffer.remember(rawUrl);
    if (flow == null) return null;

    final routePath = switch (flow) {
      AuthRedirectFlow.googleOAuth => RoutePaths.authCallback,
      AuthRedirectFlow.passwordRecovery => RoutePaths.resetPassword,
      AuthRedirectFlow.deviceTransfer => RoutePaths.transferDevice,
      AuthRedirectFlow.emailVerification => RoutePaths.verifyEmail,
    };
    onRouteRequested(routePath);
    return routePath;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _started = false;
  }
}
