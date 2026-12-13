import 'dart:async';

import 'package:app/domain/prompts.dart';
import 'package:flutter_test/flutter_test.dart';

/// 全部测试的统一前置：LLM prompt 正文在 assets/prompts/*.md，这里读一次，
/// 之后各 prompt 函数同步取用（与 main() 里的 Prompts.load() 同一个入口）
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await Prompts.load();
  await testMain();
}
