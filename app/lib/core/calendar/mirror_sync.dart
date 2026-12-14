import 'dart:async';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/widgets.dart';

import '../../app/settings.dart' show Settings;
import '../db/database.dart';
import 'mirror_plan.dart';

/// 系统日历镜像（ARCHITECTURE §8）：本地库为期望集合做全量收敛。
/// 触发即把应该存在的镜像事件（日程实例 + 任务 DDL 点事件）整个算出来，
/// 与 WhatTodo 分组里多余的删掉、缺失的补建；幂等、不做增量记账，
/// 漏掉触发点或进程被杀都不影响最终正确性。
///
/// 镜像事件自带日历提醒（本 App 不自己发通知，§9）：实例继承
/// remindBeforeStartMin，DDL 事件按 remindAtDdl + lead。
///
/// 触发源：任务表/实例表/日程定义表任一变动（500ms 防抖）、启动、回前台。
/// 写回 systemEventId 本身也动实例/任务表 → 会多跑一轮空收敛，收敛即停。
/// 未授权时跳过（镜像与提醒都不工作）；授权后由下一轮触发补齐。
class CalendarMirrorSync with WidgetsBindingObserver {
  CalendarMirrorSync(this._db, this._readSettings, this._saveCalendarId);

  final AppDatabase _db;
  final Future<Settings> Function() _readSettings;
  final Future<void> Function(String id) _saveCalendarId;

  /// 系统日历里独立分组的名字；重装后按名收养旧组，避免重复建组
  static const String mirrorCalendarName = 'WhatTodo';

  /// 分组颜色：品牌薄荷绿
  static const String _mirrorCalendarColor = '#5FB49C';

  /// 事件列取窗口的起点：实例/任务里最早可能出现的时刻，
  /// 换来 stale 事件（本地行已删）也在窗口内能被清掉
  static final DateTime _listFrom = DateTime(2000, 1, 1);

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
    // 定义 title 也是事件内容的一部分：改了名字要重新收敛
    _subs.add(_db.watchAllSchedules().listen((_) => _kick()));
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
    // 授权、隐藏分组、关日历通知都发生在离开 App 之后：回前台收敛一轮
    if (state == AppLifecycleState.resumed) sync();
  }

  void _kick() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), sync);
  }

  Future<void> sync() async {
    if (_running) {
      _again = true; // 本轮结束后补跑，期间变动不沉底
      return;
    }
    _running = true;
    try {
      // 列事件/删事件都要完整访问；只给写入不够用
      final perm = await DeviceCalendar.instance.hasPermissions();
      if (perm != CalendarPermissionStatus.granted) return;
      final calId = await _ensureCalendar();
      if (calId == null) return;
      final settings = await _readSettings();
      final expected = <MirrorEvent>[
        ...instanceMirrorEvents(
          await _db.allInstances(),
          {
            for (final d in await _db.allSchedules()) d.id: d.title,
          },
        ),
        ...taskDdlMirrorEvents(await _db.activeTasksWithDdl()),
      ];
      final actualIds = await _listOurEventIds(calId, expected, settings);
      final plan = planMirror(expected, actualIds);
      for (final id in plan.deletes) {
        try {
          await DeviceCalendar.instance.deleteEvent(instanceId: id);
        } on DeviceCalendarException catch (e) {
          // 事件已被用户在日历侧删掉：正是想要的终态，其余错误留给下轮重试
          if (e.errorCode != DeviceCalendarError.notFound) rethrow;
        }
      }
      final instanceIds = <String, String>{};
      final taskIds = <String, String>{};
      for (final e in plan.creates) {
        try {
          final eventId = await DeviceCalendar.instance.createEvent(
            calendarId: calId,
            title: e.title,
            startDate: e.start,
            endDate: e.end,
            reminders: e.remindLeadMin == null
                ? null
                : [Duration(minutes: e.remindLeadMin!)],
          );
          switch (e.kind) {
            case MirrorEventKind.instance:
              instanceIds[e.rowId] = eventId;
            case MirrorEventKind.taskDdl:
              taskIds[e.rowId] = eventId;
          }
        } catch (err, st) {
          // 单条失败不挡其余：这条留给下轮收敛补
          debugPrint('日历镜像写入失败(${e.title}): $err\n$st');
        }
      }
      await _db.setInstanceSystemEventIds(instanceIds);
      await _db.setTaskSystemEventIds(taskIds);
    } catch (e, st) {
      // 整轮失败（权限中途被收回等）：镜像失败不阻断本地，下轮触发再收敛
      debugPrint('日历镜像同步失败: $e\n$st');
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        sync();
      }
    }
  }

  /// 找到/创建 WhatTodo 分组并返回 id；失败返回 null（下轮再试）。
  /// prefs 里的 id 失效（重装/pm clear/用户删组）时按名收养旧组；
  /// 极端情况用户自建同名日历会被接管，视为可接受
  Future<String?> _ensureCalendar() async {
    final cals = await DeviceCalendar.instance.listCalendars();
    final saved = (await _readSettings()).calendarId;
    if (saved != null && cals.any((c) => c.id == saved)) return saved;
    final mine = cals
        .where((c) => c.name == mirrorCalendarName && !c.readOnly)
        .toList()
      // 优先本地账户（我们建的组都是 ACCOUNT_TYPE_LOCAL）
      ..sort((a, b) => _localRank(a).compareTo(_localRank(b)));
    if (mine.isNotEmpty) {
      final id = mine.first.id;
      await _saveCalendarId(id);
      return id;
    }
    final id = await DeviceCalendar.instance.createCalendar(
      name: mirrorCalendarName,
      colorHex: _mirrorCalendarColor,
    );
    await _saveCalendarId(id);
    return id;
  }

  static int _localRank(Calendar c) => c.accountType == 'local' ? 0 : 1;

  /// 分组内实际事件 id：窗口 [2000, 数据末端+缓冲]，宽下界保证
  /// 本地行已删的 stale 事件也在窗口内能被列出、清掉
  Future<List<String>> _listOurEventIds(
    String calId,
    List<MirrorEvent> expected,
    Settings settings,
  ) async {
    var horizon = DateTime.now().add(
      Duration(days: settings.instanceCacheDays + 30),
    );
    for (final e in expected) {
      if (e.end.isAfter(horizon)) {
        horizon = e.end.add(const Duration(days: 1));
      }
    }
    final events = await DeviceCalendar.instance.listEvents(
      _listFrom,
      horizon,
      calendarIds: [calId],
    );
    // 我们只建一次性事件（instanceId == eventId），按 eventId 对账
    return [for (final e in events) e.eventId];
  }
}
