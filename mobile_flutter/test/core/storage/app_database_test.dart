import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/storage/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase (Drift SQLite schema)', () {
    test('upserts daily summary and evaluates 60s freshness window', () async {
      final fetched = DateTime.utc(2026, 12, 27, 10, 0, 0);
      await db.upsertDailySummary(
        userId: 'user-1',
        dateIso: '2026-12-27',
        payloadJson: '{"total_calories":1500}',
        fetchedAt: fetched,
      );

      final row = await db.getDailySummary('user-1', '2026-12-27');
      expect(row, isNotNull);
      expect(row!.payloadJson, '{"total_calories":1500}');
      expect(
        db.isDailySummaryFresh(
          row,
          now: fetched.add(const Duration(seconds: 59)),
        ),
        isTrue,
      );
      expect(
        db.isDailySummaryFresh(
          row,
          now: fetched.add(const Duration(seconds: 60)),
        ),
        isFalse,
      );
    });

    test(
      'deduplicates offline food and water log queues by clientRequestId',
      () async {
        await db.enqueueFoodLogMutation(
          clientRequestId: 'req-food-1',
          userId: 'user-1',
          payloadJson: '{"food_name":"Pho"}',
          opType: 'create',
        );
        // Duplicate insert must be ignored idempotently.
        await db.enqueueFoodLogMutation(
          clientRequestId: 'req-food-1',
          userId: 'user-1',
          payloadJson: '{"food_name":"Duplicate"}',
          opType: 'create',
        );

        final foodPending = await db.getPendingFoodLogMutations('user-1');
        expect(foodPending.length, 1);
        expect(foodPending.first.payloadJson, '{"food_name":"Pho"}');

        await db.enqueueWaterLog(
          clientRequestId: 'req-water-1',
          userId: 'user-1',
          amountMl: 250,
          loggedAt: DateTime.utc(2026, 12, 27, 9, 0),
        );
        await db.enqueueWaterLog(
          clientRequestId: 'req-water-1',
          userId: 'user-1',
          amountMl: 500,
          loggedAt: DateTime.utc(2026, 12, 27, 9, 0),
        );

        final waterPending = await db.getPendingWaterLogs('user-1');
        expect(waterPending.length, 1);
        expect(waterPending.first.amountMl, 250);
      },
    );

    test('clearUserData wipes user tables while preserving search cache and kvMeta', () async {
      await db.upsertDailySummary(
        userId: 'user-1',
        dateIso: '2026-12-27',
        payloadJson: '{}',
      );
      await db.enqueueFoodLogMutation(
        clientRequestId: 'req-f1',
        userId: 'user-1',
        payloadJson: '{}',
        opType: 'create',
      );
      await db.enqueueWaterLog(
        clientRequestId: 'req-w1',
        userId: 'user-1',
        amountMl: 300,
        loggedAt: DateTime.utc(2026, 12, 27),
      );
      await db.saveRecipeLibraryPrefs(
        userId: 'user-1',
        collectionsJson: '["favorites"]',
      );
      await db.putFoodSearchCache(
        queryNorm: 'pho bo',
        lang: 'vi',
        resultsJson: '[]',
      );
      await db.setMeta('lang_pack_version', '2026-12-27');

      await db.clearUserData('user-1');

      expect(await db.getDailySummary('user-1', '2026-12-27'), isNull);
      expect(await db.getPendingFoodLogMutations('user-1'), isEmpty);
      expect(await db.getPendingWaterLogs('user-1'), isEmpty);
      expect(await db.getRecipeLibraryPrefs('user-1'), isNull);
      expect(await db.getFoodSearchCache('pho bo', 'vi'), isNotNull);
      expect(await db.getMeta('lang_pack_version'), '2026-12-27');
    });
  });
}
