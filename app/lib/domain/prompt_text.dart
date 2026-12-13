import '../core/db/database.dart' show Task;

// 各 LLM prompt 共用的文本片段。完整 prompt 由 domain/prompts.dart 里的 md 模板
// 与本文件的动态块拼成——改模板不会动代码，改动态块会动所有引用它的 prompt。

/// 周一→'一' … 周日→'日'
String weekdayCn(int weekday) => switch (weekday) {
      1 => '一', 2 => '二', 3 => '三', 4 => '四', 5 => '五', 6 => '六', _ => '日',
    };

/// 时/分两位补零
String two(int n) => n.toString().padLeft(2, '0');

/// 「当前时间：」行——年月日不补零，时/分补零
String currentTimeLine(DateTime now) =>
    '当前时间：${now.year}-${now.month}-${now.day} '
    '星期${weekdayCn(now.weekday)} ${two(now.hour)}:${two(now.minute)}';

/// 「用户补充说明」块；null/空白时返回空串(占位行会被整行删掉)
String customPromptBlock(String? customPrompt) {
  if (customPrompt == null || customPrompt.trim().isEmpty) return '';
  return '用户补充说明（优先遵循）：\n${customPrompt.trim()}\n';
}

/// 「用户最近的任务」参考表(§5.1 默认值预测)；空列表时返回空串。
/// 条数由调用方按 predictExampleCount 截断(最近在前)；这里再兑总长保护：
/// 超预算从最旧的一条(列表末尾)开始丢，保住最近的
const kExemplarsBudget = 1600;

String exemplarsBlock(List<Task> exemplars, Map<String, int> spentMinutes) {
  if (exemplars.isEmpty) return '';
  final buf = StringBuffer()
    ..writeln('用户最近的任务(预测默认值时参考，提醒设置请仿照最近相似任务)：')
    ..writeln('标题 | 级别 | 强度 | 预估分钟 | 实做分钟 | DDL | DDL提醒');
  var wroteData = false;
  for (final t in exemplars) {
    final row = _exemplarRow(t, spentMinutes);
    // 首条数据一定保留(避免极端长把表清空)，其后超预算就停，保住最近的
    if (wroteData && buf.length + row.length > kExemplarsBudget) break;
    buf.write(row);
    wroteData = true;
  }
  return buf.toString();
}

String _exemplarRow(Task t, Map<String, int> spentMinutes) {
  final spent = spentMinutes[t.id] ?? 0;
  final remind = t.remindAtDdl ? '提前 ${t.ddlRemindLeadMin ?? 30} 分钟' : '关';
  final title =
      t.title.length > 30 ? '${t.title.substring(0, 30)}…' : t.title;
  return '$title | ${t.tier.index} | ${t.intensity.index} | '
      '${t.estimateMinutes ?? '-'} | ${spent > 0 ? spent : '-'} | '
      "${t.ddl == null ? '无' : '有'} | $remind\n";
}
