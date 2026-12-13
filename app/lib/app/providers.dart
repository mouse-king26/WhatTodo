import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import '../core/llm/llm_client.dart';
import '../core/notifications/reminder_sync.dart';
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

/// 提醒全量重算（§9）：read 一次即启动（订阅库变动 + 生命周期观察）。
/// 设置页改提醒消退档位后调 sync() 收敛已注册的提醒
final reminderSyncProvider = Provider<ReminderSync>((ref) {
  final sync = ReminderSync(
    ref.watch(dbProvider),
    () => ref.read(settingsProvider.future),
  );
  sync.start();
  ref.onDispose(sync.dispose);
  return sync;
});
