import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/active/active_page.dart';
import '../features/home/home_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/settings/settings_page.dart';
import '../features/task_list/task_list_page.dart';
import 'focus.dart';

/// 根 Navigator：分享快捷表单可能在任意页面上弹出（§10），
/// 需要一个不随页面销毁的 context
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// 全局路由观察者：页面用 RouteAware 感知「从别的页面回到本页」
final RouteObserver<PageRoute<void>> routeObserver =
    RouteObserver<PageRoute<void>>();

/// 路由表：页面级跳转用 context.go / push（见 ARCHITECTURE §11）
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [routeObserver],
    // 有聚焦行时直接落在 Active 页（ARCH §7.1 现场保持）
    initialLocation: ref.watch(initialLocationProvider),
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomePage()),
      GoRoute(path: kActiveRoute, builder: (_, _) => const ActivePage()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(path: '/tasks', builder: (_, _) => const TaskListPage()),
      GoRoute(
        path: '/tasks/completed',
        builder: (_, _) => const CompletedTasksPage(),
      ),
      GoRoute(
        path: '/tasks/deleted',
        builder: (_, _) => const DeletedTasksPage(),
      ),
      GoRoute(
        path: '/schedules',
        builder: (_, _) => const ScheduleListPage(),
      ),
      GoRoute(
        path: '/schedules/deleted',
        builder: (_, _) => const DeletedSchedulesPage(),
      ),
      GoRoute(
        path: '/schedules/ended',
        builder: (_, _) => const EndedSchedulesPage(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
