import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/focus.dart';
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

/// 任务列表（ARCH §11）：活跃任务按属性分组（项目 / 任务 / 琐事），点条目进
/// 编辑表单；任务/项目可「开始」进 Active 聚焦页（琐事只在卡片上勾完）。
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
        data: (items) => FlowList<_Row>(
          items: _groupByTier(items),
          idOf: (r) => r.key,
          padding:
              kPagePadding.add(const EdgeInsets.only(bottom: kFabClearance)),
          emptyBuilder: (_) => const EmptyHint(
            text: '还没有任务，点 + 录入',
            icon: Icons.inbox_outlined,
          ),
          itemBuilder: (context, row) => switch (row) {
            _GroupRow(:final tier, :final count) => _GroupHeader(
              key: ValueKey('group_${tier.name}'),
              tier: tier,
              count: count,
            ),
            _TaskRow(:final task) => _TaskCard(
              key: ValueKey('task_${task.id}'),
              task: task,
              onTap: () => showAddForm(context, ref, existingTask: task),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 任务/项目可进 Active 聚焦页；琐事没有聚焦这一步
                  if (task.tier != Tier.chore)
                    CircleAction(
                      key: Key('task_start_${task.id}'),
                      icon: Icons.play_arrow,
                      tooltip: '开始',
                      onPressed: () => enterFocus(context, ref, task.id),
                    ),
                  // 琐事/任务用对勾直接完成；项目走「结项」（同一列 completedAt）
                  CircleAction(
                    key: Key('task_complete_${task.id}'),
                    icon: task.tier == Tier.project
                        ? Icons.outlined_flag
                        : Icons.check,
                    tooltip: task.tier == Tier.project ? '结项' : '完成',
                    color: kStartColor,
                    onPressed: () => ref.read(dbProvider).completeTask(task.id),
                  ),
                  CircleAction(
                    key: Key('task_delete_${task.id}'),
                    icon: Icons.delete_outline,
                    tooltip: '删除',
                    color: Theme.of(context).colorScheme.error,
                    onPressed: () => ref.read(dbProvider).softDeleteTask(task.id),
                  ),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// 列表里的一行：分组小标题或任务卡片（同一棵树里做增删动画）
sealed class _Row {
  const _Row();
  String get key;
}

class _GroupRow extends _Row {
  const _GroupRow(this.tier, this.count);
  final Tier tier;
  final int count;
  @override
  String get key => 'group_${tier.name}';
}

class _TaskRow extends _Row {
  const _TaskRow(this.task);
  final Task task;
  @override
  String get key => 'task_${task.id}';
}

/// 按属性分组（重→轻：项目 / 任务 / 琐事），组内保持创建序，空组不出标题
List<_Row> _groupByTier(List<Task> tasks) {
  final rows = <_Row>[];
  for (final tier in const [Tier.project, Tier.task, Tier.chore]) {
    final group = [
      for (final t in tasks)
        if (t.tier == tier) t,
    ];
    if (group.isEmpty) continue;
    rows.add(_GroupRow(tier, group.length));
    rows.addAll(group.map(_TaskRow.new));
  }
  return rows;
}

/// 分组小标题：色点（同卡片色条）+ 属性名 + 条数
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({super.key, required this.tier, required this.count});

  final Tier tier;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: tierColor(tier),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            tierLabel(tier),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// 任务卡片：左侧色条 = tier（DDL 临期加深），属性用小标签展示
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
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: dim ? theme.colorScheme.onSurfaceVariant : null,
                  ),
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
        label: intensityLabel(task.intensity),
        icon: intensityIcon(task.intensity),
        color: intensityColor(task.intensity),
      ),
      if (task.estimateMinutes != null)
        MetaChip(
          label: formatEstimate(task.estimateMinutes!),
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
