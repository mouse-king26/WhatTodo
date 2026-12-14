import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';

/// 聚焦态与结算落库（ARCHITECTURE §7）
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String> add(String title, {Tier tier = Tier.task}) => db.createTask(
    title: title,
    tier: tier,
    intensity: Intensity.medium,
    estimateMinutes: 45,
  );

  test('进入聚焦 → 聚焦行在；先放一放 → 行消失且不记流水', () async {
    final id = await add('写周报');
    await db.startFocus(id);
    final row = (await db.watchActiveState().first)!;
    expect(row.taskId, id);
    expect((await db.restoreFocus())?.task.id, id);

    await db.clearFocus();
    expect(await db.watchActiveState().first, isNull);
    expect(await db.spentMinutesOf([id]), isEmpty);
    expect((await db.taskById(id))!.completedAt, isNull);
  });

  test('任务「完成」：写流水 + 置完成 + 刷新推进 + 清聚焦行', () async {
    final id = await add('交作业');
    await db.startFocus(id);
    final startedAt = (await db.activeStateRow())!.startedAt;

    await db.settleFocus(
      task: (await db.taskById(id))!,
      startedAt: startedAt,
      effectiveMinutes: 25,
      complete: true,
    );

    expect(await db.activeStateRow(), isNull);
    final task = (await db.taskById(id))!;
    expect(task.completedAt, isNotNull);
    // 撤销完成后「今天」tag 靠它：完结同样刷新推进时刻
    expect(task.lastAdvancedAt, isNotNull);
    expect(await db.spentMinutesOf([id]), {id: 25});

    final row = (await db.select(db.settlements).get()).single;
    expect(row.startedAt, startedAt);
    expect(row.endedAt, startedAt.add(const Duration(minutes: 25)));
    expect(row.effectiveMinutes, 25);
  });

  test('任务「累计」：写流水 + 刷新推进，仍留在推荐池', () async {
    final id = await add('背单词');
    await db.startFocus(id);
    final startedAt = (await db.activeStateRow())!.startedAt;

    await db.settleFocus(
      task: (await db.taskById(id))!,
      startedAt: startedAt,
      effectiveMinutes: 20,
      complete: false,
    );

    expect(await db.activeStateRow(), isNull);
    final task = (await db.taskById(id))!;
    expect(task.completedAt, isNull);
    expect(task.lastAdvancedAt, isNotNull);
    expect(await db.spentMinutesOf([id]), {id: 20});
    expect((await db.watchActiveTasks().first).single.id, id);
  });

  test('项目结算：累加流水、刷新最近推进、不置完成', () async {
    final id = await add('毕业设计', tier: Tier.project);
    await db.startFocus(id);
    final startedAt = (await db.activeStateRow())!.startedAt;

    await db.settleFocus(
      task: (await db.taskById(id))!,
      startedAt: startedAt,
      effectiveMinutes: 0,
      complete: false,
    );

    expect(await db.activeStateRow(), isNull);
    final task = (await db.taskById(id))!;
    expect(task.completedAt, isNull);
    expect(task.lastAdvancedAt, isNotNull);
    // 0 分钟也可以确认（异常模式默认值）
    expect(await db.spentMinutesOf([id]), {id: 0});
  });

  test('删除聚焦中的任务：同事务清掉聚焦行', () async {
    final id = await add('取消掉的事');
    await db.startFocus(id);
    await db.softDeleteTask(id);
    expect(await db.activeStateRow(), isNull);
    expect((await db.watchDeletedTasks().first).single.id, id);
  });

  test('删除别的任务时不动聚焦行', () async {
    final focused = await add('在做的事');
    final other = await add('别的事');
    await db.startFocus(focused);
    await db.softDeleteTask(other);
    expect((await db.activeStateRow())!.taskId, focused);
  });

  test('冷启动恢复：聚焦中的任务被删/已完成 → 清行返回 null', () async {
    final id = await add('半路完成的事');
    await db.startFocus(id);
    await db.completeTask(id);
    expect(await db.restoreFocus(), isNull);
    expect(await db.activeStateRow(), isNull);
  });
}
