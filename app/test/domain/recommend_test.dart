import 'package:app/core/db/database.dart';
import 'package:app/domain/recommend/recommend.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 11, 20, 10);

Task t(
  String id, {
  Tier tier = Tier.task,
  Intensity intensity = Intensity.medium,
  int? estimate,
  DateTime? ddl,
  DateTime? createdAt,
  DateTime? lastAdvancedAt,
}) => Task(
  id: id,
  title: id,
  tier: tier,
  intensity: intensity,
  estimateMinutes: estimate,
  remindAtDdl: false,
  ddl: ddl,
  createdAt: createdAt ?? now.subtract(const Duration(days: 1)),
  lastAdvancedAt: lastAdvancedAt,
);

RecommendContext ctx({
  EnergyLevel energy = EnergyLevel.normal,
  int? gap,
  Set<String> skipped = const {},
}) => RecommendContext(now: now, energy: energy, gap: gap, skipped: skipped);

void main() {
  group('紧急 DDL 保底', () {
    test('24h 内按 DDL 升序占前位，无视能量与时间窗口', () {
      final tasks = [
        t('late', ddl: now.add(const Duration(hours: 20)), intensity: Intensity.low),
        t('soon', ddl: now.add(const Duration(hours: 2)), intensity: Intensity.low),
        t('overdue', ddl: now.subtract(const Duration(hours: 3))),
        t('normal', intensity: Intensity.high, estimate: 10),
      ];
      final r = recommend(tasks, ctx(energy: EnergyLevel.low, gap: 5));
      expect(r.items.map((e) => e.id), ['overdue', 'soon', 'late']);
    });

    test('紧急保底占满 3 个坑位时，其余条目不再出现', () {
      final tasks = [
        for (var i = 0; i < 4; i++)
          t('u$i', ddl: now.add(Duration(hours: i + 1))),
        t('nice', intensity: Intensity.medium),
      ];
      final r = recommend(tasks, ctx());
      expect(r.items.length, kRecommendSlots);
      expect(r.items.map((e) => e.id), ['u0', 'u1', 'u2']);
    });

    test('紧急条目在跳过队列里 → 不再保底，让位给打分', () {
      final tasks = [
        t('urgent', ddl: now.add(const Duration(hours: 1))),
        t('other'),
      ];
      final r = recommend(tasks, ctx(skipped: {'urgent'}));
      expect(r.items.map((e) => e.id), ['other']);
    });
  });

  group('软性打分', () {
    test('能量匹配：高精力偏好高强度，低精力偏好低强度', () {
      final tasks = [
        t('high', intensity: Intensity.high),
        t('low', intensity: Intensity.low),
      ];
      expect(
        recommend(tasks, ctx(energy: EnergyLevel.full)).items.first.id,
        'high',
      );
      expect(
        recommend(tasks, ctx(energy: EnergyLevel.low)).items.first.id,
        'low',
      );
    });

    test('琐事在短空档加分，长空档不加', () {
      final chore = t('chore', tier: Tier.chore, intensity: Intensity.low);
      final task = t('task', estimate: 60, intensity: Intensity.low);
      // 短空档：琐事占优
      expect(
        recommend([chore, task], ctx(energy: EnergyLevel.low, gap: 15))
            .items
            .first
            .id,
        'chore',
      );
      // 长空档：任务放得下，琐事不再额外加分
      final scored = scoreTask(chore, ctx(gap: 200)) -
          scoreTask(chore, ctx(gap: 10));
      expect(scored, lessThan(0));
    });

    test('任务预计耗时超空档扣分（放不下的排后面）', () {
      final fits = t('fits', estimate: 20, intensity: Intensity.low);
      final huge = t('huge', estimate: 180, intensity: Intensity.low);
      final r = recommend([huge, fits], ctx(energy: EnergyLevel.low, gap: 30));
      expect(r.items.map((e) => e.id), ['fits', 'huge']);
    });

    test('项目建议投入块大于空档扣分', () {
      final project = t(
        'proj',
        tier: Tier.project,
        estimate: 120,
        intensity: Intensity.low,
      );
      expect(
        gapScore(project, ctx(gap: 20), kWeights),
        lessThan(gapScore(project, ctx(gap: null), kWeights)),
      );
    });

    test('1-7 天内到期的 DDL 平滑加分，7 天外与 24h 内不计此分', () {
      final near = t('near', ddl: now.add(const Duration(days: 2)));
      final far = t('far', ddl: now.add(const Duration(days: 20)));
      final urgent = t('urgent', ddl: now.add(const Duration(hours: 3)));
      expect(nearDdlScore(near, ctx(), kWeights), greaterThan(0));
      expect(nearDdlScore(far, ctx(), kWeights), 0);
      expect(nearDdlScore(urgent, ctx(), kWeights), 0); // 走保底，不重复计
    });

    test('刚推进过（≤ 2h）的条目趁热加分，过了窗口不奖不惩', () {
      final fresh = t(
        'fresh',
        lastAdvancedAt: now.subtract(const Duration(hours: 1)),
      );
      expect(recencyScore(fresh, ctx(), kWeights), kWeights.momentum);

      final edge = t(
        'edge',
        lastAdvancedAt: now.subtract(const Duration(hours: 2)),
      );
      expect(recencyScore(edge, ctx(), kWeights), kWeights.momentum);

      final past = t(
        'past',
        lastAdvancedAt: now.subtract(const Duration(hours: 5)),
      );
      expect(recencyScore(past, ctx(), kWeights), 0);
    });

    test('长期积压未动加分', () {
      final stale = t(
        'stale',
        createdAt: now.subtract(const Duration(days: 10)),
      );
      expect(recencyScore(stale, ctx(), kWeights), kWeights.stale);
    });
  });

  group('换一批与重置', () {
    test('跳过队列累积后轮空 → exhausted', () {
      final tasks = [t('a'), t('b')];
      final first = recommend(tasks, ctx());
      expect(first.items.length, 2);
      expect(first.exhausted, isFalse);

      final next = recommend(tasks, ctx(skipped: {'a', 'b'}));
      expect(next.items, isEmpty);
      expect(next.exhausted, isTrue);
      expect(next.poolEmpty, isFalse);
    });

    test('候选池为空 → poolEmpty（界面提示录入而非重置）', () {
      final r = recommend(const [], ctx());
      expect(r.items, isEmpty);
      expect(r.exhausted, isTrue);
      expect(r.poolEmpty, isTrue);
    });
  });

  group('空档计算', () {
    test('取今日内最近的一个实例；今日无后续 → null（自由时间）', () {
      expect(
        minutesUntilNextInstance(
          [
            now.subtract(const Duration(hours: 1)), // 已开始，跳过
            now.add(const Duration(minutes: 30)),
            now.add(const Duration(hours: 3)),
          ],
          now,
        ),
        30,
      );
      // 明天的不算今日窗口
      expect(
        minutesUntilNextInstance([now.add(const Duration(days: 1))], now),
        isNull,
      );
      expect(minutesUntilNextInstance(const [], now), isNull);
    });

    test('nextInstanceToday 返回实例本身', () {
      ScheduleInstance inst(String id, DateTime start) => ScheduleInstance(
        id: id,
        scheduleId: 's1',
        start: start,
      );
      final list = [
        inst('past', now.subtract(const Duration(minutes: 5))),
        inst('next', now.add(const Duration(hours: 2))),
        inst('later', now.add(const Duration(hours: 5))),
      ];
      expect(nextInstanceToday(list, now)?.id, 'next');
      expect(nextInstanceToday(const [], now), isNull);
    });

    test('空档文案：15 分钟内特殊文案，否则四舍五入到 0.5h', () {
      expect(fmtGapHours(0), '不到 15 分钟');
      expect(fmtGapHours(7), '不到 15 分钟');
      expect(fmtGapHours(14), '不到 15 分钟');
      expect(fmtGapHours(15), '0.5 小时');
      expect(fmtGapHours(30), '0.5 小时');
      expect(fmtGapHours(44), '0.5 小时');
      expect(fmtGapHours(45), '1 小时'); // 45 分四舍五入到 1 小时
      expect(fmtGapHours(59), '1 小时');
      expect(fmtGapHours(90), '1.5 小时');
      expect(fmtGapHours(180), '3 小时');
      expect(fmtGapHours(240), '4 小时');
    });
  });
}
