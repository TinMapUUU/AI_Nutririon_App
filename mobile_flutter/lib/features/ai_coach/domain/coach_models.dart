import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';

/// Mirrors `backend/app/schemas/recommendation.py::CoachSessionContext`.
@immutable
class CoachSessionContextModel {
  const CoachSessionContextModel({
    this.includeTags = const <String>[],
    this.excludeTags = const <String>[],
    this.lastRecommendationIds = const <String>[],
    this.mealContext,
  });

  factory CoachSessionContextModel.fromJson(Map<String, dynamic> json) {
    return CoachSessionContextModel(
      includeTags: _asStringList(json['include_tags']),
      excludeTags: _asStringList(json['exclude_tags']),
      lastRecommendationIds: _asStringList(json['last_recommendation_ids']),
      mealContext: json['meal_context'] as String?,
    );
  }

  final List<String> includeTags;
  final List<String> excludeTags;
  final List<String> lastRecommendationIds;
  final String? mealContext;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'include_tags': includeTags,
    'exclude_tags': excludeTags,
    'last_recommendation_ids': lastRecommendationIds,
    if (mealContext != null) 'meal_context': mealContext,
  };
}

/// Mirrors `backend/app/schemas/recommendation.py::CoachAppliedConstraint`.
@immutable
class CoachAppliedConstraintModel {
  const CoachAppliedConstraintModel({required this.type, required this.label});

  factory CoachAppliedConstraintModel.fromJson(Map<String, dynamic> json) {
    return CoachAppliedConstraintModel(
      type: (json['type'] as String?) ?? 'temporary',
      label: (json['label'] as String?) ?? '',
    );
  }

  final String type;
  final String label;
}

/// Mirrors `backend/app/schemas/recommendation.py::CoachClientRecommendation`.
@immutable
class CoachRecommendationModel {
  const CoachRecommendationModel({
    required this.name,
    required this.reason,
    this.id,
    this.personalizedBecause = const <String>[],
  });

  factory CoachRecommendationModel.fromJson(Map<String, dynamic> json) {
    return CoachRecommendationModel(
      id: json['id'] as String?,
      name: (json['name'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      personalizedBecause: _asStringList(json['personalized_because']),
    );
  }

  final String? id;
  final String name;
  final String reason;
  final List<String> personalizedBecause;
}

@immutable
class CoachMessageModel {
  const CoachMessageModel({
    required this.id,
    required this.isUser,
    required this.content,
    required this.createdAt,
    this.requestId,
    this.quickReplies = const <String>[],
    this.recommendations = const <CoachRecommendationModel>[],
    this.appliedConstraints = const <CoachAppliedConstraintModel>[],
    this.confidence,
    this.disclaimerRequired = false,
  });

  factory CoachMessageModel.fromHistoryJson(Map<String, dynamic> json) {
    final metaRaw = json['metadata_json'];
    final meta = metaRaw is Map<Object?, Object?>
        ? Map<String, dynamic>.from(
            metaRaw.map((k, v) => MapEntry<String, dynamic>('$k', v)),
          )
        : const <String, dynamic>{};

    return CoachMessageModel(
      id: (json['id'] as String?) ?? '',
      requestId: json['request_id'] as String?,
      isUser: (json['role'] as String?) == 'user',
      content: (json['content'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now().toUtc(),
      quickReplies: _asStringList(meta['quick_replies']),
      confidence: meta['confidence'] as String?,
      disclaimerRequired: (meta['disclaimer_required'] as bool?) ?? false,
    );
  }

  final String id;
  final String? requestId;
  final bool isUser;
  final String content;
  final DateTime createdAt;
  final List<String> quickReplies;
  final List<CoachRecommendationModel> recommendations;
  final List<CoachAppliedConstraintModel> appliedConstraints;
  final String? confidence;
  final bool disclaimerRequired;
}

/// Mirrors `backend/app/schemas/recommendation.py::CoachChatResponse`.
@immutable
class CoachChatResponseModel {
  const CoachChatResponseModel({
    required this.answer,
    required this.session,
    this.recommendations = const <CoachRecommendationModel>[],
    this.appliedConstraints = const <CoachAppliedConstraintModel>[],
    this.quickReplies = const <String>[],
    this.confidence = 'low',
    this.disclaimerRequired = false,
  });

  factory CoachChatResponseModel.fromJson(Map<String, dynamic> json) {
    final sessionRaw = json['session'];
    final sessionMap = sessionRaw is Map<Object?, Object?>
        ? Map<String, dynamic>.from(
            sessionRaw.map((k, v) => MapEntry<String, dynamic>('$k', v)),
          )
        : const <String, dynamic>{};
    final recsRaw = json['recommendations'];
    final recs = recsRaw is List<Object?>
        ? recsRaw
              .whereType<Map<Object?, Object?>>()
              .map(
                (entry) => CoachRecommendationModel.fromJson(
                  Map<String, dynamic>.from(
                    entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <CoachRecommendationModel>[];
    final constraintsRaw = json['applied_constraints'];
    final constraints = constraintsRaw is List<Object?>
        ? constraintsRaw
              .whereType<Map<Object?, Object?>>()
              .map(
                (entry) => CoachAppliedConstraintModel.fromJson(
                  Map<String, dynamic>.from(
                    entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <CoachAppliedConstraintModel>[];

    return CoachChatResponseModel(
      answer: (json['answer'] as String?) ?? '',
      session: CoachSessionContextModel.fromJson(sessionMap),
      recommendations: recs,
      appliedConstraints: constraints,
      quickReplies: _asStringList(json['quick_replies']),
      confidence: (json['confidence'] as String?) ?? 'low',
      disclaimerRequired: (json['disclaimer_required'] as bool?) ?? false,
    );
  }

  final String answer;
  final CoachSessionContextModel session;
  final List<CoachRecommendationModel> recommendations;
  final List<CoachAppliedConstraintModel> appliedConstraints;
  final List<String> quickReplies;
  final String confidence;
  final bool disclaimerRequired;
}

@immutable
class CoachState {
  const CoachState({
    this.messages = const <CoachMessageModel>[],
    this.session = const CoachSessionContextModel(),
    this.isLoadingHistory = false,
    this.isSending = false,
    this.isPremiumLocked = false,
    this.errorFailure,
    this.retryAfterSeconds,
  });

  final List<CoachMessageModel> messages;
  final CoachSessionContextModel session;
  final bool isLoadingHistory;
  final bool isSending;
  final bool isPremiumLocked;
  final AppFailure? errorFailure;
  final int? retryAfterSeconds;

  CoachState copyWith({
    List<CoachMessageModel>? messages,
    CoachSessionContextModel? session,
    bool? isLoadingHistory,
    bool? isSending,
    bool? isPremiumLocked,
    Object? errorFailure = _unset,
    Object? retryAfterSeconds = _unset,
  }) {
    return CoachState(
      messages: messages ?? this.messages,
      session: session ?? this.session,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSending: isSending ?? this.isSending,
      isPremiumLocked: isPremiumLocked ?? this.isPremiumLocked,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
      retryAfterSeconds: identical(retryAfterSeconds, _unset)
          ? this.retryAfterSeconds
          : retryAfterSeconds as int?,
    );
  }
}

const Object _unset = Object();

List<String> _asStringList(Object? raw) {
  if (raw is! List<Object?>) return const <String>[];
  return raw.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
}
