import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../../dashboard/domain/home_metrics.dart';
import '../data/insights_repository.dart';
import '../domain/insights_models.dart';

class InsightsController extends Notifier<InsightsState> {
  CancelToken? _cancelToken;

  InsightsRepository get _repo => ref.read(insightsRepositoryProvider);

  @override
  InsightsState build() {
    ref.onDispose(() {
      _cancelToken?.cancel('disposed');
      _cancelToken = null;
    });
    return const InsightsState();
  }

  Future<void> load({InsightsRange? range}) async {
    final targetRange = range ?? state.selectedRange;
    final isPremium = ref.read(subscriptionControllerProvider).isPremium;

    _cancelToken?.cancel('superseded');
    if (targetRange.isPremium && !isPremium) {
      state = state.copyWith(
        selectedRange: targetRange,
        isLoading: false,
        isPremiumLocked: true,
        errorFailure: null,
      );
      return;
    }

    final token = CancelToken();
    _cancelToken = token;
    final today = DateTime.now();
    final fromDate = today.subtract(Duration(days: targetRange.days - 1));
    final fromIso = formatDateIso(fromDate);
    final toIso = formatDateIso(today);

    state = state.copyWith(
      selectedRange: targetRange,
      isLoading: true,
      isPremiumLocked: false,
      errorFailure: null,
    );

    try {
      final trendsFuture = _repo.fetchTrends(
        fromIso: fromIso,
        toIso: toIso,
        cancelToken: token,
      );
      WeeklyReportModel? report;
      if (isPremium) {
        try {
          report = await _repo.fetchWeeklyReport(cancelToken: token);
        } on AppFailure {
          report = null;
        }
      }
      final trends = await trendsFuture;
      if (token.isCancelled) return;
      state = state.copyWith(
        trends: trends,
        weeklyReport: report,
        isLoading: false,
        isPremiumLocked: false,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on PremiumRequiredFailure {
      if (token.isCancelled) return;
      state = state.copyWith(
        isLoading: false,
        isPremiumLocked: true,
        errorFailure: null,
      );
    } on AppFailure catch (failure) {
      if (token.isCancelled) return;
      state = state.copyWith(isLoading: false, errorFailure: failure);
    } catch (_) {
      if (token.isCancelled) return;
      state = state.copyWith(
        isLoading: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }
}

final insightsControllerProvider =
    NotifierProvider<InsightsController, InsightsState>(InsightsController.new);
