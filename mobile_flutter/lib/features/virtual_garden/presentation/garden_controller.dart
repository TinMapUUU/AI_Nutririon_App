import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/storage/secure_storage_keys.dart';
import '../../dashboard/domain/home_metrics.dart';
import '../data/garden_repository.dart';
import '../domain/garden_models.dart';
import '../domain/living_garden_physics.dart';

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
    this.claimedRitualOrbIds = const <String>{},
    this.ritualDateIso = '',
  });

  final GardenStateModel garden;
  final bool isLoading;
  final String? claimingCode;
  final ClaimMilestoneResult? lastCelebration;
  final int celebrationId;
  final AppFailure? errorFailure;
  final Set<String> claimedRitualOrbIds;
  final String ritualDateIso;

  GardenViewState copyWith({
    GardenStateModel? garden,
    bool? isLoading,
    Object? claimingCode = _unset,
    Object? lastCelebration = _unset,
    int? celebrationId,
    Object? errorFailure = _unset,
    Set<String>? claimedRitualOrbIds,
    String? ritualDateIso,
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
      claimedRitualOrbIds: claimedRitualOrbIds ?? this.claimedRitualOrbIds,
      ritualDateIso: ritualDateIso ?? this.ritualDateIso,
    );
  }
}

const Object _unset = Object();

class GardenController extends Notifier<GardenViewState> {
  GardenRepository get _repo => ref.read(gardenRepositoryProvider);

  String _currentUserId() =>
      ref.read(authControllerProvider).backendUser?.id ??
      ref.read(authControllerProvider).session?.userId ??
      'anon';

  @override
  GardenViewState build() {
    return GardenViewState(garden: GardenStateModel.initial());
  }

  Future<void> loadGarden() async {
    state = state.copyWith(isLoading: true, errorFailure: null);
    unawaited(loadRitualState());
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

  Future<void> loadRitualState({DateTime? now}) async {
    final todayIso = formatDateIso(now ?? DateTime.now());
    try {
      final store = ref.read(secureStoreProvider);
      final raw = await store.read(
        SecureStorageKeys.gardenRitualState(_currentUserId()),
      );
      if (raw == null || raw.isEmpty) {
        if (state.ritualDateIso != todayIso) {
          state = state.copyWith(
            ritualDateIso: todayIso,
            claimedRitualOrbIds: const <String>{},
          );
        }
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && decoded['date'] == todayIso) {
        final rawClaimed = decoded['claimed'];
        final claimed = rawClaimed is List<Object?>
            ? rawClaimed.whereType<String>().toSet()
            : <String>{};
        state = state.copyWith(
          ritualDateIso: todayIso,
          claimedRitualOrbIds: claimed,
        );
      } else {
        state = state.copyWith(
          ritualDateIso: todayIso,
          claimedRitualOrbIds: const <String>{},
        );
      }
    } catch (_) {
      // Non-fatal: keep in-memory state if local storage isn't ready in tests.
    }
  }

  Future<void> absorbNutrientOrb(NutrientOrb orb, {DateTime? now}) async {
    final todayIso = formatDateIso(now ?? DateTime.now());
    final baseIds = state.ritualDateIso == todayIso
        ? state.claimedRitualOrbIds
        : const <String>{};
    if (baseIds.contains(orb.id)) return;
    final nextIds = <String>{...baseIds, orb.id};
    state = state.copyWith(
      ritualDateIso: todayIso,
      claimedRitualOrbIds: nextIds,
      celebrationId: state.celebrationId + 1,
    );
    try {
      final store = ref.read(secureStoreProvider);
      await store.write(
        SecureStorageKeys.gardenRitualState(_currentUserId()),
        jsonEncode(<String, Object>{
          'date': todayIso,
          'claimed': nextIds.toList(growable: false),
        }),
      );
    } catch (_) {
      // Non-fatal local persistence failure.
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
