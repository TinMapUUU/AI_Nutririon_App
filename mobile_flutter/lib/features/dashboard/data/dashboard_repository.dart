import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/storage/app_database.dart';
import '../domain/dashboard_models.dart';
import '../domain/home_metrics.dart';

abstract interface class DashboardRepository {
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  });

  Future<DailyWaterSummaryModel> loadDailyWater({
    required String userId,
    required String dateIso,
    int fallbackGoalMl = 2000,
    CancelToken? cancelToken,
  });

  Future<WaterLogWriteResult> logWater({
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    String? clientRequestId,
  });

  Future<int> getPendingWaterCount(String userId);

  Future<int> flushPendingWaterLogs(String userId);
}

class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository({
    required this._dio,
    required AppDatabase database,
    this._uuid = const Uuid(),
  }) : _db = database;

  final Dio _dio;
  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    final cached = await _db.getDailySummary(userId, dateIso);
    if (!forceRefresh && cached != null && _db.isDailySummaryFresh(cached)) {
      final decoded = jsonDecode(cached.payloadJson) as Map<String, dynamic>;
      return DashboardSummaryResult(
        summary: DailySummaryModel.fromJson(decoded),
        isFromCache: true,
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/food-logs/daily',
        queryParameters: <String, dynamic>{'date': dateIso},
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response from GET /food-logs/daily');
      }
      final model = DailySummaryModel.fromJson(body);
      await _db.upsertDailySummary(
        userId: userId,
        dateIso: dateIso,
        payloadJson: jsonEncode(model.toJson()),
      );
      return DashboardSummaryResult(summary: model, isFromCache: false);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        throw mapDioExceptionToFailure(error);
      }
      if (cached != null) {
        final decoded = jsonDecode(cached.payloadJson) as Map<String, dynamic>;
        return DashboardSummaryResult(
          summary: DailySummaryModel.fromJson(decoded),
          isFromCache: true,
        );
      }
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<DailyWaterSummaryModel> loadDailyWater({
    required String userId,
    required String dateIso,
    int fallbackGoalMl = 2000,
    CancelToken? cancelToken,
  }) async {
    final pendingRows = await _db.getPendingWaterLogs(userId);
    final pendingForDate = pendingRows
        .where((row) => formatDateIso(row.loggedAt.toLocal()) == dateIso)
        .toList(growable: false);

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/water-logs',
        queryParameters: <String, dynamic>{'date': dateIso},
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) {
        return _mergePendingWater(
          DailyWaterSummaryModel.empty(dateIso, goalMl: fallbackGoalMl),
          pendingForDate,
        );
      }
      final serverSummary = DailyWaterSummaryModel.fromJson(body);
      return _mergePendingWater(serverSummary, pendingForDate);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        throw mapDioExceptionToFailure(error);
      }
      return _mergePendingWater(
        DailyWaterSummaryModel.empty(dateIso, goalMl: fallbackGoalMl),
        pendingForDate,
      );
    }
  }

  @override
  Future<WaterLogWriteResult> logWater({
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    String? clientRequestId,
  }) async {
    final requestId = clientRequestId ?? _uuid.v4();
    final utcLoggedAt = loggedAt.toUtc();

    await _db.enqueueWaterLog(
      clientRequestId: requestId,
      userId: userId,
      amountMl: amountMl,
      loggedAt: utcLoggedAt,
    );

    try {
      await _postWaterLog(
        amountMl: amountMl,
        loggedAt: utcLoggedAt,
        clientRequestId: requestId,
      );
      await _db.removeWaterLog(requestId);
      return WaterLogWriteResult(clientRequestId: requestId, synced: true);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final shouldKeepQueued = status == null || status >= 500;
      if (!shouldKeepQueued) {
        await _db.removeWaterLog(requestId);
        throw mapDioExceptionToFailure(error);
      }
      return WaterLogWriteResult(clientRequestId: requestId, synced: false);
    }
  }

  @override
  Future<int> getPendingWaterCount(String userId) async {
    final rows = await _db.getPendingWaterLogs(userId);
    return rows.length;
  }

  @override
  Future<int> flushPendingWaterLogs(String userId) async {
    final pending = await _db.getPendingWaterLogs(userId);
    var syncedCount = 0;

    for (final row in pending) {
      try {
        await _postWaterLog(
          amountMl: row.amountMl,
          loggedAt: row.loggedAt.toUtc(),
          clientRequestId: row.clientRequestId,
        );
        await _db.removeWaterLog(row.clientRequestId);
        syncedCount += 1;
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == null || status >= 500) {
          // Stop flushing on transient outage; remaining items stay queued.
          break;
        }
        // Drop invalid 4xx payload so it cannot poison the queue forever.
        await _db.removeWaterLog(row.clientRequestId);
      }
    }

    return syncedCount;
  }

  /// Sends ONLY the exact schema accepted by `WaterLogCreate` (`extra="forbid"`).
  Future<void> _postWaterLog({
    required int amountMl,
    required DateTime loggedAt,
    required String clientRequestId,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/water-logs',
      data: <String, dynamic>{
        'amount_ml': amountMl,
        'logged_at': loggedAt.toUtc().toIso8601String(),
        'client_request_id': clientRequestId,
      },
    );
  }

  DailyWaterSummaryModel _mergePendingWater(
    DailyWaterSummaryModel serverSummary,
    List<OfflineWaterLogQueueData> pendingForDate,
  ) {
    final serverIds = serverSummary.logs
        .map((e) => e.clientRequestId)
        .whereType<String>()
        .toSet();
    final uniquePending = pendingForDate
        .where((row) => !serverIds.contains(row.clientRequestId))
        .toList(growable: false);
    if (uniquePending.isEmpty) return serverSummary;

    final mergedLogs = <WaterLogEntryModel>[
      ...serverSummary.logs,
      ...uniquePending.map(
        (row) => WaterLogEntryModel(
          id: row.clientRequestId,
          amountMl: row.amountMl,
          loggedAt: row.loggedAt.toUtc().toIso8601String(),
          clientRequestId: row.clientRequestId,
          pendingSync: true,
        ),
      ),
    ];
    final extraMl = uniquePending.fold<int>(
      0,
      (sum, row) => sum + row.amountMl,
    );
    return DailyWaterSummaryModel(
      dateIso: serverSummary.dateIso,
      totalMl: serverSummary.totalMl + extraMl,
      goalMl: serverSummary.goalMl,
      logs: mergedLogs,
    );
  }
}
