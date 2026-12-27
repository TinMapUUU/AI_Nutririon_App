import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/app_env.dart';
import 'core/telemetry/sentry_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = AppEnvConfig.fromEnvironment();

  await bootstrapTelemetryAndRun(
    env: env,
    appRunner: () => runApp(const ProviderScope(child: MupyApp())),
  );
}
