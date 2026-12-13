import 'package:flutter_test/flutter_test.dart';

import 'package:app/domain/entities/enums.dart';
import 'package:app/domain/prediction/task_parse.dart';

void main() {
  group('taskParseFromJson 容错', () {
    test('正常字段全部读取', () {
      final r = taskParseFromJson({
        'title': ' 交高数作业 ',
        'ddl': '2026-11-03T23:59:00',
        'remindAtDdl': false,
        'ddlRemindLeadMin': 180,
        'tier': 2,
        'intensity': 0,
        'estimateMinutes': 90,
      })!;
      expect(r.title, '交高数作业');
      expect(r.tier, Tier.project);
      expect(r.intensity, Intensity.low);
      expect(r.ddl, DateTime(2026, 11, 3, 23, 59));
      expect(r.estimateMinutes, 90);
      expect(r.remindAtDdl, isFalse);
      expect(r.ddlRemindLeadMin, 180);
      expect(r.error, isNull);
      expect(r.warning, isNull);
    });

    test('title 缺失/空白 → 整次失败（null）', () {
      expect(taskParseFromJson({'tier': 1}), isNull);
      expect(taskParseFromJson({'title': '  '}), isNull);
      expect(taskParseFromJson({'title': 42}), isNull);
    });

    test('重复语义 → error，其余字段照常', () {
      final r = taskParseFromJson({
        'title': '健身',
        'tier': 1,
        'error': ' 重复的任务请建成日程 ',
        'warning': '',
      })!;
      expect(r.error, '重复的任务请建成日程');
      expect(r.warning, isNull);
    });

    test('越界/类型错误字段归位，不整次失败', () {
      final r = taskParseFromJson({
        'title': 'x',
        'tier': 7,
        'intensity': '高',
        'ddl': 123,
        'estimateMinutes': -5,
        'remindAtDdl': 'yes',
        'ddlRemindLeadMin': 0,
      })!;
      expect(r.tier, Tier.project); // clamp 到 2
      expect(r.intensity, Intensity.medium); // 非整数按 1
      expect(r.ddl, isNull);
      expect(r.estimateMinutes, isNull);
      expect(r.remindAtDdl, isTrue); // 非 bool 默认 true
      expect(r.ddlRemindLeadMin, 30); // 非正数按默认 30
    });

    test('ddl 字符串解析不出时间 → 丢弃', () {
      final r = taskParseFromJson({'title': 'x', 'ddl': '明天下午'})!;
      expect(r.ddl, isNull);
    });
  });
}
