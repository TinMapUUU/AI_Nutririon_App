import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/quota_policy.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/domain/home_metrics.dart';
import '../../food_diary/domain/diary_models.dart';
import '../data/scan_image_picker.dart';
import '../data/scan_repository.dart';
import '../domain/scan_models.dart';

class ScanController extends Notifier<ScannerState> {
  CancelToken? _activeCancelToken;

  ScanImagePickerAdapter get _picker => ref.read(scanImagePickerProvider);
  ScanRepository get _repo => ref.read(scanRepositoryProvider);

  @override
  ScannerState build() {
    ref.onDispose(() {
      _activeCancelToken?.cancel('disposed');
      _activeCancelToken = null;
    });
    return const ScannerState();
  }

  Future<void> pickFromCamera() async {
    if (state.queue.length >= kMaxBatchScanSize) {
      state = state.copyWith(pickerError: null);
      return;
    }
    state = state.copyWith(pickerError: null, screenError: null);
    try {
      final draft = await _picker.pickFromCamera();
      if (draft == null) return;
      _appendDrafts(<ScanImageDraft>[draft]);
    } on ScanPickerException catch (error) {
      state = state.copyWith(pickerError: error.kind);
    } catch (_) {
      state = state.copyWith(pickerError: ScanPickerErrorKind.unknown);
    }
  }

  Future<void> pickFromGallery() async {
    final remainingSlots = kMaxBatchScanSize - state.queue.length;
    if (remainingSlots <= 0) return;
    state = state.copyWith(pickerError: null, screenError: null);
    try {
      final drafts = await _picker.pickFromGallery(limit: remainingSlots);
      if (drafts.isEmpty) return;
      _appendDrafts(drafts);
    } on ScanPickerException catch (error) {
      state = state.copyWith(pickerError: error.kind);
    } catch (_) {
      state = state.copyWith(pickerError: ScanPickerErrorKind.unknown);
    }
  }

  void _appendDrafts(List<ScanImageDraft> additions) {
    final seen = state.queue
        .map((d) => '${d.filename}:${d.bytes.length}')
        .toSet();
    final merged = List<ScanImageDraft>.from(state.queue);
    for (final draft in additions) {
      if (merged.length >= kMaxBatchScanSize) break;
      final sig = '${draft.filename}:${draft.bytes.length}';
      if (seen.add(sig)) {
        merged.add(draft);
      }
    }
    state = state.copyWith(
      queue: merged,
      pickerError: null,
      screenError: null,
      quotaExhaustedDetail: null,
    );
  }

  void removeFromQueue(String draftId) {
    state = state.copyWith(
      queue: state.queue
          .where((item) => item.id != draftId)
          .toList(growable: false),
    );
  }

  void setActiveIndex(int index) {
    final maxIdx = state.visibleResults.isEmpty
        ? 0
        : state.visibleResults.length - 1;
    state = state.copyWith(activeIndex: index.clamp(0, maxIdx));
  }

  void resetAll() {
    _activeCancelToken?.cancel('reset');
    _activeCancelToken = null;
    state = const ScannerState();
  }

  void updatePortion(String key, double quantityG) {
    if (!quantityG.isFinite || quantityG <= 0) return;
    final clamped = quantityG.clamp(1.0, 5000.0);
    state = state.copyWith(
      results: state.results
          .map(
            (card) =>
                card.key == key ? card.copyWith(quantityG: clamped) : card,
          )
          .toList(growable: false),
    );
  }

  void updateMealType(String key, MealType mealType) {
    state = state.copyWith(
      results: state.results
          .map(
            (card) =>
                card.key == key ? card.copyWith(mealType: mealType) : card,
          )
          .toList(growable: false),
    );
  }

  void selectDetectedItem(String cardKey, String itemId) {
    state = state.copyWith(
      results: state.results
          .map((card) {
            if (card.key != cardKey) return card;
            return card.copyWith(selectedItemId: itemId);
          })
          .toList(growable: false),
    );
  }

  void toggleDetectedItem(String cardKey, String itemId, bool included) {
    state = state.copyWith(
      results: state.results
          .map((card) {
            if (card.key != cardKey) return card;
            final item = card.detectedItems
                .where((entry) => entry.itemId == itemId)
                .firstOrNull;
            if (item == null) return card;
            final current = card.overrideFor(item);
            final nextOverrides = Map<String, DetectedItemOverride>.from(
              card.itemOverrides,
            )..[itemId] = current.copyWith(included: included);
            return card.copyWith(itemOverrides: nextOverrides);
          })
          .toList(growable: false),
    );
  }

  void updateDetectedItemCount(String cardKey, String itemId, int nextCount) {
    final clampedCount = nextCount.clamp(1, 50);
    state = state.copyWith(
      results: state.results
          .map((card) {
            if (card.key != cardKey) return card;
            final item = card.detectedItems
                .where((entry) => entry.itemId == itemId)
                .firstOrNull;
            if (item == null) return card;
            final scaledGrams = (item.gramsPerUnit * clampedCount).clamp(
              5.0,
              5000.0,
            );
            final nextOverrides =
                Map<String, DetectedItemOverride>.from(card.itemOverrides)
                  ..[itemId] = DetectedItemOverride(
                    included: true,
                    count: clampedCount,
                    quantityG: scaledGrams,
                  );
            final nextCard = card.copyWith(itemOverrides: nextOverrides);
            return card.detectedItems.length == 1
                ? nextCard.copyWith(quantityG: scaledGrams)
                : nextCard;
          })
          .toList(growable: false),
    );
  }

  void updateDetectedItemPortion(
    String cardKey,
    String itemId,
    double quantityG,
  ) {
    if (!quantityG.isFinite || quantityG <= 0) return;
    final clampedGrams = quantityG.clamp(5.0, 5000.0);
    state = state.copyWith(
      results: state.results
          .map((card) {
            if (card.key != cardKey) return card;
            final item = card.detectedItems
                .where((entry) => entry.itemId == itemId)
                .firstOrNull;
            if (item == null) return card;
            final current = card.overrideFor(item);
            final nextOverrides =
                Map<String, DetectedItemOverride>.from(card.itemOverrides)
                  ..[itemId] = current.copyWith(
                    included: true,
                    quantityG: clampedGrams,
                  );
            final nextCard = card.copyWith(itemOverrides: nextOverrides);
            return card.detectedItems.length == 1
                ? nextCard.copyWith(quantityG: clampedGrams)
                : nextCard;
          })
          .toList(growable: false),
    );
  }

  void deleteResult(String key) {
    final updated = state.results
        .map((card) => card.key == key ? card.copyWith(deleted: true) : card)
        .toList(growable: false);
    final visibleCount = updated.where((item) => !item.deleted).length;
    final nextIndex = visibleCount == 0
        ? 0
        : state.activeIndex.clamp(0, visibleCount - 1);
    state = state.copyWith(results: updated, activeIndex: nextIndex);
  }

  Future<void> scanQueue() async {
    if (state.queue.isEmpty || state.isScanning) return;

    final usage = ref.read(subscriptionControllerProvider).usage;
    if (usage != null && usage.nutritionScan.remaining < state.queue.length) {
      state = state.copyWith(
        quotaExhaustedDetail: AiQuotaExhaustedDetail(
          feature: QuotaPoolKey.nutritionScan,
          plan: usage.plan,
          limit: usage.nutritionScan.limit,
          used: usage.nutritionScan.used,
          remaining: usage.nutritionScan.remaining,
          resetAt: '',
        ),
        screenError: null,
      );
      return;
    }

    _activeCancelToken?.cancel('superseded');
    final token = CancelToken();
    _activeCancelToken = token;
    final locale = ref.read(localeProvider).languageCode;
    final drafts = List<ScanImageDraft>.from(state.queue);

    state = state.copyWith(
      isScanning: true,
      uploadProgress: 0,
      screenError: null,
      pickerError: null,
      quotaExhaustedDetail: null,
    );

    try {
      final response = await _repo.scanBatch(
        images: drafts,
        locale: locale,
        cancelToken: token,
        onUploadProgress: (progress) {
          if (!token.isCancelled) {
            state = state.copyWith(uploadProgress: progress);
          }
        },
      );
      if (token.isCancelled) return;

      final byIndex = <int, BatchScanItemModel>{
        for (final item in response.items) item.imageIndex: item,
      };
      final cards = <BatchResultCard>[
        for (var i = 0; i < drafts.length; i++)
          _buildCard(draft: drafts[i], imageIndex: i, item: byIndex[i]),
      ];

      state = state.copyWith(
        isScanning: false,
        uploadProgress: 1,
        results: cards,
        activeIndex: 0,
        screenError: null,
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
    } on CancelledFailure {
      return;
    } on AiQuotaExhaustedFailure catch (failure) {
      if (token.isCancelled) return;
      state = state.copyWith(
        isScanning: false,
        screenError: failure,
        quotaExhaustedDetail: failure.detail,
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
    } on AppFailure catch (failure) {
      if (token.isCancelled) return;
      state = state.copyWith(isScanning: false, screenError: failure);
    } catch (_) {
      if (token.isCancelled) return;
      state = state.copyWith(
        isScanning: false,
        screenError: const UnknownFailure(),
      );
    }
  }

  Future<void> retryItem(String key) async {
    if (state.isScanning) return;
    final idx = state.results.indexWhere((card) => card.key == key);
    if (idx < 0) return;
    final target = state.results[idx];

    final usage = ref.read(subscriptionControllerProvider).usage;
    if (usage != null && usage.nutritionScan.remaining < 1) {
      state = state.copyWith(
        quotaExhaustedDetail: AiQuotaExhaustedDetail(
          feature: QuotaPoolKey.nutritionScan,
          plan: usage.plan,
          limit: usage.nutritionScan.limit,
          used: usage.nutritionScan.used,
          remaining: usage.nutritionScan.remaining,
          resetAt: '',
        ),
      );
      return;
    }

    final locale = ref.read(localeProvider).languageCode;
    state = state.copyWith(
      screenError: null,
      results: state.results
          .map(
            (card) => card.key == key ? card.copyWith(isRetrying: true) : card,
          )
          .toList(growable: false),
    );

    try {
      final response = await _repo.scanBatch(
        images: <ScanImageDraft>[target.draft],
        locale: locale,
      );
      final rebuilt = _buildCard(
        draft: target.draft,
        imageIndex: target.imageIndex,
        item: response.items.isNotEmpty ? response.items.first : null,
        forcedKey: target.key,
      );
      state = state.copyWith(
        results: state.results
            .map((card) => card.key == key ? rebuilt : card)
            .toList(growable: false),
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
    } on AiQuotaExhaustedFailure catch (failure) {
      state = state.copyWith(
        quotaExhaustedDetail: failure.detail,
        screenError: failure,
        results: state.results
            .map(
              (card) => card.key == key
                  ? card.copyWith(
                      isRetrying: false,
                      status: BatchScanStatus.quotaExceeded,
                    )
                  : card,
            )
            .toList(growable: false),
      );
    } on AppFailure catch (failure) {
      final nextStatus = switch (failure) {
        NetworkFailure() => BatchScanStatus.networkError,
        TimeoutFailure() => BatchScanStatus.timeout,
        _ => BatchScanStatus.backendError,
      };
      state = state.copyWith(
        results: state.results
            .map(
              (card) => card.key == key
                  ? card.copyWith(isRetrying: false, status: nextStatus)
                  : card,
            )
            .toList(growable: false),
      );
    } catch (_) {
      state = state.copyWith(
        results: state.results
            .map(
              (card) => card.key == key
                  ? card.copyWith(
                      isRetrying: false,
                      status: BatchScanStatus.backendError,
                    )
                  : card,
            )
            .toList(growable: false),
      );
    }
  }

  Future<SaveAllOutcome> saveAllPending() async {
    final pending = state.pendingSave;
    if (pending.isEmpty || state.isSaving) {
      return const SaveAllOutcome(savedCount: 0, failedCount: 0);
    }

    state = state.copyWith(isSaving: true, screenError: null);
    final isPremium = ref.read(subscriptionControllerProvider).isPremium;
    final selectedDateIso = ref
        .read(dashboardControllerProvider)
        .selectedDateIso;
    final loggedAt = loggedAtUtcForDateIso(selectedDateIso);

    final savedKeys = <String>{};
    final failedMessages = <String, String>{};
    var savedCount = 0;
    var failedCount = 0;

    for (final card in pending) {
      try {
        final useSelectedItems =
            isPremium &&
            card.detectedItems.isNotEmpty &&
            card.includedItems.isNotEmpty;
        final payload = useSelectedItems
            ? ConfirmScanPayload(
                scanId: card.scanId!,
                quantityG: card.multiItemTotalGrams > 0
                    ? card.multiItemTotalGrams
                    : card.quantityG,
                mealType: card.mealType,
                loggedAtIso: loggedAt,
                selectedItems: <ConfirmScanItemInputModel>[
                  for (final item in card.includedItems)
                    ConfirmScanItemInputModel(
                      itemId: item.itemId,
                      quantityG: card.overrideFor(item).quantityG,
                      count: card.overrideFor(item).count,
                    ),
                ],
              )
            : ConfirmScanPayload(
                scanId: card.scanId!,
                quantityG: card.quantityG,
                mealType: card.mealType,
                loggedAtIso: loggedAt,
              );
        final response = await _repo.confirmScan(payload);
        savedKeys.add(card.key);
        savedCount += response.itemsLogged ?? 1;
      } on AppFailure catch (failure) {
        failedMessages[card.key] = failure.errorCode ?? 'save_failed';
        failedCount++;
      } catch (_) {
        failedMessages[card.key] = 'save_failed';
        failedCount++;
      }
    }

    state = state.copyWith(
      isSaving: false,
      lastSavedCount: state.lastSavedCount + savedCount,
      results: state.results
          .map((card) {
            if (savedKeys.contains(card.key)) {
              return card.copyWith(saved: true, backendErrorMessage: null);
            }
            if (failedMessages.containsKey(card.key)) {
              return card.copyWith(
                saved: false,
                backendErrorMessage: failedMessages[card.key],
              );
            }
            return card;
          })
          .toList(growable: false),
    );

    if (savedCount > 0) {
      final targetDate = DateTime.tryParse(selectedDateIso) ?? DateTime.now();
      await Future.wait<void>(<Future<void>>[
        ref
            .read(dashboardControllerProvider.notifier)
            .loadDate(targetDate, forceRefresh: true),
        ref
            .read(diaryControllerProvider.notifier)
            .loadMonth(monthIsoFromDateIso(formatDateIso(targetDate))),
        ref.read(gardenControllerProvider.notifier).loadGarden(),
      ]);
    }

    return SaveAllOutcome(savedCount: savedCount, failedCount: failedCount);
  }

  BatchResultCard _buildCard({
    required ScanImageDraft draft,
    required int imageIndex,
    BatchScanItemModel? item,
    String? forcedKey,
  }) {
    final hasValid =
        item?.status == BatchScanStatus.success &&
        item?.result != null &&
        item!.result!.hasValidNutrition;
    final resolvedStatus = item?.status == BatchScanStatus.success && !hasValid
        ? BatchScanStatus.aiError
        : (item?.status ?? BatchScanStatus.backendError);
    final validResult = hasValid ? item.result : null;
    final detectedItems =
        validResult?.items ?? const <AiScanDetectedItemModel>[];
    final initialOverrides = <String, DetectedItemOverride>{
      for (final detected in detectedItems)
        detected.itemId: DetectedItemOverride(
          included: true,
          count: detected.count,
          quantityG: detected.estimatedQuantityG,
        ),
    };

    return BatchResultCard(
      key: forcedKey ?? '$imageIndex:${draft.id}',
      draft: draft,
      imageIndex: imageIndex,
      status: resolvedStatus,
      scanId: validResult != null ? item?.scanId : null,
      modelUsed: validResult != null ? item?.modelUsed : null,
      result: validResult,
      backendErrorMessage: item?.errorMessage,
      quantityG: validResult?.defaultPortionG ?? 100.0,
      mealType: MealType.lunch,
      selectedItemId: detectedItems.isNotEmpty
          ? detectedItems.first.itemId
          : null,
      itemOverrides: initialOverrides,
    );
  }
}

final scanControllerProvider = NotifierProvider<ScanController, ScannerState>(
  ScanController.new,
);
