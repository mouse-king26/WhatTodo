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
import 'features/form/add_form.dart';
import 'features/share/share_controller.dart';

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
  // 分享收录（§10）：先恢复上次没处理完的分享，再订阅系统分享
  unawaited(container.read(shareProvider.notifier).start());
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

class WhatTodoApp extends ConsumerStatefulWidget {
  const WhatTodoApp({super.key});

  @override
  ConsumerState<WhatTodoApp> createState() => _WhatTodoAppState();
}

class _WhatTodoAppState extends ConsumerState<WhatTodoApp> {
  /// 快捷表单同一时刻只开一个：后面的分享排队，前一份关掉后再接上
  bool _shareFormOpen = false;

  @override
  void initState() {
    super.initState();
    // 冷启动恢复出来的分享（启动时库里有行）不进状态变更，得主动看一下
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowShareForm());
  }

  /// 分享快捷表单（§10）：队列里的第一份分享弹出确认入口。
  /// 表单自己负责落库，这里只删 pending 行并给一条轻提示
  Future<void> _maybeShowShareForm() async {
    if (_shareFormOpen) return;
    final ctx = rootNavigatorKey.currentContext;
    if (ctx == null) return;
    final req = ref.read(shareProvider).head;
    if (req == null) return;
    _shareFormOpen = true;
    final outcome = await showAddForm(ctx, ref, share: req);
    _shareFormOpen = false;
    await ref.read(shareProvider.notifier).finish(req.id);
    if (!mounted || outcome == null) return;
    final text = switch (outcome) {
      ShareOutcome.task => '已建立任务',
      ShareOutcome.schedule => '已建立日程',
      ShareOutcome.unparsed => '解析失败，已存入任务列表，编辑后可重新解析',
      ShareOutcome.discarded => '已丢弃分享',
      ShareOutcome.duplicate => '这份分享之前已经建好了',
    };
    _messenger.currentState?.showSnackBar(SnackBar(content: Text(text)));
  }

  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    ref.listen<ShareState>(shareProvider, (_, next) {
      if (next.requests.isNotEmpty) _maybeShowShareForm();
    });
    // 精力档决定全局主题色（§11）：切档即整棵树换肤
    final energy = ref.watch(
      settingsProvider.select((s) => s.asData?.value.energyLevel),
    );
    return MaterialApp.router(
      title: 'WhatTodo',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: buildTheme(energySeed(energy ?? EnergyLevel.normal)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
