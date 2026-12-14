import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/db/database.dart';

/// 数据导出（VACUUM INTO 快照）与 v3→v4 迁移（复盘下线，保数据）
void main() {
  late Directory dir;
  String file(String name) =>
      '${dir.path}${Platform.pathSeparator}$name.sqlite';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('whattodo_export');
  });
  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('快照导出：不关库可导，快照数据完整且没有 daily_checkins', () async {
    final path = file('a');
    final snap = file('a_snap');
    final db = AppDatabase(NativeDatabase(File(path)));
    final id = await db.createTask(
      title: '写周报',
      tier: Tier.project,
      intensity: Intensity.high,
      estimateMinutes: 90,
    );
    await db.exportSnapshot(snap);
    await db.close();

    final re = AppDatabase(NativeDatabase(File(snap)));
    final task = await re.taskById(id);
    expect(task, isNotNull);
    expect(task!.title, '写周报');
    final tables = await re
        .customSelect("select name from sqlite_master where type = 'table'")
        .get();
    expect(
      tables.map((r) => r.read<String>('name')),
      isNot(contains('daily_checkins')),
    );
    await re.close();
  });

  test('v3→v4 迁移：只摘 daily_checkins，其余数据原样保留', () async {
    final path = file('v3');
    // 先建 v4 库写入数据
    final db = AppDatabase(NativeDatabase(File(path)));
    final id = await db.createTask(
      title: '交高数作业',
      tier: Tier.task,
      intensity: Intensity.medium,
      estimateMinutes: 45,
    );
    await db.close();

    // 重开时把库降回 v3 形态（加回打卡表、user_version=3），
    // drift 检测到旧版本即走 v3→v4 迁移
    final v3 = AppDatabase(
      NativeDatabase(
        File(path),
        setup: (raw) {
          raw.execute(
            'create table if not exists daily_checkins '
            '(id text primary key, day text not null, mood integer not null)',
          );
          raw.execute(
            "insert or ignore into daily_checkins "
            "values ('current', '2025-01-01', 1)",
          );
          raw.execute('pragma user_version = 3');
        },
      ),
    );
    expect(await v3.taskById(id), isNotNull);
    final left = await v3
        .customSelect(
          "select name from sqlite_master "
          "where type = 'table' and name = 'daily_checkins'",
        )
        .get();
    expect(left, isEmpty);
    await v3.close();
  });
}
