import 'package:drift/drift.dart';

/// Cached daily nutrition summary per user & calendar date (`60s` fresh window).
class CachedDailySummaries extends Table {
  TextColumn get userId => text()();
  TextColumn get dateIso => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{userId, dateIso};
}

/// Offline write queue for Food Diary mutations (`create | patch | delete`).
///
/// Deduplicated by `clientRequestId` (UUID v4).
class OfflineFoodLogQueue extends Table {
  TextColumn get clientRequestId => text()();
  TextColumn get userId => text()();
  TextColumn get payloadJson => text()();
  TextColumn get opType => text()();
  TextColumn get targetLogId => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{clientRequestId};
}

/// Offline write queue for Water Logs matching backend `client_request_id`
/// partial unique index.
class OfflineWaterLogQueue extends Table {
  TextColumn get clientRequestId => text()();
  TextColumn get userId => text()();
  IntColumn get amountMl => integer()();
  DateTimeColumn get loggedAt => dateTime()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{clientRequestId};
}

/// Local cache for food search queries (`(queryNorm, lang)`).
class CachedFoodSearch extends Table {
  TextColumn get queryNorm => text()();
  TextColumn get lang => text()();
  TextColumn get resultsJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{queryNorm, lang};
}

/// Local recipe library collections per user (`ai_nutrition.recipe_library.<userId>`).
class RecipeLibraryPrefs extends Table {
  TextColumn get userId => text()();
  TextColumn get collectionsJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{userId};
}

/// Non-sensitive metadata key-value table (e.g., last sync timestamps, pack version).
class KvMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
