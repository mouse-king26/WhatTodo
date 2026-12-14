import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/instance_gen.dart';
import '../../app/providers.dart';
import '../../core/db/database.dart';
import '../../domain/recommend/recommend.dart';
import '../task_list/task_list_page.dart';

/// 主页强制刷新节拍（§6.4）：空档提示与推荐打分都以「now」为输入，
/// 库不动时也要随时钟重算。对齐到整点 / :30，回前台立刻补一次
const Duration kHomeRefreshPeriod = Duration(minutes: 30);

class HomeTick extends Notifier<int> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  int build() {
    WidgetsBinding.instance.addObserver(this);
    _scheduleNext();
    ref.onDispose(() {
      _timer?.cancel();
      WidgetsBinding.instance.removeObserver(this);
    });
    return 0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 回前台立即重算，不用等到下一个整点半
    if (state == AppLifecycleState.resumed) {
      this.state++;
      _scheduleNext();
    }
  }

  /// 下一次触发定在整点 / :30，而不是「从现在起 30 分钟」
  void _scheduleNext() {
    _timer?.cancel();
    final now = DateTime.now();
    final hourStart = DateTime(now.year, now.month, now.day, now.hour);
    var next = hourStart.add(
      Duration(minutes: now.minute < 30 ? 30 : 60),
    );
    if (!next.isAfter(now)) next = next.add(kHomeRefreshPeriod);
    _timer = Timer(next.difference(now), () {
      state++;
      _scheduleNext();
    });
  }
}

final homeTickProvider = NotifierProvider<HomeTick, int>(HomeTick.new);

/// 今日的日程实例（空档提示 + 推荐打分的时间窗口输入）
final todayInstancesProvider = StreamProvider<List<ScheduleInstance>>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = start.add(const Duration(days: 1));
  return ref.watch(dbProvider).watchInstancesBetween(start, end);
});

/// 日程定义 id → 名字（空档提示与日程卡片显示名字；实例只有时间）
final scheduleTitleMapProvider = Provider<Map<String, String>>((ref) {
  final defs = ref.watch(allScheduleDefsProvider).asData?.value;
  return {
    for (final d in defs ?? const <ScheduleDef>[]) d.id: d.title,
  };
});

/// 跳过队列（§6.3）：内存态，App 重启清空
class SkippedQueue extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  /// 换一批：把当前这批加入跳过队列
  void skip(Iterable<String> ids) => state = {...state, ...ids};

  /// 重置：清空跳过队列重新开始
  void reset() => state = const {};
}

final skippedProvider = NotifierProvider<SkippedQueue, Set<String>>(
  SkippedQueue.new,
);

/// 当前精力档（写回设置；切档同时换整个 App 的主题色）
class EnergyNotifier extends Notifier<EnergyLevel> {
  @override
  EnergyLevel build() =>
      ref.watch(settingsProvider).asData?.value.energyLevel ??
      EnergyLevel.normal;

  Future<void> set(EnergyLevel v) =>
      ref.read(settingsProvider.notifier).setEnergyLevel(v);
}

final energyProvider = NotifierProvider<EnergyNotifier, EnergyLevel>(
  EnergyNotifier.new,
);

/// 推荐结果：候选池（活跃任务）× 精力档 × 空档 × 跳过队列，即时计算。
/// 池变动（新增/编辑/完成/恢复）由 watchActiveTasks 驱动自动重算，
/// 时间维度由 homeTickProvider 每 30 分钟推一次
final recommendProvider = Provider<RecommendResult>((ref) {
  ref.watch(homeTickProvider); // 随节拍重算（空档与近端 DDL 都随时钟变）
  final tasks =
      ref.watch(activeTasksProvider).asData?.value ?? const <Task>[];
  final instances =
      ref.watch(todayInstancesProvider).asData?.value ??
      const <ScheduleInstance>[];
  final energy = ref.watch(energyProvider);
  final skipped = ref.watch(skippedProvider);
  final now = DateTime.now();
  final ctx = RecommendContext(
    now: now,
    energy: energy,
    gap: minutesUntilNextInstance(
      [for (final i in instances) i.start],
      now,
    ),
    skipped: skipped,
  );
  return recommend(tasks, ctx);
});
