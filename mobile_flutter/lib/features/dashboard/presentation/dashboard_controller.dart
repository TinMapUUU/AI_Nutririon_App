import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_models.dart';
import '../domain/home_metrics.dart';

class DashboardController extends Notifier<DashboardState> {
  CancelToken? _activeCancelToken;
  int _requestGeneration = 0;

  DashboardRepository get _repo => ref.read(dashboardRepositoryProvider);

  String? get _userId =>
      ref.read(authControllerProvider).backendUser?.id ??
      ref.read(authControllerProvider).session?.userId;

  int get _fallbackCalorieGoal =>
      ref
          .read(authControllerProvider)
          .backendUser
          ?.profile
          ?.dailyCalorieGoal
          ?.round() ??
      2000;

  int get _fallbackWaterGoal =>
      ref.read(authControllerProvider).backendUser?.profile?.dailyWaterGoalMl ??
      2000;

  @override
  DashboardState build() {
    ref.onDispose(() {
      _activeCancelToken?.cancel('disposed');
      _activeCancelToken = null;
    });
    return DashboardState(selectedDateIso: formatDateIso(DateTime.now()));
  }

  Future<void> loadDate(
    DateTime date, {
    bool forceRefresh = false,
    bool isRefresh = false,
  }) async {
    final dateIso = formatDateIso(date);
    final userId = _userId;

    _activeCancelToken?.cancel('superseded');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;
    final generation = ++_requestGeneration;

    if (userId == null || userId.isEmpty) {
      state = state.copyWith(
        selectedDateIso: dateIso,
        summary: DailySummaryModel.empty(
          dateIso,
          calorieGoal: _fallbackCalorieGoal,
        ),
        waterSummary: DailyWaterSummaryModel.empty(
          dateIso,
          goalMl: _fallbackWaterGoal,
        ),
        isLoading: false,
        isRefreshing: false,
        isFromCache: false,
        pendingWaterCount: 0,
        errorFailure: null,
      );
      return;
    }

    state = state.copyWith(
      selectedDateIso: dateIso,
      isLoading: !isRefresh && state.summary == null,
      isRefreshing: isRefresh,
      errorFailure: null,
    );

    try {
      final summaryResult = await _repo.loadDailySummary(
        userId: userId,
        dateIso: dateIso,
        cancelToken: cancelToken,
        forceRefresh: forceRefresh,
      );
      final waterSummary = await _repo.loadDailyWater(
        userId: userId,
        dateIso: dateIso,
        fallbackGoalMl: _fallbackWaterGoal,
        cancelToken: cancelToken,
      );
      final pendingCount = await _repo.getPendingWaterCount(userId);

      if (generation != _requestGeneration) return;

      state = state.copyWith(
        selectedDateIso: dateIso,
        summary: summaryResult.summary,
        waterSummary: waterSummary,
        isLoading: false,
        isRefreshing: false,
        isFromCache: summaryResult.isFromCache,
        pendingWaterCount: pendingCount,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on AppFailure catch (failure) {
      if (generation != _requestGeneration) return;
      final pendingCount = await _repo.getPendingWaterCount(userId);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        pendingWaterCount: pendingCount,
        errorFailure: failure,
      );
    } catch (_) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }

  Future<void> refresh() async {
    final parsed = DateTime.tryParse(state.selectedDateIso) ?? DateTime.now();
    await syncPendingWater();
    await loadDate(parsed, forceRefresh: true, isRefresh: true);
  }

  Future<void> quickAddWater(int amountMl) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty || amountMl <= 0) return;

    final selectedDate =
        DateTime.tryParse(state.selectedDateIso) ?? DateTime.now();
    final now = DateTime.now();
    final loggedAt = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      now.hour,
      now.minute,
      now.second,
    );

    final currentWater =
        state.waterSummary ??
        DailyWaterSummaryModel.empty(
          state.selectedDateIso,
          goalMl: _fallbackWaterGoal,
        );
    final result = await _repo.logWater(
      userId: userId,
      amountMl: amountMl,
      loggedAt: loggedAt,
    );

    final pendingCount = await _repo.getPendingWaterCount(userId);
    state = state.copyWith(
      waterSummary: DailyWaterSummaryModel(
        dateIso: currentWater.dateIso,
        totalMl: currentWater.totalMl + amountMl,
        goalMl: currentWater.goalMl,
        logs: <WaterLogEntryModel>[
          ...currentWater.logs,
          WaterLogEntryModel(
            id: result.clientRequestId,
            amountMl: amountMl,
            loggedAt: loggedAt.toUtc().toIso8601String(),
            clientRequestId: result.clientRequestId,
            pendingSync: !result.synced,
          ),
        ],
      ),
      pendingWaterCount: pendingCount,
    );
  }

  Future<void> syncPendingWater() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    await _repo.flushPendingWaterLogs(userId);
    final pendingCount = await _repo.getPendingWaterCount(userId);
    state = state.copyWith(pendingWaterCount: pendingCount);
  }
}

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
      DashboardController.new,
    );
