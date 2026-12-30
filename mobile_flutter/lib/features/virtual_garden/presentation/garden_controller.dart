import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../data/garden_repository.dart';
import '../domain/garden_models.dart';

enum ThemeSelectResult { applied, requiresPremium, failed }

@immutable
class GardenViewState {
  const GardenViewState({
    required this.garden,
    this.isLoading = false,
    this.claimingCode,
    this.lastCelebration,
    this.celebrationId = 0,
    this.errorFailure,
  });

  final GardenStateModel garden;
  final bool isLoading;
  final String? claimingCode;
  final ClaimMilestoneResult? lastCelebration;
  final int celebrationId;
  final AppFailure? errorFailure;

  GardenViewState copyWith({
    GardenStateModel? garden,
    bool? isLoading,
    Object? claimingCode = _unset,
    Object? lastCelebration = _unset,
    int? celebrationId,
    Object? errorFailure = _unset,
  }) {
    return GardenViewState(
      garden: garden ?? this.garden,
      isLoading: isLoading ?? this.isLoading,
      claimingCode: identical(claimingCode, _unset)
          ? this.claimingCode
          : claimingCode as String?,
      lastCelebration: identical(lastCelebration, _unset)
          ? this.lastCelebration
          : lastCelebration as ClaimMilestoneResult?,
      celebrationId: celebrationId ?? this.celebrationId,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
    );
  }
}

const Object _unset = Object();

class GardenController extends Notifier<GardenViewState> {
  GardenRepository get _repo => ref.read(gardenRepositoryProvider);

  @override
  GardenViewState build() {
    return GardenViewState(garden: GardenStateModel.initial());
  }

  Future<void> loadGarden() async {
    state = state.copyWith(isLoading: true, errorFailure: null);
    try {
      final fetched = await _repo.fetchGardenState();
      state = state.copyWith(
        garden: fetched,
        isLoading: false,
        errorFailure: null,
      );
    } on AppFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorFailure: failure);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }

  Future<ClaimMilestoneResult?> claimMilestone(String achievementCode) async {
    if (state.claimingCode != null) return null;
    state = state.copyWith(claimingCode: achievementCode, errorFailure: null);
    try {
      final result = await _repo.claimMilestone(achievementCode);
      final updatedAchievements = state.garden.achievements
          .map(
            (ach) => ach.achievementCode == achievementCode
                ? ach.copyWith(claimedAt: DateTime.now().toUtc())
                : ach,
          )
          .toList(growable: false);
      state = state.copyWith(
        garden: state.garden.copyWith(
          xpPoints: result.xpPoints,
          growthStage: result.growthStage,
          achievements: updatedAchievements,
        ),
        claimingCode: null,
        lastCelebration: result.xpAwarded > 0 ? result : null,
        celebrationId: result.xpAwarded > 0
            ? state.celebrationId + 1
            : state.celebrationId,
      );
      return result;
    } on AppFailure catch (failure) {
      state = state.copyWith(claimingCode: null, errorFailure: failure);
      return null;
    } catch (_) {
      state = state.copyWith(
        claimingCode: null,
        errorFailure: const UnknownFailure(),
      );
      return null;
    }
  }

  Future<ThemeSelectResult> selectTheme(
    GardenBiome biome, {
    required bool isPremium,
  }) async {
    if (biome.isPremium && !isPremium) {
      return ThemeSelectResult.requiresPremium;
    }
    try {
      final updated = await _repo.updateTheme(biome);
      state = state.copyWith(garden: updated, errorFailure: null);
      return ThemeSelectResult.applied;
    } on PremiumRequiredFailure {
      return ThemeSelectResult.requiresPremium;
    } on AppFailure catch (failure) {
      state = state.copyWith(errorFailure: failure);
      return ThemeSelectResult.failed;
    } catch (_) {
      state = state.copyWith(errorFailure: const UnknownFailure());
      return ThemeSelectResult.failed;
    }
  }
}

final gardenControllerProvider =
    NotifierProvider<GardenController, GardenViewState>(GardenController.new);
