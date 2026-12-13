// 提醒期望集合(§9)：全量重算的纯函数部分。持久提醒 = 日程实例开始 + 任务 DDL，
// id 从记录 id 稳定派生(同一条覆盖注册，不叠加)，过点的不注册
import 'package:app/core/db/database.dart';
import 'package:app/core/notifications/reminder_plan.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 20, 10, 0);

  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<ScheduleInstance> addInstance({
    required String title,
    required DateTime start,
    int? remind,
  }) async {
    await db.insertSchedule(SchedulesCompanion.insert(
      id: 'def1',
      description: '每天 12:00 吃饭',
      remindBeforeStartMin: Value(remind),
    ));
    await db.applyGeneration(
      'def1',
      start,
      start.add(const Duration(days: 30)),
      rows: [GeneratedInstance(title: title, start: start)],
    );
    return (await db.watchAllInstances().first).first;
  }

  test('日程实例：提前 N 分钟，落在实例号段', () async {
    final i = await addInstance(
        title: '午饭', start: DateTime(2026, 11, 20, 12), remind: 10);

    final plan = planReminders(instances: [i], tasks: const [], now: now);

    expect(plan, hasLength(1));
    expect(plan.single.at, DateTime(2026, 11, 20, 11, 50));
    expect(isPersistentReminderId(plan.single.id), isTrue);
    expect(plan.single.id, reminderId(reminderSegInstance, i.id));
    expect(plan.single.body, contains('午饭'));
  });

  test('不设提醒的实例不注册', () async {
    final i = await addInstance(
        title: '睡觉', start: DateTime(2026, 11, 20, 23), remind: null);
    expect(planReminders(instances: [i], tasks: const [], now: now), isEmpty);
  });

  test('提前 0 分钟(开始时)：提醒落在开始时刻，不是「不提醒」', () async {
    final start = DateTime(2026, 11, 20, 12);
    final i = await addInstance(title: '开会', start: start, remind: 0);

    final plan = planReminders(instances: [i], tasks: const [], now: now);

    expect(plan, hasLength(1));
    expect(plan.single.at, start);
    expect(isPersistentReminderId(plan.single.id), isTrue);
  });

  test('任务 DDL：开了提醒才注册；关了或没 DDL 不注册；落在 DDL 号段', () async {
    final id1 = await db.createTask(
      title: '交作业',
      tier: Tier.chore,
      intensity: Intensity.low,
      ddl: DateTime(2026, 11, 21, 23, 59),
      remindAtDdl: true,
      ddlRemindLeadMin: 30,
    );
    final id2 = await db.createTask(
      title: '不提醒',
      tier: Tier.chore,
      intensity: Intensity.low,
      ddl: DateTime(2026, 11, 21, 23, 59),
      remindAtDdl: false,
    );
    await db.createTask(
      title: '没 DDL',
      tier: Tier.chore,
      intensity: Intensity.low,
      remindAtDdl: true,
    );
    final tasks = await db.ddlReminderTasks(now);

    final plan = planReminders(instances: const [], tasks: tasks, now: now);

    expect(tasks.map((t) => t.id), [id1]);
    expect(plan, hasLength(1));
    expect(plan.single.id, reminderId(reminderSegDdl, id1));
    expect(plan.single.at, DateTime(2026, 11, 21, 23, 29));
    expect(plan.single.body, contains('交作业'));
    expect(id2, isNot(plan.single.id));
  });

  test('已过提醒时刻的不注册；已完成/已删除的任务不参与', () async {
    // DDL 还没到、但"提前 30 分钟"的提醒时刻已过：查询能捞到，计划里剔除
    final overdue = await db.createTask(
      title: '快到的 DDL',
      tier: Tier.chore,
      intensity: Intensity.low,
      ddl: now.add(const Duration(minutes: 10)),
      remindAtDdl: true,
      ddlRemindLeadMin: 30,
    );
    final done = await db.createTask(
      title: '已完成的',
      tier: Tier.chore,
      intensity: Intensity.low,
      ddl: now.add(const Duration(hours: 2)),
      remindAtDdl: true,
    );
    await db.completeTask(done);
    final deleted = await db.createTask(
      title: '已删除的',
      tier: Tier.chore,
      intensity: Intensity.low,
      ddl: now.add(const Duration(hours: 2)),
      remindAtDdl: true,
    );
    await db.softDeleteTask(deleted);
    final tasks = await db.ddlReminderTasks(now);

    expect(tasks.map((t) => t.id), contains(overdue));
    expect(tasks.map((t) => t.id), isNot(contains(done)));
    expect(tasks.map((t) => t.id), isNot(contains(deleted)));
    expect(planReminders(instances: const [], tasks: tasks, now: now), isEmpty);
  });

  test('按时间排序且条数封顶', () async {
    for (var i = 0; i < maxPersistentReminders + 10; i++) {
      await db.createTask(
        title: '任务$i',
        tier: Tier.chore,
        intensity: Intensity.low,
        ddl: now.add(Duration(minutes: 60 + i)),
        remindAtDdl: true,
        createdAt: now.add(Duration(minutes: i)),
      );
    }
    final tasks = await db.ddlReminderTasks(now);

    final plan = planReminders(instances: const [], tasks: tasks, now: now);

    expect(plan, hasLength(maxPersistentReminders));
    // 最早的一批被保留（超出上限从最晚的开始丢）
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i - 1].at.isBefore(plan[i].at), isTrue);
    }
  });
}
