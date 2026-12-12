import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/db/seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // 首启播种默认日程（吃饭/睡觉），与普通日程同表同待遇
  await seedDefaultSchedules(container.read(dbProvider));
  runApp(
    UncontrolledProviderScope(container: container, child: const WhatTodoApp()),
  );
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
