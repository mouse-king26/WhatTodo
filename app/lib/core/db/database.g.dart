// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $TasksTable extends Tasks with TableInfo<$TasksTable, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Tier, int> tier =
      GeneratedColumn<int>(
        'tier',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Tier>($TasksTable.$convertertier);
  @override
  late final GeneratedColumnWithTypeConverter<Intensity, int> intensity =
      GeneratedColumn<int>(
        'intensity',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Intensity>($TasksTable.$converterintensity);
  static const VerificationMeta _estimateMinutesMeta = const VerificationMeta(
    'estimateMinutes',
  );
  @override
  late final GeneratedColumn<int> estimateMinutes = GeneratedColumn<int>(
    'estimate_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ddlMeta = const VerificationMeta('ddl');
  @override
  late final GeneratedColumn<DateTime> ddl = GeneratedColumn<DateTime>(
    'ddl',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remindAtDdlMeta = const VerificationMeta(
    'remindAtDdl',
  );
  @override
  late final GeneratedColumn<bool> remindAtDdl = GeneratedColumn<bool>(
    'remind_at_ddl',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind_at_ddl" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _ddlRemindLeadMinMeta = const VerificationMeta(
    'ddlRemindLeadMin',
  );
  @override
  late final GeneratedColumn<int> ddlRemindLeadMin = GeneratedColumn<int>(
    'ddl_remind_lead_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastAdvancedAtMeta = const VerificationMeta(
    'lastAdvancedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAdvancedAt =
      GeneratedColumn<DateTime>(
        'last_advanced_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _systemEventIdMeta = const VerificationMeta(
    'systemEventId',
  );
  @override
  late final GeneratedColumn<String> systemEventId = GeneratedColumn<String>(
    'system_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    description,
    title,
    tier,
    intensity,
    estimateMinutes,
    ddl,
    remindAtDdl,
    ddlRemindLeadMin,
    createdAt,
    completedAt,
    deletedAt,
    lastAdvancedAt,
    systemEventId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('estimate_minutes')) {
      context.handle(
        _estimateMinutesMeta,
        estimateMinutes.isAcceptableOrUnknown(
          data['estimate_minutes']!,
          _estimateMinutesMeta,
        ),
      );
    }
    if (data.containsKey('ddl')) {
      context.handle(
        _ddlMeta,
        ddl.isAcceptableOrUnknown(data['ddl']!, _ddlMeta),
      );
    }
    if (data.containsKey('remind_at_ddl')) {
      context.handle(
        _remindAtDdlMeta,
        remindAtDdl.isAcceptableOrUnknown(
          data['remind_at_ddl']!,
          _remindAtDdlMeta,
        ),
      );
    }
    if (data.containsKey('ddl_remind_lead_min')) {
      context.handle(
        _ddlRemindLeadMinMeta,
        ddlRemindLeadMin.isAcceptableOrUnknown(
          data['ddl_remind_lead_min']!,
          _ddlRemindLeadMinMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('last_advanced_at')) {
      context.handle(
        _lastAdvancedAtMeta,
        lastAdvancedAt.isAcceptableOrUnknown(
          data['last_advanced_at']!,
          _lastAdvancedAtMeta,
        ),
      );
    }
    if (data.containsKey('system_event_id')) {
      context.handle(
        _systemEventIdMeta,
        systemEventId.isAcceptableOrUnknown(
          data['system_event_id']!,
          _systemEventIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      tier: $TasksTable.$convertertier.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}tier'],
        )!,
      ),
      intensity: $TasksTable.$converterintensity.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}intensity'],
        )!,
      ),
      estimateMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimate_minutes'],
      ),
      ddl: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ddl'],
      ),
      remindAtDdl: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remind_at_ddl'],
      )!,
      ddlRemindLeadMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ddl_remind_lead_min'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      lastAdvancedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_advanced_at'],
      ),
      systemEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_event_id'],
      ),
    );
  }

  @override
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Tier, int, int> $convertertier =
      const EnumIndexConverter<Tier>(Tier.values);
  static JsonTypeConverter2<Intensity, int, int> $converterintensity =
      const EnumIndexConverter<Intensity>(Intensity.values);
}

class Task extends DataClass implements Insertable<Task> {
  final String id;

  /// 自然语言描述；解析时的原文上下文
  final String? description;

  /// LLM 提取的短标题，卡片/列表显示，可手改
  final String title;
  final Tier tier;
  final Intensity intensity;

  /// 任务 = 单次预计耗时；项目 = 单次建议投入块；琐事 = null
  final int? estimateMinutes;
  final DateTime? ddl;

  /// DDL 是否提醒（默认值由 AI 预测，可改）
  final bool remindAtDdl;

  /// DDL 提前多久提醒（分钟）
  final int? ddlRemindLeadMin;
  final DateTime createdAt;
  final DateTime? completedAt;

  /// 置位 = 软删除；恢复 = 清空（完成与否仍由 completedAt 派生）
  final DateTime? deletedAt;

  /// 最近推进时刻（结算时刷新；推荐冷却分输入）
  final DateTime? lastAdvancedAt;

  /// 系统日历镜像事件 id（DDL 点事件，§8）
  final String? systemEventId;
  const Task({
    required this.id,
    this.description,
    required this.title,
    required this.tier,
    required this.intensity,
    this.estimateMinutes,
    this.ddl,
    required this.remindAtDdl,
    this.ddlRemindLeadMin,
    required this.createdAt,
    this.completedAt,
    this.deletedAt,
    this.lastAdvancedAt,
    this.systemEventId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['title'] = Variable<String>(title);
    {
      map['tier'] = Variable<int>($TasksTable.$convertertier.toSql(tier));
    }
    {
      map['intensity'] = Variable<int>(
        $TasksTable.$converterintensity.toSql(intensity),
      );
    }
    if (!nullToAbsent || estimateMinutes != null) {
      map['estimate_minutes'] = Variable<int>(estimateMinutes);
    }
    if (!nullToAbsent || ddl != null) {
      map['ddl'] = Variable<DateTime>(ddl);
    }
    map['remind_at_ddl'] = Variable<bool>(remindAtDdl);
    if (!nullToAbsent || ddlRemindLeadMin != null) {
      map['ddl_remind_lead_min'] = Variable<int>(ddlRemindLeadMin);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || lastAdvancedAt != null) {
      map['last_advanced_at'] = Variable<DateTime>(lastAdvancedAt);
    }
    if (!nullToAbsent || systemEventId != null) {
      map['system_event_id'] = Variable<String>(systemEventId);
    }
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      title: Value(title),
      tier: Value(tier),
      intensity: Value(intensity),
      estimateMinutes: estimateMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(estimateMinutes),
      ddl: ddl == null && nullToAbsent ? const Value.absent() : Value(ddl),
      remindAtDdl: Value(remindAtDdl),
      ddlRemindLeadMin: ddlRemindLeadMin == null && nullToAbsent
          ? const Value.absent()
          : Value(ddlRemindLeadMin),
      createdAt: Value(createdAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      lastAdvancedAt: lastAdvancedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAdvancedAt),
      systemEventId: systemEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(systemEventId),
    );
  }

  factory Task.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Task(
      id: serializer.fromJson<String>(json['id']),
      description: serializer.fromJson<String?>(json['description']),
      title: serializer.fromJson<String>(json['title']),
      tier: $TasksTable.$convertertier.fromJson(
        serializer.fromJson<int>(json['tier']),
      ),
      intensity: $TasksTable.$converterintensity.fromJson(
        serializer.fromJson<int>(json['intensity']),
      ),
      estimateMinutes: serializer.fromJson<int?>(json['estimateMinutes']),
      ddl: serializer.fromJson<DateTime?>(json['ddl']),
      remindAtDdl: serializer.fromJson<bool>(json['remindAtDdl']),
      ddlRemindLeadMin: serializer.fromJson<int?>(json['ddlRemindLeadMin']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      lastAdvancedAt: serializer.fromJson<DateTime?>(json['lastAdvancedAt']),
      systemEventId: serializer.fromJson<String?>(json['systemEventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'description': serializer.toJson<String?>(description),
      'title': serializer.toJson<String>(title),
      'tier': serializer.toJson<int>($TasksTable.$convertertier.toJson(tier)),
      'intensity': serializer.toJson<int>(
        $TasksTable.$converterintensity.toJson(intensity),
      ),
      'estimateMinutes': serializer.toJson<int?>(estimateMinutes),
      'ddl': serializer.toJson<DateTime?>(ddl),
      'remindAtDdl': serializer.toJson<bool>(remindAtDdl),
      'ddlRemindLeadMin': serializer.toJson<int?>(ddlRemindLeadMin),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'lastAdvancedAt': serializer.toJson<DateTime?>(lastAdvancedAt),
      'systemEventId': serializer.toJson<String?>(systemEventId),
    };
  }

  Task copyWith({
    String? id,
    Value<String?> description = const Value.absent(),
    String? title,
    Tier? tier,
    Intensity? intensity,
    Value<int?> estimateMinutes = const Value.absent(),
    Value<DateTime?> ddl = const Value.absent(),
    bool? remindAtDdl,
    Value<int?> ddlRemindLeadMin = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<DateTime?> lastAdvancedAt = const Value.absent(),
    Value<String?> systemEventId = const Value.absent(),
  }) => Task(
    id: id ?? this.id,
    description: description.present ? description.value : this.description,
    title: title ?? this.title,
    tier: tier ?? this.tier,
    intensity: intensity ?? this.intensity,
    estimateMinutes: estimateMinutes.present
        ? estimateMinutes.value
        : this.estimateMinutes,
    ddl: ddl.present ? ddl.value : this.ddl,
    remindAtDdl: remindAtDdl ?? this.remindAtDdl,
    ddlRemindLeadMin: ddlRemindLeadMin.present
        ? ddlRemindLeadMin.value
        : this.ddlRemindLeadMin,
    createdAt: createdAt ?? this.createdAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    lastAdvancedAt: lastAdvancedAt.present
        ? lastAdvancedAt.value
        : this.lastAdvancedAt,
    systemEventId: systemEventId.present
        ? systemEventId.value
        : this.systemEventId,
  );
  Task copyWithCompanion(TasksCompanion data) {
    return Task(
      id: data.id.present ? data.id.value : this.id,
      description: data.description.present
          ? data.description.value
          : this.description,
      title: data.title.present ? data.title.value : this.title,
      tier: data.tier.present ? data.tier.value : this.tier,
      intensity: data.intensity.present ? data.intensity.value : this.intensity,
      estimateMinutes: data.estimateMinutes.present
          ? data.estimateMinutes.value
          : this.estimateMinutes,
      ddl: data.ddl.present ? data.ddl.value : this.ddl,
      remindAtDdl: data.remindAtDdl.present
          ? data.remindAtDdl.value
          : this.remindAtDdl,
      ddlRemindLeadMin: data.ddlRemindLeadMin.present
          ? data.ddlRemindLeadMin.value
          : this.ddlRemindLeadMin,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      lastAdvancedAt: data.lastAdvancedAt.present
          ? data.lastAdvancedAt.value
          : this.lastAdvancedAt,
      systemEventId: data.systemEventId.present
          ? data.systemEventId.value
          : this.systemEventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Task(')
          ..write('id: $id, ')
          ..write('description: $description, ')
          ..write('title: $title, ')
          ..write('tier: $tier, ')
          ..write('intensity: $intensity, ')
          ..write('estimateMinutes: $estimateMinutes, ')
          ..write('ddl: $ddl, ')
          ..write('remindAtDdl: $remindAtDdl, ')
          ..write('ddlRemindLeadMin: $ddlRemindLeadMin, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('lastAdvancedAt: $lastAdvancedAt, ')
          ..write('systemEventId: $systemEventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    description,
    title,
    tier,
    intensity,
    estimateMinutes,
    ddl,
    remindAtDdl,
    ddlRemindLeadMin,
    createdAt,
    completedAt,
    deletedAt,
    lastAdvancedAt,
    systemEventId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Task &&
          other.id == this.id &&
          other.description == this.description &&
          other.title == this.title &&
          other.tier == this.tier &&
          other.intensity == this.intensity &&
          other.estimateMinutes == this.estimateMinutes &&
          other.ddl == this.ddl &&
          other.remindAtDdl == this.remindAtDdl &&
          other.ddlRemindLeadMin == this.ddlRemindLeadMin &&
          other.createdAt == this.createdAt &&
          other.completedAt == this.completedAt &&
          other.deletedAt == this.deletedAt &&
          other.lastAdvancedAt == this.lastAdvancedAt &&
          other.systemEventId == this.systemEventId);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<String> id;
  final Value<String?> description;
  final Value<String> title;
  final Value<Tier> tier;
  final Value<Intensity> intensity;
  final Value<int?> estimateMinutes;
  final Value<DateTime?> ddl;
  final Value<bool> remindAtDdl;
  final Value<int?> ddlRemindLeadMin;
  final Value<DateTime> createdAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> deletedAt;
  final Value<DateTime?> lastAdvancedAt;
  final Value<String?> systemEventId;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.description = const Value.absent(),
    this.title = const Value.absent(),
    this.tier = const Value.absent(),
    this.intensity = const Value.absent(),
    this.estimateMinutes = const Value.absent(),
    this.ddl = const Value.absent(),
    this.remindAtDdl = const Value.absent(),
    this.ddlRemindLeadMin = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.lastAdvancedAt = const Value.absent(),
    this.systemEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    this.description = const Value.absent(),
    required String title,
    required Tier tier,
    required Intensity intensity,
    this.estimateMinutes = const Value.absent(),
    this.ddl = const Value.absent(),
    this.remindAtDdl = const Value.absent(),
    this.ddlRemindLeadMin = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.lastAdvancedAt = const Value.absent(),
    this.systemEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       tier = Value(tier),
       intensity = Value(intensity);
  static Insertable<Task> custom({
    Expression<String>? id,
    Expression<String>? description,
    Expression<String>? title,
    Expression<int>? tier,
    Expression<int>? intensity,
    Expression<int>? estimateMinutes,
    Expression<DateTime>? ddl,
    Expression<bool>? remindAtDdl,
    Expression<int>? ddlRemindLeadMin,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? deletedAt,
    Expression<DateTime>? lastAdvancedAt,
    Expression<String>? systemEventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (description != null) 'description': description,
      if (title != null) 'title': title,
      if (tier != null) 'tier': tier,
      if (intensity != null) 'intensity': intensity,
      if (estimateMinutes != null) 'estimate_minutes': estimateMinutes,
      if (ddl != null) 'ddl': ddl,
      if (remindAtDdl != null) 'remind_at_ddl': remindAtDdl,
      if (ddlRemindLeadMin != null) 'ddl_remind_lead_min': ddlRemindLeadMin,
      if (createdAt != null) 'created_at': createdAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (lastAdvancedAt != null) 'last_advanced_at': lastAdvancedAt,
      if (systemEventId != null) 'system_event_id': systemEventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith({
    Value<String>? id,
    Value<String?>? description,
    Value<String>? title,
    Value<Tier>? tier,
    Value<Intensity>? intensity,
    Value<int?>? estimateMinutes,
    Value<DateTime?>? ddl,
    Value<bool>? remindAtDdl,
    Value<int?>? ddlRemindLeadMin,
    Value<DateTime>? createdAt,
    Value<DateTime?>? completedAt,
    Value<DateTime?>? deletedAt,
    Value<DateTime?>? lastAdvancedAt,
    Value<String?>? systemEventId,
    Value<int>? rowid,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      description: description ?? this.description,
      title: title ?? this.title,
      tier: tier ?? this.tier,
      intensity: intensity ?? this.intensity,
      estimateMinutes: estimateMinutes ?? this.estimateMinutes,
      ddl: ddl ?? this.ddl,
      remindAtDdl: remindAtDdl ?? this.remindAtDdl,
      ddlRemindLeadMin: ddlRemindLeadMin ?? this.ddlRemindLeadMin,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      lastAdvancedAt: lastAdvancedAt ?? this.lastAdvancedAt,
      systemEventId: systemEventId ?? this.systemEventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (tier.present) {
      map['tier'] = Variable<int>($TasksTable.$convertertier.toSql(tier.value));
    }
    if (intensity.present) {
      map['intensity'] = Variable<int>(
        $TasksTable.$converterintensity.toSql(intensity.value),
      );
    }
    if (estimateMinutes.present) {
      map['estimate_minutes'] = Variable<int>(estimateMinutes.value);
    }
    if (ddl.present) {
      map['ddl'] = Variable<DateTime>(ddl.value);
    }
    if (remindAtDdl.present) {
      map['remind_at_ddl'] = Variable<bool>(remindAtDdl.value);
    }
    if (ddlRemindLeadMin.present) {
      map['ddl_remind_lead_min'] = Variable<int>(ddlRemindLeadMin.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (lastAdvancedAt.present) {
      map['last_advanced_at'] = Variable<DateTime>(lastAdvancedAt.value);
    }
    if (systemEventId.present) {
      map['system_event_id'] = Variable<String>(systemEventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('description: $description, ')
          ..write('title: $title, ')
          ..write('tier: $tier, ')
          ..write('intensity: $intensity, ')
          ..write('estimateMinutes: $estimateMinutes, ')
          ..write('ddl: $ddl, ')
          ..write('remindAtDdl: $remindAtDdl, ')
          ..write('ddlRemindLeadMin: $ddlRemindLeadMin, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('lastAdvancedAt: $lastAdvancedAt, ')
          ..write('systemEventId: $systemEventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SchedulesTable extends Schedules
    with TableInfo<$SchedulesTable, ScheduleDef> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SchedulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remindBeforeStartMinMeta =
      const VerificationMeta('remindBeforeStartMin');
  @override
  late final GeneratedColumn<int> remindBeforeStartMin = GeneratedColumn<int>(
    'remind_before_start_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endedMeta = const VerificationMeta('ended');
  @override
  late final GeneratedColumn<bool> ended = GeneratedColumn<bool>(
    'ended',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ended" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _generatedUntilMeta = const VerificationMeta(
    'generatedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> generatedUntil =
      GeneratedColumn<DateTime>(
        'generated_until',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    description,
    remindBeforeStartMin,
    ended,
    generatedUntil,
    deletedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleDef> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('remind_before_start_min')) {
      context.handle(
        _remindBeforeStartMinMeta,
        remindBeforeStartMin.isAcceptableOrUnknown(
          data['remind_before_start_min']!,
          _remindBeforeStartMinMeta,
        ),
      );
    }
    if (data.containsKey('ended')) {
      context.handle(
        _endedMeta,
        ended.isAcceptableOrUnknown(data['ended']!, _endedMeta),
      );
    }
    if (data.containsKey('generated_until')) {
      context.handle(
        _generatedUntilMeta,
        generatedUntil.isAcceptableOrUnknown(
          data['generated_until']!,
          _generatedUntilMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduleDef map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleDef(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      remindBeforeStartMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remind_before_start_min'],
      ),
      ended: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ended'],
      )!,
      generatedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}generated_until'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SchedulesTable createAlias(String alias) {
    return $SchedulesTable(attachedDatabase, alias);
  }
}

class ScheduleDef extends DataClass implements Insertable<ScheduleDef> {
  final String id;

  /// LLM 从描述提炼的短名（列表/日历/空档提示显示）；用户可在表单里手改
  final String title;
  final String description;

  /// 开始前多少分钟提醒；null = 不提醒，0 = 开始时刻提醒
  final int? remindBeforeStartMin;

  /// LLM 判定该日程未来不再有任何实例
  final bool ended;

  /// 实例已生成到哪一天（窗口末端）；null = 还没生成过
  final DateTime? generatedUntil;

  /// 软删除；删除时清未来实例与系统日历镜像，撤销时重新生成
  final DateTime? deletedAt;
  final DateTime createdAt;
  const ScheduleDef({
    required this.id,
    required this.title,
    required this.description,
    this.remindBeforeStartMin,
    required this.ended,
    this.generatedUntil,
    this.deletedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || remindBeforeStartMin != null) {
      map['remind_before_start_min'] = Variable<int>(remindBeforeStartMin);
    }
    map['ended'] = Variable<bool>(ended);
    if (!nullToAbsent || generatedUntil != null) {
      map['generated_until'] = Variable<DateTime>(generatedUntil);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SchedulesCompanion toCompanion(bool nullToAbsent) {
    return SchedulesCompanion(
      id: Value(id),
      title: Value(title),
      description: Value(description),
      remindBeforeStartMin: remindBeforeStartMin == null && nullToAbsent
          ? const Value.absent()
          : Value(remindBeforeStartMin),
      ended: Value(ended),
      generatedUntil: generatedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(generatedUntil),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      createdAt: Value(createdAt),
    );
  }

  factory ScheduleDef.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleDef(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      remindBeforeStartMin: serializer.fromJson<int?>(
        json['remindBeforeStartMin'],
      ),
      ended: serializer.fromJson<bool>(json['ended']),
      generatedUntil: serializer.fromJson<DateTime?>(json['generatedUntil']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'remindBeforeStartMin': serializer.toJson<int?>(remindBeforeStartMin),
      'ended': serializer.toJson<bool>(ended),
      'generatedUntil': serializer.toJson<DateTime?>(generatedUntil),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ScheduleDef copyWith({
    String? id,
    String? title,
    String? description,
    Value<int?> remindBeforeStartMin = const Value.absent(),
    bool? ended,
    Value<DateTime?> generatedUntil = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    DateTime? createdAt,
  }) => ScheduleDef(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    remindBeforeStartMin: remindBeforeStartMin.present
        ? remindBeforeStartMin.value
        : this.remindBeforeStartMin,
    ended: ended ?? this.ended,
    generatedUntil: generatedUntil.present
        ? generatedUntil.value
        : this.generatedUntil,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  ScheduleDef copyWithCompanion(SchedulesCompanion data) {
    return ScheduleDef(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      remindBeforeStartMin: data.remindBeforeStartMin.present
          ? data.remindBeforeStartMin.value
          : this.remindBeforeStartMin,
      ended: data.ended.present ? data.ended.value : this.ended,
      generatedUntil: data.generatedUntil.present
          ? data.generatedUntil.value
          : this.generatedUntil,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleDef(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('remindBeforeStartMin: $remindBeforeStartMin, ')
          ..write('ended: $ended, ')
          ..write('generatedUntil: $generatedUntil, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    remindBeforeStartMin,
    ended,
    generatedUntil,
    deletedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleDef &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.remindBeforeStartMin == this.remindBeforeStartMin &&
          other.ended == this.ended &&
          other.generatedUntil == this.generatedUntil &&
          other.deletedAt == this.deletedAt &&
          other.createdAt == this.createdAt);
}

class SchedulesCompanion extends UpdateCompanion<ScheduleDef> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> description;
  final Value<int?> remindBeforeStartMin;
  final Value<bool> ended;
  final Value<DateTime?> generatedUntil;
  final Value<DateTime?> deletedAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SchedulesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.remindBeforeStartMin = const Value.absent(),
    this.ended = const Value.absent(),
    this.generatedUntil = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SchedulesCompanion.insert({
    required String id,
    required String title,
    required String description,
    this.remindBeforeStartMin = const Value.absent(),
    this.ended = const Value.absent(),
    this.generatedUntil = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       description = Value(description);
  static Insertable<ScheduleDef> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? remindBeforeStartMin,
    Expression<bool>? ended,
    Expression<DateTime>? generatedUntil,
    Expression<DateTime>? deletedAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (remindBeforeStartMin != null)
        'remind_before_start_min': remindBeforeStartMin,
      if (ended != null) 'ended': ended,
      if (generatedUntil != null) 'generated_until': generatedUntil,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SchedulesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? description,
    Value<int?>? remindBeforeStartMin,
    Value<bool>? ended,
    Value<DateTime?>? generatedUntil,
    Value<DateTime?>? deletedAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SchedulesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      remindBeforeStartMin: remindBeforeStartMin ?? this.remindBeforeStartMin,
      ended: ended ?? this.ended,
      generatedUntil: generatedUntil ?? this.generatedUntil,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (remindBeforeStartMin.present) {
      map['remind_before_start_min'] = Variable<int>(
        remindBeforeStartMin.value,
      );
    }
    if (ended.present) {
      map['ended'] = Variable<bool>(ended.value);
    }
    if (generatedUntil.present) {
      map['generated_until'] = Variable<DateTime>(generatedUntil.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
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
    return (StringBuffer('SchedulesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('remindBeforeStartMin: $remindBeforeStartMin, ')
          ..write('ended: $ended, ')
          ..write('generatedUntil: $generatedUntil, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduleInstancesTable extends ScheduleInstances
    with TableInfo<$ScheduleInstancesTable, ScheduleInstance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduleInstancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  @override
  late final GeneratedColumn<String> scheduleId = GeneratedColumn<String>(
    'schedule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMeta = const VerificationMeta('start');
  @override
  late final GeneratedColumn<DateTime> start = GeneratedColumn<DateTime>(
    'start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMeta = const VerificationMeta('end');
  @override
  late final GeneratedColumn<DateTime> end = GeneratedColumn<DateTime>(
    'end',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remindBeforeStartMinMeta =
      const VerificationMeta('remindBeforeStartMin');
  @override
  late final GeneratedColumn<int> remindBeforeStartMin = GeneratedColumn<int>(
    'remind_before_start_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _systemEventIdMeta = const VerificationMeta(
    'systemEventId',
  );
  @override
  late final GeneratedColumn<String> systemEventId = GeneratedColumn<String>(
    'system_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scheduleId,
    start,
    end,
    remindBeforeStartMin,
    systemEventId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_instances';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleInstance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scheduleIdMeta);
    }
    if (data.containsKey('start')) {
      context.handle(
        _startMeta,
        start.isAcceptableOrUnknown(data['start']!, _startMeta),
      );
    } else if (isInserting) {
      context.missing(_startMeta);
    }
    if (data.containsKey('end')) {
      context.handle(
        _endMeta,
        end.isAcceptableOrUnknown(data['end']!, _endMeta),
      );
    }
    if (data.containsKey('remind_before_start_min')) {
      context.handle(
        _remindBeforeStartMinMeta,
        remindBeforeStartMin.isAcceptableOrUnknown(
          data['remind_before_start_min']!,
          _remindBeforeStartMinMeta,
        ),
      );
    }
    if (data.containsKey('system_event_id')) {
      context.handle(
        _systemEventIdMeta,
        systemEventId.isAcceptableOrUnknown(
          data['system_event_id']!,
          _systemEventIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduleInstance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleInstance(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_id'],
      )!,
      start: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start'],
      )!,
      end: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end'],
      ),
      remindBeforeStartMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remind_before_start_min'],
      ),
      systemEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_event_id'],
      ),
    );
  }

  @override
  $ScheduleInstancesTable createAlias(String alias) {
    return $ScheduleInstancesTable(attachedDatabase, alias);
  }
}

class ScheduleInstance extends DataClass
    implements Insertable<ScheduleInstance> {
  final String id;
  final String scheduleId;
  final DateTime start;

  /// 可空（没有明确结束时间的日程）
  final DateTime? end;

  /// 生成时从定义继承（含 0）
  final int? remindBeforeStartMin;

  /// 系统日历镜像事件的 id（§8）
  final String? systemEventId;
  const ScheduleInstance({
    required this.id,
    required this.scheduleId,
    required this.start,
    this.end,
    this.remindBeforeStartMin,
    this.systemEventId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['schedule_id'] = Variable<String>(scheduleId);
    map['start'] = Variable<DateTime>(start);
    if (!nullToAbsent || end != null) {
      map['end'] = Variable<DateTime>(end);
    }
    if (!nullToAbsent || remindBeforeStartMin != null) {
      map['remind_before_start_min'] = Variable<int>(remindBeforeStartMin);
    }
    if (!nullToAbsent || systemEventId != null) {
      map['system_event_id'] = Variable<String>(systemEventId);
    }
    return map;
  }

  ScheduleInstancesCompanion toCompanion(bool nullToAbsent) {
    return ScheduleInstancesCompanion(
      id: Value(id),
      scheduleId: Value(scheduleId),
      start: Value(start),
      end: end == null && nullToAbsent ? const Value.absent() : Value(end),
      remindBeforeStartMin: remindBeforeStartMin == null && nullToAbsent
          ? const Value.absent()
          : Value(remindBeforeStartMin),
      systemEventId: systemEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(systemEventId),
    );
  }

  factory ScheduleInstance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleInstance(
      id: serializer.fromJson<String>(json['id']),
      scheduleId: serializer.fromJson<String>(json['scheduleId']),
      start: serializer.fromJson<DateTime>(json['start']),
      end: serializer.fromJson<DateTime?>(json['end']),
      remindBeforeStartMin: serializer.fromJson<int?>(
        json['remindBeforeStartMin'],
      ),
      systemEventId: serializer.fromJson<String?>(json['systemEventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scheduleId': serializer.toJson<String>(scheduleId),
      'start': serializer.toJson<DateTime>(start),
      'end': serializer.toJson<DateTime?>(end),
      'remindBeforeStartMin': serializer.toJson<int?>(remindBeforeStartMin),
      'systemEventId': serializer.toJson<String?>(systemEventId),
    };
  }

  ScheduleInstance copyWith({
    String? id,
    String? scheduleId,
    DateTime? start,
    Value<DateTime?> end = const Value.absent(),
    Value<int?> remindBeforeStartMin = const Value.absent(),
    Value<String?> systemEventId = const Value.absent(),
  }) => ScheduleInstance(
    id: id ?? this.id,
    scheduleId: scheduleId ?? this.scheduleId,
    start: start ?? this.start,
    end: end.present ? end.value : this.end,
    remindBeforeStartMin: remindBeforeStartMin.present
        ? remindBeforeStartMin.value
        : this.remindBeforeStartMin,
    systemEventId: systemEventId.present
        ? systemEventId.value
        : this.systemEventId,
  );
  ScheduleInstance copyWithCompanion(ScheduleInstancesCompanion data) {
    return ScheduleInstance(
      id: data.id.present ? data.id.value : this.id,
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      start: data.start.present ? data.start.value : this.start,
      end: data.end.present ? data.end.value : this.end,
      remindBeforeStartMin: data.remindBeforeStartMin.present
          ? data.remindBeforeStartMin.value
          : this.remindBeforeStartMin,
      systemEventId: data.systemEventId.present
          ? data.systemEventId.value
          : this.systemEventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleInstance(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('remindBeforeStartMin: $remindBeforeStartMin, ')
          ..write('systemEventId: $systemEventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scheduleId,
    start,
    end,
    remindBeforeStartMin,
    systemEventId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleInstance &&
          other.id == this.id &&
          other.scheduleId == this.scheduleId &&
          other.start == this.start &&
          other.end == this.end &&
          other.remindBeforeStartMin == this.remindBeforeStartMin &&
          other.systemEventId == this.systemEventId);
}

class ScheduleInstancesCompanion extends UpdateCompanion<ScheduleInstance> {
  final Value<String> id;
  final Value<String> scheduleId;
  final Value<DateTime> start;
  final Value<DateTime?> end;
  final Value<int?> remindBeforeStartMin;
  final Value<String?> systemEventId;
  final Value<int> rowid;
  const ScheduleInstancesCompanion({
    this.id = const Value.absent(),
    this.scheduleId = const Value.absent(),
    this.start = const Value.absent(),
    this.end = const Value.absent(),
    this.remindBeforeStartMin = const Value.absent(),
    this.systemEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleInstancesCompanion.insert({
    required String id,
    required String scheduleId,
    required DateTime start,
    this.end = const Value.absent(),
    this.remindBeforeStartMin = const Value.absent(),
    this.systemEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scheduleId = Value(scheduleId),
       start = Value(start);
  static Insertable<ScheduleInstance> custom({
    Expression<String>? id,
    Expression<String>? scheduleId,
    Expression<DateTime>? start,
    Expression<DateTime>? end,
    Expression<int>? remindBeforeStartMin,
    Expression<String>? systemEventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (start != null) 'start': start,
      if (end != null) 'end': end,
      if (remindBeforeStartMin != null)
        'remind_before_start_min': remindBeforeStartMin,
      if (systemEventId != null) 'system_event_id': systemEventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleInstancesCompanion copyWith({
    Value<String>? id,
    Value<String>? scheduleId,
    Value<DateTime>? start,
    Value<DateTime?>? end,
    Value<int?>? remindBeforeStartMin,
    Value<String?>? systemEventId,
    Value<int>? rowid,
  }) {
    return ScheduleInstancesCompanion(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      start: start ?? this.start,
      end: end ?? this.end,
      remindBeforeStartMin: remindBeforeStartMin ?? this.remindBeforeStartMin,
      systemEventId: systemEventId ?? this.systemEventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scheduleId.present) {
      map['schedule_id'] = Variable<String>(scheduleId.value);
    }
    if (start.present) {
      map['start'] = Variable<DateTime>(start.value);
    }
    if (end.present) {
      map['end'] = Variable<DateTime>(end.value);
    }
    if (remindBeforeStartMin.present) {
      map['remind_before_start_min'] = Variable<int>(
        remindBeforeStartMin.value,
      );
    }
    if (systemEventId.present) {
      map['system_event_id'] = Variable<String>(systemEventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleInstancesCompanion(')
          ..write('id: $id, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('remindBeforeStartMin: $remindBeforeStartMin, ')
          ..write('systemEventId: $systemEventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettlementsTable extends Settlements
    with TableInfo<$SettlementsTable, Settlement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettlementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveMinutesMeta = const VerificationMeta(
    'effectiveMinutes',
  );
  @override
  late final GeneratedColumn<int> effectiveMinutes = GeneratedColumn<int>(
    'effective_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    startedAt,
    endedAt,
    effectiveMinutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settlements';
  @override
  VerificationContext validateIntegrity(
    Insertable<Settlement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_endedAtMeta);
    }
    if (data.containsKey('effective_minutes')) {
      context.handle(
        _effectiveMinutesMeta,
        effectiveMinutes.isAcceptableOrUnknown(
          data['effective_minutes']!,
          _effectiveMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveMinutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Settlement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Settlement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      )!,
      effectiveMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}effective_minutes'],
      )!,
    );
  }

  @override
  $SettlementsTable createAlias(String alias) {
    return $SettlementsTable(attachedDatabase, alias);
  }
}

class Settlement extends DataClass implements Insertable<Settlement> {
  final String id;
  final String taskId;

  /// 本次聚焦的进入时刻与账面结束时刻（= startedAt + effectiveMinutes）
  final DateTime startedAt;
  final DateTime endedAt;
  final int effectiveMinutes;
  const Settlement({
    required this.id,
    required this.taskId,
    required this.startedAt,
    required this.endedAt,
    required this.effectiveMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['ended_at'] = Variable<DateTime>(endedAt);
    map['effective_minutes'] = Variable<int>(effectiveMinutes);
    return map;
  }

  SettlementsCompanion toCompanion(bool nullToAbsent) {
    return SettlementsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      startedAt: Value(startedAt),
      endedAt: Value(endedAt),
      effectiveMinutes: Value(effectiveMinutes),
    );
  }

  factory Settlement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Settlement(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime>(json['endedAt']),
      effectiveMinutes: serializer.fromJson<int>(json['effectiveMinutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime>(endedAt),
      'effectiveMinutes': serializer.toJson<int>(effectiveMinutes),
    };
  }

  Settlement copyWith({
    String? id,
    String? taskId,
    DateTime? startedAt,
    DateTime? endedAt,
    int? effectiveMinutes,
  }) => Settlement(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt ?? this.endedAt,
    effectiveMinutes: effectiveMinutes ?? this.effectiveMinutes,
  );
  Settlement copyWithCompanion(SettlementsCompanion data) {
    return Settlement(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      effectiveMinutes: data.effectiveMinutes.present
          ? data.effectiveMinutes.value
          : this.effectiveMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Settlement(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('effectiveMinutes: $effectiveMinutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, taskId, startedAt, endedAt, effectiveMinutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Settlement &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.effectiveMinutes == this.effectiveMinutes);
}

class SettlementsCompanion extends UpdateCompanion<Settlement> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<DateTime> startedAt;
  final Value<DateTime> endedAt;
  final Value<int> effectiveMinutes;
  final Value<int> rowid;
  const SettlementsCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.effectiveMinutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettlementsCompanion.insert({
    required String id,
    required String taskId,
    required DateTime startedAt,
    required DateTime endedAt,
    required int effectiveMinutes,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       startedAt = Value(startedAt),
       endedAt = Value(endedAt),
       effectiveMinutes = Value(effectiveMinutes);
  static Insertable<Settlement> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<int>? effectiveMinutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (effectiveMinutes != null) 'effective_minutes': effectiveMinutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettlementsCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<DateTime>? startedAt,
    Value<DateTime>? endedAt,
    Value<int>? effectiveMinutes,
    Value<int>? rowid,
  }) {
    return SettlementsCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      effectiveMinutes: effectiveMinutes ?? this.effectiveMinutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (effectiveMinutes.present) {
      map['effective_minutes'] = Variable<int>(effectiveMinutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettlementsCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('effectiveMinutes: $effectiveMinutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActiveStatesTable extends ActiveStates
    with TableInfo<$ActiveStatesTable, ActiveState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActiveStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, taskId, startedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'active_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActiveState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActiveState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActiveState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
    );
  }

  @override
  $ActiveStatesTable createAlias(String alias) {
    return $ActiveStatesTable(attachedDatabase, alias);
  }
}

class ActiveState extends DataClass implements Insertable<ActiveState> {
  /// 固定 `current`
  final String id;
  final String taskId;
  final DateTime startedAt;
  const ActiveState({
    required this.id,
    required this.taskId,
    required this.startedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['started_at'] = Variable<DateTime>(startedAt);
    return map;
  }

  ActiveStatesCompanion toCompanion(bool nullToAbsent) {
    return ActiveStatesCompanion(
      id: Value(id),
      taskId: Value(taskId),
      startedAt: Value(startedAt),
    );
  }

  factory ActiveState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActiveState(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
    };
  }

  ActiveState copyWith({String? id, String? taskId, DateTime? startedAt}) =>
      ActiveState(
        id: id ?? this.id,
        taskId: taskId ?? this.taskId,
        startedAt: startedAt ?? this.startedAt,
      );
  ActiveState copyWithCompanion(ActiveStatesCompanion data) {
    return ActiveState(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActiveState(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, taskId, startedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActiveState &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.startedAt == this.startedAt);
}

class ActiveStatesCompanion extends UpdateCompanion<ActiveState> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<DateTime> startedAt;
  final Value<int> rowid;
  const ActiveStatesCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActiveStatesCompanion.insert({
    required String id,
    required String taskId,
    required DateTime startedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       startedAt = Value(startedAt);
  static Insertable<ActiveState> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<DateTime>? startedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (startedAt != null) 'started_at': startedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActiveStatesCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<DateTime>? startedAt,
    Value<int>? rowid,
  }) {
    return ActiveStatesCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      startedAt: startedAt ?? this.startedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActiveStatesCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('startedAt: $startedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingSharesTable extends PendingShares
    with TableInfo<$PendingSharesTable, PendingShare> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingSharesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _rawTextMeta = const VerificationMeta(
    'rawText',
  );
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
    'raw_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imagePathsMeta = const VerificationMeta(
    'imagePaths',
  );
  @override
  late final GeneratedColumn<String> imagePaths = GeneratedColumn<String>(
    'image_paths',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parsedMeta = const VerificationMeta('parsed');
  @override
  late final GeneratedColumn<String> parsed = GeneratedColumn<String>(
    'parsed',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    receivedAt,
    rawText,
    imagePaths,
    parsed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_shares';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingShare> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    if (data.containsKey('raw_text')) {
      context.handle(
        _rawTextMeta,
        rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta),
      );
    }
    if (data.containsKey('image_paths')) {
      context.handle(
        _imagePathsMeta,
        imagePaths.isAcceptableOrUnknown(data['image_paths']!, _imagePathsMeta),
      );
    }
    if (data.containsKey('parsed')) {
      context.handle(
        _parsedMeta,
        parsed.isAcceptableOrUnknown(data['parsed']!, _parsedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingShare map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingShare(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}received_at'],
      )!,
      rawText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_text'],
      ),
      imagePaths: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_paths'],
      ),
      parsed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parsed'],
      ),
    );
  }

  @override
  $PendingSharesTable createAlias(String alias) {
    return $PendingSharesTable(attachedDatabase, alias);
  }
}

class PendingShare extends DataClass implements Insertable<PendingShare> {
  final String id;
  final DateTime receivedAt;

  /// 分享原文；纯图片分享时为空
  final String? rawText;

  /// App 私有目录里的图片路径（JSON 数组）
  final String? imagePaths;

  /// 解析缓存（JSON）；null = 还没解析成功
  final String? parsed;
  const PendingShare({
    required this.id,
    required this.receivedAt,
    this.rawText,
    this.imagePaths,
    this.parsed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['received_at'] = Variable<DateTime>(receivedAt);
    if (!nullToAbsent || rawText != null) {
      map['raw_text'] = Variable<String>(rawText);
    }
    if (!nullToAbsent || imagePaths != null) {
      map['image_paths'] = Variable<String>(imagePaths);
    }
    if (!nullToAbsent || parsed != null) {
      map['parsed'] = Variable<String>(parsed);
    }
    return map;
  }

  PendingSharesCompanion toCompanion(bool nullToAbsent) {
    return PendingSharesCompanion(
      id: Value(id),
      receivedAt: Value(receivedAt),
      rawText: rawText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawText),
      imagePaths: imagePaths == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePaths),
      parsed: parsed == null && nullToAbsent
          ? const Value.absent()
          : Value(parsed),
    );
  }

  factory PendingShare.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingShare(
      id: serializer.fromJson<String>(json['id']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      rawText: serializer.fromJson<String?>(json['rawText']),
      imagePaths: serializer.fromJson<String?>(json['imagePaths']),
      parsed: serializer.fromJson<String?>(json['parsed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'rawText': serializer.toJson<String?>(rawText),
      'imagePaths': serializer.toJson<String?>(imagePaths),
      'parsed': serializer.toJson<String?>(parsed),
    };
  }

  PendingShare copyWith({
    String? id,
    DateTime? receivedAt,
    Value<String?> rawText = const Value.absent(),
    Value<String?> imagePaths = const Value.absent(),
    Value<String?> parsed = const Value.absent(),
  }) => PendingShare(
    id: id ?? this.id,
    receivedAt: receivedAt ?? this.receivedAt,
    rawText: rawText.present ? rawText.value : this.rawText,
    imagePaths: imagePaths.present ? imagePaths.value : this.imagePaths,
    parsed: parsed.present ? parsed.value : this.parsed,
  );
  PendingShare copyWithCompanion(PendingSharesCompanion data) {
    return PendingShare(
      id: data.id.present ? data.id.value : this.id,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      imagePaths: data.imagePaths.present
          ? data.imagePaths.value
          : this.imagePaths,
      parsed: data.parsed.present ? data.parsed.value : this.parsed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingShare(')
          ..write('id: $id, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('rawText: $rawText, ')
          ..write('imagePaths: $imagePaths, ')
          ..write('parsed: $parsed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, receivedAt, rawText, imagePaths, parsed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingShare &&
          other.id == this.id &&
          other.receivedAt == this.receivedAt &&
          other.rawText == this.rawText &&
          other.imagePaths == this.imagePaths &&
          other.parsed == this.parsed);
}

class PendingSharesCompanion extends UpdateCompanion<PendingShare> {
  final Value<String> id;
  final Value<DateTime> receivedAt;
  final Value<String?> rawText;
  final Value<String?> imagePaths;
  final Value<String?> parsed;
  final Value<int> rowid;
  const PendingSharesCompanion({
    this.id = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.rawText = const Value.absent(),
    this.imagePaths = const Value.absent(),
    this.parsed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingSharesCompanion.insert({
    required String id,
    this.receivedAt = const Value.absent(),
    this.rawText = const Value.absent(),
    this.imagePaths = const Value.absent(),
    this.parsed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PendingShare> custom({
    Expression<String>? id,
    Expression<DateTime>? receivedAt,
    Expression<String>? rawText,
    Expression<String>? imagePaths,
    Expression<String>? parsed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (receivedAt != null) 'received_at': receivedAt,
      if (rawText != null) 'raw_text': rawText,
      if (imagePaths != null) 'image_paths': imagePaths,
      if (parsed != null) 'parsed': parsed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingSharesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? receivedAt,
    Value<String?>? rawText,
    Value<String?>? imagePaths,
    Value<String?>? parsed,
    Value<int>? rowid,
  }) {
    return PendingSharesCompanion(
      id: id ?? this.id,
      receivedAt: receivedAt ?? this.receivedAt,
      rawText: rawText ?? this.rawText,
      imagePaths: imagePaths ?? this.imagePaths,
      parsed: parsed ?? this.parsed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (imagePaths.present) {
      map['image_paths'] = Variable<String>(imagePaths.value);
    }
    if (parsed.present) {
      map['parsed'] = Variable<String>(parsed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingSharesCompanion(')
          ..write('id: $id, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('rawText: $rawText, ')
          ..write('imagePaths: $imagePaths, ')
          ..write('parsed: $parsed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyCheckinsTable extends DailyCheckins
    with TableInfo<$DailyCheckinsTable, CheckIn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyCheckinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Mood, int> mood =
      GeneratedColumn<int>(
        'mood',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Mood>($DailyCheckinsTable.$convertermood);
  @override
  List<GeneratedColumn> get $columns => [id, day, mood];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_checkins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckIn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckIn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckIn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      mood: $DailyCheckinsTable.$convertermood.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}mood'],
        )!,
      ),
    );
  }

  @override
  $DailyCheckinsTable createAlias(String alias) {
    return $DailyCheckinsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Mood, int, int> $convertermood =
      const EnumIndexConverter<Mood>(Mood.values);
}

class CheckIn extends DataClass implements Insertable<CheckIn> {
  /// 固定 `current`
  final String id;

  /// yyyy-MM-dd
  final String day;
  final Mood mood;
  const CheckIn({required this.id, required this.day, required this.mood});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['day'] = Variable<String>(day);
    {
      map['mood'] = Variable<int>(
        $DailyCheckinsTable.$convertermood.toSql(mood),
      );
    }
    return map;
  }

  DailyCheckinsCompanion toCompanion(bool nullToAbsent) {
    return DailyCheckinsCompanion(
      id: Value(id),
      day: Value(day),
      mood: Value(mood),
    );
  }

  factory CheckIn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckIn(
      id: serializer.fromJson<String>(json['id']),
      day: serializer.fromJson<String>(json['day']),
      mood: $DailyCheckinsTable.$convertermood.fromJson(
        serializer.fromJson<int>(json['mood']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'day': serializer.toJson<String>(day),
      'mood': serializer.toJson<int>(
        $DailyCheckinsTable.$convertermood.toJson(mood),
      ),
    };
  }

  CheckIn copyWith({String? id, String? day, Mood? mood}) =>
      CheckIn(id: id ?? this.id, day: day ?? this.day, mood: mood ?? this.mood);
  CheckIn copyWithCompanion(DailyCheckinsCompanion data) {
    return CheckIn(
      id: data.id.present ? data.id.value : this.id,
      day: data.day.present ? data.day.value : this.day,
      mood: data.mood.present ? data.mood.value : this.mood,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckIn(')
          ..write('id: $id, ')
          ..write('day: $day, ')
          ..write('mood: $mood')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, day, mood);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckIn &&
          other.id == this.id &&
          other.day == this.day &&
          other.mood == this.mood);
}

class DailyCheckinsCompanion extends UpdateCompanion<CheckIn> {
  final Value<String> id;
  final Value<String> day;
  final Value<Mood> mood;
  final Value<int> rowid;
  const DailyCheckinsCompanion({
    this.id = const Value.absent(),
    this.day = const Value.absent(),
    this.mood = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyCheckinsCompanion.insert({
    required String id,
    required String day,
    required Mood mood,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       day = Value(day),
       mood = Value(mood);
  static Insertable<CheckIn> custom({
    Expression<String>? id,
    Expression<String>? day,
    Expression<int>? mood,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (day != null) 'day': day,
      if (mood != null) 'mood': mood,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyCheckinsCompanion copyWith({
    Value<String>? id,
    Value<String>? day,
    Value<Mood>? mood,
    Value<int>? rowid,
  }) {
    return DailyCheckinsCompanion(
      id: id ?? this.id,
      day: day ?? this.day,
      mood: mood ?? this.mood,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (mood.present) {
      map['mood'] = Variable<int>(
        $DailyCheckinsTable.$convertermood.toSql(mood.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyCheckinsCompanion(')
          ..write('id: $id, ')
          ..write('day: $day, ')
          ..write('mood: $mood, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $SchedulesTable schedules = $SchedulesTable(this);
  late final $ScheduleInstancesTable scheduleInstances =
      $ScheduleInstancesTable(this);
  late final $SettlementsTable settlements = $SettlementsTable(this);
  late final $ActiveStatesTable activeStates = $ActiveStatesTable(this);
  late final $PendingSharesTable pendingShares = $PendingSharesTable(this);
  late final $DailyCheckinsTable dailyCheckins = $DailyCheckinsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    tasks,
    schedules,
    scheduleInstances,
    settlements,
    activeStates,
    pendingShares,
    dailyCheckins,
  ];
}

typedef $$TasksTableCreateCompanionBuilder = TasksCompanion Function({
  required String id,
  Value<String?> description,
  required String title,
  required Tier tier,
  required Intensity intensity,
  Value<int?> estimateMinutes,
  Value<DateTime?> ddl,
  Value<bool> remindAtDdl,
  Value<int?> ddlRemindLeadMin,
  Value<DateTime> createdAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> deletedAt,
  Value<DateTime?> lastAdvancedAt,
  Value<String?> systemEventId,
  Value<int> rowid,
});
typedef $$TasksTableUpdateCompanionBuilder = TasksCompanion Function({
  Value<String> id,
  Value<String?> description,
  Value<String> title,
  Value<Tier> tier,
  Value<Intensity> intensity,
  Value<int?> estimateMinutes,
  Value<DateTime?> ddl,
  Value<bool> remindAtDdl,
  Value<int?> ddlRemindLeadMin,
  Value<DateTime> createdAt,
  Value<DateTime?> completedAt,
  Value<DateTime?> deletedAt,
  Value<DateTime?> lastAdvancedAt,
  Value<String?> systemEventId,
  Value<int> rowid,
});

class $$TasksTableFilterComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Tier, Tier, int> get tier =>
      $composableBuilder(
        column: $table.tier,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Intensity, Intensity, int> get intensity =>
      $composableBuilder(
        column: $table.intensity,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get estimateMinutes => $composableBuilder(
    column: $table.estimateMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ddl => $composableBuilder(
    column: $table.ddl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindAtDdl => $composableBuilder(
    column: $table.remindAtDdl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ddlRemindLeadMin => $composableBuilder(
    column: $table.ddlRemindLeadMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAdvancedAt => $composableBuilder(
    column: $table.lastAdvancedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TasksTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tier => $composableBuilder(
    column: $table.tier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intensity => $composableBuilder(
    column: $table.intensity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimateMinutes => $composableBuilder(
    column: $table.estimateMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ddl => $composableBuilder(
    column: $table.ddl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindAtDdl => $composableBuilder(
    column: $table.remindAtDdl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ddlRemindLeadMin => $composableBuilder(
    column: $table.ddlRemindLeadMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAdvancedAt => $composableBuilder(
    column: $table.lastAdvancedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Tier, int> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Intensity, int> get intensity =>
      $composableBuilder(column: $table.intensity, builder: (column) => column);

  GeneratedColumn<int> get estimateMinutes => $composableBuilder(
    column: $table.estimateMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get ddl =>
      $composableBuilder(column: $table.ddl, builder: (column) => column);

  GeneratedColumn<bool> get remindAtDdl => $composableBuilder(
    column: $table.remindAtDdl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ddlRemindLeadMin => $composableBuilder(
    column: $table.ddlRemindLeadMin,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAdvancedAt => $composableBuilder(
    column: $table.lastAdvancedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => column,
  );
}

class $$TasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTable,
          Task,
          $$TasksTableFilterComposer,
          $$TasksTableOrderingComposer,
          $$TasksTableAnnotationComposer,
          $$TasksTableCreateCompanionBuilder,
          $$TasksTableUpdateCompanionBuilder,
          (Task, BaseReferences<_$AppDatabase, $TasksTable, Task>),
          Task,
          PrefetchHooks Function()
        > {
  $$TasksTableTableManager(_$AppDatabase db, $TasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<Tier> tier = const Value.absent(),
                Value<Intensity> intensity = const Value.absent(),
                Value<int?> estimateMinutes = const Value.absent(),
                Value<DateTime?> ddl = const Value.absent(),
                Value<bool> remindAtDdl = const Value.absent(),
                Value<int?> ddlRemindLeadMin = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime?> lastAdvancedAt = const Value.absent(),
                Value<String?> systemEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                description: description,
                title: title,
                tier: tier,
                intensity: intensity,
                estimateMinutes: estimateMinutes,
                ddl: ddl,
                remindAtDdl: remindAtDdl,
                ddlRemindLeadMin: ddlRemindLeadMin,
                createdAt: createdAt,
                completedAt: completedAt,
                deletedAt: deletedAt,
                lastAdvancedAt: lastAdvancedAt,
                systemEventId: systemEventId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> description = const Value.absent(),
                required String title,
                required Tier tier,
                required Intensity intensity,
                Value<int?> estimateMinutes = const Value.absent(),
                Value<DateTime?> ddl = const Value.absent(),
                Value<bool> remindAtDdl = const Value.absent(),
                Value<int?> ddlRemindLeadMin = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime?> lastAdvancedAt = const Value.absent(),
                Value<String?> systemEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TasksCompanion.insert(
                id: id,
                description: description,
                title: title,
                tier: tier,
                intensity: intensity,
                estimateMinutes: estimateMinutes,
                ddl: ddl,
                remindAtDdl: remindAtDdl,
                ddlRemindLeadMin: ddlRemindLeadMin,
                createdAt: createdAt,
                completedAt: completedAt,
                deletedAt: deletedAt,
                lastAdvancedAt: lastAdvancedAt,
                systemEventId: systemEventId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TasksTable, Task>(table),
                  BaseReferences<_$AppDatabase, $TasksTable, Task>(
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

typedef $$TasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTable,
      Task,
      $$TasksTableFilterComposer,
      $$TasksTableOrderingComposer,
      $$TasksTableAnnotationComposer,
      $$TasksTableCreateCompanionBuilder,
      $$TasksTableUpdateCompanionBuilder,
      (Task, BaseReferences<_$AppDatabase, $TasksTable, Task>),
      Task,
      PrefetchHooks Function()
    >;
typedef $$SchedulesTableCreateCompanionBuilder = SchedulesCompanion Function({
  required String id,
  required String title,
  required String description,
  Value<int?> remindBeforeStartMin,
  Value<bool> ended,
  Value<DateTime?> generatedUntil,
  Value<DateTime?> deletedAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$SchedulesTableUpdateCompanionBuilder = SchedulesCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> description,
  Value<int?> remindBeforeStartMin,
  Value<bool> ended,
  Value<DateTime?> generatedUntil,
  Value<DateTime?> deletedAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$SchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ended => $composableBuilder(
    column: $table.ended,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get generatedUntil => $composableBuilder(
    column: $table.generatedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ended => $composableBuilder(
    column: $table.ended,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get generatedUntil => $composableBuilder(
    column: $table.generatedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ended =>
      $composableBuilder(column: $table.ended, builder: (column) => column);

  GeneratedColumn<DateTime> get generatedUntil => $composableBuilder(
    column: $table.generatedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SchedulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SchedulesTable,
          ScheduleDef,
          $$SchedulesTableFilterComposer,
          $$SchedulesTableOrderingComposer,
          $$SchedulesTableAnnotationComposer,
          $$SchedulesTableCreateCompanionBuilder,
          $$SchedulesTableUpdateCompanionBuilder,
          (
            ScheduleDef,
            BaseReferences<_$AppDatabase, $SchedulesTable, ScheduleDef>,
          ),
          ScheduleDef,
          PrefetchHooks Function()
        > {
  $$SchedulesTableTableManager(_$AppDatabase db, $SchedulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SchedulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SchedulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SchedulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int?> remindBeforeStartMin = const Value.absent(),
                Value<bool> ended = const Value.absent(),
                Value<DateTime?> generatedUntil = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion(
                id: id,
                title: title,
                description: description,
                remindBeforeStartMin: remindBeforeStartMin,
                ended: ended,
                generatedUntil: generatedUntil,
                deletedAt: deletedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String description,
                Value<int?> remindBeforeStartMin = const Value.absent(),
                Value<bool> ended = const Value.absent(),
                Value<DateTime?> generatedUntil = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion.insert(
                id: id,
                title: title,
                description: description,
                remindBeforeStartMin: remindBeforeStartMin,
                ended: ended,
                generatedUntil: generatedUntil,
                deletedAt: deletedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SchedulesTable, ScheduleDef>(table),
                  BaseReferences<_$AppDatabase, $SchedulesTable, ScheduleDef>(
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

typedef $$SchedulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SchedulesTable,
      ScheduleDef,
      $$SchedulesTableFilterComposer,
      $$SchedulesTableOrderingComposer,
      $$SchedulesTableAnnotationComposer,
      $$SchedulesTableCreateCompanionBuilder,
      $$SchedulesTableUpdateCompanionBuilder,
      (
        ScheduleDef,
        BaseReferences<_$AppDatabase, $SchedulesTable, ScheduleDef>,
      ),
      ScheduleDef,
      PrefetchHooks Function()
    >;
typedef $$ScheduleInstancesTableCreateCompanionBuilder =
    ScheduleInstancesCompanion Function({
      required String id,
      required String scheduleId,
      required DateTime start,
      Value<DateTime?> end,
      Value<int?> remindBeforeStartMin,
      Value<String?> systemEventId,
      Value<int> rowid,
    });
typedef $$ScheduleInstancesTableUpdateCompanionBuilder =
    ScheduleInstancesCompanion Function({
      Value<String> id,
      Value<String> scheduleId,
      Value<DateTime> start,
      Value<DateTime?> end,
      Value<int?> remindBeforeStartMin,
      Value<String?> systemEventId,
      Value<int> rowid,
    });

class $$ScheduleInstancesTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduleInstancesTable> {
  $$ScheduleInstancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScheduleInstancesTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduleInstancesTable> {
  $$ScheduleInstancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScheduleInstancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduleInstancesTable> {
  $$ScheduleInstancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scheduleId => $composableBuilder(
    column: $table.scheduleId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get start =>
      $composableBuilder(column: $table.start, builder: (column) => column);

  GeneratedColumn<DateTime> get end =>
      $composableBuilder(column: $table.end, builder: (column) => column);

  GeneratedColumn<int> get remindBeforeStartMin => $composableBuilder(
    column: $table.remindBeforeStartMin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get systemEventId => $composableBuilder(
    column: $table.systemEventId,
    builder: (column) => column,
  );
}

class $$ScheduleInstancesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduleInstancesTable,
          ScheduleInstance,
          $$ScheduleInstancesTableFilterComposer,
          $$ScheduleInstancesTableOrderingComposer,
          $$ScheduleInstancesTableAnnotationComposer,
          $$ScheduleInstancesTableCreateCompanionBuilder,
          $$ScheduleInstancesTableUpdateCompanionBuilder,
          (
            ScheduleInstance,
            BaseReferences<
              _$AppDatabase,
              $ScheduleInstancesTable,
              ScheduleInstance
            >,
          ),
          ScheduleInstance,
          PrefetchHooks Function()
        > {
  $$ScheduleInstancesTableTableManager(
    _$AppDatabase db,
    $ScheduleInstancesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduleInstancesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduleInstancesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduleInstancesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scheduleId = const Value.absent(),
                Value<DateTime> start = const Value.absent(),
                Value<DateTime?> end = const Value.absent(),
                Value<int?> remindBeforeStartMin = const Value.absent(),
                Value<String?> systemEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleInstancesCompanion(
                id: id,
                scheduleId: scheduleId,
                start: start,
                end: end,
                remindBeforeStartMin: remindBeforeStartMin,
                systemEventId: systemEventId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scheduleId,
                required DateTime start,
                Value<DateTime?> end = const Value.absent(),
                Value<int?> remindBeforeStartMin = const Value.absent(),
                Value<String?> systemEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleInstancesCompanion.insert(
                id: id,
                scheduleId: scheduleId,
                start: start,
                end: end,
                remindBeforeStartMin: remindBeforeStartMin,
                systemEventId: systemEventId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduleInstancesTable, ScheduleInstance>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ScheduleInstancesTable,
                    ScheduleInstance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScheduleInstancesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduleInstancesTable,
      ScheduleInstance,
      $$ScheduleInstancesTableFilterComposer,
      $$ScheduleInstancesTableOrderingComposer,
      $$ScheduleInstancesTableAnnotationComposer,
      $$ScheduleInstancesTableCreateCompanionBuilder,
      $$ScheduleInstancesTableUpdateCompanionBuilder,
      (
        ScheduleInstance,
        BaseReferences<
          _$AppDatabase,
          $ScheduleInstancesTable,
          ScheduleInstance
        >,
      ),
      ScheduleInstance,
      PrefetchHooks Function()
    >;
typedef $$SettlementsTableCreateCompanionBuilder =
    SettlementsCompanion Function({
      required String id,
      required String taskId,
      required DateTime startedAt,
      required DateTime endedAt,
      required int effectiveMinutes,
      Value<int> rowid,
    });
typedef $$SettlementsTableUpdateCompanionBuilder =
    SettlementsCompanion Function({
      Value<String> id,
      Value<String> taskId,
      Value<DateTime> startedAt,
      Value<DateTime> endedAt,
      Value<int> effectiveMinutes,
      Value<int> rowid,
    });

class $$SettlementsTableFilterComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get effectiveMinutes => $composableBuilder(
    column: $table.effectiveMinutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettlementsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get effectiveMinutes => $composableBuilder(
    column: $table.effectiveMinutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettlementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get effectiveMinutes => $composableBuilder(
    column: $table.effectiveMinutes,
    builder: (column) => column,
  );
}

class $$SettlementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettlementsTable,
          Settlement,
          $$SettlementsTableFilterComposer,
          $$SettlementsTableOrderingComposer,
          $$SettlementsTableAnnotationComposer,
          $$SettlementsTableCreateCompanionBuilder,
          $$SettlementsTableUpdateCompanionBuilder,
          (
            Settlement,
            BaseReferences<_$AppDatabase, $SettlementsTable, Settlement>,
          ),
          Settlement,
          PrefetchHooks Function()
        > {
  $$SettlementsTableTableManager(_$AppDatabase db, $SettlementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettlementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettlementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettlementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> endedAt = const Value.absent(),
                Value<int> effectiveMinutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettlementsCompanion(
                id: id,
                taskId: taskId,
                startedAt: startedAt,
                endedAt: endedAt,
                effectiveMinutes: effectiveMinutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                required DateTime startedAt,
                required DateTime endedAt,
                required int effectiveMinutes,
                Value<int> rowid = const Value.absent(),
              }) => SettlementsCompanion.insert(
                id: id,
                taskId: taskId,
                startedAt: startedAt,
                endedAt: endedAt,
                effectiveMinutes: effectiveMinutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettlementsTable, Settlement>(table),
                  BaseReferences<_$AppDatabase, $SettlementsTable, Settlement>(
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

typedef $$SettlementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettlementsTable,
      Settlement,
      $$SettlementsTableFilterComposer,
      $$SettlementsTableOrderingComposer,
      $$SettlementsTableAnnotationComposer,
      $$SettlementsTableCreateCompanionBuilder,
      $$SettlementsTableUpdateCompanionBuilder,
      (
        Settlement,
        BaseReferences<_$AppDatabase, $SettlementsTable, Settlement>,
      ),
      Settlement,
      PrefetchHooks Function()
    >;
typedef $$ActiveStatesTableCreateCompanionBuilder =
    ActiveStatesCompanion Function({
      required String id,
      required String taskId,
      required DateTime startedAt,
      Value<int> rowid,
    });
typedef $$ActiveStatesTableUpdateCompanionBuilder =
    ActiveStatesCompanion Function({
      Value<String> id,
      Value<String> taskId,
      Value<DateTime> startedAt,
      Value<int> rowid,
    });

class $$ActiveStatesTableFilterComposer
    extends Composer<_$AppDatabase, $ActiveStatesTable> {
  $$ActiveStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActiveStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActiveStatesTable> {
  $$ActiveStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActiveStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActiveStatesTable> {
  $$ActiveStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);
}

class $$ActiveStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActiveStatesTable,
          ActiveState,
          $$ActiveStatesTableFilterComposer,
          $$ActiveStatesTableOrderingComposer,
          $$ActiveStatesTableAnnotationComposer,
          $$ActiveStatesTableCreateCompanionBuilder,
          $$ActiveStatesTableUpdateCompanionBuilder,
          (
            ActiveState,
            BaseReferences<_$AppDatabase, $ActiveStatesTable, ActiveState>,
          ),
          ActiveState,
          PrefetchHooks Function()
        > {
  $$ActiveStatesTableTableManager(_$AppDatabase db, $ActiveStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActiveStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActiveStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActiveStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActiveStatesCompanion(
                id: id,
                taskId: taskId,
                startedAt: startedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                required DateTime startedAt,
                Value<int> rowid = const Value.absent(),
              }) => ActiveStatesCompanion.insert(
                id: id,
                taskId: taskId,
                startedAt: startedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActiveStatesTable, ActiveState>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ActiveStatesTable,
                    ActiveState
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActiveStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActiveStatesTable,
      ActiveState,
      $$ActiveStatesTableFilterComposer,
      $$ActiveStatesTableOrderingComposer,
      $$ActiveStatesTableAnnotationComposer,
      $$ActiveStatesTableCreateCompanionBuilder,
      $$ActiveStatesTableUpdateCompanionBuilder,
      (
        ActiveState,
        BaseReferences<_$AppDatabase, $ActiveStatesTable, ActiveState>,
      ),
      ActiveState,
      PrefetchHooks Function()
    >;
typedef $$PendingSharesTableCreateCompanionBuilder =
    PendingSharesCompanion Function({
      required String id,
      Value<DateTime> receivedAt,
      Value<String?> rawText,
      Value<String?> imagePaths,
      Value<String?> parsed,
      Value<int> rowid,
    });
typedef $$PendingSharesTableUpdateCompanionBuilder =
    PendingSharesCompanion Function({
      Value<String> id,
      Value<DateTime> receivedAt,
      Value<String?> rawText,
      Value<String?> imagePaths,
      Value<String?> parsed,
      Value<int> rowid,
    });

class $$PendingSharesTableFilterComposer
    extends Composer<_$AppDatabase, $PendingSharesTable> {
  $$PendingSharesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePaths => $composableBuilder(
    column: $table.imagePaths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parsed => $composableBuilder(
    column: $table.parsed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingSharesTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingSharesTable> {
  $$PendingSharesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePaths => $composableBuilder(
    column: $table.imagePaths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parsed => $composableBuilder(
    column: $table.parsed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingSharesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingSharesTable> {
  $$PendingSharesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<String> get imagePaths => $composableBuilder(
    column: $table.imagePaths,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parsed =>
      $composableBuilder(column: $table.parsed, builder: (column) => column);
}

class $$PendingSharesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingSharesTable,
          PendingShare,
          $$PendingSharesTableFilterComposer,
          $$PendingSharesTableOrderingComposer,
          $$PendingSharesTableAnnotationComposer,
          $$PendingSharesTableCreateCompanionBuilder,
          $$PendingSharesTableUpdateCompanionBuilder,
          (
            PendingShare,
            BaseReferences<_$AppDatabase, $PendingSharesTable, PendingShare>,
          ),
          PendingShare,
          PrefetchHooks Function()
        > {
  $$PendingSharesTableTableManager(_$AppDatabase db, $PendingSharesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingSharesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingSharesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingSharesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<String?> imagePaths = const Value.absent(),
                Value<String?> parsed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingSharesCompanion(
                id: id,
                receivedAt: receivedAt,
                rawText: rawText,
                imagePaths: imagePaths,
                parsed: parsed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> receivedAt = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<String?> imagePaths = const Value.absent(),
                Value<String?> parsed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingSharesCompanion.insert(
                id: id,
                receivedAt: receivedAt,
                rawText: rawText,
                imagePaths: imagePaths,
                parsed: parsed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingSharesTable, PendingShare>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingSharesTable,
                    PendingShare
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingSharesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingSharesTable,
      PendingShare,
      $$PendingSharesTableFilterComposer,
      $$PendingSharesTableOrderingComposer,
      $$PendingSharesTableAnnotationComposer,
      $$PendingSharesTableCreateCompanionBuilder,
      $$PendingSharesTableUpdateCompanionBuilder,
      (
        PendingShare,
        BaseReferences<_$AppDatabase, $PendingSharesTable, PendingShare>,
      ),
      PendingShare,
      PrefetchHooks Function()
    >;
typedef $$DailyCheckinsTableCreateCompanionBuilder =
    DailyCheckinsCompanion Function({
      required String id,
      required String day,
      required Mood mood,
      Value<int> rowid,
    });
typedef $$DailyCheckinsTableUpdateCompanionBuilder =
    DailyCheckinsCompanion Function({
      Value<String> id,
      Value<String> day,
      Value<Mood> mood,
      Value<int> rowid,
    });

class $$DailyCheckinsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyCheckinsTable> {
  $$DailyCheckinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Mood, Mood, int> get mood =>
      $composableBuilder(
        column: $table.mood,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$DailyCheckinsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyCheckinsTable> {
  $$DailyCheckinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyCheckinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyCheckinsTable> {
  $$DailyCheckinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Mood, int> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => column);
}

class $$DailyCheckinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyCheckinsTable,
          CheckIn,
          $$DailyCheckinsTableFilterComposer,
          $$DailyCheckinsTableOrderingComposer,
          $$DailyCheckinsTableAnnotationComposer,
          $$DailyCheckinsTableCreateCompanionBuilder,
          $$DailyCheckinsTableUpdateCompanionBuilder,
          (
            CheckIn,
            BaseReferences<_$AppDatabase, $DailyCheckinsTable, CheckIn>,
          ),
          CheckIn,
          PrefetchHooks Function()
        > {
  $$DailyCheckinsTableTableManager(_$AppDatabase db, $DailyCheckinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyCheckinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyCheckinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyCheckinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<Mood> mood = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyCheckinsCompanion(
                id: id,
                day: day,
                mood: mood,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String day,
                required Mood mood,
                Value<int> rowid = const Value.absent(),
              }) => DailyCheckinsCompanion.insert(
                id: id,
                day: day,
                mood: mood,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyCheckinsTable, CheckIn>(table),
                  BaseReferences<_$AppDatabase, $DailyCheckinsTable, CheckIn>(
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

typedef $$DailyCheckinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyCheckinsTable,
      CheckIn,
      $$DailyCheckinsTableFilterComposer,
      $$DailyCheckinsTableOrderingComposer,
      $$DailyCheckinsTableAnnotationComposer,
      $$DailyCheckinsTableCreateCompanionBuilder,
      $$DailyCheckinsTableUpdateCompanionBuilder,
      (CheckIn, BaseReferences<_$AppDatabase, $DailyCheckinsTable, CheckIn>),
      CheckIn,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db, _db.tasks);
  $$SchedulesTableTableManager get schedules =>
      $$SchedulesTableTableManager(_db, _db.schedules);
  $$ScheduleInstancesTableTableManager get scheduleInstances =>
      $$ScheduleInstancesTableTableManager(_db, _db.scheduleInstances);
  $$SettlementsTableTableManager get settlements =>
      $$SettlementsTableTableManager(_db, _db.settlements);
  $$ActiveStatesTableTableManager get activeStates =>
      $$ActiveStatesTableTableManager(_db, _db.activeStates);
  $$PendingSharesTableTableManager get pendingShares =>
      $$PendingSharesTableTableManager(_db, _db.pendingShares);
  $$DailyCheckinsTableTableManager get dailyCheckins =>
      $$DailyCheckinsTableTableManager(_db, _db.dailyCheckins);
}
