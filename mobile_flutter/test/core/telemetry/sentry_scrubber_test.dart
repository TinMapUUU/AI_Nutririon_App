import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/telemetry/sentry_config.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  group('Sentry telemetry PII & health scrubber', () {
    test('scrubs auth tokens, PII, and nested health/nutrition keys', () {
      final scrubbed = scrubTelemetryMap(<String, Object?>{
        'route': '/scan',
        'authorization': 'Bearer secret-jwt',
        'email': 'alice@example.com',
        'nested': <String, Object?>{
          'weight_kg': 64.5,
          'allergies': <String>['peanuts'],
          'calories': 1850,
          'food_name': 'Pho Bo',
          'chat_messages': <String>['I have diabetes'],
          'safe_metric': 'ok',
        },
      });

      expect(scrubbed['route'], '/scan');
      expect(scrubbed['authorization'], kRedactedValue);
      expect(scrubbed['email'], kRedactedValue);

      final nested = scrubbed['nested']! as Map<String, Object?>;
      expect(nested['weight_kg'], kRedactedValue);
      expect(nested['allergies'], kRedactedValue);
      expect(nested['calories'], kRedactedValue);
      expect(nested['food_name'], kRedactedValue);
      expect(nested['chat_messages'], kRedactedValue);
      expect(nested['safe_metric'], 'ok');
    });

    test('scrubSentryEvent removes user object, cookies, request body, and sensitive headers', () async {
      final event = SentryEvent(
        user: SentryUser(id: 'u-1', email: 'alice@example.com'),
        request: SentryRequest(
          url: 'https://api.nutritionhealth.id.vn/api/v1/profiles/me',
          headers: <String, String>{
            'Authorization': 'Bearer jwt',
            'X-Device-ID': 'device-abc',
            'Accept-Language': 'vi',
          },
          cookies: 'session=secret',
          data: <String, Object?>{'weight_kg': 70},
        ),
        breadcrumbs: <Breadcrumb>[
          Breadcrumb(
            message: 'profile_update',
            data: <String, Object?>{
              'health_conditions': 'hypertension',
              'step': 2,
            },
          ),
        ],
      );

      final result = await scrubSentryEvent(event, Hint());
      expect(result, isNotNull);
      expect(result!.user, isNull);
      expect(result.request!.cookies, isNull);
      expect(result.request!.data, isNull);
      expect(result.request!.headers['Authorization'], kRedactedValue);
      expect(result.request!.headers['X-Device-ID'], kRedactedValue);
      expect(result.request!.headers['Accept-Language'], 'vi');
      expect(
        result.breadcrumbs!.first.data!['health_conditions'],
        kRedactedValue,
      );
      expect(result.breadcrumbs!.first.data!['step'], 2);
    });

    test('scrubSentryEvent redacts sensitive query params, fragment tokens, and custom contexts', () async {
      final contexts = Contexts();
      contexts['nutrition'] = <String, Object?>{
        'weight_kg': 68.5,
        'allergies': <String>['shellfish'],
        'tab': 'diary',
      };

      final event = SentryEvent(
        request: SentryRequest(
          url: 'ainutrition://auth/callback?email=alice%40mupy.app&code=pkce123&lang=vi#access_token=jwt-secret&refresh_token=ref-secret',
          queryString: 'email=alice@mupy.app&food_name=pho&page=1',
        ),
        contexts: contexts,
      );

      final result = await scrubSentryEvent(event, Hint());
      expect(result, isNotNull);

      final url = result!.request!.url!;
      expect(url, isNot(contains('alice')));
      expect(url, isNot(contains('pkce123')));
      expect(url, isNot(contains('jwt-secret')));
      expect(url, isNot(contains('ref-secret')));
      expect(url, contains('lang=vi'));

      final qs = result.request!.queryString!;
      expect(qs, isNot(contains('alice')));
      expect(qs, isNot(contains('pho')));
      expect(qs, contains('page=1'));

      final nutritionCtx = result.contexts['nutrition'] as Map<String, Object?>;
      expect(nutritionCtx['weight_kg'], kRedactedValue);
      expect(nutritionCtx['allergies'], kRedactedValue);
      expect(nutritionCtx['tab'], 'diary');
    });
  });
}
