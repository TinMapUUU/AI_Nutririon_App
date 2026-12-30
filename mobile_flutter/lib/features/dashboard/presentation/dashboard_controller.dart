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
        isLoading: false,
        isRefreshing: false,
        isFromCache: false,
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

      if (generation != _requestGeneration) return;

      state = state.copyWith(
        selectedDateIso: dateIso,
        summary: summaryResult.summary,
        isLoading: false,
        isRefreshing: false,
        isFromCache: summaryResult.isFromCache,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on AppFailure catch (failure) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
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
    await loadDate(parsed, forceRefresh: true, isRefresh: true);
  }
}

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
      DashboardController.new,
    );
