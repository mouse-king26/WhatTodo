import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 系统通知 + 精确闹钟注册(ARCHITECTURE §9)。
///
/// 提醒一律提前交给系统闹钟服务(AlarmManager)，到点由系统唤醒并显示，
/// App 不必活着。提醒统一走高重要性渠道(弹出/响铃/锁屏可见，
/// timeoutAfter 按设置档位自动消退)。
class AppNotifier {
  AppNotifier._();
  static final instance = AppNotifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _tzReady = false;

  /// 提醒渠道(高重要性)：弹出/响铃/锁屏可见。
  /// 构建函数而非常量：schedule 的 timeoutAfter 变体复用同一处渠道字段
  static AndroidNotificationDetails _reminderDetails({int? timeoutAfterMs}) =>
      AndroidNotificationDetails(
        'whattodo',
        '提醒',
        channelDescription: '日程与任务提醒',
        importance: Importance.high,
        priority: Priority.high,
        timeoutAfter: timeoutAfterMs,
      );

  Future<void> init() async {
    if (_ready) return;
    await _ensureTz();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
      ),
    );
    _ready = true;
  }

  /// 通知能不能发出去（Android 13+ 的 POST_NOTIFICATIONS 是运行时权限，
  /// 不申请就一条提醒都发不出来；用户关掉通知、关掉渠道也算 false）。
  /// [request]=true 时系统未决定过就弹授权框；用户拒过后系统不再弹，
  /// 只能走系统设置（设置页「通知权限」行提供入口）。
  Future<bool> notificationsAllowed({bool request = false}) async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true; // 非 Android 平台不参与
    if ((await android.areNotificationsEnabled()) ?? false) return true;
    if (!request) return false;
    return (await android.requestNotificationsPermission()) ?? false;
  }

  /// 取设备真实时区名，跨时区/夏令时由 timezone 库负责。
  /// cancel/pendingIds 不需要时区，故与 init 拆开：后台 isolate 里只调
  /// cancel 系列也能安全工作
  Future<void> _ensureTz() async {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      // 取不到时区名(理论上不该发生)：退回固定偏移，中国无夏令时，不影响正确性
      debugPrint('取本地时区失败，退回固定偏移: $e');
      final off = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(
        tz.Location('local', const [], const [], [
          tz.TimeZone(off, isDst: false, abbreviation: 'local'),
        ]),
      );
    }
    _tzReady = true;
  }

  /// 注册精确闹钟：同 id 重复注册 = 覆盖，不会重复弹。
  /// [timeoutAfterMs] 让通知弹出后自动从通知栏消失(§9 设置档位)
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    int? timeoutAfterMs,
  }) async {
    await _ensureTz();
    if (!at.isAfter(DateTime.now())) return;
    final when = tz.TZDateTime.from(at, tz.local);
    final details = NotificationDetails(
      android: _reminderDetails(timeoutAfterMs: timeoutAfterMs),
    );
    for (final mode in const [
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle, // 未授予精确闹钟权限时降级
    ]) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: mode,
          title: title,
          body: body,
        );
        return;
      } catch (e) {
        debugPrint('注册提醒失败($mode): $e');
      }
    }
  }

  /// cancel/pendingNotificationRequests 不依赖 initialize，单独放行——
  /// 常驻通知按钮的后台 isolate 里会调到这里
  Future<void> cancel(int id) async {
    await _plugin.cancel(id: id);
  }

  /// 系统里已注册的提醒 id(全量重算时清理残留用)
  Future<Set<int>> pendingIds() async {
    final rows = await _plugin.pendingNotificationRequests();
    return {for (final r in rows) r.id};
  }
}
