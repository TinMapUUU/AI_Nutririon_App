import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Freshness window matching `DAILY_SUMMARY_STALE_MS = 60_000` in `mobile/`.
const Duration kDailySummaryStaleDuration = Duration(seconds: 60);

@DriftDatabase(
  tables: <Type>[
    CachedDailySummaries,
    OfflineFoodLogQueue,
    OfflineWaterLogQueue,
    CachedFoodSearch,
    RecipeLibraryPrefs,
    KvMeta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? _openDefaultConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openDefaultConnection() {
    return driftDatabase(name: 'mupy_local_db');
  }

  // --- Daily Summary Cache ---

  Future<void> upsertDailySummary({
    required String userId,
    required String dateIso,
    required String payloadJson,
    DateTime? fetchedAt,
  }) {
    return into(cachedDailySummaries).insertOnConflictUpdate(
      CachedDailySummariesCompanion.insert(
        userId: userId,
        dateIso: dateIso,
        payloadJson: payloadJson,
        fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
      ),
    );
  }

  Future<CachedDailySummary?> getDailySummary(String userId, String dateIso) {
    return (select(cachedDailySummaries)..where(
          (tbl) => tbl.userId.equals(userId) & tbl.dateIso.equals(dateIso),
        ))
        .getSingleOrNull();
  }

  bool isDailySummaryFresh(CachedDailySummary entry, {DateTime? now}) {
    final reference = (now ?? DateTime.now()).toUtc();
    return reference.difference(entry.fetchedAt.toUtc()) <
        kDailySummaryStaleDuration;
  }

  // --- Offline Food Log Queue ---

  Future<void> enqueueFoodLogMutation({
    required String clientRequestId,
    required String userId,
    required String payloadJson,
    required String opType,
    String? targetLogId,
    DateTime? createdAt,
  }) {
    return into(offlineFoodLogQueue).insert(
      OfflineFoodLogQueueCompanion.insert(
        clientRequestId: clientRequestId,
        userId: userId,
        payloadJson: payloadJson,
        opType: opType,
        targetLogId: Value<String?>(targetLogId),
        createdAt: createdAt ?? DateTime.now().toUtc(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<List<OfflineFoodLogQueueData>> getPendingFoodLogMutations(
    String userId,
  ) {
    return (select(offlineFoodLogQueue)
          ..where(
            (tbl) => tbl.userId.equals(userId) & tbl.status.equals('pending'),
          )
          ..orderBy(<OrderingTerm Function(OfflineFoodLogQueue)>[
            (tbl) => OrderingTerm.asc(tbl.createdAt),
          ]))
        .get();
  }

  Future<int> removeFoodLogMutation(String clientRequestId) {
    return (delete(
      offlineFoodLogQueue,
    )..where((tbl) => tbl.clientRequestId.equals(clientRequestId))).go();
  }

  // --- Offline Water Log Queue ---

  Future<void> enqueueWaterLog({
    required String clientRequestId,
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    DateTime? createdAt,
  }) {
    return into(offlineWaterLogQueue).insert(
      OfflineWaterLogQueueCompanion.insert(
        clientRequestId: clientRequestId,
        userId: userId,
        amountMl: amountMl,
        loggedAt: loggedAt.toUtc(),
        createdAt: createdAt ?? DateTime.now().toUtc(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<List<OfflineWaterLogQueueData>> getPendingWaterLogs(String userId) {
    return (select(offlineWaterLogQueue)
          ..where(
            (tbl) => tbl.userId.equals(userId) & tbl.status.equals('pending'),
          )
          ..orderBy(<OrderingTerm Function(OfflineWaterLogQueue)>[
            (tbl) => OrderingTerm.asc(tbl.createdAt),
          ]))
        .get();
  }

  Future<int> removeWaterLog(String clientRequestId) {
    return (delete(
      offlineWaterLogQueue,
    )..where((tbl) => tbl.clientRequestId.equals(clientRequestId))).go();
  }

  // --- Food Search Cache ---

  Future<void> putFoodSearchCache({
    required String queryNorm,
    required String lang,
    required String resultsJson,
    DateTime? cachedAt,
  }) {
    return into(cachedFoodSearch).insertOnConflictUpdate(
      CachedFoodSearchCompanion.insert(
        queryNorm: queryNorm,
        lang: lang,
        resultsJson: resultsJson,
        cachedAt: cachedAt ?? DateTime.now().toUtc(),
      ),
    );
  }

  Future<CachedFoodSearchData?> getFoodSearchCache(
    String queryNorm,
    String lang,
  ) {
    return (select(cachedFoodSearch)..where(
          (tbl) => tbl.queryNorm.equals(queryNorm) & tbl.lang.equals(lang),
        ))
        .getSingleOrNull();
  }

  // --- Recipe Library Prefs ---

  Future<void> saveRecipeLibraryPrefs({
    required String userId,
    required String collectionsJson,
    DateTime? updatedAt,
  }) {
    return into(recipeLibraryPrefs).insertOnConflictUpdate(
      RecipeLibraryPrefsCompanion.insert(
        userId: userId,
        collectionsJson: collectionsJson,
        updatedAt: updatedAt ?? DateTime.now().toUtc(),
      ),
    );
  }

  Future<RecipeLibraryPref?> getRecipeLibraryPrefs(String userId) {
    return (select(
      recipeLibraryPrefs,
    )..where((tbl) => tbl.userId.equals(userId))).getSingleOrNull();
  }

  // --- Key-Value Metadata ---

  Future<void> setMeta(String key, String value, {DateTime? updatedAt}) {
    return into(kvMeta).insertOnConflictUpdate(
      KvMetaCompanion.insert(
        key: key,
        value: value,
        updatedAt: updatedAt ?? DateTime.now().toUtc(),
      ),
    );
  }

  Future<String?> getMeta(String key) async {
    final row = await (select(
      kvMeta,
    )..where((tbl) => tbl.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Purges all user-scoped local caches & offline queues on signOut or
  /// account deletion while preserving non-user metadata (`kv_meta`, search cache).
  Future<void> clearUserData(String userId) {
    return transaction(() async {
      await (delete(
        cachedDailySummaries,
      )..where((tbl) => tbl.userId.equals(userId))).go();
      await (delete(
        offlineFoodLogQueue,
      )..where((tbl) => tbl.userId.equals(userId))).go();
      await (delete(
        offlineWaterLogQueue,
      )..where((tbl) => tbl.userId.equals(userId))).go();
      await (delete(
        recipeLibraryPrefs,
      )..where((tbl) => tbl.userId.equals(userId))).go();
    });
  }
}
