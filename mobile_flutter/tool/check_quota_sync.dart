import 'dart:convert';
import 'dart:io';

import 'package:mupy/core/config/quota_policy.dart';

/// Compares the full structured JSON returned by
/// `backend/app/policies/quota_manifest.py::public_manifest()` against
/// Flutter's `kQuotaPolicyVersion` and `kQuotaPolicies`.
///
/// Returns a list of human-readable drift errors (empty when synchronized).
List<String> compareQuotaManifestWithFlutter(
  Map<String, dynamic> backendManifest,
) {
  final errors = <String>[];

  final backendVersion = backendManifest['policy_version'];
  if (backendVersion != kQuotaPolicyVersion) {
    errors.add(
      'policy_version mismatch: backend=$backendVersion, flutter=$kQuotaPolicyVersion',
    );
  }

  final rawProducts = backendManifest['products'];
  if (rawProducts is! Map<String, dynamic>) {
    errors.add('Backend manifest missing products map.');
  } else {
    final flutterProducts = <String, String>{
      for (final policy in kQuotaPolicies.values)
        if (policy.productId != null)
          policy.productId!: policy.planKey.wireValue,
    };
    if (rawProducts.length != flutterProducts.length ||
        !rawProducts.entries.every((e) => flutterProducts[e.key] == e.value)) {
      errors.add(
        'products map mismatch: backend=$rawProducts, flutter=$flutterProducts',
      );
    }
  }

  final rawPlans = backendManifest['plans'];
  if (rawPlans is! Map<String, dynamic>) {
    errors.add('Backend manifest missing plans map.');
    return errors;
  }

  final flutterPlanKeys = kQuotaPolicies.keys
      .map((plan) => plan.wireValue)
      .toSet();
  final backendPlanKeys = rawPlans.keys.toSet();

  for (final missing in backendPlanKeys.difference(flutterPlanKeys)) {
    errors.add("Flutter quota_policy.dart missing backend plan '$missing'.");
  }
  for (final extra in flutterPlanKeys.difference(backendPlanKeys)) {
    errors.add("Flutter quota_policy.dart has unknown plan '$extra'.");
  }

  for (final entry in kQuotaPolicies.entries) {
    final wireKey = entry.key.wireValue;
    final flutterPolicy = entry.value;
    final rawPlan = rawPlans[wireKey];
    if (rawPlan is! Map<String, dynamic>) {
      errors.add("Backend plan '$wireKey' is not a JSON object.");
      continue;
    }

    if (rawPlan['product_id'] != flutterPolicy.productId) {
      errors.add(
        "Plan '$wireKey' product_id mismatch: backend=${rawPlan['product_id']}, flutter=${flutterPolicy.productId}",
      );
    }

    final rawPools = rawPlan['pools'];
    if (rawPools is! Map<String, dynamic>) {
      errors.add("Backend plan '$wireKey' missing pools map.");
      continue;
    }

    _comparePool(
      errors: errors,
      planKey: wireKey,
      poolKey: QuotaPoolKey.nutritionScan.wireValue,
      backendPool: rawPools[QuotaPoolKey.nutritionScan.wireValue],
      flutterPool: flutterPolicy.nutritionScan,
    );
    _comparePool(
      errors: errors,
      planKey: wireKey,
      poolKey: QuotaPoolKey.recipeAi.wireValue,
      backendPool: rawPools[QuotaPoolKey.recipeAi.wireValue],
      flutterPool: flutterPolicy.recipeAi,
    );
  }

  return errors;
}

void _comparePool({
  required List<String> errors,
  required String planKey,
  required String poolKey,
  required Object? backendPool,
  required QuotaPoolPolicy flutterPool,
}) {
  if (backendPool is! Map<String, dynamic>) {
    errors.add("Backend plan '$planKey' missing pool '$poolKey'.");
    return;
  }

  if (backendPool['limit'] != flutterPool.limit) {
    errors.add(
      "Plan '$planKey'.$poolKey.limit mismatch: backend=${backendPool['limit']}, flutter=${flutterPool.limit}",
    );
  }
  if (backendPool['unit'] != flutterPool.unit) {
    errors.add(
      "Plan '$planKey'.$poolKey.unit mismatch: backend=${backendPool['unit']}, flutter=${flutterPool.unit}",
    );
  }
  if (backendPool['reset_window'] != flutterPool.resetWindow) {
    errors.add(
      "Plan '$planKey'.$poolKey.reset_window mismatch: backend=${backendPool['reset_window']}, flutter=${flutterPool.resetWindow}",
    );
  }

  final rawActions = backendPool['shared_actions'];
  final backendActions = rawActions is List<Object?>
      ? rawActions.map((item) => item.toString()).toList(growable: false)
      : const <String>[];
  if (backendActions.length != flutterPool.sharedActions.length ||
      !List<int>.generate(
        backendActions.length,
        (i) => i,
      ).every((i) => backendActions[i] == flutterPool.sharedActions[i])) {
    errors.add(
      "Plan '$planKey'.$poolKey.shared_actions mismatch: backend=$backendActions, flutter=${flutterPool.sharedActions}",
    );
  }
}

/// Loads `public_manifest()` directly from `backend/app/policies/quota_manifest.py`
/// using Python's stdlib (`dataclasses`, `json`).
Future<Map<String, dynamic>> loadBackendQuotaManifest(
  String backendRootPath,
) async {
  final backendDir = Directory(backendRootPath);
  if (!backendDir.existsSync()) {
    throw StateError('Backend directory not found: $backendRootPath');
  }

  const snippet =
      'import json, sys; sys.path.insert(0, sys.argv[1]); '
      'from app.policies.quota_manifest import public_manifest; '
      'print(json.dumps(public_manifest(), ensure_ascii=False))';

  ProcessResult? lastFailure;
  for (final executable in const <String>['python3', 'python']) {
    try {
      final result = await Process.run(executable, <String>[
        '-c',
        snippet,
        backendDir.absolute.path,
      ]);
      if (result.exitCode == 0) {
        final decoded = jsonDecode(result.stdout.toString());
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        throw StateError('Backend manifest output was not a JSON object.');
      }
      lastFailure = result;
    } on ProcessException {
      continue;
    }
  }

  throw StateError(
    'Failed to execute backend quota_manifest.py via python3/python: '
    '${lastFailure?.stderr ?? 'no python executable found'}',
  );
}

Future<void> main(List<String> args) async {
  final backendRoot = args.isNotEmpty ? args.first : '../backend';
  final Map<String, dynamic> backendManifest;
  try {
    backendManifest = await loadBackendQuotaManifest(backendRoot);
  } catch (error) {
    stderr.writeln('Quota sync check FAILED: $error');
    exitCode = 1;
    return;
  }

  final errors = compareQuotaManifestWithFlutter(backendManifest);
  if (errors.isNotEmpty) {
    stderr.writeln('Quota sync check FAILED:');
    for (final error in errors) {
      stderr.writeln('  - $error');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'Quota sync check PASSED (policy_version=$kQuotaPolicyVersion, plans=${kQuotaPolicies.length}).',
  );
}
