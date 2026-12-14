import 'dart:convert';

import '../../core/db/database.dart'
    show GeneratedInstance, Intensity, ShareKind, Task, Tier;
import '../../core/llm/llm_client.dart';
import '../instance/instance_generator.dart' show dayStart, fmtDate;
import '../llm_note.dart';
import '../prompt_text.dart';
import '../prompts.dart';
import '../schedule_title.dart';

/// 模型给的实例必须落在实例窗口内(与提示词规则一致)：窗口外的丢掉，
/// 否则这些实例会被直接写进库、在日程页看到不该存在的日子
ShareParseResult _clampScheduleWindow(
    ShareParseResult r, DateTime from, DateTime toIncl) {
  final s = r.schedule;
  if (s == null || s.instances.isEmpty) return r;
  final hi = toIncl.add(const Duration(days: 1));
  final kept = [
    for (final i in s.instances)
      if (!i.start.isBefore(from) && i.start.isBefore(hi)) i,
  ];
  if (kept.length == s.instances.length) return r;
  for (final i in s.instances) {
    if (kept.contains(i)) continue;
    logLlmFixed('分享.日程实例', '${i.start}', '丢弃(不在实例窗口内)');
  }
  return ShareParseResult(
    kind: r.kind,
    task: r.task,
    schedule: ShareScheduleDraft(
      title: s.title,
      description: s.description,
      ended: s.ended,
      instances: kept,
    ),
    error: r.error,
    warning: r.warning,
  );
}

/// 任务分支的结构化内容(与 §5.1 的解析+预测同一套字段)
class ShareTaskDraft {
  const ShareTaskDraft({
    required this.description,
    required this.title,
    required this.tier,
    required this.intensity,
    this.ddl,
    this.estimateMinutes,
    this.remindAtDdl = true,
    this.ddlRemindLeadMin = 30,
  });

  final String description;
  final String title;
  final Tier tier;
  final Intensity intensity;
  final DateTime? ddl;
  final int? estimateMinutes;
  final bool remindAtDdl;
  final int? ddlRemindLeadMin;

  Map<String, Object?> toJson() => {
        'description': description,
        'title': title,
        'tier': tier.index,
        'intensity': intensity.index,
        'ddl': ddl?.toIso8601String(),
        'estimateMinutes': estimateMinutes,
        'remindAtDdl': remindAtDdl,
        'ddlRemindLeadMin': ddlRemindLeadMin,
      };

  static ShareTaskDraft? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final description = raw['description'];
    final title = raw['title'];
    if (description is! String || title is! String) return null;
    final rawTier = raw['tier'];
    final tierIdx = rawTier is int ? rawTier.clamp(0, 2) : 1;
    if (rawTier is! int || rawTier != tierIdx) {
      logLlmFixed('分享.tier', rawTier, '按 $tierIdx');
    }
    final rawIntensity = raw['intensity'];
    final intensityIdx =
        rawIntensity is int ? rawIntensity.clamp(0, 2) : 1;
    if (rawIntensity is! int || rawIntensity != intensityIdx) {
      logLlmFixed('分享.intensity', rawIntensity, '按 $intensityIdx');
    }
    final rawDdl = raw['ddl'];
    final ddl = rawDdl is String ? DateTime.tryParse(rawDdl) : null;
    if (rawDdl is String && ddl == null) {
      logLlmFixed('分享.ddl', rawDdl, '丢弃(解析不出时间)');
    }
    final rawEstimate = raw['estimateMinutes'];
    final estimate =
        rawEstimate is int && rawEstimate > 0 ? rawEstimate : null;
    if (rawEstimate != null && estimate == null) {
      logLlmFixed('分享.estimateMinutes', rawEstimate, '丢弃(非正整数)');
    }
    final rawRemind = raw['remindAtDdl'];
    if (rawRemind != null && rawRemind is! bool) {
      logLlmFixed('分享.remindAtDdl', rawRemind, '默认 true');
    }
    final rawLead = raw['ddlRemindLeadMin'];
    if (rawLead is! int || rawLead <= 0) {
      if (rawLead != null) logLlmFixed('分享.ddlRemindLeadMin', rawLead, '按 30');
    }
    return ShareTaskDraft(
      description: description,
      title: title,
      tier: Tier.values[tierIdx],
      intensity: Intensity.values[intensityIdx],
      ddl: ddl,
      estimateMinutes: estimate,
      remindAtDdl: rawRemind is bool ? rawRemind : true,
      // 提前量原样收下：表单渲染前会归到最近的档位(nearestDdlRemindLead)
      ddlRemindLeadMin: rawLead is int && rawLead > 0 ? rawLead : 30,
    );
  }
}

/// 日程分支：描述 + 窗口内直接生成好的实例(§5.3 一次调用产出，确认不再调 LLM)
class ShareScheduleDraft {
  const ShareScheduleDraft({
    required this.title,
    required this.description,
    required this.ended,
    required this.instances,
  });

  /// 日程短名（模型从描述提炼）；空白时由 scheduleTitleOf 兜底
  final String title;
  final String description;
  final bool ended;
  final List<GeneratedInstance> instances;

  Map<String, Object?> toJson() => {
        'title': title,
        'description': description,
        'ended': ended,
        'instances': [
          for (final i in instances)
            {
              'start': i.start.toIso8601String(),
              'end': i.end?.toIso8601String(),
            },
        ],
      };

  static ShareScheduleDraft? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final description = raw['description'];
    if (description is! String) return null;
    final list = <GeneratedInstance>[];
    final rows = raw['instances'];
    if (rows is List) {
      for (final r in rows) {
        if (r is! Map) continue;
        final start =
            r['start'] is String ? DateTime.tryParse(r['start'] as String) : null;
        if (start == null) {
          logLlmFixed('分享.日程实例', r, '丢弃(缺开始时间)');
          continue;
        }
        // 结束早于开始 = 模型写反了：保留实例、丢掉这个 end
        final rawEnd =
            r['end'] is String ? DateTime.tryParse(r['end'] as String) : null;
        final end = rawEnd != null && rawEnd.isAfter(start) ? rawEnd : null;
        if (rawEnd != null && end == null) {
          logLlmFixed('分享.日程实例.end', rawEnd, '丢弃 end(不晚于 start $start)');
        }
        list.add(GeneratedInstance(start: start, end: end));
      }
    }
    return ShareScheduleDraft(
      title: scheduleTitleOf(
        description,
        raw['title'] is String ? raw['title'] as String : null,
      ),
      description: description,
      ended: raw['ended'] == true,
      instances: list,
    );
  }
}

/// 分享解析结果。error = 内容不能照原样落库(表单禁用确认)；
/// warning = 展示但不阻断。模型访问失败用 null 表达(调用方走红横幅重试)
class ShareParseResult {
  const ShareParseResult({
    required this.kind,
    this.task,
    this.schedule,
    this.error,
    this.warning,
  });

  final ShareKind kind;
  final ShareTaskDraft? task;
  final ShareScheduleDraft? schedule;
  final String? error;
  final String? warning;

  Map<String, Object?> toJson() => {
        'kind': kind.name,
        'task': task?.toJson(),
        'schedule': schedule?.toJson(),
        'error': error,
        'warning': warning,
      };

  /// 缓存在 pending_shares.parsed 里的 JSON → 结果；坏了返回 null
  static ShareParseResult? decode(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return null;
    }
    return fromJson(decoded);
  }

  static ShareParseResult? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kindName = raw['kind'];
    ShareKind? kind;
    for (final k in ShareKind.values) {
      if (k.name == kindName) kind = k;
    }
    if (kind == null) return null;
    final task = ShareTaskDraft.fromJson(raw['task']);
    final schedule = ShareScheduleDraft.fromJson(raw['schedule']);
    // kind 与内容自相矛盾时按内容纠正，免得表单拿到半份数据
    if (kind == ShareKind.task && task == null) {
      logLlmFixed('分享.kind', 'task 但没有 task 内容',
          schedule == null ? '丢弃' : '改判 unknown(按内容纠正)');
      return schedule == null
          ? null
          : ShareParseResult(
              kind: ShareKind.unknown,
              schedule: schedule,
              error: raw['error'] as String?,
            );
    }
    if (kind == ShareKind.schedule && schedule == null) {
      logLlmFixed('分享.kind', 'schedule 但没有 schedule 内容',
          task == null ? '丢弃' : '改判 unknown(按内容纠正)');
      return task == null
          ? null
          : ShareParseResult(
              kind: ShareKind.unknown,
              task: task,
              error: raw['error'] as String?,
            );
    }
    final error = raw['error'] is String &&
            (raw['error'] as String).trim().isNotEmpty
        ? (raw['error'] as String).trim()
        : null;
    var warning = raw['warning'] is String &&
            (raw['warning'] as String).trim().isNotEmpty
        ? (raw['warning'] as String).trim()
        : null;
    // 模型常把同一句话说两遍(一句进 error 一句进 warning)：error 已经拦住确认了，
    // 重复的 warning 只会在表单上多出一行同义提示
    if (error != null && warning != null && _sameSaying(error, warning)) {
      warning = null;
    }
    return ShareParseResult(
      kind: kind,
      task: task,
      schedule: schedule,
      error: error,
      warning: warning,
    );
  }

  /// 两句提示是不是同一件事：抹平空白与标点后相等或互相包含
  static bool _sameSaying(String a, String b) {
    String norm(String s) =>
        s.replaceAll(RegExp(r'''[\s，。、,.；;：:!！?？“”‘’"'·…—-]'''), '').toLowerCase();
    final x = norm(a);
    final y = norm(b);
    if (x.isEmpty || y.isEmpty) return false;
    return x == y || x.contains(y) || y.contains(x);
  }
}

/// 分享内容(文字 + 图片 data URL) → kind + 可落库内容，一次调用(§5.3)。
/// 返回 null = 模型访问失败(调用方红横幅重试)
Future<ShareParseResult?> parseShare({
  required LlmClient client,
  required String text,
  required DateTime now,
  required int cacheDays,
  List<String> imageDataUrls = const [],
  List<Task> exemplars = const [],
  Map<String, int> spentMinutes = const {},
  String? customPrompt,
}) async {
  final windowEnd =
      dayStart(now).add(Duration(days: cacheDays <= 0 ? 29 : cacheDays - 1));
  final head = StringBuffer()
    ..writeln(currentTimeLine(now))
    ..writeln('实例生成窗口：${fmtDate(now)} 至 ${fmtDate(windowEnd)}（含两端）');
  final custom = customPromptBlock(customPrompt);
  if (custom.isNotEmpty) head.writeln('\n$custom');
  final exemplarsText = exemplarsBlock(exemplars, spentMinutes);
  if (exemplarsText.isNotEmpty) head.writeln('\n$exemplarsText');
  head
    ..writeln('\n下面是用户从其他应用分享进来的内容(图片见附件)：')
    ..writeln(text.trim().isEmpty ? '(只有图片)' : text.trim())
    ..writeln();
  final prompt = head.toString() + Prompts.share;

  // 图片随同一条用户消息发送(全部一起)，模型不支持视觉时这次调用会失败
  final Object content = imageDataUrls.isEmpty
      ? prompt
      : <Map<String, Object?>>[
          {'type': 'text', 'text': prompt},
          for (final url in imageDataUrls)
            {
              'type': 'image_url',
              'image_url': {'url': url},
            },
        ];
  final json = await client.chatJson([
    {'role': 'system', 'content': '你是任务与日程解析助手，只输出 JSON。'},
    {'role': 'user', 'content': content},
  ]);
  if (json == null) return null;
  final res = ShareParseResult.fromJson(json);
  if (res != null) return _clampScheduleWindow(res, dayStart(now), windowEnd);

  // 模型给了内容但格式跑偏：按原文兜底成 unknown，表单里用户自己改
  final kind = json['kind'];
  if (kind is String) {
    logLlmFixed('分享.输出', json, '格式跑偏 → 兜底 unknown');
    return const ShareParseResult(kind: ShareKind.unknown);
  }
  logLlmFixed('分享.输出', json, '缺 kind → 当解析失败');
  return null;
}
