import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_page.dart';
import '../features/settings/settings_page.dart';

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
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
