import 'dart:async';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/focus.dart';
import 'app/instance_gen.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'core/db/seed.dart';
import 'domain/entities/enums.dart';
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
  // 现场保持（§7.1）：上次没有结算的聚焦任务，冷启动直达 Active 页
  if (await db.restoreFocus() != null) {
    container.read(initialLocationProvider.notifier).set(kActiveRoute);
  }
  // 日历权限（§8）：首启问一次(系统只弹一次)，拒绝过走设置页「日历」分组
  // 引导。授权与否不阻塞启动；未授权时镜像与提醒不工作，授权后回前台收敛
  unawaited(
    DeviceCalendar.instance.requestPermissions().catchError((Object e) {
      debugPrint('日历权限请求失败: $e');
      return CalendarPermissionStatus.notDetermined;
    }),
  );
  _watchInstanceWindow(container);
  // 日历镜像（§8）：启动先收敛一轮，之后任务/实例变动与回前台各触发一次
  container.read(calendarMirrorSyncProvider);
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
    // 精力档决定全局主题色（§11）：切档即整棵树换肤
    final energy = ref.watch(
      settingsProvider.select((s) => s.asData?.value.energyLevel),
    );
    return MaterialApp.router(
      title: 'WhatTodo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(energySeed(energy ?? EnergyLevel.normal)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
