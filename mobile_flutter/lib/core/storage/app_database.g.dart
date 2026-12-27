// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedDailySummariesTable extends CachedDailySummaries
    with TableInfo<$CachedDailySummariesTable, CachedDailySummary> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedDailySummariesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateIsoMeta = const VerificationMeta(
    'dateIso',
  );
  @override
  late final GeneratedColumn<String> dateIso = GeneratedColumn<String>(
    'date_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    dateIso,
    payloadJson,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_daily_summaries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedDailySummary> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('date_iso')) {
      context.handle(
        _dateIsoMeta,
        dateIso.isAcceptableOrUnknown(data['date_iso']!, _dateIsoMeta),
      );
    } else if (isInserting) {
      context.missing(_dateIsoMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, dateIso};
  @override
  CachedDailySummary map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedDailySummary(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      dateIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_iso'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $CachedDailySummariesTable createAlias(String alias) {
    return $CachedDailySummariesTable(attachedDatabase, alias);
  }
}

class CachedDailySummary extends DataClass
    implements Insertable<CachedDailySummary> {
  final String userId;
  final String dateIso;
  final String payloadJson;
  final DateTime fetchedAt;
  const CachedDailySummary({
    required this.userId,
    required this.dateIso,
    required this.payloadJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['date_iso'] = Variable<String>(dateIso);
    map['payload_json'] = Variable<String>(payloadJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  CachedDailySummariesCompanion toCompanion(bool nullToAbsent) {
    return CachedDailySummariesCompanion(
      userId: Value(userId),
      dateIso: Value(dateIso),
      payloadJson: Value(payloadJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory CachedDailySummary.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedDailySummary(
      userId: serializer.fromJson<String>(json['userId']),
      dateIso: serializer.fromJson<String>(json['dateIso']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'dateIso': serializer.toJson<String>(dateIso),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  CachedDailySummary copyWith({
    String? userId,
    String? dateIso,
    String? payloadJson,
    DateTime? fetchedAt,
  }) => CachedDailySummary(
    userId: userId ?? this.userId,
    dateIso: dateIso ?? this.dateIso,
    payloadJson: payloadJson ?? this.payloadJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  CachedDailySummary copyWithCompanion(CachedDailySummariesCompanion data) {
    return CachedDailySummary(
      userId: data.userId.present ? data.userId.value : this.userId,
      dateIso: data.dateIso.present ? data.dateIso.value : this.dateIso,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedDailySummary(')
          ..write('userId: $userId, ')
          ..write('dateIso: $dateIso, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, dateIso, payloadJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedDailySummary &&
          other.userId == this.userId &&
          other.dateIso == this.dateIso &&
          other.payloadJson == this.payloadJson &&
          other.fetchedAt == this.fetchedAt);
}

class CachedDailySummariesCompanion
    extends UpdateCompanion<CachedDailySummary> {
  final Value<String> userId;
  final Value<String> dateIso;
  final Value<String> payloadJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const CachedDailySummariesCompanion({
    this.userId = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedDailySummariesCompanion.insert({
    required String userId,
    required String dateIso,
    required String payloadJson,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       dateIso = Value(dateIso),
       payloadJson = Value(payloadJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<CachedDailySummary> custom({
    Expression<String>? userId,
    Expression<String>? dateIso,
    Expression<String>? payloadJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (dateIso != null) 'date_iso': dateIso,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedDailySummariesCompanion copyWith({
    Value<String>? userId,
    Value<String>? dateIso,
    Value<String>? payloadJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return CachedDailySummariesCompanion(
      userId: userId ?? this.userId,
      dateIso: dateIso ?? this.dateIso,
      payloadJson: payloadJson ?? this.payloadJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (dateIso.present) {
      map['date_iso'] = Variable<String>(dateIso.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedDailySummariesCompanion(')
          ..write('userId: $userId, ')
          ..write('dateIso: $dateIso, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfflineFoodLogQueueTable extends OfflineFoodLogQueue
    with TableInfo<$OfflineFoodLogQueueTable, OfflineFoodLogQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfflineFoodLogQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientRequestIdMeta = const VerificationMeta(
    'clientRequestId',
  );
  @override
  late final GeneratedColumn<String> clientRequestId = GeneratedColumn<String>(
    'client_request_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opTypeMeta = const VerificationMeta('opType');
  @override
  late final GeneratedColumn<String> opType = GeneratedColumn<String>(
    'op_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetLogIdMeta = const VerificationMeta(
    'targetLogId',
  );
  @override
  late final GeneratedColumn<String> targetLogId = GeneratedColumn<String>(
    'target_log_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientRequestId,
    userId,
    payloadJson,
    opType,
    targetLogId,
    status,
    retryCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_food_log_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineFoodLogQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_request_id')) {
      context.handle(
        _clientRequestIdMeta,
        clientRequestId.isAcceptableOrUnknown(
          data['client_request_id']!,
          _clientRequestIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientRequestIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('op_type')) {
      context.handle(
        _opTypeMeta,
        opType.isAcceptableOrUnknown(data['op_type']!, _opTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_opTypeMeta);
    }
    if (data.containsKey('target_log_id')) {
      context.handle(
        _targetLogIdMeta,
        targetLogId.isAcceptableOrUnknown(
          data['target_log_id']!,
          _targetLogIdMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientRequestId};
  @override
  OfflineFoodLogQueueData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineFoodLogQueueData(
      clientRequestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_request_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      opType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_type'],
      )!,
      targetLogId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_log_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OfflineFoodLogQueueTable createAlias(String alias) {
    return $OfflineFoodLogQueueTable(attachedDatabase, alias);
  }
}

class OfflineFoodLogQueueData extends DataClass
    implements Insertable<OfflineFoodLogQueueData> {
  final String clientRequestId;
  final String userId;
  final String payloadJson;
  final String opType;
  final String? targetLogId;
  final String status;
  final int retryCount;
  final DateTime createdAt;
  const OfflineFoodLogQueueData({
    required this.clientRequestId,
    required this.userId,
    required this.payloadJson,
    required this.opType,
    this.targetLogId,
    required this.status,
    required this.retryCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_request_id'] = Variable<String>(clientRequestId);
    map['user_id'] = Variable<String>(userId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['op_type'] = Variable<String>(opType);
    if (!nullToAbsent || targetLogId != null) {
      map['target_log_id'] = Variable<String>(targetLogId);
    }
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OfflineFoodLogQueueCompanion toCompanion(bool nullToAbsent) {
    return OfflineFoodLogQueueCompanion(
      clientRequestId: Value(clientRequestId),
      userId: Value(userId),
      payloadJson: Value(payloadJson),
      opType: Value(opType),
      targetLogId: targetLogId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetLogId),
      status: Value(status),
      retryCount: Value(retryCount),
      createdAt: Value(createdAt),
    );
  }

  factory OfflineFoodLogQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineFoodLogQueueData(
      clientRequestId: serializer.fromJson<String>(json['clientRequestId']),
      userId: serializer.fromJson<String>(json['userId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      opType: serializer.fromJson<String>(json['opType']),
      targetLogId: serializer.fromJson<String?>(json['targetLogId']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientRequestId': serializer.toJson<String>(clientRequestId),
      'userId': serializer.toJson<String>(userId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'opType': serializer.toJson<String>(opType),
      'targetLogId': serializer.toJson<String?>(targetLogId),
      'status': serializer.toJson<String>(status),
      'retryCount': serializer.toJson<int>(retryCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OfflineFoodLogQueueData copyWith({
    String? clientRequestId,
    String? userId,
    String? payloadJson,
    String? opType,
    Value<String?> targetLogId = const Value.absent(),
    String? status,
    int? retryCount,
    DateTime? createdAt,
  }) => OfflineFoodLogQueueData(
    clientRequestId: clientRequestId ?? this.clientRequestId,
    userId: userId ?? this.userId,
    payloadJson: payloadJson ?? this.payloadJson,
    opType: opType ?? this.opType,
    targetLogId: targetLogId.present ? targetLogId.value : this.targetLogId,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    createdAt: createdAt ?? this.createdAt,
  );
  OfflineFoodLogQueueData copyWithCompanion(OfflineFoodLogQueueCompanion data) {
    return OfflineFoodLogQueueData(
      clientRequestId: data.clientRequestId.present
          ? data.clientRequestId.value
          : this.clientRequestId,
      userId: data.userId.present ? data.userId.value : this.userId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      opType: data.opType.present ? data.opType.value : this.opType,
      targetLogId: data.targetLogId.present
          ? data.targetLogId.value
          : this.targetLogId,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineFoodLogQueueData(')
          ..write('clientRequestId: $clientRequestId, ')
          ..write('userId: $userId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('opType: $opType, ')
          ..write('targetLogId: $targetLogId, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientRequestId,
    userId,
    payloadJson,
    opType,
    targetLogId,
    status,
    retryCount,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineFoodLogQueueData &&
          other.clientRequestId == this.clientRequestId &&
          other.userId == this.userId &&
          other.payloadJson == this.payloadJson &&
          other.opType == this.opType &&
          other.targetLogId == this.targetLogId &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.createdAt == this.createdAt);
}

class OfflineFoodLogQueueCompanion
    extends UpdateCompanion<OfflineFoodLogQueueData> {
  final Value<String> clientRequestId;
  final Value<String> userId;
  final Value<String> payloadJson;
  final Value<String> opType;
  final Value<String?> targetLogId;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const OfflineFoodLogQueueCompanion({
    this.clientRequestId = const Value.absent(),
    this.userId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.opType = const Value.absent(),
    this.targetLogId = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfflineFoodLogQueueCompanion.insert({
    required String clientRequestId,
    required String userId,
    required String payloadJson,
    required String opType,
    this.targetLogId = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : clientRequestId = Value(clientRequestId),
       userId = Value(userId),
       payloadJson = Value(payloadJson),
       opType = Value(opType),
       createdAt = Value(createdAt);
  static Insertable<OfflineFoodLogQueueData> custom({
    Expression<String>? clientRequestId,
    Expression<String>? userId,
    Expression<String>? payloadJson,
    Expression<String>? opType,
    Expression<String>? targetLogId,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientRequestId != null) 'client_request_id': clientRequestId,
      if (userId != null) 'user_id': userId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (opType != null) 'op_type': opType,
      if (targetLogId != null) 'target_log_id': targetLogId,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfflineFoodLogQueueCompanion copyWith({
    Value<String>? clientRequestId,
    Value<String>? userId,
    Value<String>? payloadJson,
    Value<String>? opType,
    Value<String?>? targetLogId,
    Value<String>? status,
    Value<int>? retryCount,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return OfflineFoodLogQueueCompanion(
      clientRequestId: clientRequestId ?? this.clientRequestId,
      userId: userId ?? this.userId,
      payloadJson: payloadJson ?? this.payloadJson,
      opType: opType ?? this.opType,
      targetLogId: targetLogId ?? this.targetLogId,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientRequestId.present) {
      map['client_request_id'] = Variable<String>(clientRequestId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (opType.present) {
      map['op_type'] = Variable<String>(opType.value);
    }
    if (targetLogId.present) {
      map['target_log_id'] = Variable<String>(targetLogId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineFoodLogQueueCompanion(')
          ..write('clientRequestId: $clientRequestId, ')
          ..write('userId: $userId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('opType: $opType, ')
          ..write('targetLogId: $targetLogId, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfflineWaterLogQueueTable extends OfflineWaterLogQueue
    with TableInfo<$OfflineWaterLogQueueTable, OfflineWaterLogQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfflineWaterLogQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientRequestIdMeta = const VerificationMeta(
    'clientRequestId',
  );
  @override
  late final GeneratedColumn<String> clientRequestId = GeneratedColumn<String>(
    'client_request_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMlMeta = const VerificationMeta(
    'amountMl',
  );
  @override
  late final GeneratedColumn<int> amountMl = GeneratedColumn<int>(
    'amount_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientRequestId,
    userId,
    amountMl,
    loggedAt,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_water_log_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineWaterLogQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_request_id')) {
      context.handle(
        _clientRequestIdMeta,
        clientRequestId.isAcceptableOrUnknown(
          data['client_request_id']!,
          _clientRequestIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientRequestIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('amount_ml')) {
      context.handle(
        _amountMlMeta,
        amountMl.isAcceptableOrUnknown(data['amount_ml']!, _amountMlMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMlMeta);
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientRequestId};
  @override
  OfflineWaterLogQueueData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineWaterLogQueueData(
      clientRequestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_request_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      amountMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_ml'],
      )!,
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OfflineWaterLogQueueTable createAlias(String alias) {
    return $OfflineWaterLogQueueTable(attachedDatabase, alias);
  }
}

class OfflineWaterLogQueueData extends DataClass
    implements Insertable<OfflineWaterLogQueueData> {
  final String clientRequestId;
  final String userId;
  final int amountMl;
  final DateTime loggedAt;
  final String status;
  final DateTime createdAt;
  const OfflineWaterLogQueueData({
    required this.clientRequestId,
    required this.userId,
    required this.amountMl,
    required this.loggedAt,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_request_id'] = Variable<String>(clientRequestId);
    map['user_id'] = Variable<String>(userId);
    map['amount_ml'] = Variable<int>(amountMl);
    map['logged_at'] = Variable<DateTime>(loggedAt);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OfflineWaterLogQueueCompanion toCompanion(bool nullToAbsent) {
    return OfflineWaterLogQueueCompanion(
      clientRequestId: Value(clientRequestId),
      userId: Value(userId),
      amountMl: Value(amountMl),
      loggedAt: Value(loggedAt),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory OfflineWaterLogQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineWaterLogQueueData(
      clientRequestId: serializer.fromJson<String>(json['clientRequestId']),
      userId: serializer.fromJson<String>(json['userId']),
      amountMl: serializer.fromJson<int>(json['amountMl']),
      loggedAt: serializer.fromJson<DateTime>(json['loggedAt']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientRequestId': serializer.toJson<String>(clientRequestId),
      'userId': serializer.toJson<String>(userId),
      'amountMl': serializer.toJson<int>(amountMl),
      'loggedAt': serializer.toJson<DateTime>(loggedAt),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OfflineWaterLogQueueData copyWith({
    String? clientRequestId,
    String? userId,
    int? amountMl,
    DateTime? loggedAt,
    String? status,
    DateTime? createdAt,
  }) => OfflineWaterLogQueueData(
    clientRequestId: clientRequestId ?? this.clientRequestId,
    userId: userId ?? this.userId,
    amountMl: amountMl ?? this.amountMl,
    loggedAt: loggedAt ?? this.loggedAt,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  OfflineWaterLogQueueData copyWithCompanion(
    OfflineWaterLogQueueCompanion data,
  ) {
    return OfflineWaterLogQueueData(
      clientRequestId: data.clientRequestId.present
          ? data.clientRequestId.value
          : this.clientRequestId,
      userId: data.userId.present ? data.userId.value : this.userId,
      amountMl: data.amountMl.present ? data.amountMl.value : this.amountMl,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineWaterLogQueueData(')
          ..write('clientRequestId: $clientRequestId, ')
          ..write('userId: $userId, ')
          ..write('amountMl: $amountMl, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientRequestId,
    userId,
    amountMl,
    loggedAt,
    status,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineWaterLogQueueData &&
          other.clientRequestId == this.clientRequestId &&
          other.userId == this.userId &&
          other.amountMl == this.amountMl &&
          other.loggedAt == this.loggedAt &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class OfflineWaterLogQueueCompanion
    extends UpdateCompanion<OfflineWaterLogQueueData> {
  final Value<String> clientRequestId;
  final Value<String> userId;
  final Value<int> amountMl;
  final Value<DateTime> loggedAt;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const OfflineWaterLogQueueCompanion({
    this.clientRequestId = const Value.absent(),
    this.userId = const Value.absent(),
    this.amountMl = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfflineWaterLogQueueCompanion.insert({
    required String clientRequestId,
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    this.status = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : clientRequestId = Value(clientRequestId),
       userId = Value(userId),
       amountMl = Value(amountMl),
       loggedAt = Value(loggedAt),
       createdAt = Value(createdAt);
  static Insertable<OfflineWaterLogQueueData> custom({
    Expression<String>? clientRequestId,
    Expression<String>? userId,
    Expression<int>? amountMl,
    Expression<DateTime>? loggedAt,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientRequestId != null) 'client_request_id': clientRequestId,
      if (userId != null) 'user_id': userId,
      if (amountMl != null) 'amount_ml': amountMl,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfflineWaterLogQueueCompanion copyWith({
    Value<String>? clientRequestId,
    Value<String>? userId,
    Value<int>? amountMl,
    Value<DateTime>? loggedAt,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return OfflineWaterLogQueueCompanion(
      clientRequestId: clientRequestId ?? this.clientRequestId,
      userId: userId ?? this.userId,
      amountMl: amountMl ?? this.amountMl,
      loggedAt: loggedAt ?? this.loggedAt,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientRequestId.present) {
      map['client_request_id'] = Variable<String>(clientRequestId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (amountMl.present) {
      map['amount_ml'] = Variable<int>(amountMl.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineWaterLogQueueCompanion(')
          ..write('clientRequestId: $clientRequestId, ')
          ..write('userId: $userId, ')
          ..write('amountMl: $amountMl, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFoodSearchTable extends CachedFoodSearch
    with TableInfo<$CachedFoodSearchTable, CachedFoodSearchData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFoodSearchTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _queryNormMeta = const VerificationMeta(
    'queryNorm',
  );
  @override
  late final GeneratedColumn<String> queryNorm = GeneratedColumn<String>(
    'query_norm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultsJsonMeta = const VerificationMeta(
    'resultsJson',
  );
  @override
  late final GeneratedColumn<String> resultsJson = GeneratedColumn<String>(
    'results_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    queryNorm,
    lang,
    resultsJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_food_search';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFoodSearchData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('query_norm')) {
      context.handle(
        _queryNormMeta,
        queryNorm.isAcceptableOrUnknown(data['query_norm']!, _queryNormMeta),
      );
    } else if (isInserting) {
      context.missing(_queryNormMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    } else if (isInserting) {
      context.missing(_langMeta);
    }
    if (data.containsKey('results_json')) {
      context.handle(
        _resultsJsonMeta,
        resultsJson.isAcceptableOrUnknown(
          data['results_json']!,
          _resultsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultsJsonMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {queryNorm, lang};
  @override
  CachedFoodSearchData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFoodSearchData(
      queryNorm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query_norm'],
      )!,
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      )!,
      resultsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}results_json'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedFoodSearchTable createAlias(String alias) {
    return $CachedFoodSearchTable(attachedDatabase, alias);
  }
}

class CachedFoodSearchData extends DataClass
    implements Insertable<CachedFoodSearchData> {
  final String queryNorm;
  final String lang;
  final String resultsJson;
  final DateTime cachedAt;
  const CachedFoodSearchData({
    required this.queryNorm,
    required this.lang,
    required this.resultsJson,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['query_norm'] = Variable<String>(queryNorm);
    map['lang'] = Variable<String>(lang);
    map['results_json'] = Variable<String>(resultsJson);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedFoodSearchCompanion toCompanion(bool nullToAbsent) {
    return CachedFoodSearchCompanion(
      queryNorm: Value(queryNorm),
      lang: Value(lang),
      resultsJson: Value(resultsJson),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedFoodSearchData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFoodSearchData(
      queryNorm: serializer.fromJson<String>(json['queryNorm']),
      lang: serializer.fromJson<String>(json['lang']),
      resultsJson: serializer.fromJson<String>(json['resultsJson']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'queryNorm': serializer.toJson<String>(queryNorm),
      'lang': serializer.toJson<String>(lang),
      'resultsJson': serializer.toJson<String>(resultsJson),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedFoodSearchData copyWith({
    String? queryNorm,
    String? lang,
    String? resultsJson,
    DateTime? cachedAt,
  }) => CachedFoodSearchData(
    queryNorm: queryNorm ?? this.queryNorm,
    lang: lang ?? this.lang,
    resultsJson: resultsJson ?? this.resultsJson,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedFoodSearchData copyWithCompanion(CachedFoodSearchCompanion data) {
    return CachedFoodSearchData(
      queryNorm: data.queryNorm.present ? data.queryNorm.value : this.queryNorm,
      lang: data.lang.present ? data.lang.value : this.lang,
      resultsJson: data.resultsJson.present
          ? data.resultsJson.value
          : this.resultsJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFoodSearchData(')
          ..write('queryNorm: $queryNorm, ')
          ..write('lang: $lang, ')
          ..write('resultsJson: $resultsJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(queryNorm, lang, resultsJson, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFoodSearchData &&
          other.queryNorm == this.queryNorm &&
          other.lang == this.lang &&
          other.resultsJson == this.resultsJson &&
          other.cachedAt == this.cachedAt);
}

class CachedFoodSearchCompanion extends UpdateCompanion<CachedFoodSearchData> {
  final Value<String> queryNorm;
  final Value<String> lang;
  final Value<String> resultsJson;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedFoodSearchCompanion({
    this.queryNorm = const Value.absent(),
    this.lang = const Value.absent(),
    this.resultsJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFoodSearchCompanion.insert({
    required String queryNorm,
    required String lang,
    required String resultsJson,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : queryNorm = Value(queryNorm),
       lang = Value(lang),
       resultsJson = Value(resultsJson),
       cachedAt = Value(cachedAt);
  static Insertable<CachedFoodSearchData> custom({
    Expression<String>? queryNorm,
    Expression<String>? lang,
    Expression<String>? resultsJson,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (queryNorm != null) 'query_norm': queryNorm,
      if (lang != null) 'lang': lang,
      if (resultsJson != null) 'results_json': resultsJson,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFoodSearchCompanion copyWith({
    Value<String>? queryNorm,
    Value<String>? lang,
    Value<String>? resultsJson,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedFoodSearchCompanion(
      queryNorm: queryNorm ?? this.queryNorm,
      lang: lang ?? this.lang,
      resultsJson: resultsJson ?? this.resultsJson,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (queryNorm.present) {
      map['query_norm'] = Variable<String>(queryNorm.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (resultsJson.present) {
      map['results_json'] = Variable<String>(resultsJson.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFoodSearchCompanion(')
          ..write('queryNorm: $queryNorm, ')
          ..write('lang: $lang, ')
          ..write('resultsJson: $resultsJson, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecipeLibraryPrefsTable extends RecipeLibraryPrefs
    with TableInfo<$RecipeLibraryPrefsTable, RecipeLibraryPref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecipeLibraryPrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _collectionsJsonMeta = const VerificationMeta(
    'collectionsJson',
  );
  @override
  late final GeneratedColumn<String> collectionsJson = GeneratedColumn<String>(
    'collections_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, collectionsJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recipe_library_prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecipeLibraryPref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('collections_json')) {
      context.handle(
        _collectionsJsonMeta,
        collectionsJson.isAcceptableOrUnknown(
          data['collections_json']!,
          _collectionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  RecipeLibraryPref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecipeLibraryPref(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      collectionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collections_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RecipeLibraryPrefsTable createAlias(String alias) {
    return $RecipeLibraryPrefsTable(attachedDatabase, alias);
  }
}

class RecipeLibraryPref extends DataClass
    implements Insertable<RecipeLibraryPref> {
  final String userId;
  final String collectionsJson;
  final DateTime updatedAt;
  const RecipeLibraryPref({
    required this.userId,
    required this.collectionsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['collections_json'] = Variable<String>(collectionsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  RecipeLibraryPrefsCompanion toCompanion(bool nullToAbsent) {
    return RecipeLibraryPrefsCompanion(
      userId: Value(userId),
      collectionsJson: Value(collectionsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory RecipeLibraryPref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecipeLibraryPref(
      userId: serializer.fromJson<String>(json['userId']),
      collectionsJson: serializer.fromJson<String>(json['collectionsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'collectionsJson': serializer.toJson<String>(collectionsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  RecipeLibraryPref copyWith({
    String? userId,
    String? collectionsJson,
    DateTime? updatedAt,
  }) => RecipeLibraryPref(
    userId: userId ?? this.userId,
    collectionsJson: collectionsJson ?? this.collectionsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  RecipeLibraryPref copyWithCompanion(RecipeLibraryPrefsCompanion data) {
    return RecipeLibraryPref(
      userId: data.userId.present ? data.userId.value : this.userId,
      collectionsJson: data.collectionsJson.present
          ? data.collectionsJson.value
          : this.collectionsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecipeLibraryPref(')
          ..write('userId: $userId, ')
          ..write('collectionsJson: $collectionsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, collectionsJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeLibraryPref &&
          other.userId == this.userId &&
          other.collectionsJson == this.collectionsJson &&
          other.updatedAt == this.updatedAt);
}

class RecipeLibraryPrefsCompanion extends UpdateCompanion<RecipeLibraryPref> {
  final Value<String> userId;
  final Value<String> collectionsJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const RecipeLibraryPrefsCompanion({
    this.userId = const Value.absent(),
    this.collectionsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecipeLibraryPrefsCompanion.insert({
    required String userId,
    required String collectionsJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       collectionsJson = Value(collectionsJson),
       updatedAt = Value(updatedAt);
  static Insertable<RecipeLibraryPref> custom({
    Expression<String>? userId,
    Expression<String>? collectionsJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (collectionsJson != null) 'collections_json': collectionsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecipeLibraryPrefsCompanion copyWith({
    Value<String>? userId,
    Value<String>? collectionsJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return RecipeLibraryPrefsCompanion(
      userId: userId ?? this.userId,
      collectionsJson: collectionsJson ?? this.collectionsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (collectionsJson.present) {
      map['collections_json'] = Variable<String>(collectionsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecipeLibraryPrefsCompanion(')
          ..write('userId: $userId, ')
          ..write('collectionsJson: $collectionsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KvMetaTable extends KvMeta with TableInfo<$KvMetaTable, KvMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KvMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kv_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<KvMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  KvMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KvMetaData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $KvMetaTable createAlias(String alias) {
    return $KvMetaTable(attachedDatabase, alias);
  }
}

class KvMetaData extends DataClass implements Insertable<KvMetaData> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const KvMetaData({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  KvMetaCompanion toCompanion(bool nullToAbsent) {
    return KvMetaCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory KvMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KvMetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  KvMetaData copyWith({String? key, String? value, DateTime? updatedAt}) =>
      KvMetaData(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  KvMetaData copyWithCompanion(KvMetaCompanion data) {
    return KvMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KvMetaData(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KvMetaData &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class KvMetaCompanion extends UpdateCompanion<KvMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const KvMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KvMetaCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<KvMetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KvMetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return KvMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KvMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedDailySummariesTable cachedDailySummaries =
      $CachedDailySummariesTable(this);
  late final $OfflineFoodLogQueueTable offlineFoodLogQueue =
      $OfflineFoodLogQueueTable(this);
  late final $OfflineWaterLogQueueTable offlineWaterLogQueue =
      $OfflineWaterLogQueueTable(this);
  late final $CachedFoodSearchTable cachedFoodSearch = $CachedFoodSearchTable(
    this,
  );
  late final $RecipeLibraryPrefsTable recipeLibraryPrefs =
      $RecipeLibraryPrefsTable(this);
  late final $KvMetaTable kvMeta = $KvMetaTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedDailySummaries,
    offlineFoodLogQueue,
    offlineWaterLogQueue,
    cachedFoodSearch,
    recipeLibraryPrefs,
    kvMeta,
  ];
}

typedef $$CachedDailySummariesTableCreateCompanionBuilder =
    CachedDailySummariesCompanion Function({
      required String userId,
      required String dateIso,
      required String payloadJson,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$CachedDailySummariesTableUpdateCompanionBuilder =
    CachedDailySummariesCompanion Function({
      Value<String> userId,
      Value<String> dateIso,
      Value<String> payloadJson,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$CachedDailySummariesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedDailySummariesTable> {
  $$CachedDailySummariesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateIso => $composableBuilder(
    column: $table.dateIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedDailySummariesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedDailySummariesTable> {
  $$CachedDailySummariesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateIso => $composableBuilder(
    column: $table.dateIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedDailySummariesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedDailySummariesTable> {
  $$CachedDailySummariesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$CachedDailySummariesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedDailySummariesTable,
          CachedDailySummary,
          $$CachedDailySummariesTableFilterComposer,
          $$CachedDailySummariesTableOrderingComposer,
          $$CachedDailySummariesTableAnnotationComposer,
          $$CachedDailySummariesTableCreateCompanionBuilder,
          $$CachedDailySummariesTableUpdateCompanionBuilder,
          (
            CachedDailySummary,
            BaseReferences<
              _$AppDatabase,
              $CachedDailySummariesTable,
              CachedDailySummary
            >,
          ),
          CachedDailySummary,
          PrefetchHooks Function()
        > {
  $$CachedDailySummariesTableTableManager(
    _$AppDatabase db,
    $CachedDailySummariesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedDailySummariesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedDailySummariesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedDailySummariesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> dateIso = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedDailySummariesCompanion(
                userId: userId,
                dateIso: dateIso,
                payloadJson: payloadJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String dateIso,
                required String payloadJson,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedDailySummariesCompanion.insert(
                userId: userId,
                dateIso: dateIso,
                payloadJson: payloadJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedDailySummariesTable, CachedDailySummary>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedDailySummariesTable,
                    CachedDailySummary
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedDailySummariesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedDailySummariesTable,
      CachedDailySummary,
      $$CachedDailySummariesTableFilterComposer,
      $$CachedDailySummariesTableOrderingComposer,
      $$CachedDailySummariesTableAnnotationComposer,
      $$CachedDailySummariesTableCreateCompanionBuilder,
      $$CachedDailySummariesTableUpdateCompanionBuilder,
      (
        CachedDailySummary,
        BaseReferences<
          _$AppDatabase,
          $CachedDailySummariesTable,
          CachedDailySummary
        >,
      ),
      CachedDailySummary,
      PrefetchHooks Function()
    >;
typedef $$OfflineFoodLogQueueTableCreateCompanionBuilder =
    OfflineFoodLogQueueCompanion Function({
      required String clientRequestId,
      required String userId,
      required String payloadJson,
      required String opType,
      Value<String?> targetLogId,
      Value<String> status,
      Value<int> retryCount,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$OfflineFoodLogQueueTableUpdateCompanionBuilder =
    OfflineFoodLogQueueCompanion Function({
      Value<String> clientRequestId,
      Value<String> userId,
      Value<String> payloadJson,
      Value<String> opType,
      Value<String?> targetLogId,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$OfflineFoodLogQueueTableFilterComposer
    extends Composer<_$AppDatabase, $OfflineFoodLogQueueTable> {
  $$OfflineFoodLogQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLogId => $composableBuilder(
    column: $table.targetLogId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OfflineFoodLogQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $OfflineFoodLogQueueTable> {
  $$OfflineFoodLogQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLogId => $composableBuilder(
    column: $table.targetLogId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OfflineFoodLogQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $OfflineFoodLogQueueTable> {
  $$OfflineFoodLogQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => column);

  GeneratedColumn<String> get targetLogId => $composableBuilder(
    column: $table.targetLogId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OfflineFoodLogQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OfflineFoodLogQueueTable,
          OfflineFoodLogQueueData,
          $$OfflineFoodLogQueueTableFilterComposer,
          $$OfflineFoodLogQueueTableOrderingComposer,
          $$OfflineFoodLogQueueTableAnnotationComposer,
          $$OfflineFoodLogQueueTableCreateCompanionBuilder,
          $$OfflineFoodLogQueueTableUpdateCompanionBuilder,
          (
            OfflineFoodLogQueueData,
            BaseReferences<
              _$AppDatabase,
              $OfflineFoodLogQueueTable,
              OfflineFoodLogQueueData
            >,
          ),
          OfflineFoodLogQueueData,
          PrefetchHooks Function()
        > {
  $$OfflineFoodLogQueueTableTableManager(
    _$AppDatabase db,
    $OfflineFoodLogQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfflineFoodLogQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfflineFoodLogQueueTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OfflineFoodLogQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientRequestId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> opType = const Value.absent(),
                Value<String?> targetLogId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineFoodLogQueueCompanion(
                clientRequestId: clientRequestId,
                userId: userId,
                payloadJson: payloadJson,
                opType: opType,
                targetLogId: targetLogId,
                status: status,
                retryCount: retryCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientRequestId,
                required String userId,
                required String payloadJson,
                required String opType,
                Value<String?> targetLogId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => OfflineFoodLogQueueCompanion.insert(
                clientRequestId: clientRequestId,
                userId: userId,
                payloadJson: payloadJson,
                opType: opType,
                targetLogId: targetLogId,
                status: status,
                retryCount: retryCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OfflineFoodLogQueueTable,
                    OfflineFoodLogQueueData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OfflineFoodLogQueueTable,
                    OfflineFoodLogQueueData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OfflineFoodLogQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OfflineFoodLogQueueTable,
      OfflineFoodLogQueueData,
      $$OfflineFoodLogQueueTableFilterComposer,
      $$OfflineFoodLogQueueTableOrderingComposer,
      $$OfflineFoodLogQueueTableAnnotationComposer,
      $$OfflineFoodLogQueueTableCreateCompanionBuilder,
      $$OfflineFoodLogQueueTableUpdateCompanionBuilder,
      (
        OfflineFoodLogQueueData,
        BaseReferences<
          _$AppDatabase,
          $OfflineFoodLogQueueTable,
          OfflineFoodLogQueueData
        >,
      ),
      OfflineFoodLogQueueData,
      PrefetchHooks Function()
    >;
typedef $$OfflineWaterLogQueueTableCreateCompanionBuilder =
    OfflineWaterLogQueueCompanion Function({
      required String clientRequestId,
      required String userId,
      required int amountMl,
      required DateTime loggedAt,
      Value<String> status,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$OfflineWaterLogQueueTableUpdateCompanionBuilder =
    OfflineWaterLogQueueCompanion Function({
      Value<String> clientRequestId,
      Value<String> userId,
      Value<int> amountMl,
      Value<DateTime> loggedAt,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$OfflineWaterLogQueueTableFilterComposer
    extends Composer<_$AppDatabase, $OfflineWaterLogQueueTable> {
  $$OfflineWaterLogQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMl => $composableBuilder(
    column: $table.amountMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OfflineWaterLogQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $OfflineWaterLogQueueTable> {
  $$OfflineWaterLogQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMl => $composableBuilder(
    column: $table.amountMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OfflineWaterLogQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $OfflineWaterLogQueueTable> {
  $$OfflineWaterLogQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientRequestId => $composableBuilder(
    column: $table.clientRequestId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get amountMl =>
      $composableBuilder(column: $table.amountMl, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OfflineWaterLogQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OfflineWaterLogQueueTable,
          OfflineWaterLogQueueData,
          $$OfflineWaterLogQueueTableFilterComposer,
          $$OfflineWaterLogQueueTableOrderingComposer,
          $$OfflineWaterLogQueueTableAnnotationComposer,
          $$OfflineWaterLogQueueTableCreateCompanionBuilder,
          $$OfflineWaterLogQueueTableUpdateCompanionBuilder,
          (
            OfflineWaterLogQueueData,
            BaseReferences<
              _$AppDatabase,
              $OfflineWaterLogQueueTable,
              OfflineWaterLogQueueData
            >,
          ),
          OfflineWaterLogQueueData,
          PrefetchHooks Function()
        > {
  $$OfflineWaterLogQueueTableTableManager(
    _$AppDatabase db,
    $OfflineWaterLogQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfflineWaterLogQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfflineWaterLogQueueTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OfflineWaterLogQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientRequestId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> amountMl = const Value.absent(),
                Value<DateTime> loggedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineWaterLogQueueCompanion(
                clientRequestId: clientRequestId,
                userId: userId,
                amountMl: amountMl,
                loggedAt: loggedAt,
                status: status,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientRequestId,
                required String userId,
                required int amountMl,
                required DateTime loggedAt,
                Value<String> status = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => OfflineWaterLogQueueCompanion.insert(
                clientRequestId: clientRequestId,
                userId: userId,
                amountMl: amountMl,
                loggedAt: loggedAt,
                status: status,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OfflineWaterLogQueueTable,
                    OfflineWaterLogQueueData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OfflineWaterLogQueueTable,
                    OfflineWaterLogQueueData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OfflineWaterLogQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OfflineWaterLogQueueTable,
      OfflineWaterLogQueueData,
      $$OfflineWaterLogQueueTableFilterComposer,
      $$OfflineWaterLogQueueTableOrderingComposer,
      $$OfflineWaterLogQueueTableAnnotationComposer,
      $$OfflineWaterLogQueueTableCreateCompanionBuilder,
      $$OfflineWaterLogQueueTableUpdateCompanionBuilder,
      (
        OfflineWaterLogQueueData,
        BaseReferences<
          _$AppDatabase,
          $OfflineWaterLogQueueTable,
          OfflineWaterLogQueueData
        >,
      ),
      OfflineWaterLogQueueData,
      PrefetchHooks Function()
    >;
typedef $$CachedFoodSearchTableCreateCompanionBuilder =
    CachedFoodSearchCompanion Function({
      required String queryNorm,
      required String lang,
      required String resultsJson,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedFoodSearchTableUpdateCompanionBuilder =
    CachedFoodSearchCompanion Function({
      Value<String> queryNorm,
      Value<String> lang,
      Value<String> resultsJson,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedFoodSearchTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFoodSearchTable> {
  $$CachedFoodSearchTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get queryNorm => $composableBuilder(
    column: $table.queryNorm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultsJson => $composableBuilder(
    column: $table.resultsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFoodSearchTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFoodSearchTable> {
  $$CachedFoodSearchTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get queryNorm => $composableBuilder(
    column: $table.queryNorm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultsJson => $composableBuilder(
    column: $table.resultsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFoodSearchTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFoodSearchTable> {
  $$CachedFoodSearchTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get queryNorm =>
      $composableBuilder(column: $table.queryNorm, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<String> get resultsJson => $composableBuilder(
    column: $table.resultsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedFoodSearchTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFoodSearchTable,
          CachedFoodSearchData,
          $$CachedFoodSearchTableFilterComposer,
          $$CachedFoodSearchTableOrderingComposer,
          $$CachedFoodSearchTableAnnotationComposer,
          $$CachedFoodSearchTableCreateCompanionBuilder,
          $$CachedFoodSearchTableUpdateCompanionBuilder,
          (
            CachedFoodSearchData,
            BaseReferences<
              _$AppDatabase,
              $CachedFoodSearchTable,
              CachedFoodSearchData
            >,
          ),
          CachedFoodSearchData,
          PrefetchHooks Function()
        > {
  $$CachedFoodSearchTableTableManager(
    _$AppDatabase db,
    $CachedFoodSearchTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFoodSearchTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFoodSearchTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFoodSearchTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> queryNorm = const Value.absent(),
                Value<String> lang = const Value.absent(),
                Value<String> resultsJson = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFoodSearchCompanion(
                queryNorm: queryNorm,
                lang: lang,
                resultsJson: resultsJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String queryNorm,
                required String lang,
                required String resultsJson,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedFoodSearchCompanion.insert(
                queryNorm: queryNorm,
                lang: lang,
                resultsJson: resultsJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFoodSearchTable, CachedFoodSearchData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFoodSearchTable,
                    CachedFoodSearchData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFoodSearchTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFoodSearchTable,
      CachedFoodSearchData,
      $$CachedFoodSearchTableFilterComposer,
      $$CachedFoodSearchTableOrderingComposer,
      $$CachedFoodSearchTableAnnotationComposer,
      $$CachedFoodSearchTableCreateCompanionBuilder,
      $$CachedFoodSearchTableUpdateCompanionBuilder,
      (
        CachedFoodSearchData,
        BaseReferences<
          _$AppDatabase,
          $CachedFoodSearchTable,
          CachedFoodSearchData
        >,
      ),
      CachedFoodSearchData,
      PrefetchHooks Function()
    >;
typedef $$RecipeLibraryPrefsTableCreateCompanionBuilder =
    RecipeLibraryPrefsCompanion Function({
      required String userId,
      required String collectionsJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$RecipeLibraryPrefsTableUpdateCompanionBuilder =
    RecipeLibraryPrefsCompanion Function({
      Value<String> userId,
      Value<String> collectionsJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$RecipeLibraryPrefsTableFilterComposer
    extends Composer<_$AppDatabase, $RecipeLibraryPrefsTable> {
  $$RecipeLibraryPrefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionsJson => $composableBuilder(
    column: $table.collectionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecipeLibraryPrefsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecipeLibraryPrefsTable> {
  $$RecipeLibraryPrefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionsJson => $composableBuilder(
    column: $table.collectionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecipeLibraryPrefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecipeLibraryPrefsTable> {
  $$RecipeLibraryPrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get collectionsJson => $composableBuilder(
    column: $table.collectionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RecipeLibraryPrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecipeLibraryPrefsTable,
          RecipeLibraryPref,
          $$RecipeLibraryPrefsTableFilterComposer,
          $$RecipeLibraryPrefsTableOrderingComposer,
          $$RecipeLibraryPrefsTableAnnotationComposer,
          $$RecipeLibraryPrefsTableCreateCompanionBuilder,
          $$RecipeLibraryPrefsTableUpdateCompanionBuilder,
          (
            RecipeLibraryPref,
            BaseReferences<
              _$AppDatabase,
              $RecipeLibraryPrefsTable,
              RecipeLibraryPref
            >,
          ),
          RecipeLibraryPref,
          PrefetchHooks Function()
        > {
  $$RecipeLibraryPrefsTableTableManager(
    _$AppDatabase db,
    $RecipeLibraryPrefsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecipeLibraryPrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecipeLibraryPrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecipeLibraryPrefsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> collectionsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecipeLibraryPrefsCompanion(
                userId: userId,
                collectionsJson: collectionsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String collectionsJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => RecipeLibraryPrefsCompanion.insert(
                userId: userId,
                collectionsJson: collectionsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecipeLibraryPrefsTable, RecipeLibraryPref>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RecipeLibraryPrefsTable,
                    RecipeLibraryPref
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecipeLibraryPrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecipeLibraryPrefsTable,
      RecipeLibraryPref,
      $$RecipeLibraryPrefsTableFilterComposer,
      $$RecipeLibraryPrefsTableOrderingComposer,
      $$RecipeLibraryPrefsTableAnnotationComposer,
      $$RecipeLibraryPrefsTableCreateCompanionBuilder,
      $$RecipeLibraryPrefsTableUpdateCompanionBuilder,
      (
        RecipeLibraryPref,
        BaseReferences<
          _$AppDatabase,
          $RecipeLibraryPrefsTable,
          RecipeLibraryPref
        >,
      ),
      RecipeLibraryPref,
      PrefetchHooks Function()
    >;
typedef $$KvMetaTableCreateCompanionBuilder = KvMetaCompanion Function({
  required String key,
  required String value,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$KvMetaTableUpdateCompanionBuilder = KvMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$KvMetaTableFilterComposer
    extends Composer<_$AppDatabase, $KvMetaTable> {
  $$KvMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KvMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $KvMetaTable> {
  $$KvMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KvMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $KvMetaTable> {
  $$KvMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$KvMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KvMetaTable,
          KvMetaData,
          $$KvMetaTableFilterComposer,
          $$KvMetaTableOrderingComposer,
          $$KvMetaTableAnnotationComposer,
          $$KvMetaTableCreateCompanionBuilder,
          $$KvMetaTableUpdateCompanionBuilder,
          (KvMetaData, BaseReferences<_$AppDatabase, $KvMetaTable, KvMetaData>),
          KvMetaData,
          PrefetchHooks Function()
        > {
  $$KvMetaTableTableManager(_$AppDatabase db, $KvMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KvMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KvMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KvMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KvMetaCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => KvMetaCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KvMetaTable, KvMetaData>(table),
                  BaseReferences<_$AppDatabase, $KvMetaTable, KvMetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KvMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KvMetaTable,
      KvMetaData,
      $$KvMetaTableFilterComposer,
      $$KvMetaTableOrderingComposer,
      $$KvMetaTableAnnotationComposer,
      $$KvMetaTableCreateCompanionBuilder,
      $$KvMetaTableUpdateCompanionBuilder,
      (KvMetaData, BaseReferences<_$AppDatabase, $KvMetaTable, KvMetaData>),
      KvMetaData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedDailySummariesTableTableManager get cachedDailySummaries =>
      $$CachedDailySummariesTableTableManager(_db, _db.cachedDailySummaries);
  $$OfflineFoodLogQueueTableTableManager get offlineFoodLogQueue =>
      $$OfflineFoodLogQueueTableTableManager(_db, _db.offlineFoodLogQueue);
  $$OfflineWaterLogQueueTableTableManager get offlineWaterLogQueue =>
      $$OfflineWaterLogQueueTableTableManager(_db, _db.offlineWaterLogQueue);
  $$CachedFoodSearchTableTableManager get cachedFoodSearch =>
      $$CachedFoodSearchTableTableManager(_db, _db.cachedFoodSearch);
  $$RecipeLibraryPrefsTableTableManager get recipeLibraryPrefs =>
      $$RecipeLibraryPrefsTableTableManager(_db, _db.recipeLibraryPrefs);
  $$KvMetaTableTableManager get kvMeta =>
      $$KvMetaTableTableManager(_db, _db.kvMeta);
}
