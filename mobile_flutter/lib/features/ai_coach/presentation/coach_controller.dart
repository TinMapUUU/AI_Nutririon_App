import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../data/coach_repository.dart';
import '../domain/coach_models.dart';

class CoachController extends Notifier<CoachState> {
  CancelToken? _cancelToken;
  static const Uuid _uuid = Uuid();

  CoachRepository get _repo => ref.read(coachRepositoryProvider);

  @override
  CoachState build() {
    ref.onDispose(() {
      _cancelToken?.cancel('disposed');
      _cancelToken = null;
    });
    return const CoachState();
  }

  Future<void> loadHistory() async {
    final isPremium = ref.read(subscriptionControllerProvider).isPremium;
    _cancelToken?.cancel('superseded');
    if (!isPremium) {
      state = state.copyWith(
        isLoadingHistory: false,
        isPremiumLocked: true,
        errorFailure: null,
      );
      return;
    }

    final token = CancelToken();
    _cancelToken = token;
    state = state.copyWith(
      isLoadingHistory: true,
      isPremiumLocked: false,
      errorFailure: null,
    );
    try {
      final messages = await _repo.fetchHistory(cancelToken: token);
      if (token.isCancelled) return;
      state = state.copyWith(
        messages: messages,
        isLoadingHistory: false,
        isPremiumLocked: false,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on PremiumRequiredFailure {
      if (token.isCancelled) return;
      state = state.copyWith(
        isLoadingHistory: false,
        isPremiumLocked: true,
        errorFailure: null,
      );
    } on AppFailure catch (failure) {
      if (token.isCancelled) return;
      state = state.copyWith(isLoadingHistory: false, errorFailure: failure);
    } catch (_) {
      if (token.isCancelled) return;
      state = state.copyWith(
        isLoadingHistory: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || text.length > 500 || state.isSending) return;

    final isPremium = ref.read(subscriptionControllerProvider).isPremium;
    if (!isPremium) {
      state = state.copyWith(isPremiumLocked: true);
      return;
    }

    final requestId = _uuid.v4();
    final dateIso = ref.read(dashboardControllerProvider).selectedDateIso;
    final userMsg = CoachMessageModel(
      id: 'local-$requestId',
      requestId: requestId,
      isUser: true,
      content: text,
      createdAt: DateTime.now().toUtc(),
    );

    state = state.copyWith(
      messages: <CoachMessageModel>[...state.messages, userMsg],
      isSending: true,
      errorFailure: null,
      retryAfterSeconds: null,
    );

    try {
      final response = await _repo.sendMessage(
        message: text,
        requestId: requestId,
        session: state.session,
        dateIso: dateIso,
      );
      final assistantMsg = CoachMessageModel(
        id: 'assistant-$requestId',
        requestId: requestId,
        isUser: false,
        content: response.answer,
        createdAt: DateTime.now().toUtc(),
        quickReplies: response.quickReplies,
        recommendations: response.recommendations,
        appliedConstraints: response.appliedConstraints,
        confidence: response.confidence,
        disclaimerRequired: response.disclaimerRequired,
      );
      state = state.copyWith(
        messages: <CoachMessageModel>[...state.messages, assistantMsg],
        session: response.session,
        isSending: false,
        errorFailure: null,
      );
    } on PremiumRequiredFailure {
      state = state.copyWith(isSending: false, isPremiumLocked: true);
    } on CoachRequestInProgressFailure catch (failure) {
      state = state.copyWith(
        isSending: false,
        errorFailure: failure,
        retryAfterSeconds: failure.retryAfterSeconds ?? 1,
      );
    } on RateLimitExceededFailure catch (failure) {
      state = state.copyWith(
        isSending: false,
        errorFailure: failure,
        retryAfterSeconds: failure.retryAfterSeconds,
      );
    } on AppFailure catch (failure) {
      state = state.copyWith(isSending: false, errorFailure: failure);
    } catch (_) {
      state = state.copyWith(
        isSending: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }
}

final coachControllerProvider = NotifierProvider<CoachController, CoachState>(
  CoachController.new,
);
