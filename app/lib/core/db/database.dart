import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

const _uuid = Uuid();

String newId() => _uuid.v4();

@DriftDatabase(
  tables: [
    Tasks,
    Schedules,
    ScheduleInstances,
    Settlements,
    ActiveStates,
    PendingShares,
    DailyCheckins,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  /// 开发期数据弃保：升级即清库重建（ARCH §13）。
  /// 连库里的未知表一起 drop：v1 遗留的 task_events / timer_states 不在
  /// 本版本的表定义里，drift 的重建不会碰它们
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      final rows = await customSelect(
        "select name from sqlite_master "
        "where type = 'table' and name not like 'sqlite_%'",
      ).get();
      for (final row in rows) {
        await customStatement(
          'drop table if exists "${row.read<String>('name')}"',
        );
      }
      await m.createAll();
    },
  );

  // ---------------- 任务 ----------------

  /// 新建任务（表单保存）。琐事的 estimateMinutes 由调用方传 null。
  Future<String> createTask({
    String? id,
    required String title,
    required Tier tier,
    required Intensity intensity,
    String? description,
    int? estimateMinutes,
    DateTime? ddl,
    bool remindAtDdl = false,
    int? ddlRemindLeadMin,
    DateTime? createdAt,
  }) async {
    final tid = id ?? newId();
    await into(tasks).insert(
      TasksCompanion.insert(
        id: tid,
        title: title,
        tier: tier,
        intensity: intensity,
        description: Value(description),
        estimateMinutes: Value(estimateMinutes),
        ddl: Value(ddl),
        remindAtDdl: Value(remindAtDdl),
        ddlRemindLeadMin: Value(ddlRemindLeadMin),
        createdAt:
            createdAt == null ? const Value.absent() : Value(createdAt),
      ),
    );
    return tid;
  }

  /// 编辑任务（表单保存）：只写表单能改的字段，状态列全量派生不动
  Future<void> updateTask(
    String id, {
    required String title,
    required Tier tier,
    required Intensity intensity,
    String? description,
    int? estimateMinutes,
    DateTime? ddl,
    required bool remindAtDdl,
    int? ddlRemindLeadMin,
  }) =>
      (update(tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          title: Value(title),
          tier: Value(tier),
          intensity: Value(intensity),
          description: Value(description),
          estimateMinutes: Value(estimateMinutes),
          ddl: Value(ddl),
          remindAtDdl: Value(remindAtDdl),
          ddlRemindLeadMin: Value(ddlRemindLeadMin),
        ),
      );

  /// 活跃任务（未完成未删除），创建序
  Stream<List<Task>> watchActiveTasks() {
    return (select(tasks)
          ..where((t) => t.completedAt.isNull() & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  /// 已完成任务（含琐事完结与项目结项），最近完成在前
  Stream<List<Task>> watchCompletedTasks() {
    return (select(tasks)
          ..where(
            (t) => t.completedAt.isNotNull() & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm(
              expression: t.completedAt,
              mode: OrderingMode.desc,
            ),
          ]))
        .watch();
  }

  /// 已删除任务（软删除），最近删除在前
  Stream<List<Task>> watchDeletedTasks() {
    return (select(tasks)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([
            (t) => OrderingTerm(
              expression: t.deletedAt,
              mode: OrderingMode.desc,
            ),
          ]))
        .watch();
  }

  /// 软删除：置 deletedAt（删除聚焦中的任务先清 active_state，M5 接）
  Future<void> softDeleteTask(String id) =>
      (update(tasks)..where((t) => t.id.equals(id)))
          .write(TasksCompanion(deletedAt: Value(DateTime.now())));

  /// 恢复软删除：清 deletedAt，完成与否由 completedAt 照旧派生
  Future<void> restoreTask(String id) =>
      (update(tasks)..where((t) => t.id.equals(id)))
          .write(const TasksCompanion(deletedAt: Value(null)));

  /// 完成（琐事勾选/项目结项）：completedAt = now，不经结算器
  Future<void> completeTask(String id) =>
      (update(tasks)..where((t) => t.id.equals(id)))
          .write(TasksCompanion(completedAt: Value(DateTime.now())));

  /// 撤销完成：清 completedAt，回活跃池
  Future<void> undoCompleteTask(String id) =>
      (update(tasks)..where((t) => t.id.equals(id)))
          .write(const TasksCompanion(completedAt: Value(null)));

  /// 解析预测的范例：最近 n 条未删除任务（含已完成），新在前
  Future<List<Task>> recentTasks(int n) {
    return (select(tasks)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(n))
        .get();
  }

  /// 任务累计有效分钟（结算流聚合，项目累计投入与本地预估基线的口径）
  Future<Map<String, int>> spentMinutesOf(List<String> taskIds) async {
    if (taskIds.isEmpty) return {};
    final rows = await (select(settlements)
          ..where((s) => s.taskId.isIn(taskIds)))
        .get();
    final out = <String, int>{};
    for (final r in rows) {
      out[r.taskId] = (out[r.taskId] ?? 0) + r.effectiveMinutes;
    }
    return out;
  }

  // ---------------- 日程定义与实例 ----------------

  Future<int> countSchedules() async {
    final count = countAll();
    final row = await (selectOnly(schedules)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> insertSchedule(SchedulesCompanion row) =>
      into(schedules).insert(row);

  Future<List<ScheduleDef>> allSchedules() => select(schedules).get();

  Future<ScheduleDef?> scheduleById(String id) =>
      (select(schedules)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> updateSchedule(SchedulesCompanion row, String id) =>
      (update(schedules)..where((s) => s.id.equals(id))).write(row);

  /// 普通列表（未删除、未结束）与已结束/已删除子入口三个视图
  Stream<List<ScheduleDef>> watchSchedules({
    bool ended = false,
    bool deleted = false,
  }) {
    return (select(schedules)
          ..where(
            (s) => deleted
                ? s.deletedAt.isNotNull()
                : s.deletedAt.isNull() & s.ended.equals(ended),
          )
          ..orderBy([(s) => OrderingTerm(expression: s.createdAt)]))
        .watch();
  }

  /// 全部定义（含已删除/已结束）：窗口规划的待办判定从这张表全量算
  Stream<List<ScheduleDef>> watchAllSchedules() => select(schedules).watch();

  /// 软删除：置 deletedAt 并清掉未来实例（撤销删除时重新生成；
  /// 系统日历镜像的清理随 M3 接入）
  Future<void> softDeleteSchedule(String id) async {
    await transaction(() async {
      await (update(schedules)..where((s) => s.id.equals(id))).write(
        SchedulesCompanion(deletedAt: Value(DateTime.now())),
      );
      await _deleteFutureInstances(id);
    });
  }

  /// 恢复：清 deletedAt；实例由调用方触发生成
  Future<void> restoreSchedule(String id) =>
      (update(schedules)..where((s) => s.id.equals(id))).write(
        const SchedulesCompanion(deletedAt: Value(null)),
      );

  Future<void> _deleteFutureInstances(String id) {
    final now = DateTime.now();
    return (delete(scheduleInstances)..where(
          (i) =>
              i.scheduleId.equals(id) & i.start.isBiggerOrEqualValue(now),
        ))
        .go();
  }

  /// 应用一次 LLM 生成结果：删该定义 windowStart 之后的旧实例、插入新实例、
  /// 更新 generatedUntil 与 ended；事务保证原子性。
  /// 提醒提前量取定义**当前**的值，生成时继承到实例上
  Future<void> applyGeneration(
    String defId,
    DateTime windowStart,
    DateTime windowEnd, {
    bool ended = false,
    required List<GeneratedInstance> rows,
  }) async {
    await transaction(() async {
      await (delete(scheduleInstances)..where(
            (i) =>
                i.scheduleId.equals(defId) &
                i.start.isBiggerOrEqualValue(windowStart),
          ))
          .go();
      final def = await scheduleById(defId);
      final remind = def?.remindBeforeStartMin;
      if (rows.isNotEmpty) {
        await batch((b) {
          b.insertAll(scheduleInstances, [
            for (final r in rows)
              ScheduleInstancesCompanion.insert(
                id: newId(),
                scheduleId: defId,
                title: r.title,
                start: r.start,
                end: Value(r.end),
                remindBeforeStartMin: Value(remind),
              ),
          ]);
        });
      }
      await (update(schedules)..where((s) => s.id.equals(defId))).write(
        SchedulesCompanion(
          ended: Value(ended),
          generatedUntil: Value(windowEnd),
        ),
      );
    });
  }

  Stream<List<ScheduleInstance>> watchInstancesOf(String scheduleId) {
    return (select(scheduleInstances)
          ..where((i) => i.scheduleId.equals(scheduleId))
          ..orderBy([(i) => OrderingTerm(expression: i.start)]))
        .watch();
  }

  /// 每个定义未来最近的一个实例（日程列表副标题用）
  Stream<Map<String, ScheduleInstance>> watchNextInstanceOfEach() {
    return (select(
      scheduleInstances,
    )..orderBy([(i) => OrderingTerm(expression: i.start)])).watch().map((rows) {
      final now = DateTime.now();
      final out = <String, ScheduleInstance>{};
      for (final r in rows) {
        if (!r.start.isBefore(now)) out.putIfAbsent(r.scheduleId, () => r);
      }
      return out;
    });
  }

  /// 设置了提醒、尚未开始的实例（提醒重算用）；
  /// 已删除/已结束定义的未来实例在删除/生成时已清掉，无需再过滤
  Future<List<ScheduleInstance>> upcomingRemindInstances(DateTime now) {
    return (select(scheduleInstances)..where(
          (i) =>
              i.remindBeforeStartMin.isNotNull() &
              i.start.isBiggerOrEqualValue(now),
        ))
        .get();
  }

  // ---------------- 提醒重算触发源 ----------------

  /// 开了 DDL 提醒、有 DDL 且未完成的未删除任务（提醒重算用）。
  /// 过期不过滤——查出来在 planReminders 里按提醒时刻剔除
  Future<List<Task>> ddlReminderTasks(DateTime now) {
    return (select(tasks)..where(
          (t) =>
              t.completedAt.isNull() &
              t.deletedAt.isNull() &
              t.remindAtDdl.equals(true) &
              t.ddl.isNotNull() &
              t.ddl.isBiggerOrEqualValue(now),
        ))
        .get();
  }

  /// 任务表任一变动（防抖后重算提醒）
  Stream<List<Task>> watchAllTasks() => select(tasks).watch();

  /// 实例表任一变动（生成/删除/跨天补一天后重算提醒）
  Stream<List<ScheduleInstance>> watchAllInstances() =>
      select(scheduleInstances).watch();
}

LazyDatabase _open() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    return NativeDatabase.createInBackground(
      File(p.join(dir.path, 'whattodo.sqlite')),
    );
  });
}

/// LLM 生成的一条实例（落库前的纯数据）
class GeneratedInstance {
  const GeneratedInstance({
    required this.title,
    required this.start,
    this.end,
  });
  final String title;
  final DateTime start;
  final DateTime? end;
}
