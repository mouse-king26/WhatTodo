import 'package:drift/drift.dart';

import 'database.dart';

/// 首启播种的默认日程（DESIGN §2.2：吃饭/睡觉与普通日程同表同待遇，
/// 可自由修改删除）。描述含时间语义，实例由 LLM 生成。
const defaultSchedules = [
  (
    title: '午饭',
    description: '每天 12:00-13:00 吃午饭',
    remindBeforeStartMin: 10,
  ),
  (
    title: '晚饭',
    description: '每天 18:00-19:00 吃晚饭',
    remindBeforeStartMin: 10,
  ),
  (title: '睡觉', description: '每天 23:00 睡觉', remindBeforeStartMin: 10),
];

/// 库里还没有任何日程定义时播种。已有数据（含用户删空后剩下的软删除行）
/// 就不再播种，避免删光了又长回来。
Future<void> seedDefaultSchedules(AppDatabase db) async {
  if (await db.countSchedules() > 0) return;
  for (final s in defaultSchedules) {
    await db.insertSchedule(
      SchedulesCompanion.insert(
        id: newId(),
        title: s.title,
        description: s.description,
        remindBeforeStartMin: Value(s.remindBeforeStartMin),
      ),
    );
  }
}
