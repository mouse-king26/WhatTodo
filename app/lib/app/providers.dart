import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import '../core/llm/llm_client.dart';
import 'settings.dart';

export 'settings.dart';
export 'theme.dart' show buildTheme, kDefaultThemeSeed, kThemeSeeds, seedOr;

/// 本地库：全 App 唯一实例
final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// 配好 LLM 才有客户端；未配置 → null（界面红横幅引导去设置页）
final llmClientProvider = Provider<LlmClient?>((ref) {
  final settings = ref.watch(settingsProvider).asData?.value;
  final config = settings?.llmConfig;
  if (config == null || !config.isConfigured) return null;
  return LlmClient(config);
});
