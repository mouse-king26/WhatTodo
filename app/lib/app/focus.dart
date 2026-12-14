import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import 'providers.dart';

/// 聚焦状态与结算的读写口（ARCHITECTURE §7）。
/// 页面只负责渲染与手势，落库判定在 domain/settlement。

/// 聚焦行：行在 = 有任务正在聚焦（冷启动直达 Active 页的唯一锚点）。
///
/// 必须 autoDispose：Active 页卸载后 provider 活着就会抱着上一次的旧值，
/// 下次进入首帧拿到旧值（上次已经放一放 → null）当现状，直接把刚推进来的
/// 页面踢回主页——表现为「要点两次才能进 Active」。
final activeStateProvider = StreamProvider.autoDispose<ActiveState?>(
  (ref) => ref.watch(dbProvider).watchActiveState(),
);

/// 聚焦中的任务；没有聚焦行时 null
final focusedTaskProvider = StreamProvider.autoDispose<Task?>((ref) {
  final db = ref.watch(dbProvider);
  return db.watchActiveState().asyncExpand(
    (row) => row == null ? Stream<Task?>.value(null) : db.watchTask(row.taskId),
  );
});

/// 冷启动落点（「现场保持」）：main 里按 active_state 算好后写入，
/// 路由在首次构建时读一次。无聚焦行则从主页开始
class InitialLocation extends Notifier<String> {
  @override
  String build() => '/';

  void set(String location) => state = location;
}

final initialLocationProvider = NotifierProvider<InitialLocation, String>(
  InitialLocation.new,
);

/// Active 聚焦页的路由
const String kActiveRoute = '/active';

/// 进入聚焦（主页卡片 / 任务列表播放按钮共用）：
/// 先写 active_state 再跳页，页面首帧就能拿到现场
Future<void> enterFocus(
  BuildContext context,
  WidgetRef ref,
  String taskId,
) async {
  await ref.read(dbProvider).startFocus(taskId);
  if (!context.mounted) return;
  context.push(kActiveRoute);
}

/// 先放一放：清聚焦行回主页，不记时长
Future<void> leaveFocus(BuildContext context, WidgetRef ref) async {
  await ref.read(dbProvider).clearFocus();
  if (!context.mounted) return;
  context.go('/');
}
