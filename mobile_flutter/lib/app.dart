import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/data/deep_link_service.dart';

class MupyApp extends ConsumerStatefulWidget {
  const MupyApp({super.key});

  @override
  ConsumerState<MupyApp> createState() => _MupyAppState();
}

class _MupyAppState extends ConsumerState<MupyApp> {
  DeepLinkService? _deepLinkService;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final buffer = ref.read(pendingAuthCallbackBufferProvider);
      final deepLinkService = DeepLinkService(
        callbackBuffer: buffer,
        onRouteRequested: (routePath) {
          if (!mounted) return;
          ref.read(appRouterProvider).go(routePath);
        },
      );
      _deepLinkService = deepLinkService;
      unawaited(deepLinkService.start());
      unawaited(ref.read(authControllerProvider.notifier).initialize());
    });
  }

  @override
  void dispose() {
    final service = _deepLinkService;
    _deepLinkService = null;
    if (service != null) {
      unawaited(service.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Mupy',
      debugShowCheckedModeBanner: false,
      theme: GreenhouseTheme.light(),
      darkTheme: GreenhouseTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}
