import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';
import 'package:app/domain/prompt_text.dart';
import 'package:app/domain/prompts.dart' show fillPrompt;

void main() {
  Task task(String id, String title, DateTime createdAt) => Task(
        id: id,
        title: title,
        tier: Tier.task,
        intensity: Intensity.medium,
        estimateMinutes: 45,
        remindAtDdl: true,
        ddlRemindLeadMin: 30,
        createdAt: createdAt,
      );

  group('exemplarsBlock', () {
    final now = DateTime(2026, 1, 1);

    test('空列表返回空串', () {
      expect(exemplarsBlock(const [], const {}), '');
    });

    test('表头 + 行；实做分钟来自聚合参数', () {
      final t = task('a', '交作业', now);
      final out = exemplarsBlock([t], const {'a': 25});
      expect(out, contains('用户最近的任务'));
      expect(out, contains('交作业 | 1 | 1 | 45 | 25 | 无 | 提前 30 分钟'));
    });

    test('总长超预算：从最旧（末尾）开始丢，保住最近的', () {
      final ts = [
        for (var i = 0; i < 200; i++)
          task('t$i', '很长很长很长很长很长很长很长很长很长很长$i', now),
      ];
      final out = exemplarsBlock(ts, const {});
      final lines = out.split('\n').where((l) => l.isNotEmpty).toList();
      // 头两行是表头，其余是数据行
      expect(lines.length, greaterThan(2));
      expect(lines.length, lessThan(202));
      // 列表是新在前：保留的是列表前段，末尾（最旧）被丢
      expect(out, contains('很长0 |'));
      expect(out, isNot(contains('199 |')));
    });

    test('首条数据超长也至少保留一条', () {
      final t = task('a', '长' * 500, now);
      final out = exemplarsBlock([t], const {});
      expect(out, contains('长'));
    });
  });

  group('customPromptBlock / currentTimeLine', () {
    test('null/空白 → 空串', () {
      expect(customPromptBlock(null), '');
      expect(customPromptBlock('   '), '');
    });

    test('有内容 → 块文本', () {
      expect(customPromptBlock(' 尽量短 '), contains('尽量短'));
    });

    test('currentTimeLine：年月日不补零，时分补零', () {
      final line = currentTimeLine(DateTime(2026, 3, 7, 9, 5));
      expect(line, '当前时间：2026-3-7 星期六 09:05');
    });
  });

  group('fillPrompt', () {
    test('占位符替换；空值整行删除；连续空行收拢', () {
      const tpl = '头部\n{{empty}} 行会被删\n{{value}} 结尾\n\n\n尾巴';
      final out = fillPrompt(tpl, {'empty': '', 'value': '有值'});
      expect(out, '头部\n有值 结尾\n\n尾巴');
    });
  });
}
