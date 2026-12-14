import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/focus.dart';
import '../../app/instance_gen.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../../domain/recommend/recommend.dart';
import '../form/add_form.dart';
import 'home_providers.dart';

/// 主页（§6/§11）：顶部空档提示 + 精力三档 + 3 张推荐卡 + 换一批。
/// 琐事卡片直接勾选完成；任务/项目卡片点击进 Active 聚焦页。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genFailed = ref.watch(instanceGenBannerVisibleProvider);
    final result = ref.watch(recommendProvider);
    final energy = ref.watch(energyProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('WhatTodo'),
        actions: [
          IconButton(
            key: const Key('btn_tasks'),
            tooltip: '任务列表',
            icon: const Icon(Icons.list_alt),
            onPressed: () => context.push('/tasks'),
          ),
          IconButton(
            key: const Key('btn_schedules'),
            tooltip: '日程',
            icon: const Icon(Icons.event_note),
            onPressed: () => context.push('/schedules'),
          ),
          IconButton(
            key: const Key('btn_settings'),
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_add'),
        tooltip: '添加',
        onPressed: () => showAddForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (genFailed) const _GenFailedBanner(),
          Expanded(
            child: ListView(
              padding: kPagePadding.add(
                const EdgeInsets.only(bottom: kFabClearance),
              ),
              children: [
                const _GapHint(),
                const SizedBox(height: kGapSection),
                _EnergySwitch(energy: energy),
                const SizedBox(height: kGapSection),
                _RecommendHeader(result: result),
                const SizedBox(height: 10),
                if (result.items.isEmpty)
                  _EmptyRecommend(result: result)
                else
                  for (final t in result.items) ...[
                    _RecommendCard(task: t),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 生成失败红横幅：还有定义没生成完且当前没在重试，点击重试
class _GenFailedBanner extends ConsumerWidget {
  const _GenFailedBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.error,
      child: InkWell(
        key: const Key('banner_instance_retry'),
        onTap: () => ref.read(instanceGenProvider.notifier).ensure(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: scheme.onError, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '日程实例还没生成完，点击重试',
                  style: TextStyle(color: scheme.onError, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 空档提示：下一日程标题 + 还有 X 小时（取整到 0.5h）；今日无后续 = 自由时间
class _GapHint extends ConsumerWidget {
  const _GapHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(homeTickProvider); // 随节拍刷新剩余时长
    final instances =
        ref.watch(todayInstancesProvider).asData?.value ??
        const <ScheduleInstance>[];
    final now = DateTime.now();
    final next = nextInstanceToday(instances, now);
    final titles = ref.watch(scheduleTitleMapProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const Key('home_gap_hint'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(kRadiusChip),
      ),
      child: next == null
          ? Text(
              '今日没有更多日程',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.primary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '下一日程：',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.primary.withValues(alpha: 0.8),
                        ),
                      ),
                      TextSpan(
                        text: titles[next.scheduleId] ?? '',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '还有 ${fmtGapHours(next.start.difference(now).inMinutes)}',
                  key: const Key('home_gap_left'),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.primary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
    );
  }
}

/// 精力三档：切档写回设置，同时换整个 App 的主题色
class _EnergySwitch extends ConsumerWidget {
  const _EnergySwitch({required this.energy});
  final EnergyLevel energy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<EnergyLevel>(
        key: const Key('energy_switch'),
        showSelectedIcon: false,
        segments: [
          for (final e in EnergyLevel.values)
            ButtonSegment(
              value: e,
              label: Text(energyLabel(e)),
              icon: Icon(energyIcon(e), size: 16),
            ),
        ],
        selected: {energy},
        onSelectionChanged: (v) =>
            ref.read(energyProvider.notifier).set(v.first),
      ),
    );
  }
}

/// 推荐区标题行 + 右上角「换一批」/「重置」
class _RecommendHeader extends ConsumerWidget {
  const _RecommendHeader({required this.result});
  final RecommendResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final skipped = ref.watch(skippedProvider);
    return Row(
      children: [
        Icon(Icons.auto_awesome, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Text(
          '现在做',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        // 候选池本来就空：换一批/重置都没有意义，不给按钮
        if (result.poolEmpty)
          const SizedBox.shrink()
        else if (result.exhausted || skipped.isNotEmpty)
          TextButton.icon(
            key: const Key('btn_reset_recommend'),
            onPressed: () => ref.read(skippedProvider.notifier).reset(),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('重置'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          )
        else
          TextButton.icon(
            key: const Key('btn_swap_recommend'),
            onPressed: () {
              ref
                  .read(skippedProvider.notifier)
                  .skip(result.items.map((t) => t.id));
            },
            icon: const Icon(Icons.swap_horiz, size: 16),
            label: const Text('换一批'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
      ],
    );
  }
}

/// 单张推荐卡：左侧色条 = tier（DDL 临期加深）；琐事右侧直接勾选完成；
/// 长按卡片直接进编辑表单（不用绕到任务列表）
class _RecommendCard extends ConsumerWidget {
  const _RecommendCard({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SurfaceCard(
      key: ValueKey('recommend_${task.id}'),
      accent: cardColor(task),
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      // 任务/项目点卡片进入 Active（琐事只在卡片上勾完）
      onTap: task.tier == Tier.chore
          ? null
          : () => enterFocus(context, ref, task.id),
      onLongPress: () => showAddForm(context, ref, existingTask: task),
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
                  ),
                ),
                if (task.description?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    task.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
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
                    if (task.ddl != null)
                      MetaChip(
                        label: formatDdl(task.ddl!),
                        icon: ddlTagStyle(scheme, task.ddl!).icon,
                        color:
                            ddlTagStyle(scheme, task.ddl!).color ??
                            scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // 琐事在卡片上直接勾完（不写结算流水，§4）
          if (task.tier == Tier.chore)
            CircleAction(
              key: Key('recommend_complete_${task.id}'),
              icon: Icons.check,
              tooltip: '完成',
              color: kStartColor,
              onPressed: () => ref.read(dbProvider).completeTask(task.id),
            ),
        ],
      ),
    );
  }
}

/// 推荐区空态：本来就没任务 → 引导录入；本轮全跳过 → 提示重置
class _EmptyRecommend extends ConsumerWidget {
  const _EmptyRecommend({required this.result});
  final RecommendResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (result.poolEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: EmptyHint(
          text: '没有待办任务，点 + 录入',
          icon: Icons.inbox_outlined,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.done_all,
            size: 44,
            color: Theme.of(
              context,
            ).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 10),
          Text('这一轮的都看完了', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          TextButton(
            key: const Key('btn_reset_exhausted'),
            onPressed: () => ref.read(skippedProvider.notifier).reset(),
            child: const Text('重新开始'),
          ),
        ],
      ),
    );
  }
}
