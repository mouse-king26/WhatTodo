import '../../core/db/database.dart' show ScheduleInstance, Task;
import '../entities/enums.dart';

/// 推荐漏斗（ARCHITECTURE §6，纯函数可单测）：每次输出 3 个条目，
/// 只做加权排序不隐藏未匹配项。评估即时计算、无缓存。
///
/// 漏斗两步：
/// 1. 紧急 DDL 保底：DDL ≤ 24h（或已逾期）且本轮未跳过的条目，无视能量与
///    时间窗口，按 DDL 升序直接占前 N 个坑位。
/// 2. 多维软性打分：剩余坑位由其余候选按综合得分填充。

/// 推荐输出条目数
const int kRecommendSlots = 3;

/// 紧急保底阈值（§6.2）
const Duration kUrgentDdlWindow = Duration(hours: 24);

/// 空档很短：琐事加分
const Duration kShortGap = Duration(minutes: 25);

/// 近端 DDL 加分的起点与终点（1-7 天内平滑加分）
const Duration kNearDdlFar = Duration(days: 7);

/// 评分权重表（行为由单测锁定）
class ScoreWeights {
  const ScoreWeights({
    this.energyFit = 30,
    this.gapFit = 20,
    this.nearDdl = 15,
    this.stale = 12,
    this.momentum = 10,
  });

  /// 能量匹配：强度与当前精力档吻合（最高档给满分，差一档给一半）
  final double energyFit;

  /// 时间窗口契合：任务预计耗时 / 琐事短空档 / 项目最小投入块
  final double gapFit;

  /// 近端 DDL：1-7 天内到期的平滑加分
  final double nearDdl;

  /// 长期积压未动：加分
  final double stale;

  /// 趁热打铁：刚推进过（≤ 2h）的条目加分，接续成本最低
  final double momentum;
}

const ScoreWeights kWeights = ScoreWeights();

/// 积压判定：距上次推进（或创建）超过该时长算「长期未动」
const Duration kStaleAfter = Duration(days: 3);

/// 趁热窗口：最近这么多时间内推进过的条目加分
const Duration kMomentumWindow = Duration(hours: 2);

/// 时间窗口上下文（§6.1）
class RecommendContext {
  const RecommendContext({
    required this.now,
    required this.energy,
    this.gap,
    required this.skipped,
  });

  final DateTime now;
  final EnergyLevel energy;

  /// now → 今日内最近一个日程实例的开始时刻的分钟数；
  /// null = 今日后续无日程（自由时间）
  final int? gap;

  /// 本轮已跳过的任务 id（内存态）
  final Set<String> skipped;

  bool get isFreeTime => gap == null;
}

/// 一次推荐的产物
class RecommendResult {
  const RecommendResult({
    required this.items,
    required this.exhausted,
    required this.poolEmpty,
  });

  /// 本轮要展示的条目（≤ 3）
  final List<Task> items;

  /// 候选池已被跳过队列轮空：界面提示「重置」
  final bool exhausted;

  /// 候选池本身就是空的（一条待办都没有）：界面引导去录入，不是重置
  final bool poolEmpty;
}

/// 每个精力档偏好的强度档（越靠前越合拍）
List<Intensity> preferredIntensities(EnergyLevel e) => switch (e) {
  EnergyLevel.full => const [Intensity.high, Intensity.medium, Intensity.low],
  EnergyLevel.normal => const [Intensity.medium, Intensity.low, Intensity.high],
  EnergyLevel.low => const [Intensity.low, Intensity.medium, Intensity.high],
};

/// 能量匹配分：按偏好序位给分（第 1 位满分，第 2 位一半，第 3 位 0）
double energyScore(Task t, EnergyLevel e, ScoreWeights w) {
  final pref = preferredIntensities(e);
  final rank = pref.indexOf(t.intensity);
  return switch (rank) {
    0 => w.energyFit,
    1 => w.energyFit / 2,
    _ => 0,
  };
}

/// 时间窗口契合分：琐事短空档加分；任务预计耗时放得下加分；
/// 项目的最小推进块放不下扣分（§6.2）。自由时间一律不加不减
double gapScore(Task t, RecommendContext ctx, ScoreWeights w) {
  final gap = ctx.gap;
  if (gap == null) return 0; // 自由时间：任何条目都放得下
  final gapMin = Duration(minutes: gap);
  switch (t.tier) {
    case Tier.chore:
      return gapMin < kShortGap ? w.gapFit : 0;
    case Tier.task:
      final est = t.estimateMinutes;
      // 没估时长视为轻量：短空档也算契合但不满分
      if (est == null) return w.gapFit / 2;
      if (est <= gap) return w.gapFit;
      // 放不下：按超出比例线性扣到 -gapFit
      final over = (est - gap) / gap;
      return (-w.gapFit * over).clamp(-w.gapFit, 0).toDouble();
    case Tier.project:
      final block = t.estimateMinutes;
      if (block == null) return 0;
      if (block <= gap) return 0;
      // 建议投入块大于空档：扣分（项目塞进短空档意义不大）
      final over = (block - gap) / gap;
      return (-w.gapFit * over).clamp(-w.gapFit, 0).toDouble();
  }
}

/// 近端 DDL 分：1-7 天内到期的条目随临近平滑加分；
/// 24h 内与已逾期的走保底通道，这里不再重复计分
double nearDdlScore(Task t, RecommendContext ctx, ScoreWeights w) {
  final ddl = t.ddl;
  if (ddl == null) return 0;
  final left = ddl.difference(ctx.now);
  if (left.isNegative || left <= kUrgentDdlWindow) return 0;
  if (left >= kNearDdlFar) return 0;
  // 越近越高：7 天 → 0 分，1 天 → 满分
  final frac =
      1 -
      (left - kUrgentDdlWindow).inMinutes /
          (kNearDdlFar - kUrgentDdlWindow).inMinutes;
  return w.nearDdl * frac;
}

/// 趁热与积压分：2 小时内刚推进过的条目加分；长期未动加分
/// （两者之间不奖不惩，回平权竞争）
double recencyScore(Task t, RecommendContext ctx, ScoreWeights w) {
  final last = t.lastAdvancedAt;
  if (last == null) {
    // 从没推进过：按创建时间算积压
    final age = ctx.now.difference(t.createdAt);
    return age > kStaleAfter ? w.stale : 0;
  }
  final sinceAdvance = ctx.now.difference(last);
  if (sinceAdvance <= kMomentumWindow) return w.momentum;
  if (sinceAdvance > kStaleAfter) return w.stale;
  return 0;
}

/// 综合得分（可单测）
double scoreTask(Task t, RecommendContext ctx, [ScoreWeights w = kWeights]) =>
    energyScore(t, ctx.energy, w) +
    gapScore(t, ctx, w) +
    nearDdlScore(t, ctx, w) +
    recencyScore(t, ctx, w);

/// 是否走紧急保底：DDL ≤ 24h 或已逾期
bool isUrgent(Task t, DateTime now) {
  final ddl = t.ddl;
  if (ddl == null) return false;
  return ddl.difference(now) <= kUrgentDdlWindow;
}

/// 推荐漏斗主入口（纯函数）。[pool] 为候选池（活跃、未删除、非聚焦中）。
RecommendResult recommend(List<Task> pool, RecommendContext ctx) {
  final available = [
    for (final t in pool)
      if (!ctx.skipped.contains(t.id)) t,
  ];

  // 1. 紧急保底：按 DDL 升序（已逾期最前）占前 N 个坑位
  final urgent = [
    for (final t in available)
      if (isUrgent(t, ctx.now)) t,
  ]..sort((a, b) => a.ddl!.compareTo(b.ddl!));  final picked = urgent.take(kRecommendSlots).toList();
  final urgentIds = {for (final t in picked) t.id};

  // 2. 软性打分填充剩余坑位
  if (picked.length < kRecommendSlots) {
    final rest = [
      for (final t in available)
        if (!urgentIds.contains(t.id)) t,
    ]..sort((a, b) {
      final d = scoreTask(b, ctx).compareTo(scoreTask(a, ctx));
      // 同分按创建序，保证结果稳定可测
      return d != 0 ? d : a.createdAt.compareTo(b.createdAt);
    });
    picked.addAll(rest.take(kRecommendSlots - picked.length));
  }

  return RecommendResult(
    items: picked,
    exhausted: available.isEmpty,
    poolEmpty: pool.isEmpty,
  );
}

/// 今日剩余可用时间窗口（分钟）：now → 今日内最近的实例开始时刻；
/// 无则 null（自由时间）。主页空档提示与推荐打分共用同一数据
int? minutesUntilNextInstance(
  Iterable<DateTime> instanceStarts,
  DateTime now,
) {
  final s = nextStartToday(instanceStarts, now);
  return s?.difference(now).inMinutes;
}

/// 今日内最近的实例开始时刻（到当日 24:00 为止）；无则 null
DateTime? nextStartToday(Iterable<DateTime> instanceStarts, DateTime now) {
  final endOfDay = DateTime(now.year, now.month, now.day + 1);
  DateTime? next;
  for (final s in instanceStarts) {
    if (s.isBefore(now)) continue;
    if (!s.isBefore(endOfDay)) continue;
    if (next == null || s.isBefore(next)) next = s;
  }
  return next;
}

/// 今日内最近的下一个实例（主页空档提示要显示标题，不是只有分钟）
ScheduleInstance? nextInstanceToday(
  Iterable<ScheduleInstance> instances,
  DateTime now,
) {
  final start = nextStartToday([for (final i in instances) i.start], now);
  if (start == null) return null;
  for (final i in instances) {
    if (i.start == start) return i;
  }
  return null;
}

/// 空档文案：15 分钟内写「不到 15 分钟」，否则四舍五入到 0.5 小时
String fmtGapHours(int minutes) {
  if (minutes < 15) return '不到 15 分钟';
  final steps = (minutes / 30).round();
  final h = steps * 30 / 60;
  return h == h.roundToDouble()
      ? '${h.toInt()} 小时'
      : '${h.toStringAsFixed(1)} 小时';
}
