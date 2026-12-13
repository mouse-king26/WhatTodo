import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/instance_gen.dart';
import '../../app/logo.dart';
import '../form/add_form.dart';

/// 主页：M0-M2 只搭入口骨架（+ 录入、任务列表、日程、设置）+ 实例生成红横幅，
/// 推荐卡、能量档与空档提示在 M4 接入，见 ARCHITECTURE §14
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 还有定义没生成完（模型访问失败/没配 LLM）：红横幅，点击重试
    final genFailed = ref.watch(instanceGenBannerVisibleProvider);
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
        tooltip: '添加任务',
        onPressed: () => showAddForm(context, ref),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (genFailed)
            Material(
              color: Theme.of(context).colorScheme.error,
              child: InkWell(
                key: const Key('banner_instance_retry'),
                onTap: () =>
                    ref.read(instanceGenProvider.notifier).ensure(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('日程实例还没生成完，点击重试',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onError,
                                fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 96),
                  const SizedBox(height: 14),
                  Text(
                    '还没有任务，点 + 录入',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
