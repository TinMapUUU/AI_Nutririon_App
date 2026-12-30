import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../data/profile_repository.dart';
import '../domain/profile_models.dart';

class PreferencesController extends Notifier<PreferencesState> {
  CancelToken? _cancelToken;

  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  PreferencesState build() {
    ref.onDispose(() {
      _cancelToken?.cancel('disposed');
      _cancelToken = null;
    });
    return const PreferencesState();
  }

  Future<void> load() async {
    _cancelToken?.cancel('superseded');
    final token = CancelToken();
    _cancelToken = token;
    state = state.copyWith(
      isLoading: true,
      errorFailure: null,
      savedMessage: false,
    );
    try {
      final data = await _repo.fetchPersonalization(cancelToken: token);
      if (token.isCancelled) return;
      state = state.copyWith(data: data, isLoading: false, errorFailure: null);
    } on CancelledFailure {
      return;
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

  void toggleAllergy(String raw) => _toggleTag(
    raw: raw,
    current: state.data.allergies,
    maxCount: UserPersonalizationModel.maxAllergies,
    apply: (next) => state.data.copyWith(allergies: next),
  );

  void toggleDietary(String raw) => _toggleTag(
    raw: raw,
    current: state.data.dietaryPreferences,
    maxCount: UserPersonalizationModel.maxDietary,
    apply: (next) => state.data.copyWith(dietaryPreferences: next),
  );

  void toggleCuisine(String raw) => _toggleTag(
    raw: raw,
    current: state.data.cuisinePreferences,
    maxCount: UserPersonalizationModel.maxCuisines,
    apply: (next) => state.data.copyWith(cuisinePreferences: next),
  );

  void toggleHealthCondition(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return;
    final lower = cleaned.toLowerCase();
    final current = state.data.healthConditions;
    final exists = current.any((item) => item.condition.toLowerCase() == lower);
    final List<HealthConditionItem> next;
    if (exists) {
      next = current
          .where((item) => item.condition.toLowerCase() != lower)
          .toList(growable: false);
    } else if (current.length < UserPersonalizationModel.maxHealthConditions) {
      next = <HealthConditionItem>[
        ...current,
        HealthConditionItem(
          condition: cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned,
        ),
      ];
    } else {
      return;
    }
    state = state.copyWith(
      data: state.data.copyWith(healthConditions: next),
      savedMessage: false,
    );
  }

  void _toggleTag({
    required String raw,
    required List<String> current,
    required int maxCount,
    required UserPersonalizationModel Function(List<String>) apply,
  }) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned.isEmpty) return;
    final capped = cleaned.length > UserPersonalizationModel.maxTagLength
        ? cleaned.substring(0, UserPersonalizationModel.maxTagLength)
        : cleaned;
    final List<String> next;
    if (current.contains(capped)) {
      next = current.where((item) => item != capped).toList(growable: false);
    } else if (current.length < maxCount) {
      next = <String>[...current, capped];
    } else {
      return;
    }
    state = state.copyWith(data: apply(next), savedMessage: false);
  }

  Future<bool> save() async {
    if (state.isSaving) return false;
    state = state.copyWith(
      isSaving: true,
      errorFailure: null,
      savedMessage: false,
    );
    try {
      final saved = await _repo.updatePersonalization(state.data);
      state = state.copyWith(
        data: saved,
        isSaving: false,
        errorFailure: null,
        savedMessage: true,
      );
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(isSaving: false, errorFailure: failure);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorFailure: const UnknownFailure(),
      );
      return false;
    }
  }
}

final preferencesControllerProvider =
    NotifierProvider<PreferencesController, PreferencesState>(
      PreferencesController.new,
    );
