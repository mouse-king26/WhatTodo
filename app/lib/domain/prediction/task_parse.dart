import '../../core/db/database.dart' show Intensity, Task, Tier;
import '../../core/llm/llm_client.dart';
import '../llm_note.dart';
import '../prompt_text.dart';
import '../prompts.dart';

/// 任务解析结果（§5.1 描述→结构化 + 默认值预测，一次调用）。
/// error = 内容有错（如重复语义）：表单内展示并禁用确认，不是横幅；
/// 模型访问失败用 null 表达（调用方走红横幅重试）
class TaskParseResult {
  const TaskParseResult({
    required this.title,
    required this.tier,
    required this.intensity,
    this.ddl,
    this.estimateMinutes,
    this.remindAtDdl = true,
    this.ddlRemindLeadMin = 30,
    this.error,
    this.warning,
  });
  final String title;
  final Tier tier;
  final Intensity intensity;
  final DateTime? ddl;
  final int? estimateMinutes;
  final bool remindAtDdl;
  final int? ddlRemindLeadMin;
  final String? error;
  final String? warning;
}

/// 描述 → 结构化 + 默认值预测，一次调用完成（§5.1）。
/// exemplars = 最近任务（条数由设置 predictExampleCount 决定，调用方已截断），
/// spentMinutes = 结算流聚合的有效分钟；返回 null = 模型访问失败
Future<TaskParseResult?> parseTaskDescription({
  required LlmClient client,
  required String description,
  required DateTime now,
  List<Task> exemplars = const [],
  Map<String, int> spentMinutes = const {},
  String? customPrompt,
}) async {
  final head = StringBuffer()..writeln(currentTimeLine(now));
  final custom = customPromptBlock(customPrompt);
  if (custom.isNotEmpty) head.writeln('\n$custom');
  final exemplarsText = exemplarsBlock(exemplars, spentMinutes);
  if (exemplarsText.isNotEmpty) head.writeln('\n$exemplarsText');
  head.writeln();
  final prompt = head.toString() +
      fillPrompt(Prompts.task, {'description': description});

  final json = await client.chatJson([
    {'role': 'system', 'content': '你是任务解析助手，只输出 JSON。'},
    {'role': 'user', 'content': prompt},
  ]);
  if (json == null) return null;
  return taskParseFromJson(json);
}

/// 模型 JSON → 解析结果的容错映射（纯函数，可单测）。
/// title 缺失/空白 = 整次失败（返回 null，调用方红横幅重试）。
TaskParseResult? taskParseFromJson(Map<String, Object?> json) {
  final title = json['title'];
  if (title is! String || title.trim().isEmpty) return null;
  final rawTier = json['tier'];
  final tierIdx = rawTier is int ? rawTier.clamp(0, 2) : 1;
  if (rawTier is! int || rawTier != tierIdx) {
    logLlmFixed('任务解析.tier', rawTier, '按 $tierIdx');
  }
  final rawIntensity = json['intensity'];
  final intensityIdx = rawIntensity is int ? rawIntensity.clamp(0, 2) : 1;
  if (rawIntensity is! int || rawIntensity != intensityIdx) {
    logLlmFixed('任务解析.intensity', rawIntensity, '按 $intensityIdx');
  }
  final ddl = json['ddl'] is String
      ? DateTime.tryParse(json['ddl'] as String)
      : null;
  if (json['ddl'] != null && json['ddl'] is! String) {
    logLlmFixed('任务解析.ddl', json['ddl'], '丢弃(不是字符串)');
  } else if (json['ddl'] is String && ddl == null) {
    logLlmFixed('任务解析.ddl', json['ddl'], '丢弃(解析不出时间)');
  }
  final rawEstimate = json['estimateMinutes'];
  final estimate =
      rawEstimate is int && rawEstimate > 0 ? rawEstimate : null;
  if (rawEstimate != null && estimate == null) {
    logLlmFixed('任务解析.estimateMinutes', rawEstimate, '丢弃(非正整数)');
  }
  final rawRemind = json['remindAtDdl'];
  if (rawRemind != null && rawRemind is! bool) {
    logLlmFixed('任务解析.remindAtDdl', rawRemind, '默认 true');
  }
  final rawLead = json['ddlRemindLeadMin'];
  final lead = rawLead is int && rawLead > 0 ? rawLead : 30;
  if (rawLead != null && (rawLead is! int || rawLead <= 0)) {
    logLlmFixed('任务解析.ddlRemindLeadMin', rawLead, '按 $lead');
  }
  return TaskParseResult(
    title: title.trim(),
    tier: Tier.values[tierIdx],
    intensity: Intensity.values[intensityIdx],
    ddl: ddl,
    estimateMinutes: estimate,
    remindAtDdl: rawRemind is bool ? rawRemind : true,
    ddlRemindLeadMin: lead,
    error: _trimmed(json['error']),
    warning: _trimmed(json['warning']),
  );
}

String? _trimmed(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;
