import 'package:drift/drift.dart';

import '../../domain/entities/enums.dart';

// 生成的 database.g.dart 是本库的 part，枚举要在这里对库作用域可见
export '../../domain/entities/enums.dart';

/// 任务：结构化字段是权威，描述仅作解析上下文保留。
/// 状态不设列，全量派生（完成 = completedAt 非空；聚焦中 = active_state
/// 指向本行；软删除 = deletedAt 非空），见 ARCHITECTURE §4。
@DataClassName('Task')
class Tasks extends Table {
  TextColumn get id => text()();

  /// 自然语言描述；解析时的原文上下文
  TextColumn get description => text().nullable()();

  /// LLM 提取的短标题，卡片/列表显示，可手改
  TextColumn get title => text()();
  IntColumn get tier => intEnum<Tier>()();
  IntColumn get intensity => intEnum<Intensity>()();

  /// 任务 = 单次预计耗时；项目 = 单次建议投入块；琐事 = null
  IntColumn get estimateMinutes => integer().nullable()();
  DateTimeColumn get ddl => dateTime().nullable()();

  /// DDL 是否提醒（默认值由 AI 预测，可改）
  BoolColumn get remindAtDdl => boolean().withDefault(const Constant(false))();

  /// DDL 提前多久提醒（分钟）
  IntColumn get ddlRemindLeadMin => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// 置位 = 软删除；恢复 = 清空（完成与否仍由 completedAt 派生）
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// 最近推进时刻（结算时刷新；推荐冷却分输入）
  DateTimeColumn get lastAdvancedAt => dateTime().nullable()();

  /// 系统日历镜像事件 id（DDL 点事件，§8）
  TextColumn get systemEventId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 日程定义：发生时间与重复模式全在描述里，由 LLM 生成实例。
@DataClassName('ScheduleDef')
class Schedules extends Table {
  TextColumn get id => text()();

  /// LLM 从描述提炼的短名（列表/日历/空档提示显示）；用户可在表单里手改
  TextColumn get title => text()();
  TextColumn get description => text()();

  /// 开始前多少分钟提醒；null = 不提醒，0 = 开始时刻提醒
  IntColumn get remindBeforeStartMin => integer().nullable()();

  /// LLM 判定该日程未来不再有任何实例
  BoolColumn get ended => boolean().withDefault(const Constant(false))();

  /// 实例已生成到哪一天（窗口末端）；null = 还没生成过
  DateTimeColumn get generatedUntil => dateTime().nullable()();

  /// 软删除；删除时清未来实例与系统日历镜像，撤销时重新生成
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 日程实例：LLM 从定义生成，覆盖未来 instanceCacheDays 天。
/// 用户只能改定义。
@DataClassName('ScheduleInstance')
class ScheduleInstances extends Table {
  TextColumn get id => text()();
  TextColumn get scheduleId => text()();
  DateTimeColumn get start => dateTime()();

  /// 可空（没有明确结束时间的日程）
  DateTimeColumn get end => dateTime().nullable()();

  /// 生成时从定义继承（含 0）
  IntColumn get remindBeforeStartMin => integer().nullable()();

  /// 系统日历镜像事件的 id（§8）
  TextColumn get systemEventId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 结算流水：能量账单与项目累计的记账单位。
@DataClassName('Settlement')
class Settlements extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text()();

  /// 本次聚焦的进入时刻与账面结束时刻（= startedAt + effectiveMinutes）
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  IntColumn get effectiveMinutes => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 聚焦状态（单行内部表）：进程被杀后恢复"现场保持"的唯一锚点。
/// 写入与删除都与结算/退出同事务。
@DataClassName('ActiveState')
class ActiveStates extends Table {
  /// 固定 `current`
  TextColumn get id => text()();
  TextColumn get taskId => text()();
  DateTimeColumn get startedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 分享暂存（内部表，无 UI）：收到分享先同步落盘再处理。
/// 行在 = 未完成；确认/取消后即删行。
@DataClassName('PendingShare')
class PendingShares extends Table {
  TextColumn get id => text()();
  DateTimeColumn get receivedAt => dateTime().withDefault(currentDateAndTime)();

  /// 分享原文；纯图片分享时为空
  TextColumn get rawText => text().nullable()();

  /// App 私有目录里的图片路径（JSON 数组）
  TextColumn get imagePaths => text().nullable()();

  /// 解析缓存（JSON）；null = 还没解析成功
  TextColumn get parsed => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 每日打卡（单行内部表）：只存最近一次打卡，day ≠ 今日即视为未打卡。
@DataClassName('CheckIn')
class DailyCheckins extends Table {
  /// 固定 `current`
  TextColumn get id => text()();

  /// yyyy-MM-dd
  TextColumn get day => text()();
  IntColumn get mood => intEnum<Mood>()();

  @override
  Set<Column> get primaryKey => {id};
}
