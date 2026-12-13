import 'package:flutter/foundation.dart';

/// 模型输出被纠正时的日志(原始值 + 采取的纠正)。
///
/// 只在"确实纠了"的地方打：这类日志用来发现 prompt 没讲清、模型越界的字段，
/// 正常情况下应该一条都不出现。纠偏本身不依赖这里，别写成"靠日志才正确"。
void logLlmFixed(String where, Object? raw, String fix) {
  debugPrint('[llm] $where: 原值=${_show(raw)} → $fix');
}

String _show(Object? raw) {
  final s = raw.toString();
  return s.length > 120 ? '${s.substring(0, 120)}…' : s;
}
