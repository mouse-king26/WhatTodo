import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../form/add_form.dart';

/// 活跃任务（未完成未删除，ARCH §4 状态派生）
final activeTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(dbProvider).watchActiveTasks();
});

/// 已完成任务（含琐事完结与项目结项）
final completedTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(dbProvider).watchCompletedTasks();
});

/// 已删除任务（软删除，可恢复）
final deletedTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(dbProvider).watchDeletedTasks();
});

/// 任务列表（ARCH §11）：活跃任务，点条目进编辑表单。
/// 「直接开始」入口随 M5 Active 页接入。
class TaskListPage extends ConsumerWidget {
  const TaskListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(activeTasksProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('任务列表'),
        actions: [
          IconButton(
            key: const Key('btn_done_tasks'),
            icon: const Icon(Icons.done_all),
            tooltip: '已完成任务',
            onPressed: () => context.push('/tasks/completed'),
          ),
          IconButton(
            key: const Key('btn_deleted_tasks'),
            icon: const Icon(Icons.delete_outline),
            tooltip: '已删除任务',
            onPressed: () => context.push('/tasks/deleted'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_task'),
        onPressed: () => showAddForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: tasks.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<Task>(
          items: items,
          idOf: (t) => t.id,
          padding:
              kPagePadding.add(const EdgeInsets.only(bottom: kFabClearance)),
          emptyBuilder: (_) => const EmptyHint(
            text: '还没有任务，点 + 录入',
            icon: Icons.inbox_outlined,
          ),
          itemBuilder: (context, t) => _TaskCard(
            key: ValueKey('task_${t.id}'),
            task: t,
            onTap: () => showAddForm(context, ref, existingTask: t),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 琐事/任务用对勾直接完成；项目走「结项」（同一列 completedAt）
                CircleAction(
                  key: Key('task_complete_${t.id}'),
                  icon: t.tier == Tier.project
                      ? Icons.outlined_flag
                      : Icons.check,
                  tooltip: t.tier == Tier.project ? '结项' : '完成',
                  color: kStartColor,
                  onPressed: () => ref.read(dbProvider).completeTask(t.id),
                ),
                CircleAction(
                  key: Key('task_delete_${t.id}'),
                  icon: Icons.delete_outline,
                  tooltip: '删除',
                  color: Theme.of(context).colorScheme.error,
                  onPressed: () => ref.read(dbProvider).softDeleteTask(t.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 任务卡片：左侧色条 = tier + DDL 紧急，属性用小标签展示
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.trailing,
    this.dim = false,
    this.extra,
  });

  final Task task;
  final VoidCallback? onTap;

  final Widget? trailing;

  /// 弱化显示（已完成/已删除）
  final bool dim;

  /// 时间附注，如「完成于 11/2 14:30」
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceCard(
      onTap: onTap,
      dim: dim,
      accent: dim ? theme.colorScheme.outlineVariant : cardColor(task),
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 级别标签（琐事/任务/项目）跟在标题前面，一眼分清轻重
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: MetaChip(
                        label: tierLabel(task.tier),
                        color: tierColor(task.tier),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color:
                              dim ? theme.colorScheme.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _chips(context),
                ),
                if (extra != null) ...[
                  const SizedBox(height: 7),
                  Text(extra!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            trailing!,
          ],
        ],
      ),
    );
  }

  List<Widget> _chips(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return [
      MetaChip(
        label: '强度 ${intensityLabel(task.intensity)}',
        color: intensityColor(task.intensity),
      ),
      if (task.estimateMinutes != null)
        MetaChip(
          label: (task.tier == Tier.project ? '投入块 ' : '预计 ') +
              formatEstimate(task.estimateMinutes!),
          icon: Icons.hourglass_bottom,
        ),
      if (task.ddl != null) _ddlChip(scheme),
    ];
  }

  Widget _ddlChip(ColorScheme scheme) {
    final style = ddlTagStyle(scheme, task.ddl!);
    return MetaChip(
      label: formatDdl(task.ddl!),
      icon: style.icon,
      color: style.color ?? scheme.onSurfaceVariant,
    );
  }
}

/// 已完成任务：可撤销完成（清 completedAt 回活跃池）
class CompletedTasksPage extends ConsumerWidget {
  const CompletedTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(completedTasksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('已完成任务')),
      body: done.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<Task>(
          items: items,
          idOf: (t) => t.id,
          padding: kPagePadding,
          emptyBuilder: (_) => const EmptyHint(
            text: '没有已完成任务',
            icon: Icons.done_all,
          ),
          itemBuilder: (context, t) => _TaskCard(
            key: ValueKey('done_${t.id}'),
            task: t,
            dim: true,
            extra: '完成于 '
                '${DateFormat('M/d HH:mm').format(t.completedAt ?? t.createdAt)}',
            trailing: CircleAction(
              key: Key('done_undo_${t.id}'),
              icon: Icons.replay,
              tooltip: '撤销完成',
              onPressed: () => ref.read(dbProvider).undoCompleteTask(t.id),
            ),
          ),
        ),
      ),
    );
  }
}

/// 已删除任务：恢复 = 清 deletedAt（完成与否由 completedAt 照旧派生）
class DeletedTasksPage extends ConsumerWidget {
  const DeletedTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deleted = ref.watch(deletedTasksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('已删除任务')),
      body: deleted.when(
        loading: () => const LoadingPlaceholder(),
        error: (e, _) => ErrorPlaceholder(error: e),
        data: (items) => FlowList<Task>(
          items: items,
          idOf: (t) => t.id,
          padding: kPagePadding,
          emptyBuilder: (_) => const EmptyHint(
            text: '没有已删除任务',
            icon: Icons.delete_outline,
          ),
          itemBuilder: (context, t) => _TaskCard(
            key: ValueKey('deleted_${t.id}'),
            task: t,
            dim: true,
            extra: '删除于 '
                '${DateFormat('M/d HH:mm').format(t.deletedAt ?? t.createdAt)}',
            trailing: CircleAction(
              key: Key('deleted_restore_${t.id}'),
              icon: Icons.restore,
              tooltip: '恢复',
              onPressed: () => ref.read(dbProvider).restoreTask(t.id),
            ),
          ),
        ),
      ),
    );
  }
}
