import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

const _uuid = Uuid();

String newId() => _uuid.v4();

@DriftDatabase(
  tables: [
    Tasks,
    Schedules,
    ScheduleInstances,
    Settlements,
    ActiveStates,
    PendingShares,
    DailyCheckins,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  /// 开发期数据弃保：升级即清库重建（ARCH §13）。
  /// 连库里的未知表一起 drop：v1 遗留的 task_events / timer_states 不在
  /// 本版本的表定义里，drift 的重建不会碰它们
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      final rows = await customSelect(
        "select name from sqlite_master "
        "where type = 'table' and name not like 'sqlite_%'",
      ).get();
      for (final row in rows) {
        await customStatement(
          'drop table if exists "${row.read<String>('name')}"',
        );
      }
      await m.createAll();
    },
  );

  // ---------------- 日程定义 ----------------

  Future<int> countSchedules() async {
    final count = countAll();
    final row = await (selectOnly(schedules)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> insertSchedule(SchedulesCompanion row) =>
      into(schedules).insert(row);

  Future<List<ScheduleDef>> allSchedules() => select(schedules).get();
}

LazyDatabase _open() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    return NativeDatabase.createInBackground(
      File(p.join(dir.path, 'whattodo.sqlite')),
    );
  });
}
