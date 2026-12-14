import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';
import 'package:app/core/db/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('首启播种三条默认日程', () async {
    await seedDefaultSchedules(db);
    final rows = await db.allSchedules();
    expect(rows.length, defaultSchedules.length);
    expect(rows.map((s) => s.description), contains('每天 23:00 睡觉'));
    expect(rows.every((s) => s.deletedAt == null && !s.ended), isTrue);
    expect(rows.every((s) => s.generatedUntil == null), isTrue);
  });

  test('已有日程（含软删除行）时不再播种', () async {
    await seedDefaultSchedules(db);
    await db.insertSchedule(
      SchedulesCompanion.insert(
        id: newId(),
        title: '已删除的日程',
        description: '已删除的日程',
        deletedAt: Value(DateTime.now()),
      ),
    );
    await seedDefaultSchedules(db);
    expect((await db.allSchedules()).length, defaultSchedules.length + 1);
  });
}
