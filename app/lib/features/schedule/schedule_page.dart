import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/instance_gen.dart';
import '../../app/providers.dart';
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../form/add_form.dart';

/// 普通日程列表（未删除、未结束，ARCH §11）
final schedulesProvider = StreamProvider<List<ScheduleDef>>((ref) {
  return ref.watch(dbProvider).watchSchedules();
});

/// 已结束日程（子入口列表用）
final endedSchedulesProvider = StreamProvider<List<ScheduleDef>>((ref) {
  return ref.watch(dbProvider).watchSchedules(ended: true);
});

/// 已删除日程（子入口列表用）：点条目编辑，保存键变「恢复」
final deletedSchedulesProvider = StreamProvider<List<ScheduleDef>>((ref) {
  return ref.watch(dbProvider).watchSchedules(deleted: true);
});

/// 每个定义未来最近的一个实例（副标题用）
final nextInstanceProvider =
    StreamProvider<Map<String, ScheduleInstance>>((ref) {
  ref.watch(schedulesProvider); // 定义增删改时重算
  return ref.watch(dbProvider).watchNextInstanceOfEach();
});

/// 日程列表：定义只存描述，实例由 LLM 生成；增删改都走统一添加表单。
/// 已结束/已删除日程收进右上角子入口，不混在主列表（ARCH §11）
class ScheduleListPage extends ConsumerWidget {
  const ScheduleListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(schedulesProvider);
    final next = ref.watch(nextInstanceProvider).asData?.value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: const Text('日程'),
        actions: [
          IconButton(
            key: const Key('btn_deleted_schedules'),
            icon: const Icon(Icons.delete_outline),
            tooltip: '已删除日程',
            onPressed: () => context.push('/schedules/deleted'),
          ),
          IconButton(
            key: const Key('btn_ended_schedules'),
            icon: const Icon(Icons.event_busy_outlined),
            tooltip: '已结束日程',
            onPressed: () => context.push('/schedules/ended'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_schedule'),
        onPressed: () =>
            showAddForm(context, ref, initialKind: AddKind.schedule),
        child: const Icon(Icons.add),
      ),
      body: schedules.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<ScheduleDef>(
          items: items,
          idOf: (s) => s.id,
          padding:
              kPagePadding.add(const EdgeInsets.only(bottom: kFabClearance)),
          emptyBuilder: (_) => const EmptyHint(
            text: '没有日程',
            icon: Icons.event_note_outlined,
          ),
          itemBuilder: (context, s) =>
              _ScheduleTile(schedule: s, next: next[s.id]),
        ),
      ),
    );
  }
}

/// 单条日程卡片（主列表/已结束/已删除共用）：点按编辑。
/// 主列表右侧带软删除；已删除列表点开就是恢复（表单保存键变「恢复」）
class _ScheduleTile extends ConsumerWidget {
  const _ScheduleTile({
    required this.schedule,
    this.next,
    this.restore = false,
    this.onRestore,
  });

  final ScheduleDef schedule;

  final ScheduleInstance? next;

  /// 已删除条目：点开进入"恢复"模式的编辑表单
  final bool restore;

  /// 快捷恢复键（已删除列表右侧）：与表单「恢复」同语义，不进表单直接恢复
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = schedule;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final off = s.deletedAt != null || s.ended; // 不再活跃：弱化
    return SurfaceCard(
      key: ValueKey('schedule_${s.id}'),
      dim: off,
      onTap: () =>
          showAddForm(context, ref, existingSchedule: s, restore: restore),
      accent: off ? scheme.outlineVariant : scheme.primary,
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: off ? scheme.onSurfaceVariant : null,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _chips(context),
                ),
              ],
            ),
          ),
          if (!restore) ...[
            const SizedBox(width: 6),
            CircleAction(
              key: Key('schedule_delete_${s.id}'),
              icon: Icons.delete_outline,
              tooltip: '删除',
              color: scheme.error,
              onPressed: () => ref.read(dbProvider).softDeleteSchedule(s.id),
            ),
          ] else ...[
            const SizedBox(width: 6),
            CircleAction(
              key: Key('schedule_restore_${s.id}'),
              icon: Icons.replay,
              tooltip: '恢复',
              onPressed: onRestore,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _chips(BuildContext context) {
    final s = schedule;
    // 已结束/已删除的条目整张卡已虚化，不再挂状态 tag；也不再显示下次时间
    final active = s.deletedAt == null && !s.ended;
    return [
      if (active)
        MetaChip(
          label: next == null ? '暂无实例' : fmtInstanceStart(next!.start),
          icon: Icons.event_outlined,
        ),
      if (s.remindBeforeStartMin == null)
        const MetaChip(label: '不提醒', icon: Icons.notifications_off_outlined)
      else
        MetaChip(
          // 0 = 开始时刻才提醒，写「提前 0 分钟」很别扭
          label: s.remindBeforeStartMin == 0
              ? '开始时'
              : '提前 ${s.remindBeforeStartMin} 分钟',
          icon: Icons.notifications_active_outlined,
        ),
    ];
  }
}

/// 已删除日程子入口：条目可像正常日程一样编辑，「保存」键换成「恢复」——
/// 按下即恢复定义（清 deletedAt），实例生成放后台（失败置红横幅，主页可重试）
class DeletedSchedulesPage extends ConsumerWidget {
  const DeletedSchedulesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deleted = ref.watch(deletedSchedulesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('已删除日程')),
      body: deleted.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<ScheduleDef>(
          items: items,
          idOf: (s) => s.id,
          padding: kPagePadding,
          emptyBuilder: (_) => const EmptyHint(
            text: '没有已删除日程',
            icon: Icons.delete_outline,
          ),
          itemBuilder: (context, s) => _ScheduleTile(
            schedule: s,
            restore: true,
            onRestore: () async {
              await ref.read(dbProvider).restoreSchedule(s.id);
              ref.read(instanceGenProvider.notifier).regenerateDef(s.id);
            },
          ),
        ),
      ),
    );
  }
}

/// 已结束日程子入口：与普通日程同样可编辑（编辑后重判是否结束，§5.2）
class EndedSchedulesPage extends ConsumerWidget {
  const EndedSchedulesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ended = ref.watch(endedSchedulesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('已结束日程')),
      body: ended.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<ScheduleDef>(
          items: items,
          idOf: (s) => s.id,
          padding: kPagePadding,
          emptyBuilder: (_) => const EmptyHint(
            text: '没有已结束日程',
            icon: Icons.event_busy_outlined,
          ),
          itemBuilder: (context, s) => _ScheduleTile(schedule: s),
        ),
      ),
    );
  }
}
