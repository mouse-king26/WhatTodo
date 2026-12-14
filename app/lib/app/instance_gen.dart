import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import '../domain/instance/instance_generator.dart';
import '../domain/schedule_title.dart';
import 'providers.dart';

/// 某个定义已落库的实例(按 start 升序)：日程表单没刷新预览时展示
final scheduleInstancesProvider =
    StreamProvider.family<List<ScheduleInstance>, String>((ref, scheduleId) {
      return ref.watch(dbProvider).watchInstancesOf(scheduleId);
    });

/// 全部日程定义(含已删除/已结束)：待办判定与窗口规划都从这张表全量算
final allScheduleDefsProvider = StreamProvider<List<ScheduleDef>>((ref) {
  return ref.watch(dbProvider).watchAllSchedules();
});

class InstanceGenState {
  const InstanceGenState({this.running = false, this.attempted = false});

  /// 有生成请求在飞（含单定义重建）：红横幅只在「还有活且没在生成」时亮，
  /// 保存后的生成途中不误报失败
  final bool running;

  /// 本进程内跑过至少一次生成(不管成败)。红横幅要等它为 true 才可能显示：
  /// 冷启动那一刻「还有定义没生成」几乎必然成立，否则会先红闪一下再消失
  final bool attempted;
}

/// 一次生成之后多久才允许自动重试(横幅手动点随时可以)。只在本进程内计时：
/// 重启 App 立刻重试一次，服务端持续坏时也不会每分钟打一次
const kGenRetryBackoff = Duration(minutes: 5);

/// 定义是否需要生成：未删除，且(不是已结束 或 生成结论还没落库)。
/// ended 且已生成过的一律不再碰
bool needsGeneration(ScheduleDef d) =>
    d.deletedAt == null && (!d.ended || d.generatedUntil == null);

/// 实例生成控制器：窗口补齐(首启全量/跨天补缺/失败重做)、单定义重建、草稿预览。
/// 「还有活没干」不存布尔标志，一律从库里派生(见 pendingGenProvider)：
/// 某条定义失败留下的 generatedUntil == null 不会被别处的成功抹掉
class InstanceGenNotifier extends Notifier<InstanceGenState> {
  @override
  InstanceGenState build() => const InstanceGenState();

  /// 上次生成尝试的时刻(仅本进程)：退避计时用
  DateTime? _lastAttempt;

  /// 进行中的生成请求数(ensure / regenerateDef 各计一)：[InstanceGenState.running]
  /// 的真源。单定义重建不设闸门可并发，所以计数而不是布尔
  int _active = 0;

  void _enter() {
    _active++;
    state = InstanceGenState(running: true, attempted: state.attempted);
  }

  void _leave() {
    _active--;
    _lastAttempt = DateTime.now();
    state = InstanceGenState(running: _active > 0, attempted: true);
  }

  bool get _inBackoff {
    final last = _lastAttempt;
    return last != null && DateTime.now().difference(last) < kGenRetryBackoff;
  }

  /// 定时器/回前台/冷启动的统一入口：退避期内或没有待生成的定义就直接返回
  Future<void> ensureIfDue() async {
    if (state.running || _inBackoff) return;
    await ensure();
  }

  /// 为所有需要生成的定义补窗口(首启 = 全量，跨天 = 补缺口)；
  /// 进行中的生成会挡住下一次 ensure(到下一分钟再试)
  Future<void> ensure() async {
    if (_active > 0) return;
    _enter();
    try {
      final db = ref.read(dbProvider);
      final defs = (await db.allSchedules()).where(needsGeneration).toList();
      if (defs.isEmpty) return;
      final settings = await ref.read(settingsProvider.future);
      final plan = planWindows(defs, DateTime.now(), settings.instanceCacheDays);
      if (plan.isEmpty) return;
      await _generate(defs, plan);
    } finally {
      _leave();
    }
  }

  /// 单定义全量重建(新增/编辑/撤销删除后)；即使原先是 ended 也重判。
  /// 可与整批生成并发(无闸门，_active 计数)。返回是否成功(表单据此提示)
  Future<bool> regenerateDef(String id) async {
    final db = ref.read(dbProvider);
    final def = await db.scheduleById(id);
    if (def == null) return true;
    final settings = await ref.read(settingsProvider.future);
    final today = dayStart(DateTime.now());
    final target = today.add(Duration(days: settings.instanceCacheDays - 1));
    _enter(); // 生成途中压横幅：失败(置空 generatedUntil)后才亮
    try {
      return await _generate([def], {id: GenWindow(from: today, to: target)});
    } finally {
      _leave();
    }
  }

  /// 表单预览：草稿描述 → 未来 instanceCacheDays 天的实例(不落库)。
  /// 返回 null = 模型访问失败
  Future<DefGeneration?> previewDraft(String description, int? remind) async {
    final client = ref.read(llmClientProvider);
    if (client == null) return null;
    final settings = await ref.read(settingsProvider.future);
    final now = DateTime.now();
    final today = dayStart(now);
    final target = today.add(Duration(days: settings.instanceCacheDays - 1));
    final draft = ScheduleDef(
      id: 'draft',
      title: scheduleTitleOf(description, null),
      description: description,
      remindBeforeStartMin: remind,
      ended: false,
      generatedUntil: null,
      createdAt: now,
      deletedAt: null,
    );
    final res = await generateInstances(
      client: client,
      defs: [draft],
      plan: {'draft': GenWindow(from: today, to: target)},
      customPrompt: settings.parsePrompt,
    );
    return res?['draft'];
  }

  Future<bool> _generate(
    List<ScheduleDef> defs,
    Map<String, GenWindow> plan,
  ) async {
    final client = ref.read(llmClientProvider);
    final db = ref.read(dbProvider);
    if (client == null) {
      // 未配置 LLM：与调用失败同样置空 generatedUntil。不置空的话，编辑过的
      // 定义因旧值仍覆盖窗口，配好 LLM 后的重试会被 planWindows 判定
      // 无事可做而直接报成功，旧描述的实例一路残留到滑出缓存窗口
      await _clearGeneratedUntil(defs.where((d) => plan.containsKey(d.id)), db);
      return false;
    }
    final settings = await ref.read(settingsProvider.future);
    final res = await generateInstances(
      client: client,
      defs: defs,
      plan: plan,
      customPrompt: settings.parsePrompt,
    );
    if (res == null) {
      await _clearGeneratedUntil(defs.where((d) => plan.containsKey(d.id)), db);
      return false;
    }
    for (final e in res.values) {
      final w = plan[e.scheduleId]!;
      await db.applyGeneration(
        e.scheduleId,
        w.from,
        w.to,
        ended: e.ended,
        rows: e.instances,
      );
    }
    return true;
  }

  /// 置空本次应生成但失败的定义的 generatedUntil——它同时是「待生成」的标记，
  /// 下次 ensure 看到 null 会全量重做
  Future<void> _clearGeneratedUntil(
    Iterable<ScheduleDef> failed,
    AppDatabase db,
  ) async {
    for (final d in failed) {
      await db.updateSchedule(
        const SchedulesCompanion(generatedUntil: Value(null)),
        d.id,
      );
    }
  }
}

final instanceGenProvider =
    NotifierProvider<InstanceGenNotifier, InstanceGenState>(
      InstanceGenNotifier.new,
    );

/// 是否还有定义等着生成：全量从库算 plan，与单次调用的成败无关，
/// 所以别处的成功(分享导入/编辑别的日程)不会把它抹掉
final pendingGenProvider = Provider<bool>((ref) {
  final defs = ref.watch(allScheduleDefsProvider).asData?.value;
  final cacheDays = ref.watch(settingsProvider).asData?.value.instanceCacheDays;
  if (defs == null || cacheDays == null) return false;
  return planHasWork(defs, cacheDays, DateTime.now());
});

/// 待办判定(纯函数，可单测)：还有需要生成的定义，且窗口没盖到缓存天数
bool planHasWork(List<ScheduleDef> defs, int cacheDays, DateTime now) {
  final active = defs.where(needsGeneration).toList();
  if (active.isEmpty) return false;
  return planWindows(active, now, cacheDays).isNotEmpty;
}

/// 主页红横幅是否可见：还有定义没生成完、本进程试过了、且当前没在重试
final instanceGenBannerVisibleProvider = Provider<bool>((ref) {
  final s = ref.watch(instanceGenProvider);
  return !s.running && s.attempted && ref.watch(pendingGenProvider);
});
