import '../../core/db/database.dart' show GeneratedInstance, ScheduleDef;
import '../../core/llm/llm_client.dart';
import '../llm_note.dart';
import '../prompt_text.dart';
import '../prompts.dart';
import '../schedule_title.dart';

/// 一个定义的一次生成结果：名字（定义级） + 窗口内实例
class DefGeneration {
  const DefGeneration({
    required this.scheduleId,
    required this.title,
    required this.ended,
    required this.instances,
  });
  final String scheduleId;

  /// 模型从描述提炼的短名；空白时由 [scheduleTitleOf] 兜底
  final String title;
  final bool ended;
  final List<GeneratedInstance> instances;
}

/// 生成窗口：[from, to] 都是整天(含两端)。
/// applyGeneration 删该定义 >= from 的旧实例再插入，所以 from 同时是
/// "全量替换"和"补缺追加"的分界，不需要额外标志
class GenWindow {
  const GenWindow({required this.from, required this.to});
  final DateTime from;
  final DateTime to;
}

DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

String fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 窗口规划(纯函数，可单测)：给每个需要生成的定义算出窗口。
/// - 从没生成过(generatedUntil=null)或窗口已整个过期 → 全量 [today, today+cacheDays-1]
/// - 窗口只差尾巴(跨天/加大缓存天数) → 补 [generatedUntil+1, target]
/// - 已覆盖到 target → 不出现在返回里(无事可做)
Map<String, GenWindow> planWindows(
    Iterable<ScheduleDef> defs, DateTime today, int cacheDays) {
  final target = dayStart(today).add(Duration(days: cacheDays - 1));
  final out = <String, GenWindow>{};
  for (final d in defs) {
    final until = d.generatedUntil == null ? null : dayStart(d.generatedUntil!);
    if (until == null || until.isBefore(dayStart(today))) {
      out[d.id] = GenWindow(from: dayStart(today), to: target);
    } else if (until.isBefore(target)) {
      out[d.id] = GenWindow(from: until.add(const Duration(days: 1)), to: target);
    }
  }
  return out;
}

/// 实例生成 prompt(纯函数；正文模板在 assets/prompts/instance.md)
String instanceGenPrompt({
  required DateTime now,
  required List<ScheduleDef> defs,
  required Map<String, GenWindow> plan,
  String? customPrompt,
}) {
  final rows = StringBuffer();
  for (final d in defs) {
    final window = plan[d.id];
    if (window == null) continue;
    rows.writeln('${d.id} | ${d.description} | ${d.remindBeforeStartMin} '
        '| 生成 ${fmtDate(window.from)} 至 ${fmtDate(window.to)}（含）之间的全部实例');
  }
  return fillPrompt(Prompts.instance, {
    'today': '${fmtDate(now)} 星期${weekdayCn(now.weekday)}',
    'defs': rows.toString(),
    'custom': customPromptBlock(customPrompt),
  });
}

/// LLM 从定义生成窗口内实例 + ended 判定(§5.2)。
/// 返回 null = 模型访问失败(客户端已内部重试过)；返回的 Map 必须恰好
/// 覆盖 plan 的每个 id——模型漏掉任何一个定义都按失败处理，走红横幅重试
Future<Map<String, DefGeneration>?> generateInstances({
  required LlmClient client,
  required List<ScheduleDef> defs,
  required Map<String, GenWindow> plan,
  String? customPrompt,
}) async {
  final json = await client.chatJson([
    {'role': 'system', 'content': '你是日程解析助手，只输出 JSON。'},
    {
      'role': 'user',
      'content': instanceGenPrompt(
          now: DateTime.now(), defs: defs, plan: plan, customPrompt: customPrompt),
    },
  ]);
  if (json == null) return null;
  final results = json['results'];
  if (results is! List) return null;

  final out = <String, DefGeneration>{};
  for (final e in results) {
    if (e is! Map) {
      logLlmFixed('实例生成.结果项', e, '丢弃(不是对象)');
      continue;
    }
    final id = e['id'];
    if (id is! String || !plan.containsKey(id)) {
      logLlmFixed('实例生成.id', id, '丢弃该条(不在本次定义里)');
      continue;
    }
    final window = plan[id]!;
    final hiExcl = window.to.add(const Duration(days: 1));
    final insts = <GeneratedInstance>[];
    final rawList = e['instances'];
    if (rawList is List) {
      for (final r in rawList) {
        if (r is! Map) continue;
        final start =
            r['start'] is String ? DateTime.tryParse(r['start'] as String) : null;
        if (start == null) {
          logLlmFixed('实例生成.实例', r, '丢弃(缺开始时间)');
          continue;
        }
        if (start.isBefore(window.from) || !start.isBefore(hiExcl)) {
          logLlmFixed('实例生成.实例.start', start, '丢弃(不在生成窗口内)');
          continue;
        }
        final end = r['end'] is String ? DateTime.tryParse(r['end'] as String) : null;
        if (end != null && !end.isAfter(start)) {
          logLlmFixed('实例生成.实例.end', end, '丢弃 end(不晚于 start $start)');
        }
        insts.add(GeneratedInstance(
          start: start,
          // 模型写反结束时间时只保留开始时间
          end: end != null && end.isAfter(start) ? end : null,
        ));
      }
    }
    final def = defs.where((d) => d.id == id).firstOrNull;
    out[id] = DefGeneration(
      scheduleId: id,
      title: scheduleTitleOf(
        def?.description ?? '',
        e['title'] is String ? e['title'] as String : null,
      ),
      ended: e['ended'] == true,
      instances: insts,
    );
  }
  if (out.length != plan.length) {
    logLlmFixed('实例生成.覆盖',
        '覆盖 ${out.length}/${plan.length} 条定义', '漏定义 → 整次当失败(红横幅重试)');
    return null;
  }
  return out;
}
