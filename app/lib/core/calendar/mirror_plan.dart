import '../db/database.dart' show ScheduleInstance, Task;

/// 系统日历镜像的收敛规划（ARCHITECTURE §8，纯函数，可单测）。
/// 本地库为期望集合：触发时算出「该存在的镜像事件」全量，与分组里
/// 实际事件比对——多的删、缺的建、id 还在的视为已镜像，不做增量记账。

/// DDL 提醒默认提前量（分钟）：remindAtDdl 但 lead 为空时的防御值
const int kDefaultDdlRemindLeadMin = 30;

/// 一条期望存在的镜像事件
class MirrorEvent {
  const MirrorEvent({
    required this.kind,
    required this.rowId,
    required this.title,
    required this.start,
    required this.end,
    this.remindLeadMin,
    this.systemEventId,
  });

  /// 事件类别：决定 systemEventId 写回哪张表
  final MirrorEventKind kind;

  /// 本地行 id（镜像事件 id 写回用）
  final String rowId;

  final String title;

  /// 事件开始；无结束时间的日程与 DDL 点事件 end = start
  final DateTime start;
  final DateTime end;

  /// 日历提醒提前量（分钟，0 = 开始时）；null = 不带提醒
  final int? remindLeadMin;

  /// 已镜像到的系统事件 id；null = 还没镜像过
  final String? systemEventId;
}

enum MirrorEventKind { instance, taskDdl }

/// 一次收敛要做的活
class MirrorPlan {
  const MirrorPlan({required this.creates, required this.deletes});

  /// 缺失（或系统侧已丢失）的镜像事件，需要创建
  final List<MirrorEvent> creates;

  /// 分组里不被本地期望引用的多余事件 id，需要删除。
  /// 收敛以本地库为准：用户手改/手删镜像会被拉回，手建的事件会被清掉
  final List<String> deletes;
}

/// 期望集合 × 实际事件 id → 收敛计划。
/// 匹配只看 eventId，不比对内容：改过内容的镜像事件保留原样，
/// 待该定义下次重新生成时删旧建新
MirrorPlan planMirror(
  List<MirrorEvent> expected,
  List<String> actualEventIds,
) {
  final actual = actualEventIds.toSet();
  final referenced = <String>{};
  final creates = <MirrorEvent>[];
  for (final e in expected) {
    final id = e.systemEventId;
    if (id == null || !actual.contains(id)) creates.add(e);
    if (id != null) referenced.add(id);
  }
  final deletes = [
    for (final id in actual)
      if (!referenced.contains(id)) id,
  ];
  return MirrorPlan(creates: creates, deletes: deletes);
}

/// 全部实例 → 期望事件：提醒提前量继承实例行（生成时从定义继承），
/// 事件标题取定义 title（名字属于定义，实例只有时间）
List<MirrorEvent> instanceMirrorEvents(
  List<ScheduleInstance> instances,
  Map<String, String> titleOfSchedule,
) => [
  for (final i in instances)
    MirrorEvent(
      kind: MirrorEventKind.instance,
      rowId: i.id,
      title: titleOfSchedule[i.scheduleId] ?? '',
      start: i.start,
      end: i.end ?? i.start,
      remindLeadMin: i.remindBeforeStartMin,
      systemEventId: i.systemEventId,
    ),
];

/// 有 DDL 的活跃任务 → DDL 点事件（§8）：DDL 时刻的事件，
/// remindAtDdl 才带提前量提醒；lead 为空按防御默认
List<MirrorEvent> taskDdlMirrorEvents(List<Task> tasks) => [
  for (final t in tasks)
    MirrorEvent(
      kind: MirrorEventKind.taskDdl,
      rowId: t.id,
      title: t.title,
      start: t.ddl!,
      end: t.ddl!,
      remindLeadMin: t.remindAtDdl
          ? (t.ddlRemindLeadMin ?? kDefaultDdlRemindLeadMin)
          : null,
      systemEventId: t.systemEventId,
    ),
];
