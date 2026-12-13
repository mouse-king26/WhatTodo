import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/settings/settings_page.dart';
import '../features/task_list/task_list_page.dart';

/// 全局路由观察者：页面用 RouteAware 感知「从别的页面回到本页」
final RouteObserver<PageRoute<void>> routeObserver =
    RouteObserver<PageRoute<void>>();

/// 路由表：页面级跳转用 context.go / push（见 ARCHITECTURE §11）
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    observers: [routeObserver],
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomePage()),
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
