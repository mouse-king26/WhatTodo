import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/instance_gen.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/db/seed.dart';
import 'core/notifications/notifier.dart';
import 'domain/prompts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  final db = container.read(dbProvider);
  // LLM prompt 正文在 assets/prompts/*.md：读一次进内存，之后同步取。
  // 读不到不该白屏，但解析功能会报错(报出明确的 StateError)
  try {
    await Prompts.load();
  } catch (e, st) {
    debugPrint('prompt 加载失败，LLM 解析不可用: $e\n$st');
  }
  // 首启播种默认日程（吃饭/睡觉），与普通日程同表同待遇
  await seedDefaultSchedules(db);
  // 通知初始化失败(如 APK 里缺 @drawable/ic_stat_notify)不能挡住 runApp，
  // 否则整屏白屏且用户无从察觉；通知不可用只影响提醒
  try {
    await AppNotifier.instance.init();
  } catch (e, st) {
    debugPrint('通知初始化失败，本次运行不发通知: $e\n$st');
  }
  // Android 13+ 通知权限：不是装完就有，不申请则提醒全哑。
  // 首启问一次(系统只弹一次)，之后拒绝过的用户走设置页「通知权限」行去系统设置开
  Future(() => AppNotifier.instance.notificationsAllowed(request: true));
  _watchInstanceWindow(container);
  // 提醒重算（§9）：启动时先算一遍，之后任务/实例变动与回前台各触发一次
  container.read(reminderSyncProvider);
  runApp(
    UncontrolledProviderScope(container: container, child: const WhatTodoApp()),
  );
}

/// 实例窗口维护（§5.2）：冷启动先补一次(首启 = 全量生成)，之后每分钟看一次是否
/// 有待生成的定义(跨天补窗口 / 上次失败的重做，退避与成败判定在 notifier 里)
void _watchInstanceWindow(ProviderContainer container) {
  Future(() => container.read(instanceGenProvider.notifier).ensureIfDue());
  Timer.periodic(const Duration(seconds: 60), (_) {
    container.read(instanceGenProvider.notifier).ensureIfDue();
  });
}

class WhatTodoApp extends ConsumerWidget {
  const WhatTodoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 主题种子色：设置页色板选的，改了立即整棵树重建
    final seed = ref.watch(
      settingsProvider.select((s) => s.asData?.value.themeSeed),
    );
    return MaterialApp.router(
      title: 'WhatTodo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(seedOr(seed ?? kDefaultThemeSeedValue)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
