import 'dart:convert';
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

/// 单行内部表（active_state）的固定主键
const String kActiveStateId = 'current';

@DriftDatabase(
  tables: [
    Tasks,
    Schedules,
    ScheduleInstances,
    Settlements,
    ActiveStates,
    PendingShares,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  /// v4：下线每日打卡，drop daily_checkins（v3→v4 其余数据原样保留）
  @override
  int get schemaVersion => 4;

  /// v3 前的开发期版本：数据弃保，连库里的未知表一起 drop 后重建
  /// （v1 遗留表不在表定义里，drift 的重建不会碰它们）；
  /// v3 起为数据基线，升级必须保数据
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 3) {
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
        return;
      }
      if (from == 3) {
        await m.deleteTable('daily_checkins');
      }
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

  /// 软删除：置 deletedAt；删的正是聚焦中的任务时，同事务清掉 active_state
  /// （不记时长，ARCH §4「删除」）
  Future<void> softDeleteTask(String id) async {
    await transaction(() async {
      await (update(tasks)..where((t) => t.id.equals(id)))
          .write(TasksCompanion(deletedAt: Value(DateTime.now())));
      await (delete(activeStates)..where(
            (a) => a.id.equals(kActiveStateId) & a.taskId.equals(id),
          ))
          .go();
    });
  }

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

  // ---------------- 聚焦与结算 ----------------

  Future<Task?> taskById(String id) =>
      (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<Task?> watchTask(String id) =>
      (select(tasks)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<ActiveState?> watchActiveState() =>
      (select(activeStates)..where((a) => a.id.equals(kActiveStateId)))
          .watchSingleOrNull();

  Future<ActiveState?> activeStateRow() =>
      (select(activeStates)..where((a) => a.id.equals(kActiveStateId)))
          .getSingleOrNull();

  /// 进入聚焦（ARCH §7.1）：写单行 active_state。已在聚焦别的任务时直接改写
  /// 现场（startedAt 以本次为准）
  Future<void> startFocus(String taskId) =>
      into(activeStates).insertOnConflictUpdate(
        ActiveStatesCompanion.insert(
          id: kActiveStateId,
          taskId: taskId,
          startedAt: DateTime.now(),
        ),
      );

  /// 先放一放：删行回推荐池，不记时长
  Future<void> clearFocus() =>
      (delete(activeStates)..where((a) => a.id.equals(kActiveStateId))).go();

  /// 冷启动恢复现场（§7.1）：聚焦行在但其任务已失效（不存在/已完成/已删除）
  /// 时清掉该行并返回 null
  Future<({ActiveState state, Task task})?> restoreFocus() async {
    final row = await activeStateRow();
    if (row == null) return null;
    final task = await taskById(row.taskId);
    if (task == null || task.completedAt != null || task.deletedAt != null) {
      await clearFocus();
      return null;
    }
    return (state: row, task: task);
  }

  /// 结算落库（§7.3，同事务）：写流水 → 「累计」刷新 lastAdvancedAt
  /// 回推荐池 / 「完成」再置 completedAt 完结 → 清聚焦行。
  /// endedAt = startedAt + effectiveMinutes（账面区间，不存墙钟）
  Future<void> settleFocus({
    required Task task,
    required DateTime startedAt,
    required int effectiveMinutes,
    required bool complete,
  }) async {
    final now = DateTime.now();
    await transaction(() async {
      await into(settlements).insert(
        SettlementsCompanion.insert(
          id: newId(),
          taskId: task.id,
          startedAt: startedAt,
          endedAt: startedAt.add(Duration(minutes: effectiveMinutes)),
          effectiveMinutes: effectiveMinutes,
        ),
      );
      await (update(tasks)..where((t) => t.id.equals(task.id))).write(
        complete
            ? TasksCompanion(
                completedAt: Value(now),
                lastAdvancedAt: Value(now),
              )
            : TasksCompanion(lastAdvancedAt: Value(now)),
      );
      await clearFocus();
    });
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
  /// 系统日历镜像由 CalendarMirrorSync 收敛自动清理）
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
  /// 更新 generatedUntil 与 ended；事务保证原子性。名字属于定义，这里不碰
  /// （每日补窗口不得覆盖用户手改的 title）。
  /// 提醒提前量取定义**当前**的值，生成时继承到实例上
  Future<void> applyGeneration(
    String defId,
    DateTime windowStart,
    DateTime windowEnd, {
    bool ended = false,
    required List<GeneratedInstance> rows,
  }) async {
    // 名字只在表单保存时写（含解析结果），生成轮次不改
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

  /// 定义改了提醒：已生成实例继承的提前量跟着改（名字与时间不动，不调 LLM）
  Future<void> setInstancesRemind(String scheduleId, int? remind) =>
      (update(scheduleInstances)
            ..where((i) => i.scheduleId.equals(scheduleId)))
          .write(ScheduleInstancesCompanion(remindBeforeStartMin: Value(remind)));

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

  // ---------------- 日历镜像数据 ----------------

  /// 有 DDL 的活跃任务（日历镜像的 DDL 点事件用）；
  /// 完成/软删后不再期望镜像，收敛时事件自动撤掉
  Future<List<Task>> activeTasksWithDdl() {
    return (select(tasks)..where(
          (t) =>
              t.completedAt.isNull() &
              t.deletedAt.isNull() &
              t.ddl.isNotNull(),
        ))
        .get();
  }

  /// 全部实例（镜像的期望集合用）
  Future<List<ScheduleInstance>> allInstances() {
    return (select(scheduleInstances)
          ..orderBy([(i) => OrderingTerm(expression: i.start)]))
        .get();
  }

  /// 某时间窗内的实例（升序）；主页空档提示取「今天」
  Stream<List<ScheduleInstance>> watchInstancesBetween(
    DateTime from,
    DateTime to,
  ) {
    return (select(scheduleInstances)
          ..where((i) => i.start.isBetweenValues(from, to))
          ..orderBy([(i) => OrderingTerm(expression: i.start)]))
        .watch();
  }

  /// 写回实例的系统日历镜像事件 id（镜像收敛的一环）；
  /// 事务包住 → 监听者只收到一次通知
  Future<void> setInstanceSystemEventIds(Map<String, String> ids) =>
      transaction(() async {
        for (final e in ids.entries) {
          await (update(scheduleInstances)
                ..where((i) => i.id.equals(e.key)))
              .write(ScheduleInstancesCompanion(systemEventId: Value(e.value)));
        }
      });

  /// 写回任务的系统日历镜像事件 id（DDL 点事件）
  Future<void> setTaskSystemEventIds(Map<String, String> ids) =>
      transaction(() async {
        for (final e in ids.entries) {
          await (update(tasks)..where((t) => t.id.equals(e.key)))
              .write(TasksCompanion(systemEventId: Value(e.value)));
        }
      });

  // ---------------- 分享暂存（§10） ----------------

  /// 收到分享先同步落盘再解析：处理中途被杀也不会丢
  Future<void> insertPendingShare({
    required String id,
    String? rawText,
    List<String> imagePaths = const [],
  }) {
    return into(pendingShares).insert(
      PendingSharesCompanion.insert(
        id: id,
        receivedAt: Value(DateTime.now()),
        rawText: Value(rawText),
        imagePaths: Value(imagePaths.isEmpty ? null : jsonEncode(imagePaths)),
      ),
    );
  }

  /// 上次没处理完的分享（启动时重新解析并重新打开快捷表单）。
  /// 不叫 pendingShares：那会撞上生成的同名表访问器
  Future<List<PendingShare>> unfinishedShares() {
    return (select(
      pendingShares,
    )..orderBy([(p) => OrderingTerm(expression: p.receivedAt)])).get();
  }

  Future<void> setPendingParsed(String id, String? parsedJson) {
    return (update(pendingShares)..where((p) => p.id.equals(id))).write(
      PendingSharesCompanion(parsed: Value(parsedJson)),
    );
  }

  /// 确认/取消落库后删行：行在 = 未完成
  Future<void> deletePendingShare(String id) {
    return (delete(pendingShares)..where((p) => p.id.equals(id))).go();
  }

  /// 分享落库用的固定 id（§10）：由 pending 行 id 推得。表单落库后才删行，
  /// 中间被杀时重开会再弹一次表单——用同 id 落库，不会建出第二条
  String shareTaskId(String shareId) => 'share_${shareId}_task';

  String shareScheduleId(String shareId) => 'share_${shareId}_schedule';

  /// 这份分享之前是不是已经落过库（任务或日程任一存在）
  Future<bool> shareResolved(String shareId) async {
    final task = await (select(tasks)
          ..where((t) => t.id.equals(shareTaskId(shareId))))
        .getSingleOrNull();
    if (task != null) return true;
    final schedule = await (select(schedules)
          ..where((s) => s.id.equals(shareScheduleId(shareId))))
        .getSingleOrNull();
    return schedule != null;
  }

  // ---------------- 数据导出 ----------------

  /// 导出一致性快照到 [targetPath]：VACUUM INTO，不关库、不打断使用。
  /// 目标文件已存在会失败，调用方先清理。不能在事务内跑
  Future<void> exportSnapshot(String targetPath) =>
      customStatement('vacuum into ?', [targetPath]);

  // ---------------- 日历镜像触发源 ----------------

  /// 任务表任一变动（镜像收敛防抖后触发；表单/完成/删除/编辑都走这里）
  Stream<List<Task>> watchAllTasks() => select(tasks).watch();

  /// 实例表任一变动（生成/删除/跨天补一天后触发镜像收敛）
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

/// LLM 生成的一条实例（落库前的纯数据）：名字属于定义，实例只有时间
class GeneratedInstance {
  const GeneratedInstance({required this.start, this.end});
  final DateTime start;
  final DateTime? end;
}
