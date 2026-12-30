import 'package:flutter/foundation.dart';

import '../../../core/config/quota_policy.dart';
import '../../../core/errors/app_failure.dart';
import '../../dashboard/domain/dashboard_models.dart';

const int kMaxBatchScanSize = 5;
const int kMaxScanImageBytes = 10 * 1024 * 1024;
const double kLowConfidenceThreshold = 0.65;

@immutable
class ScanImageDraft {
  const ScanImageDraft({
    required this.id,
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final String id;
  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

/// Mirrors `backend/app/schemas/ai_scan.py::AIScanResult`.
@immutable
class AiScanResultModel {
  const AiScanResultModel({
    required this.foodName,
    required this.caloriesPer100g,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.confidence,
    required this.estimatedQuantityG,
    this.foodNameVi,
    this.cuisineType,
    this.fiberG = 0,
    this.sugarG = 0,
    this.sodiumMg = 0,
    this.vitamins,
    this.minerals,
    this.servingSizeG,
    this.ingredients = const <String>[],
  });

  factory AiScanResultModel.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'];
    final ingredients = rawIngredients is List<Object?>
        ? rawIngredients.whereType<String>().toList(growable: false)
        : const <String>[];

    return AiScanResultModel(
      foodName: (json['food_name'] as String?) ?? '',
      foodNameVi: json['food_name_vi'] as String?,
      cuisineType: json['cuisine_type'] as String?,
      caloriesPer100g: _asDouble(json['calories_per_100g']),
      proteinG: _asDouble(json['protein_g']),
      carbsG: _asDouble(json['carbs_g']),
      fatG: _asDouble(json['fat_g']),
      fiberG: _asDouble(json['fiber_g']),
      sugarG: _asDouble(json['sugar_g']),
      sodiumMg: _asDouble(json['sodium_mg']),
      vitamins: _asDoubleMap(json['vitamins']),
      minerals: _asDoubleMap(json['minerals']),
      confidence: _asDouble(json['confidence']),
      estimatedQuantityG: _asDouble(json['estimated_quantity_g']),
      servingSizeG: _asNullableDouble(json['serving_size_g']),
      ingredients: ingredients,
    );
  }

  final String foodName;
  final String? foodNameVi;
  final String? cuisineType;
  final double caloriesPer100g;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final double sodiumMg;
  final Map<String, double>? vitamins;
  final Map<String, double>? minerals;
  final double confidence;
  final double estimatedQuantityG;
  final double? servingSizeG;
  final List<String> ingredients;

  bool get hasValidNutrition =>
      caloriesPer100g.isFinite &&
      caloriesPer100g > 0 &&
      proteinG.isFinite &&
      proteinG >= 0 &&
      carbsG.isFinite &&
      carbsG >= 0 &&
      fatG.isFinite &&
      fatG >= 0;

  double get defaultPortionG {
    if (servingSizeG != null && servingSizeG!.isFinite && servingSizeG! > 0) {
      return servingSizeG!;
    }
    if (estimatedQuantityG.isFinite && estimatedQuantityG > 0) {
      return estimatedQuantityG;
    }
    return 100.0;
  }

  bool get isLowConfidence => confidence < kLowConfidenceThreshold;

  String displayNameForLocale(String langCode) {
    final vi = foodNameVi?.trim() ?? '';
    final en = foodName.trim();
    if (langCode.startsWith('en')) {
      return en.isNotEmpty ? en : vi;
    }
    return vi.isNotEmpty ? vi : en;
  }
}

enum BatchScanStatus {
  success('success'),
  notRecognized('not_recognized'),
  uploadError('upload_error'),
  aiError('ai_error'),
  timeout('timeout'),
  backendError('backend_error'),
  networkError('network_error'),
  quotaExceeded('quota_exceeded');

  const BatchScanStatus(this.wireValue);
  final String wireValue;

  static BatchScanStatus parse(String? raw) {
    for (final value in BatchScanStatus.values) {
      if (value.wireValue == raw) return value;
    }
    return BatchScanStatus.backendError;
  }
}

@immutable
class BatchScanItemModel {
  const BatchScanItemModel({
    required this.imageIndex,
    required this.status,
    this.scanId,
    this.modelUsed,
    this.result,
    this.errorCode,
    this.errorMessage,
  });

  factory BatchScanItemModel.fromJson(Map<String, dynamic> json) {
    final rawResult = json['result'];
    final rawError = json['error'];
    final errorMap = rawError is Map<Object?, Object?>
        ? Map<String, dynamic>.from(
            rawError.map((k, v) => MapEntry<String, dynamic>('$k', v)),
          )
        : null;
    final resultMap = rawResult is Map<Object?, Object?>
        ? Map<String, dynamic>.from(
            rawResult.map((k, v) => MapEntry<String, dynamic>('$k', v)),
          )
        : null;
    return BatchScanItemModel(
      imageIndex: _asInt(json['image_index']),
      status: BatchScanStatus.parse(json['status'] as String?),
      scanId: json['scan_id'] as String?,
      modelUsed: json['model_used'] as String?,
      result: resultMap == null ? null : AiScanResultModel.fromJson(resultMap),
      errorCode: errorMap?['code'] as String?,
      errorMessage: errorMap?['message'] as String?,
    );
  }

  final int imageIndex;
  final BatchScanStatus status;
  final String? scanId;
  final String? modelUsed;
  final AiScanResultModel? result;
  final String? errorCode;
  final String? errorMessage;
}

@immutable
class BatchScanResponseModel {
  const BatchScanResponseModel({
    required this.items,
    required this.dailyScansUsed,
    required this.dailyScansLimit,
  });

  factory BatchScanResponseModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List<Object?>
        ? rawItems
              .whereType<Map<Object?, Object?>>()
              .map(
                (entry) => BatchScanItemModel.fromJson(
                  Map<String, dynamic>.from(
                    entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <BatchScanItemModel>[];
    return BatchScanResponseModel(
      items: items,
      dailyScansUsed: _asInt(json['daily_scans_used']),
      dailyScansLimit: _asInt(json['daily_scans_limit']),
    );
  }

  final List<BatchScanItemModel> items;
  final int dailyScansUsed;
  final int dailyScansLimit;
}

@immutable
class BatchResultCard {
  const BatchResultCard({
    required this.key,
    required this.draft,
    required this.imageIndex,
    required this.status,
    required this.quantityG,
    required this.mealType,
    this.scanId,
    this.modelUsed,
    this.result,
    this.backendErrorMessage,
    this.saved = false,
    this.deleted = false,
    this.isRetrying = false,
  });

  final String key;
  final ScanImageDraft draft;
  final int imageIndex;
  final BatchScanStatus status;
  final String? scanId;
  final String? modelUsed;
  final AiScanResultModel? result;
  final String? backendErrorMessage;
  final bool saved;
  final bool deleted;
  final double quantityG;
  final MealType mealType;
  final bool isRetrying;

  bool get isReadyToSave =>
      !deleted &&
      !saved &&
      status == BatchScanStatus.success &&
      scanId != null &&
      scanId!.isNotEmpty &&
      result != null &&
      result!.hasValidNutrition;

  BatchResultCard copyWith({
    ScanImageDraft? draft,
    BatchScanStatus? status,
    Object? scanId = _unset,
    Object? modelUsed = _unset,
    Object? result = _unset,
    Object? backendErrorMessage = _unset,
    bool? saved,
    bool? deleted,
    double? quantityG,
    MealType? mealType,
    bool? isRetrying,
  }) {
    return BatchResultCard(
      key: key,
      draft: draft ?? this.draft,
      imageIndex: imageIndex,
      status: status ?? this.status,
      scanId: identical(scanId, _unset) ? this.scanId : scanId as String?,
      modelUsed: identical(modelUsed, _unset)
          ? this.modelUsed
          : modelUsed as String?,
      result: identical(result, _unset)
          ? this.result
          : result as AiScanResultModel?,
      backendErrorMessage: identical(backendErrorMessage, _unset)
          ? this.backendErrorMessage
          : backendErrorMessage as String?,
      saved: saved ?? this.saved,
      deleted: deleted ?? this.deleted,
      quantityG: quantityG ?? this.quantityG,
      mealType: mealType ?? this.mealType,
      isRetrying: isRetrying ?? this.isRetrying,
    );
  }
}

@immutable
class ConfirmScanPayload {
  const ConfirmScanPayload({
    required this.scanId,
    required this.quantityG,
    required this.mealType,
    required this.loggedAtIso,
    this.foodId,
    this.createLog = true,
  });

  final String scanId;
  final double quantityG;
  final MealType mealType;
  final String loggedAtIso;
  final String? foodId;
  final bool createLog;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'scan_id': scanId,
    'quantity_g': quantityG,
    'meal_type': mealType.wireValue,
    'logged_at': loggedAtIso,
    'create_log': createLog,
    if (foodId != null && foodId!.isNotEmpty) 'food_id': foodId,
  };
}

@immutable
class ConfirmScanResponseModel {
  const ConfirmScanResponseModel({
    required this.foodId,
    required this.message,
    this.foodLogId,
    this.loggedAtIso,
  });

  factory ConfirmScanResponseModel.fromJson(Map<String, dynamic> json) {
    return ConfirmScanResponseModel(
      foodId: (json['food_id'] as String?) ?? '',
      foodLogId: json['food_log_id'] as String?,
      loggedAtIso: json['logged_at'] as String?,
      message: (json['message'] as String?) ?? '',
    );
  }

  final String foodId;
  final String? foodLogId;
  final String? loggedAtIso;
  final String message;
}

@immutable
class SaveAllOutcome {
  const SaveAllOutcome({required this.savedCount, required this.failedCount});

  final int savedCount;
  final int failedCount;
}

@immutable
class ScannerState {
  const ScannerState({
    this.queue = const <ScanImageDraft>[],
    this.results = const <BatchResultCard>[],
    this.activeIndex = 0,
    this.isScanning = false,
    this.uploadProgress = 0,
    this.isSaving = false,
    this.screenError,
    this.pickerError,
    this.quotaExhaustedDetail,
    this.lastSavedCount = 0,
  });

  final List<ScanImageDraft> queue;
  final List<BatchResultCard> results;
  final int activeIndex;
  final bool isScanning;
  final double uploadProgress;
  final bool isSaving;
  final AppFailure? screenError;
  final ScanPickerErrorKind? pickerError;
  final AiQuotaExhaustedDetail? quotaExhaustedDetail;
  final int lastSavedCount;

  List<BatchResultCard> get visibleResults =>
      results.where((item) => !item.deleted).toList(growable: false);

  List<BatchResultCard> get pendingSave => visibleResults
      .where((item) => item.isReadyToSave)
      .toList(growable: false);

  bool get hasQuotaBlock =>
      quotaExhaustedDetail != null || screenError is AiQuotaExhaustedFailure;

  ScannerState copyWith({
    List<ScanImageDraft>? queue,
    List<BatchResultCard>? results,
    int? activeIndex,
    bool? isScanning,
    double? uploadProgress,
    bool? isSaving,
    Object? screenError = _unset,
    Object? pickerError = _unset,
    Object? quotaExhaustedDetail = _unset,
    int? lastSavedCount,
  }) {
    return ScannerState(
      queue: queue ?? this.queue,
      results: results ?? this.results,
      activeIndex: activeIndex ?? this.activeIndex,
      isScanning: isScanning ?? this.isScanning,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      isSaving: isSaving ?? this.isSaving,
      screenError: identical(screenError, _unset)
          ? this.screenError
          : screenError as AppFailure?,
      pickerError: identical(pickerError, _unset)
          ? this.pickerError
          : pickerError as ScanPickerErrorKind?,
      quotaExhaustedDetail: identical(quotaExhaustedDetail, _unset)
          ? this.quotaExhaustedDetail
          : quotaExhaustedDetail as AiQuotaExhaustedDetail?,
      lastSavedCount: lastSavedCount ?? this.lastSavedCount,
    );
  }
}

enum ScanPickerErrorKind {
  permissionDenied,
  fileTooLarge,
  unsupportedFormat,
  unknown,
}

class ScanPickerException implements Exception {
  const ScanPickerException(this.kind);

  final ScanPickerErrorKind kind;
}

const Object _unset = Object();

double _asDouble(Object? raw) => _asNullableDouble(raw) ?? 0;

double? _asNullableDouble(Object? raw) {
  if (raw is double) return raw.isFinite ? raw : null;
  if (raw is int) return raw.toDouble();
  if (raw is String) {
    final parsed = double.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed : null;
  }
  return null;
}

int _asInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) return num.tryParse(raw)?.round() ?? 0;
  return 0;
}

Map<String, double>? _asDoubleMap(Object? raw) {
  if (raw is! Map<Object?, Object?>) return null;
  final out = <String, double>{};
  for (final entry in raw.entries) {
    final val = _asNullableDouble(entry.value);
    if (val != null && val >= 0) {
      out['${entry.key}'] = val;
    }
  }
  return out.isEmpty ? null : out;
}
