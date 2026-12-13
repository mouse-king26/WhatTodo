import 'package:intl/intl.dart';

import '../db/database.dart';

// 通知 id 号段(每段 2^28 个)：全量重算只清理"持久型"两段内的残留(§9)
const int reminderSegInstance = 0x10000000;
const int reminderSegDdl = 0x20000000;

const int _segMask = 0x0FFFFFFF;

/// 单次重算最多注册的持久提醒条数：Android 对每个应用的精确闹钟有数量上限，
/// 超出会被系统丢弃；只保留最近的一批
const int maxPersistentReminders = 200;

/// 由记录 id 派生稳定通知 id(同一记录的提醒重算时覆盖同一条，不叠加)。
/// uuid 前 7 位十六进制 = 28 bit，正好落进段内；非 uuid 时退回 hashCode
int reminderId(int segment, String recordId) {
  final hex = recordId.replaceAll('-', '');
  final head = hex.length >= 7
      ? int.tryParse(hex.substring(0, 7), radix: 16)
      : null;
  return segment | ((head ?? recordId.hashCode) & _segMask);
}

bool isPersistentReminderId(int id) =>
    (id >= reminderSegInstance && id <= reminderSegInstance + _segMask) ||
    (id >= reminderSegDdl && id <= reminderSegDdl + _segMask);

/// 一条待注册的持久提醒(日程实例开始 / 任务 DDL)
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });
  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// 期望注册的持久提醒集合(纯函数，便于单测)。
/// 已经过了提醒时刻的不注册——系统闹钟只能定未来；错过的那次不补发，
/// 由"打开 App 至少还能看到任务/日程"兜底(ARCHITECTURE §7 原则)。
List<PlannedReminder> planReminders({
  required List<ScheduleInstance> instances,
  required List<Task> tasks,
  required DateTime now,
}) {
  final out = <PlannedReminder>[];

  for (final i in instances) {
    final lead = i.remindBeforeStartMin;
    if (lead == null) continue;
    final at = i.start.subtract(Duration(minutes: lead));
    if (!at.isAfter(now)) continue;
    out.add(PlannedReminder(
      id: reminderId(reminderSegInstance, i.id),
      at: at,
      title: '日程提醒',
      body: '「${i.title}」${_when(i.start, now)}开始',
    ));
  }

  for (final t in tasks) {
    final ddl = t.ddl;
    if (!t.remindAtDdl || ddl == null) continue;
    final at = ddl.subtract(Duration(minutes: t.ddlRemindLeadMin ?? 30));
    if (!at.isAfter(now)) continue;
    out.add(PlannedReminder(
      id: reminderId(reminderSegDdl, t.id),
      at: at,
      title: 'DDL 提醒',
      body: '「${t.title}」${_when(ddl, now)}截止',
    ));
  }

  out.sort((a, b) => a.at.compareTo(b.at));
  return out.length > maxPersistentReminders
      ? out.sublist(0, maxPersistentReminders)
      : out;
}

/// 当天的时刻只显示 HH:mm，跨天带上日期
String _when(DateTime at, DateTime now) {
  final sameDay =
      at.year == now.year && at.month == now.month && at.day == now.day;
  return DateFormat(sameDay ? 'HH:mm' : 'M月d日 HH:mm').format(at);
}
