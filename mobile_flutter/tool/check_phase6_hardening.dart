import 'dart:io';

/// Automated Phase 6 release-hardening gate for `mobile_flutter/`.
///
/// Checks:
/// 1. No `print(` or `debugPrint(` calls in `lib/`.
/// 2. Every `Image.memory(` and `Image.asset(` call in `lib/` sets `cacheWidth:` or `cacheHeight:`.
/// 3. `android/app/src/main/AndroidManifest.xml` disables Auto Backup (`android:allowBackup="false"`).
/// 4. `android/app/src/release/AndroidManifest.xml` blocks cleartext traffic (`android:usesCleartextTraffic="false"`).
/// 5. `lib/core/telemetry/sentry_config.dart` keeps PII off and wires `scrubSentryEvent`.
/// 6. Key animated `CustomPaint` stages isolate repaints with `RepaintBoundary` and expose `Semantics(`.
List<String> checkPhase6Hardening(Directory root) {
  final errors = <String>[];
  final libDir = Directory('${root.path}/lib');
  if (!libDir.existsSync()) {
    return <String>['Missing lib/ directory at ${libDir.path}'];
  }

  final dartFiles =
      libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final forbiddenPrint = RegExp(r'\b(?:print|debugPrint)\s*\(');
  final imageCall = RegExp(r'\bImage\.(?:memory|asset)\s*\(');

  for (final file in dartFiles) {
    final relative = file.path
        .replaceFirst('${root.path}${Platform.pathSeparator}', '')
        .replaceAll('\\', '/');
    final content = file.readAsStringSync();
    final lines = content.split('\n');

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('//')) continue;
      if (forbiddenPrint.hasMatch(line)) {
        errors.add('$relative:${i + 1}: forbidden print/debugPrint call.');
      }
    }

    for (final match in imageCall.allMatches(content)) {
      final snippet = _extractBalancedCall(content, match.end - 1);
      if (!snippet.contains('cacheWidth:') &&
          !snippet.contains('cacheHeight:')) {
        final lineNumber = content.substring(0, match.start).split('\n').length;
        errors.add(
          '$relative:$lineNumber: Image.memory/asset must specify cacheWidth or cacheHeight.',
        );
      }
    }
  }

  final mainManifest = File(
    '${root.path}/android/app/src/main/AndroidManifest.xml',
  );
  if (!mainManifest.existsSync() ||
      !mainManifest.readAsStringSync().contains(
        'android:allowBackup="false"',
      )) {
    errors.add(
      'android/app/src/main/AndroidManifest.xml must set android:allowBackup="false".',
    );
  }

  final releaseManifest = File(
    '${root.path}/android/app/src/release/AndroidManifest.xml',
  );
  if (!releaseManifest.existsSync() ||
      !releaseManifest.readAsStringSync().contains(
        'android:usesCleartextTraffic="false"',
      )) {
    errors.add(
      'android/app/src/release/AndroidManifest.xml must set android:usesCleartextTraffic="false".',
    );
  }

  final sentryFile = File('${root.path}/lib/core/telemetry/sentry_config.dart');
  final sentryContent = sentryFile.existsSync()
      ? sentryFile.readAsStringSync()
      : '';
  if (!sentryContent.contains('options.sendDefaultPii = false') ||
      !sentryContent.contains('options.beforeSend = scrubSentryEvent')) {
    errors.add(
      'lib/core/telemetry/sentry_config.dart must enforce sendDefaultPii=false and beforeSend=scrubSentryEvent.',
    );
  }

  const stageFiles = <String>[
    'lib/features/dashboard/presentation/widgets/calorie_progress_ring.dart',
    'lib/features/virtual_garden/presentation/widgets/greenhouse_stage_art.dart',
    'lib/features/food_3d_viewer/presentation/widgets/interactive_3d_dish_stage.dart',
  ];
  for (final rel in stageFiles) {
    final file = File('${root.path}/$rel');
    final text = file.existsSync() ? file.readAsStringSync() : '';
    if (!text.contains('RepaintBoundary')) {
      errors.add('$rel must isolate CustomPaint with RepaintBoundary.');
    }
    if (!text.contains('Semantics(')) {
      errors.add('$rel must expose Semantics(...) accessibility label.');
    }
  }

  return errors;
}

String _extractBalancedCall(String source, int openParenIndex) {
  var depth = 0;
  for (var i = openParenIndex; i < source.length; i++) {
    final ch = source[i];
    if (ch == '(') {
      depth++;
    } else if (ch == ')') {
      depth--;
      if (depth == 0) {
        return source.substring(openParenIndex, i + 1);
      }
    }
  }
  final end = (openParenIndex + 400).clamp(0, source.length);
  return source.substring(openParenIndex, end);
}

void main() {
  final root = Directory.current;
  final errors = checkPhase6Hardening(root);
  if (errors.isNotEmpty) {
    stderr.writeln('Phase 6 hardening check FAILED:');
    for (final error in errors) {
      stderr.writeln('  - $error');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('Phase 6 hardening check PASSED.');
}
