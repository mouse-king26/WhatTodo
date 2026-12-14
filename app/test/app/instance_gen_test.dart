// 实例生成的「待办」判据一律从库里派生（generatedUntil == null），
// 失败的定义不被别处的成功抹掉；退避只挡定时检查，横幅手动重试随时可点
import 'dart:async';

import 'package:app/app/instance_gen.dart';
import 'package:app/app/providers.dart';
import 'package:app/core/db/database.dart';
import 'package:app/core/llm/llm_client.dart';
import 'package:app/domain/instance/instance_generator.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 给 [id] 出结果；prompt 里出现 [failOn] 那个 id 时返回 null(模拟访问失败)。
/// 调用次数记在 [calls] 里(退避测试用)
class _FakeClient extends LlmClient {
  _FakeClient(this.id, {this.failOn})
      : super(LlmConfig(baseUrl: 'x', apiKey: 'y', model: 'z'));

  final String id;
  final String? failOn;
  int calls = 0;

  @override
  Future<Map<String, Object?>?> chatJson(
    List<Map<String, Object?>> messages,
  ) async {
    calls++;
    final prompt = messages.map((m) => m['content'].toString()).join();
    if (failOn != null && prompt.contains(failOn!)) return null;
    final d = DateTime.now().add(const Duration(days: 2));
    String two(int n) => n.toString().padLeft(2, '0');
    final day = '${d.year}-${two(d.month)}-${two(d.day)}';
    return {
      'results': [
        {
          'id': id,
          'title': '新描述',
          'ended': false,
          'instances': [
            {'start': '${day}T12:00', 'end': null},
          ],
        },
      ],
    };
  }
}

ProviderContainer _container(AppDatabase db, LlmClient? client) {
  final c = ProviderContainer(overrides: [
    dbProvider.overrideWith((ref) => db),
    llmClientProvider.overrideWith((ref) => client),
  ]);
  addTearDown(c.dispose);
  return c;
}

/// 待办判定（与 pendingGenProvider 同一个纯函数；那条 provider 依赖库的
/// watch 流，而 flutter_test 里 drift 的流不会发射，所以测函数本身）
Future<bool> _pending(AppDatabase db) async =>
    planHasWork(await db.allSchedules(), 30, DateTime.now());

Future<ScheduleDef> _def(AppDatabase db, String id) async =>
    (await db.allSchedules()).firstWhere((s) => s.id == id);

void main() {
  test('未配置 LLM 编辑日程：置空 generatedUntil，重试时全量重建', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // 旧状态：描述已编辑为新描述、但 generatedUntil/实例还是旧的
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch1', title: '旧名字', description: '新描述'));
    final today = dayStart(DateTime.now());
    final target = today.add(const Duration(days: 29));
    await db.applyGeneration(
      'sch1',
      today,
      target,
      ended: false,
      rows: [
        GeneratedInstance(
            start: today.add(const Duration(days: 1, hours: 12)), end: null),
      ],
    );

    // 1) 未配置 LLM：regenerateDef 失败且置空 generatedUntil
    final c1 = _container(db, null);
    final ok = await c1.read(instanceGenProvider.notifier).regenerateDef('sch1');
    expect(ok, isFalse);
    expect((await _def(db, 'sch1')).generatedUntil, isNull,
        reason: '未配置 LLM 也要置空，否则重试会被 planWindows 判定无事可做');
    expect(c1.read(instanceGenProvider).attempted, isTrue,
        reason: '试过了，横幅才允许弹出');
    expect(await _pending(db), isTrue, reason: '还挂着没生成 → 待办为真');

    // 2) 配好 LLM 点横幅重试(ensure)：全量重建，旧实例被替换
    final c2 = _container(db, _FakeClient('sch1'));
    await c2.read(instanceGenProvider.notifier).ensure();

    final def = await _def(db, 'sch1');
    expect(def.generatedUntil, isNotNull);
    final insts = await db.watchInstancesOf('sch1').first;
    expect(insts.length, 1, reason: '旧描述实例应被窗口内全量替换');
    expect(def.title, '旧名字', reason: '生成轮次不改定义名字（用户可能手改过）');
    expect(await _pending(db), isFalse, reason: '生成完了 → 待办消失');
  });

  test('一条定义失败、另一条成功：待办不被别处的成功抹掉', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch1', title: '午饭', description: '午饭'));
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch2', title: '晚饭', description: '晚饭'));

    final c = _container(db, _FakeClient('sch2', failOn: 'sch1'));
    // sch1 生成失败
    expect(await c.read(instanceGenProvider.notifier).regenerateDef('sch1'),
        isFalse);
    // 之后 sch2 生成成功——失败标记不能被它抹掉
    expect(await c.read(instanceGenProvider.notifier).regenerateDef('sch2'),
        isTrue);

    expect((await _def(db, 'sch2')).generatedUntil, isNotNull);
    expect((await _def(db, 'sch1')).generatedUntil, isNull);
    expect(await _pending(db), isTrue,
        reason: 'sch1 还挂着：待办从库派生，sch2 的成功抹不掉它');
    expect(c.read(instanceGenProvider).attempted, isTrue);
  });

  test('退避期内的定时检查不打 LLM，退避过后才重试', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch1', title: '午饭', description: '午饭'));

    final client = _FakeClient('sch1');
    final c = _container(db, client);

    await c.read(instanceGenProvider.notifier).ensureIfDue();
    expect(client.calls, 1, reason: '冷启动首次(无退避)应真的生成');
    expect((await _def(db, 'sch1')).generatedUntil, isNotNull);

    // 把定义打回待生成(模拟失败留下的标记) → 退避期内仍然不打
    await db.updateSchedule(
        const SchedulesCompanion(generatedUntil: Value(null)), 'sch1');
    await c.read(instanceGenProvider.notifier).ensureIfDue();
    expect(client.calls, 1, reason: 'kGenRetryBackoff 内不自动重试');

    // 横幅手动重试不受退避限制
    await c.read(instanceGenProvider.notifier).ensure();
    expect(client.calls, 2);
    expect((await _def(db, 'sch1')).generatedUntil, isNotNull);
  });

  test('regenerateDef 进行中 running=true：保存后的生成途中横幅不误亮', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch1', title: '午饭', description: '午饭'));

    final client = _GateClient();
    final c = _container(db, client);

    final fut = c.read(instanceGenProvider.notifier).regenerateDef('sch1');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // 保存后生成在飞：横幅条件 (!running && attempted && pending) 被压住
    final inFlight = c.read(instanceGenProvider);
    expect(inFlight.running, isTrue, reason: '生成在飞 → 横幅不亮');

    client.completeOk('sch1');
    expect(await fut, isTrue);
    final done = c.read(instanceGenProvider);
    expect(done.running, isFalse);
    expect(done.attempted, isTrue);
  });

  test('两个 regenerateDef 并发：都结束前 running 保持，之后归零', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch1', title: '午饭', description: '午饭'));
    await db.insertSchedule(
        SchedulesCompanion.insert(
        id: 'sch2', title: '晚饭', description: '晚饭'));

    final client = _GateClient();
    final c = _container(db, client);

    final f1 = c.read(instanceGenProvider.notifier).regenerateDef('sch1');
    final f2 = c.read(instanceGenProvider.notifier).regenerateDef('sch2');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.read(instanceGenProvider).running, isTrue);

    client.completeOk('sch1', 'sch2');
    await f1;
    await f2;
    expect(c.read(instanceGenProvider).running, isFalse,
        reason: '计数归零，不会因并发残留 true');
  });

  test('planWindows 窗口规划：首启全量/跨天补尾/已覆盖无事', () {
    final today = DateTime(2026, 11, 20);
    final target = today.add(const Duration(days: 29));

    ScheduleDef def(String id, DateTime? until) => ScheduleDef(
          id: id,
          title: 'x',
          description: 'x',
          remindBeforeStartMin: null,
          ended: false,
          generatedUntil: until,
          createdAt: today,
          deletedAt: null,
        );

    final defs = [
      def('fresh', null), // 从没生成过 → 全量
      def('stale', today.subtract(const Duration(days: 3))), // 窗口整个过期 → 全量
      def('tail', today.add(const Duration(days: 10))), // 只差尾巴 → 补缺
      def('done', target), // 已盖到缓存末端 → 无事
    ];

    final plan = planWindows(defs, today, 30);

    expect(plan.keys, containsAll(['fresh', 'stale', 'tail']));
    expect(plan.containsKey('done'), isFalse);
    expect(plan['fresh']!.from, today);
    expect(plan['fresh']!.to, target);
    expect(plan['stale']!.from, today, reason: '窗口过期按首启全量重做');
    expect(plan['tail']!.from, today.add(const Duration(days: 11)));
    expect(plan['tail']!.to, target);
  });

  test('generateInstances：漏定义按整次失败；窗口外/缺字段的实例被丢', () async {
    final today = DateTime(2026, 11, 20);
    final plan = {
      'a': GenWindow(from: today, to: today.add(const Duration(days: 29))),
      'b': GenWindow(from: today, to: today.add(const Duration(days: 29))),
    };
    final defs = [
      ScheduleDef(
          id: 'a',
          title: 'x',
          description: 'x',
          remindBeforeStartMin: null,
          ended: false,
          generatedUntil: null,
          createdAt: today,
          deletedAt: null),
      ScheduleDef(
          id: 'b',
          title: 'y',
          description: 'y',
          remindBeforeStartMin: null,
          ended: false,
          generatedUntil: null,
          createdAt: today,
          deletedAt: null),
    ];

    final client = _FakeClient('a'); // 只会给 a 出结果
    final res = await generateInstances(client: client, defs: defs, plan: plan);
    expect(res, isNull, reason: '模型漏掉 b → 整次失败走红横幅重试');

    // 窗口外/缺字段的实例在单条结果里被清掉
    final okClient = _LlmEchoClient({
      'results': [
        {
          'id': 'a',
          'ended': false,
          'instances': [
            {'start': '2026-11-21T12:00', 'end': '2026-11-21T13:00'},
            {'start': '2026-12-25T12:00'}, // 超出 30 天
            {'title': '缺开始时间'},
            {'start': '2026-11-23T12:00', 'end': '2026-11-23T11:00'},
          ],
        },
        {'id': 'b', 'ended': true, 'instances': []},
      ],
    });
    final res2 = await generateInstances(client: okClient, defs: defs, plan: plan);
    expect(res2, isNotNull);
    expect(res2!['a']!.instances.map((i) => i.start), [
      DateTime(2026, 11, 21, 12),
      DateTime(2026, 11, 23, 12),
    ]);
    expect(res2['a']!.instances.first.end, DateTime(2026, 11, 21, 13));
    // end 反了的那条：实例保留，end 丢弃
    expect(res2['a']!.instances.last.end, isNull);
    expect(res2['b']!.ended, isTrue, reason: 'b 判定结束');
  });
}

/// 直接回放一段固定 JSON 的假客户端
class _LlmEchoClient extends LlmClient {
  _LlmEchoClient(this.json)
      : super(LlmConfig(baseUrl: 'x', apiKey: 'y', model: 'z'));
  final Map<String, Object?> json;

  @override
  Future<Map<String, Object?>?> chatJson(
    List<Map<String, Object?>> messages,
  ) async =>
      json;
}

/// 卡在门闸上的慢客户端：chatJson 悬住，手动 complete 才返回
/// （测「生成途中」的横幅压住与并发计数）
class _GateClient extends LlmClient {
  _GateClient() : super(LlmConfig(baseUrl: 'x', apiKey: 'y', model: 'z'));
  final _gate = Completer<Map<String, Object?>>();

  /// 放行，给出 [ids] 每条定义一个实例的正常结果
  void completeOk(String id, [String? id2]) {
    final d = DateTime.now().add(const Duration(days: 2));
    String two(int n) => n.toString().padLeft(2, '0');
    final day = '${d.year}-${two(d.month)}-${two(d.day)}';
    _gate.complete({
      'results': [
        for (final i in [id, ?id2])
          {
            'id': i,
            'title': '实例',
            'ended': false,
            'instances': [
              {'start': '${day}T12:00', 'end': null},
            ],
          },
      ],
    });
  }

  @override
  Future<Map<String, Object?>?> chatJson(
    List<Map<String, Object?>> messages,
  ) =>
      _gate.future;
}
