import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/domain/home_metrics.dart';
import '../data/diary_repository.dart';
import '../domain/diary_models.dart';

class DiaryController extends Notifier<DiaryState> {
  CancelToken? _monthCancelToken;

  DiaryRepository get _repo => ref.read(diaryRepositoryProvider);

  String? get _userId =>
      ref.read(authControllerProvider).backendUser?.id ??
      ref.read(authControllerProvider).session?.userId;

  @override
  DiaryState build() {
    ref.onDispose(() {
      _monthCancelToken?.cancel('disposed');
      _monthCancelToken = null;
    });
    final todayIso = formatDateIso(DateTime.now());
    return DiaryState(
      selectedDateIso: todayIso,
      monthIso: monthIsoFromDateIso(todayIso),
    );
  }

  Future<void> initialize() async {
    final dashboardDate = ref.read(dashboardControllerProvider).selectedDateIso;
    final targetDate = DateTime.tryParse(dashboardDate) ?? DateTime.now();
    final dateIso = formatDateIso(targetDate);
    final monthIso = monthIsoFromDateIso(dateIso);
    state = state.copyWith(selectedDateIso: dateIso, monthIso: monthIso);
    await Future.wait<void>(<Future<void>>[
      ref.read(dashboardControllerProvider.notifier).loadDate(targetDate),
      loadMonth(monthIso),
      refreshOfflineCount(),
    ]);
  }

  Future<void> selectDate(DateTime date) async {
    final dateIso = formatDateIso(date);
    final nextMonth = monthIsoFromDateIso(dateIso);
    final monthChanged = nextMonth != state.monthIso;
    state = state.copyWith(
      selectedDateIso: dateIso,
      monthIso: nextMonth,
      errorFailure: null,
    );
    await ref.read(dashboardControllerProvider.notifier).loadDate(date);
    if (monthChanged) {
      await loadMonth(nextMonth);
    }
  }

  Future<void> loadMonth(String monthIso) async {
    _monthCancelToken?.cancel('superseded');
    final token = CancelToken();
    _monthCancelToken = token;

    state = state.copyWith(monthIso: monthIso, isLoadingMonth: true);
    try {
      final list = await _repo.fetchDatesWithLogs(
        monthIso: monthIso,
        cancelToken: token,
      );
      if (token.isCancelled) return;
      final map = <String, DateLogStats>{
        for (final entry in list) entry.dateIso: entry,
      };
      state = state.copyWith(
        datesWithLogs: map,
        isLoadingMonth: false,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on AppFailure {
      if (token.isCancelled) return;
      // Calendar adherence dots are secondary; keep daily diary usable.
      state = state.copyWith(isLoadingMonth: false);
    } catch (_) {
      if (token.isCancelled) return;
      state = state.copyWith(isLoadingMonth: false);
    }
  }

  Future<void> refreshOfflineCount() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) {
      state = state.copyWith(pendingOfflineCount: 0);
      return;
    }
    try {
      final count = await _repo.countPendingOfflineMutations(userId);
      state = state.copyWith(pendingOfflineCount: count);
    } catch (_) {
      // Non-fatal metadata check.
    }
  }

  Future<FoodSearchOutcome> searchFoods(String query, String langCode) {
    return _repo.searchFoods(query: query, langCode: langCode);
  }

  Future<DiaryMutationOutcome?> addFromSearch({
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    String? note,
  }) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return null;

    state = state.copyWith(isMutating: true, errorFailure: null);
    try {
      final outcome = await _repo.logSearchResult(
        userId: userId,
        food: food,
        quantityG: quantityG,
        mealType: mealType,
        dateIso: state.selectedDateIso,
        note: note,
      );
      await _afterMutation(queuedOffline: outcome.queuedOffline);
      return outcome;
    } on AppFailure catch (failure) {
      state = state.copyWith(isMutating: false, errorFailure: failure);
      rethrow;
    } catch (_) {
      state = state.copyWith(
        isMutating: false,
        errorFailure: const UnknownFailure(),
      );
      rethrow;
    }
  }

  Future<DiaryMutationOutcome?> addManual(ManualFoodDraft draft) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return null;

    state = state.copyWith(isMutating: true, errorFailure: null);
    try {
      final outcome = await _repo.logManualFood(
        userId: userId,
        draft: draft,
        dateIso: state.selectedDateIso,
      );
      await _afterMutation(queuedOffline: outcome.queuedOffline);
      return outcome;
    } on AppFailure catch (failure) {
      state = state.copyWith(isMutating: false, errorFailure: failure);
      rethrow;
    } catch (_) {
      state = state.copyWith(
        isMutating: false,
        errorFailure: const UnknownFailure(),
      );
      rethrow;
    }
  }

  Future<bool> editLog(FoodLogEditDraft draft) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return false;

    state = state.copyWith(isMutating: true, errorFailure: null);
    try {
      await _repo.updateFoodLog(userId: userId, draft: draft);
      await _afterMutation(queuedOffline: false);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(isMutating: false, errorFailure: failure);
      rethrow;
    } catch (_) {
      state = state.copyWith(
        isMutating: false,
        errorFailure: const UnknownFailure(),
      );
      rethrow;
    }
  }

  Future<DiaryMutationOutcome?> deleteLog(String logId) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return null;

    state = state.copyWith(isMutating: true, errorFailure: null);
    try {
      final outcome = await _repo.deleteFoodLog(userId: userId, logId: logId);
      await _afterMutation(queuedOffline: outcome.queuedOffline);
      return outcome;
    } on AppFailure catch (failure) {
      state = state.copyWith(isMutating: false, errorFailure: failure);
      rethrow;
    } catch (_) {
      state = state.copyWith(
        isMutating: false,
        errorFailure: const UnknownFailure(),
      );
      rethrow;
    }
  }

  Future<OfflineSyncResult?> syncOfflineQueue() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty || state.isSyncingOffline) {
      return null;
    }
    state = state.copyWith(isSyncingOffline: true, errorFailure: null);
    try {
      final result = await _repo.flushOfflineQueue(userId);
      state = state.copyWith(
        isSyncingOffline: false,
        pendingOfflineCount: result.remainingCount,
        lastSyncedCount: result.syncedCount,
      );
      if (result.syncedCount > 0) {
        final target =
            DateTime.tryParse(state.selectedDateIso) ?? DateTime.now();
        await Future.wait<void>(<Future<void>>[
          ref
              .read(dashboardControllerProvider.notifier)
              .loadDate(target, forceRefresh: true),
          loadMonth(state.monthIso),
          ref.read(gardenControllerProvider.notifier).loadGarden(),
        ]);
      }
      return result;
    } catch (_) {
      state = state.copyWith(isSyncingOffline: false);
      return null;
    }
  }

  Future<void> _afterMutation({required bool queuedOffline}) async {
    state = state.copyWith(isMutating: false);
    if (queuedOffline) {
      await refreshOfflineCount();
      return;
    }
    final target = DateTime.tryParse(state.selectedDateIso) ?? DateTime.now();
    await Future.wait<void>(<Future<void>>[
      ref
          .read(dashboardControllerProvider.notifier)
          .loadDate(target, forceRefresh: true),
      loadMonth(state.monthIso),
      ref.read(gardenControllerProvider.notifier).loadGarden(),
      refreshOfflineCount(),
    ]);
  }
}

final diaryControllerProvider = NotifierProvider<DiaryController, DiaryState>(
  DiaryController.new,
);
