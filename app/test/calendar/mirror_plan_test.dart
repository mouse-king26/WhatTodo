import 'package:app/core/calendar/mirror_plan.dart';
import 'package:app/core/db/database.dart';
import 'package:flutter_test/flutter_test.dart';

ScheduleInstance instance({
  required String id,
  DateTime? start,
  DateTime? end,
  int? remind,
  String? eventId,
}) => ScheduleInstance(
  id: id,
  scheduleId: 's1',
  start: start ?? DateTime(2026, 11, 20, 12),
  end: end,
  remindBeforeStartMin: remind,
  systemEventId: eventId,
);

Task task({
  required String id,
  required DateTime ddl,
  bool remind = true,
  int? lead,
  String? eventId,
}) => Task(
  id: id,
  title: '交作业',
  tier: Tier.task,
  intensity: Intensity.medium,
  remindAtDdl: remind,
  ddlRemindLeadMin: lead,
  ddl: ddl,
  createdAt: DateTime(2026, 11, 1),
  systemEventId: eventId,
);

/// 名字属于定义：镜像事件标题从定义取
const titles = {'s1': '吃饭'};

void main() {
  group('planMirror', () {
    test('还没镜像过 → 全部创建，无删除', () {
      final expected = instanceMirrorEvents([
        instance(id: 'i1'),
        instance(id: 'i2'),
      ], titles);
      final plan = planMirror(expected, const []);
      expect(plan.creates.map((e) => e.rowId), ['i1', 'i2']);
      expect(plan.deletes, isEmpty);
    });

    test('已镜像且系统侧还在 → 不重复创建', () {
      final expected = instanceMirrorEvents([
        instance(id: 'i1', eventId: 'ev1'),
      ], titles);
      final plan = planMirror(expected, const ['ev1']);
      expect(plan.creates, isEmpty);
      expect(plan.deletes, isEmpty);
    });

    test('系统侧被用户删掉（id 不在实际里）→ 重建', () {
      final expected = instanceMirrorEvents([
        instance(id: 'i1', eventId: 'ev1'),
      ], titles);
      final plan = planMirror(expected, const []);
      expect(plan.creates.single.rowId, 'i1');
    });

    test('系统侧多出来的事件（本地行已删/用户手建）→ 删除', () {
      final expected = instanceMirrorEvents([
        instance(id: 'i1', eventId: 'ev1'),
      ], titles);
      final plan = planMirror(expected, const ['ev1', 'stale', 'handmade']);
      expect(plan.creates, isEmpty);
      expect(plan.deletes.toSet(), {'stale', 'handmade'});
    });

    test('实例无结束时间 → end = start（日历要求 endDate 不早于 start）', () {
      final e = instanceMirrorEvents([instance(id: 'i1')], titles).single;
      expect(e.end, e.start);
    });

    test('提醒提前量从实例继承（含 0 = 开始时刻）', () {
      final es = instanceMirrorEvents([
        instance(id: 'i1', remind: 0),
        instance(id: 'i2', remind: 10),
        instance(id: 'i3'),
      ], titles);
      expect(es.map((e) => e.remindLeadMin), [0, 10, null]);
    });
  });

  group('taskDdlMirrorEvents', () {
    test('DDL 点事件：end = start，开了提醒才带提前量', () {
      final ddl = DateTime(2026, 11, 20, 23, 59);
      final es = taskDdlMirrorEvents([
        task(id: 't1', ddl: ddl, remind: true, lead: 60),
        task(id: 't2', ddl: ddl, remind: false),
        task(id: 't3', ddl: ddl, remind: true),
      ]);
      expect(es.map((e) => e.start), [ddl, ddl, ddl]);
      expect(es.map((e) => e.end), [ddl, ddl, ddl]);
      expect(es.map((e) => e.remindLeadMin), [
        60,
        null,
        kDefaultDdlRemindLeadMin, // lead 为空时的防御默认
      ]);
    });

    test('kind 区分实例与 DDL（决定写回哪张表）', () {
      final e = taskDdlMirrorEvents([
        task(id: 't1', ddl: DateTime(2026, 11, 20)),
      ]).single;
      expect(e.kind, MirrorEventKind.taskDdl);
      expect(
        instanceMirrorEvents([instance(id: 'i1')], titles).single.kind,
        MirrorEventKind.instance,
      );
    });
  });
}
