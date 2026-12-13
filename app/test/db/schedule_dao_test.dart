import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 11, 20, 10, 0);

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String> addDef(String id, {String desc = '每天 12:00 吃饭', int? remind}) async {
    await db.insertSchedule(SchedulesCompanion.insert(
      id: id,
      description: desc,
      remindBeforeStartMin: Value(remind),
    ));
    return id;
  }

  test('watchSchedules 三视图：普通列表不含已结束/已删除', () async {
    final a = await addDef('a');
    final b = await addDef('b');
    final c = await addDef('c');
    // b 标记 ended，c 软删除
    await db.updateSchedule(
      const SchedulesCompanion(ended: Value(true), generatedUntil: Value(null)),
      b,
    );
    await db.softDeleteSchedule(c);

    final normal = await db.watchSchedules().first;
    final ended = await db.watchSchedules(ended: true).first;
    final deleted = await db.watchSchedules(deleted: true).first;

    expect(normal.map((s) => s.id), [a]);
    expect(ended.map((s) => s.id), [b]);
    expect(deleted.map((s) => s.id), [c]);
  });

  test('applyGeneration：窗口内全量替换、提醒继承、ended/generatedUntil 落库', () async {
    final id = await addDef('d1', remind: 15);
    final today = DateTime(2026, 11, 20);
    final target = today.add(const Duration(days: 29));

    // 旧实例（旧描述生成物）
    await db.applyGeneration(
      id,
      today,
      target,
      rows: [
        GeneratedInstance(
          title: '旧实例',
          start: today.add(const Duration(days: 1, hours: 12)),
        ),
      ],
    );

    // 重新生成：旧实例被替换，窗口起点之后的都不留
    await db.applyGeneration(
      id,
      today,
      target,
      ended: false,
      rows: [
        GeneratedInstance(
          title: '新实例A',
          start: today.add(const Duration(days: 2, hours: 12)),
          end: today.add(const Duration(days: 2, hours: 13)),
        ),
        GeneratedInstance(
          title: '新实例B',
          start: today.add(const Duration(days: 3, hours: 12)),
        ),
      ],
    );

    final def = await db.scheduleById(id);
    expect(def?.generatedUntil, target);
    expect(def?.ended, isFalse);

    final insts = await db.watchInstancesOf(id).first;
    expect(insts.map((i) => i.title).toSet(), {'新实例A', '新实例B'});
    final a = insts.firstWhere((i) => i.title == '新实例A');
    expect(a.end, isNotNull); // 生成结果带 end 落库
    expect(a.remindBeforeStartMin, 15); // 从定义继承
    expect(insts.map((i) => i.remindBeforeStartMin), everyElement(15));
  });

  test('软删除清未来实例、保留过去实例；恢复只清 deletedAt', () async {
    final id = await addDef('d2', remind: 10);
    // 相对真实墙钟：未来实例会被清、过去的留下（删除用 DateTime.now()）
    final nowR = DateTime.now();
    final past = nowR.subtract(const Duration(days: 2));
    final future = nowR.add(const Duration(days: 2));
    await db.applyGeneration(id, past, future, rows: [
      GeneratedInstance(title: '已过去', start: past),
      GeneratedInstance(title: '未来', start: future),
    ]);

    await db.softDeleteSchedule(id);

    final insts = await db.watchInstancesOf(id).first;
    expect(insts.map((i) => i.title), ['已过去']);
    expect((await db.watchSchedules(deleted: true).first).single.id, id);

    await db.restoreSchedule(id);
    expect((await db.watchSchedules().first).map((s) => s.id), [id]);
    // 恢复不动实例：由调用方触发生成补未来窗口
    expect((await db.watchInstancesOf(id).first).map((i) => i.title), ['已过去']);
  });

  test('ended 定义再次生成后从普通列表消失（重判结束）', () async {
    final id = await addDef('d3');
    final today = DateTime(2026, 11, 20);
    await db.applyGeneration(
      id,
      today,
      today.add(const Duration(days: 29)),
      ended: true,
      rows: const [],
    );
    expect((await db.watchSchedules().first), isEmpty);
    expect((await db.watchSchedules(ended: true).first).single.id, id);
  });

  test('ddlReminderTasks：未完成未删除且开了提醒且有 DDL', () async {
    Future<String> task(
      String title, {
      bool remind = true,
      DateTime? ddl,
      bool complete = false,
      bool delete = false,
    }) =>
        db.createTask(
          title: title,
          tier: Tier.task,
          intensity: Intensity.medium,
          ddl: ddl,
          remindAtDdl: remind,
          ddlRemindLeadMin: remind ? 30 : null,
        ).then((id) async {
          if (complete) await db.completeTask(id);
          if (delete) await db.softDeleteTask(id);
          return id;
        });

    final a = await task('交作业', ddl: now.add(const Duration(days: 1)));
    await task('关提醒', ddl: now.add(const Duration(days: 1)), remind: false);
    await task('没DDL');
    await task('已完成', ddl: now.add(const Duration(days: 1)), complete: true);
    await task('已删除', ddl: now.add(const Duration(days: 1)), delete: true);

    final rows = await db.ddlReminderTasks(now);
    expect(rows.map((t) => t.id), [a]);
  });

  test('upcomingRemindInstances：只捞设了提醒且未开始的', () async {
    final id = await addDef('d4', remind: 10);
    await db.insertSchedule(SchedulesCompanion.insert(
      id: 'd5',
      description: '无提醒日程',
    ));
    final today = DateTime(2026, 11, 20);
    await db.applyGeneration(
      'd5',
      today,
      today.add(const Duration(days: 29)),
      rows: [GeneratedInstance(title: '无提醒', start: today.add(const Duration(days: 1)))],
    );
    await db.applyGeneration(
      id,
      today,
      today.add(const Duration(days: 29)),
      rows: [
        // start 在 now 之前：即使有提醒也不该被捞起
        GeneratedInstance(title: '已开始', start: now.subtract(const Duration(hours: 1))),
        GeneratedInstance(title: '将来', start: now.add(const Duration(hours: 1))),
      ],
    );

    final rows = await db.upcomingRemindInstances(now);
    expect(rows.map((i) => i.title), ['将来']);
  });
}
