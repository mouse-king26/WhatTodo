import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/calendar/mirror_sync.dart';
import '../core/db/database.dart';
import '../core/llm/llm_client.dart';
import 'settings.dart';

export 'settings.dart';
export 'theme.dart' show buildTheme, energySeed;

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

/// 日历镜像（§8）：read 一次即启动（订阅库变动 + 生命周期观察），
/// 设置页授权后调 sync() 立刻收敛一轮
final calendarMirrorSyncProvider = Provider<CalendarMirrorSync>((ref) {
  final sync = CalendarMirrorSync(
    ref.watch(dbProvider),
    () => ref.read(settingsProvider.future),
    (id) => ref.read(settingsProvider.notifier).setCalendarId(id),
  );
  sync.start();
  ref.onDispose(sync.dispose);
  return sync;
});
