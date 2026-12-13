import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String> add(String title,
          {Tier tier = Tier.task, DateTime? createdAt}) =>
      db.createTask(
        title: title,
        tier: tier,
        intensity: Intensity.medium,
        estimateMinutes: tier == Tier.chore ? null : 45,
        createdAt: createdAt,
      );

  test('新建 → 活跃列表可见，字段落库', () async {
    await db.createTask(
      title: '交高数作业',
      tier: Tier.task,
      intensity: Intensity.high,
      description: '周五前交',
      estimateMinutes: 60,
      ddl: DateTime(2026, 11, 3, 23, 59),
      remindAtDdl: true,
      ddlRemindLeadMin: 30,
    );
    final rows = await db.watchActiveTasks().first;
    expect(rows.length, 1);
    final t = rows.single;
    expect(t.title, '交高数作业');
    expect(t.intensity, Intensity.high);
    expect(t.estimateMinutes, 60);
    expect(t.remindAtDdl, isTrue);
    expect(t.completedAt, isNull);
    expect(t.deletedAt, isNull);
  });

  test('完成（结项/琐事完结）→ 移入已完成；撤销 → 回活跃', () async {
    final a = await add('项目A', tier: Tier.project);
    await db.completeTask(a);
    expect((await db.watchActiveTasks().first), isEmpty);
    var done = await db.watchCompletedTasks().first;
    expect(done.single.id, a);
    expect(done.single.completedAt, isNotNull);

    await db.undoCompleteTask(a);
    expect((await db.watchCompletedTasks().first), isEmpty);
    expect((await db.watchActiveTasks().first).single.id, a);
  });

  test('软删除 → 已删除列表；已完成的删除也归已删除；恢复照旧派生', () async {
    final a = await add('任务A');
    final b = await add('任务B');
    await db.completeTask(b);
    await db.softDeleteTask(a);
    await db.softDeleteTask(b);

    expect((await db.watchActiveTasks().first), isEmpty);
    var active = await db.watchCompletedTasks().first;
    expect(active, isEmpty); // 已删除的不再出现在已完成
    final deleted = await db.watchDeletedTasks().first;
    expect(deleted.map((t) => t.id).toSet(), {a, b});

    await db.restoreTask(a);
    expect((await db.watchActiveTasks().first).single.id, a);
    // b 恢复后仍保持完成态（completedAt 照旧）
    await db.restoreTask(b);
    expect((await db.watchCompletedTasks().first).single.id, b);
  });

  test('编辑：只改表单字段，状态列不动', () async {
    final a = await add('旧标题');
    await db.completeTask(a);
    await db.updateTask(
      a,
      title: '新标题',
      tier: Tier.chore,
      intensity: Intensity.low,
      estimateMinutes: null,
      remindAtDdl: false,
      ddlRemindLeadMin: null,
    );
    final t = (await db.watchCompletedTasks().first).single;
    expect(t.title, '新标题');
    expect(t.tier, Tier.chore);
    expect(t.estimateMinutes, isNull);
    expect(t.completedAt, isNotNull); // 完成态没被编辑抹掉
  });

  test('recentTasks：新在前、排除已删除、limit 生效', () async {
    final d = DateTime(2026, 1, 1);
    final a = await add('A', createdAt: d);
    await add('B', createdAt: d.add(const Duration(days: 1)));
    await add('C', createdAt: d.add(const Duration(days: 2)));
    await db.softDeleteTask(a);
    final recent = await db.recentTasks(2);
    expect(recent.map((t) => t.title), ['C', 'B']);
    expect(recent, isNot(contains(a)));
  });

  test('spentMinutesOf：按任务聚合结算流分钟', () async {
    final a = await add('A');
    final b = await add('B');
    final now = DateTime(2026, 1, 1, 10);
    Future<void> settle(String taskId, int minutes, DateTime start) =>
        db.into(db.settlements).insert(
              SettlementsCompanion.insert(
                id: newId(),
                taskId: taskId,
                startedAt: start,
                endedAt: start.add(Duration(minutes: minutes)),
                effectiveMinutes: minutes,
              ),
            );
    await settle(a, 30, now);
    await settle(a, 25, now.add(const Duration(hours: 3)));
    await settle(b, 10, now);
    expect(await db.spentMinutesOf([a, b]), {a: 55, b: 10});
    expect(await db.spentMinutesOf(const []), isEmpty);
  });
}
