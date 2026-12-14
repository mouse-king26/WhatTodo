import 'package:flutter_test/flutter_test.dart';

import 'package:app/domain/entities/enums.dart';
import 'package:app/domain/settlement/settlement.dart';

void main() {
  group('异常判定', () {
    test('任务：跨度 > 预计 ×1.5 才算异常', () {
      SettlementMode m(int minutes) => settlementMode(
        tier: Tier.task,
        span: Duration(minutes: minutes),
        estimateMinutes: 60,
      );
      expect(m(60), SettlementMode.normal);
      expect(m(90), SettlementMode.normal); // 恰好 1.5 倍不触发
      expect(m(91), SettlementMode.abnormal);
    });

    test('任务：没有预计耗时不触发', () {
      expect(
        settlementMode(
          tier: Tier.task,
          span: const Duration(hours: 12),
          estimateMinutes: null,
        ),
        SettlementMode.normal,
      );
    });

    test('项目：只看 4 小时固定上限，不看预计投入块', () {
      SettlementMode m(Duration span) => settlementMode(
        tier: Tier.project,
        span: span,
        estimateMinutes: 30,
      );
      expect(m(const Duration(hours: 4)), SettlementMode.normal);
      expect(
        m(const Duration(hours: 4) + const Duration(seconds: 1)),
        SettlementMode.abnormal,
      );
    });
  });

  group('步进基准', () {
    test('正常模式：向下取整到 5 分钟', () {
      int base(int minutes) =>
          settlementBase(SettlementMode.normal, Duration(minutes: minutes));
      expect(base(7), 5);
      expect(base(9), 5);
      expect(base(30), 30);
      expect(base(0), 0);
    });

    test('异常模式：基准归零', () {
      expect(
        settlementBase(SettlementMode.abnormal, const Duration(hours: 5)),
        0,
      );
    });

    test('步进档位：正常减法、异常加法', () {
      expect(settlementSteps(SettlementMode.normal), [-10, -30, -60]);
      expect(settlementSteps(SettlementMode.abnormal), [10, 30, 60]);
    });

    test('连点累加：减到 0 为止，加法不设上限', () {
      expect(stepMinutes(10, -30), 0);
      expect(stepMinutes(0, -10), 0);
      expect(stepMinutes(0, 30), 30);
      expect(stepMinutes(25, 60), 85);
    });
  });

  group('返回键宽容期', () {
    test('30 秒内视为误触，之后一律拦下', () {
      expect(isEscapeGrace(const Duration(seconds: 3)), isTrue);
      expect(isEscapeGrace(const Duration(seconds: 30)), isTrue);
      expect(isEscapeGrace(const Duration(seconds: 31)), isFalse);
    });
  });
}
