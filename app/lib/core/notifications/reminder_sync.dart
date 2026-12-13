import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/settings.dart' show Settings;
import '../db/database.dart';
import 'notifier.dart';
import 'reminder_plan.dart';

/// 持久提醒(日程实例开始 / 任务 DDL)的注册与清理(ARCHITECTURE §9)。
///
/// 不做增量记账，而是"触发即全量重算"：每次把应该存在的提醒整个算出来，
/// 与自己号段内系统里多出来的取消、应该有的覆盖写一遍。幂等、不依赖内存状态，
/// 因此 App 重启、进程被杀、漏掉某个触发点都不影响最终正确性。
///
/// 触发源：任务表/实例表任一变动(300ms 防抖)、启动、回前台。
/// 提醒通知的自动消退档位(§9)每次 sync 时读设置：改档位后调一次 [sync] 即收敛。
class ReminderSync with WidgetsBindingObserver {
  ReminderSync(this._db, this._readSettings);

  final AppDatabase _db;
  final Future<Settings> Function() _readSettings;

  final _subs = <StreamSubscription<void>>[];
  Timer? _debounce;
  bool _running = false;
  bool _again = false;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    _subs.add(_db.watchAllTasks().listen((_) => _kick()));
    _subs.add(_db.watchAllInstances().listen((_) => _kick()));
    WidgetsBinding.instance.addObserver(this);
    sync();
  }

  /// 停掉订阅与生命周期观察（provider dispose / 测试用）
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _debounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _started = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 强制停止/清理数据后系统会丢弃已注册闹钟：回前台(含冷启动后首次 resume)
    // 重算一次补齐
    if (state == AppLifecycleState.resumed) sync();
  }

  void _kick() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), sync);
  }

  Future<void> sync() async {
    if (_running) {
      _again = true;
      return; // 本次结束后补跑一轮，避免期间的变动沉底
    }
    _running = true;
    try {
      final now = DateTime.now();
      final plan = planReminders(
        instances: await _db.upcomingRemindInstances(now),
        tasks: await _db.ddlReminderTasks(now),
        now: now,
      );
      final timeoutMs = (await _readSettings()).reminderTimeoutMs;
      final want = {for (final r in plan) r.id};
      for (final id in await AppNotifier.instance.pendingIds()) {
        if (!isPersistentReminderId(id) || want.contains(id)) continue;
        await AppNotifier.instance.cancel(id);
      }
      for (final r in plan) {
        await AppNotifier.instance.schedule(
          id: r.id,
          at: r.at,
          title: r.title,
          body: r.body,
          timeoutAfterMs: timeoutMs,
        );
      }
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        sync();
      }
    }
  }
}
