import '../core/db/database.dart';
import '../core/llm/llm_client.dart';
import '../domain/prediction/task_parse.dart';

// ---- 任务解析(§5.1 描述→结构化，表单调用) ----

/// 表单"刷新解析"入口：null = 模型访问失败(红横幅重试)；
/// 成功则返回解析结果(可能带 error/warning，表单内提示)
Future<TaskParseResult?> parseTaskForForm({
  required AppDatabase db,
  required LlmClient? client,
  required String parsePrompt,
  required String description,
  int exampleCount = 20,
}) async {
  if (client == null) return null;
  final recent = await db.recentTasks(exampleCount);
  final spent = await db.spentMinutesOf([for (final t in recent) t.id]);
  return parseTaskDescription(
    client: client,
    description: description,
    now: DateTime.now(),
    exemplars: recent,
    spentMinutes: spent,
    customPrompt: parsePrompt,
  );
}
