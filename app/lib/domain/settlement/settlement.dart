import '../entities/enums.dart';

/// 结算（ARCHITECTURE §7.2）：异常判定与步进基准。纯函数，行为由单测锁定。

/// 任务跨度超过「预计耗时 × 该倍数」→ 判为忘了结束
const double kTaskOvershootRatio = 1.5;

/// 项目单次跨度上限：超过即判为忘了结束
const Duration kSessionCap = Duration(hours: 4);

/// 正常模式的取整粒度（分钟）
const int kRoundMinutes = 5;

/// 结算模式：正常 = 按实际跨度向下微调；异常 = 基准归零往上追认
enum SettlementMode {
  /// 未触发异常阈值
  normal,

  /// 触发异常/遗忘判定
  abnormal,
}

/// 异常判定（满足任一即触发）：
/// - 项目：跨度 > 固定上限 [kSessionCap]
/// - 任务：跨度 > 预计耗时 × [kTaskOvershootRatio]；没有预计耗时不触发
bool isForgetfulSpan({
  required Tier tier,
  required Duration span,
  int? estimateMinutes,
}) {
  if (tier == Tier.project) return span > kSessionCap;
  if (estimateMinutes == null || estimateMinutes <= 0) return false;
  return span > Duration(minutes: estimateMinutes) * kTaskOvershootRatio;
}

SettlementMode settlementMode({
  required Tier tier,
  required Duration span,
  int? estimateMinutes,
}) => isForgetfulSpan(tier: tier, span: span, estimateMinutes: estimateMinutes)
    ? SettlementMode.abnormal
    : SettlementMode.normal;

/// 结算基准值：正常 = 跨度向下取整到 5 分钟（最低 0）；
/// 异常 = 0（从零往上追认）
int settlementBase(SettlementMode mode, Duration span) {
  if (mode == SettlementMode.abnormal) return 0;
  final m = span.inMinutes;
  return m <= 0 ? 0 : (m ~/ kRoundMinutes) * kRoundMinutes;
}

/// 步进档位（分钟）：正常模式减法、异常模式加法
const List<int> kSubtractSteps = [-10, -30, -60];
const List<int> kAddSteps = [10, 30, 60];

List<int> settlementSteps(SettlementMode mode) =>
    mode == SettlementMode.abnormal ? kAddSteps : kSubtractSteps;

/// 连点累加：最低到 0（减不出负数），往上无上限
int stepMinutes(int current, int delta) {
  final v = current + delta;
  return v < 0 ? 0 : v;
}

/// 「返回键 = 先放一放」的宽容期：进页这么久之内按返回视为误触、不记时长；
/// 超过则拦下返回键，只能点「先放一放」退出
const Duration kEscapeGrace = Duration(seconds: 30);

bool isEscapeGrace(Duration span) => span <= kEscapeGrace;
