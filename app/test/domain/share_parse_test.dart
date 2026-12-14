import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';
import 'package:app/domain/share/share_parse.dart';

void main() {
  group('ShareParseResult 容错与回读', () {
    test('任务分支：字段全读，缺省按中/30 归位', () {
      final r = ShareParseResult.fromJson({
        'kind': 'task',
        'task': {
          'description': '整理后的描述',
          'title': '交作业',
          'tier': 2,
          'intensity': 0,
          'ddl': '2026-11-03T23:59:00',
          'estimateMinutes': 90,
        },
      })!;
      expect(r.kind, ShareKind.task);
      expect(r.task!.tier, Tier.project);
      expect(r.task!.intensity, Intensity.low);
      expect(r.task!.estimateMinutes, 90);
      expect(r.task!.remindAtDdl, isTrue);
      expect(r.task!.ddlRemindLeadMin, 30);
      expect(r.error, isNull);
    });

    test('kind 与内容矛盾 → 按内容改判 unknown', () {
      final r = ShareParseResult.fromJson({
        'kind': 'task',
        'schedule': {
          'title': '健身',
          'description': '每周一 19:00 健身',
          'instances': [
            {'start': '2026-11-02T19:00:00'},
          ],
        },
      })!;
      expect(r.kind, ShareKind.unknown);
      expect(r.schedule!.instances.single.start, DateTime(2026, 11, 2, 19));
      expect(r.schedule!.title, '健身');
    });

    test('实例缺开始时间 → 丢弃该条，不整次失败', () {
      final r = ShareParseResult.fromJson({
        'kind': 'schedule',
        'schedule': {
          'title': '健身',
          'description': 'd',
          'instances': [
            {'start': '2026-11-02T19:00:00'},
            {'start': '2026-11-03T19:00:00'},
            {'title': '缺开始'},
          ],
        },
      })!;
      expect(r.schedule!.instances.length, 2);
    });

    test('error 与 warning 说同一件事 → warning 去掉', () {
      final r = ShareParseResult.fromJson({
        'kind': 'task',
        'task': {'description': 'd', 'title': 't'},
        'error': '时间已过，请改',
        'warning': '时间已过 请改。',
      })!;
      expect(r.error, '时间已过，请改');
      expect(r.warning, isNull);
    });

    test('缓存回读走 decode（toJson → decode 等价）', () {
      final src = ShareParseResult.fromJson({
        'kind': 'schedule',
        'schedule': {
          'description': '日程描述',
          'ended': true,
          'instances': [
            {
              'title': '那一场',
              'start': '2026-11-02T19:00:00',
              'end': '2026-11-02T20:00:00',
            },
          ],
        },
        'warning': '注意',
      })!;
      final back = ShareParseResult.decode(jsonEncode(src.toJson()))!;
      expect(back.kind, ShareKind.schedule);
      expect(back.schedule!.ended, isTrue);
      expect(back.schedule!.instances.single.end, DateTime(2026, 11, 2, 20));
      expect(back.warning, '注意');
      expect(ShareParseResult.decode('{坏了'), isNull);
    });
  });

  group('分享落库幂等键（§10）', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('由 pending id 推导，固定不变', () {
      expect(db.shareTaskId('abc'), 'share_abc_task');
      expect(db.shareScheduleId('abc'), 'share_abc_schedule');
    });

    test('落库后再判：已成立；别的分享 id 不受影响', () async {
      expect(await db.shareResolved('abc'), isFalse);
      await db.createTask(
        id: db.shareTaskId('abc'),
        title: '分享来的',
        tier: Tier.task,
        intensity: Intensity.medium,
      );
      expect(await db.shareResolved('abc'), isTrue);
      expect(await db.shareResolved('abcd'), isFalse);
    });

    test('日程分支同样能判定（任务没建也不算重）', () async {
      await db.insertSchedule(SchedulesCompanion.insert(
        id: db.shareScheduleId('xyz'),
        title: '健身',
        description: '每周一健身',
      ));
      expect(await db.shareResolved('xyz'), isTrue);
    });
  });

  group('pending_shares 暂存', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('写入 → 未完成列表；解析缓存与删行', () async {
      await db.insertPendingShare(
        id: 's1',
        rawText: '原文',
        imagePaths: const ['/a.png', '/b.png'],
      );
      final rows = await db.unfinishedShares();
      expect(rows.length, 1);
      expect(rows.single.rawText, '原文');
      expect(rows.single.parsed, isNull);
      expect(rows.single.imagePaths, contains('/a.png'));

      await db.setPendingParsed('s1', '{"kind":"unknown"}');
      expect((await db.unfinishedShares()).single.parsed, '{"kind":"unknown"}');

      await db.deletePendingShare('s1');
      expect(await db.unfinishedShares(), isEmpty);
    });
  });
}
