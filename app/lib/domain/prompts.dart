import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// 各 LLM prompt 的静态正文(assets/prompts/*.md)。这里只放"发给模型的话"，
/// 动态数据(当前时间、窗口、补充说明、参考表、待解析内容)由各 prompt 函数拼进来。
///
/// 单一来源：改文案改 md 就行，不需要同步别处的副本。代价是读取要过 asset，
/// 所以 main 里启动时 [load] 一次，之后各 getter 是同步的。
/// 没 load 就取 → 抛 StateError(LLM 相关功能报错，不会白屏)。
class Prompts {
  Prompts._();

  static String? _task;
  static String? _instance;
  static String? _share;

  static String get task => _req(_task, 'task.md');

  static String get instance => _req(_instance, 'instance.md');

  static String get share => _req(_share, 'share.md');

  static Future<void> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    _task = await b.loadString('assets/prompts/task.md');
    _instance = await b.loadString('assets/prompts/instance.md');
    _share = await b.loadString('assets/prompts/share.md');
  }

  static bool get loaded =>
      _task != null && _instance != null && _share != null;

  static String _req(String? value, String name) {
    if (value == null) {
      throw StateError('prompt 未加载：assets/prompts/$name 还没读进来，'
          '启动时缺 Prompts.load()');
    }
    return value;
  }
}

/// 填占位符：`{{key}}` 换成值；值为空时把**整行**删掉(不留空行架子)，
/// 最后把连续空行收成一个
String fillPrompt(String template, Map<String, String> values) {
  var out = template;
  values.forEach((key, value) {
    if (value.trim().isEmpty) {
      out = out.replaceAll(RegExp('^.*\\{\\{$key\\}\\}.*\\n', multiLine: true), '');
    } else {
      out = out.replaceAll('{{$key}}', value.trimRight());
    }
  });
  out = out.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return out;
}
