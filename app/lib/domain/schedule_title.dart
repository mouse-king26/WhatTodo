/// 日程名称的兜底与清洗：名字属于定义，由 LLM 从描述提炼，但模型可能不给、
/// 给空白、给一整段或带换行的东西。所有写入点（生成、表单、分享）都过这里，
/// 保证展示层拿到的一定是一行短文案。
String scheduleTitleOf(String description, String? raw) {
  final given = (raw ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final title =
      given.isEmpty ? description.trim().split('\n').first.trim() : given;
  if (title.isEmpty) return '未命名日程';
  return title.length <= 20 ? title : title.substring(0, 20);
}
