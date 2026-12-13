import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/llm/llm_client.dart';
import '../domain/entities/enums.dart';
import 'theme.dart' show kDefaultThemeSeedValue;

/// 用户设置（键值，shared_preferences，随软件更新保留）。
/// 键名与默认值见 ARCHITECTURE §4。
class Settings {
  const Settings({
    required this.llmBaseUrl,
    required this.llmApiKey,
    required this.llmModel,
    this.parsePrompt = '',
    this.instanceCacheDays = 30,
    this.predictExampleCount = 20,
    this.autoScheduleRemind = true,
    this.energyLevel = EnergyLevel.normal,
    this.themeSeed = kDefaultThemeSeedValue,
    this.calendarId,
    this.reminderTimeoutSec = 30,
  });

  /// OpenAI 兼容服务配置
  final String llmBaseUrl;
  final String llmApiKey;
  final String llmModel;

  /// 自定义解析提示词，注入所有解析与实例生成调用
  final String parsePrompt;

  /// 日程实例缓存窗口天数
  final int instanceCacheDays;

  /// 解析预测时 prompt 附带的最近任务条数
  final int predictExampleCount;

  /// 分享进来的日程默认带提醒与否
  final bool autoScheduleRemind;

  /// 上次能量档选择
  final EnergyLevel energyLevel;

  /// 主题种子色
  final int themeSeed;

  /// 本 App 在系统日历创建的独立分组 id（首启创建后写入）
  final String? calendarId;

  /// 提醒通知弹出后自动消退的秒数；0 = 不消退（§9 渠道 timeoutAfter）
  final int reminderTimeoutSec;

  /// [reminderTimeoutSec] 的注册用形态：null = 不消退
  int? get reminderTimeoutMs =>
      reminderTimeoutSec <= 0 ? null : reminderTimeoutSec * 1000;

  LlmConfig get llmConfig =>
      LlmConfig(baseUrl: llmBaseUrl, apiKey: llmApiKey, model: llmModel);

  Settings copyWith({
    String? llmBaseUrl,
    String? llmApiKey,
    String? llmModel,
    String? parsePrompt,
    int? instanceCacheDays,
    int? predictExampleCount,
    bool? autoScheduleRemind,
    EnergyLevel? energyLevel,
    int? themeSeed,
    String? calendarId,
    int? reminderTimeoutSec,
  }) => Settings(
    llmBaseUrl: llmBaseUrl ?? this.llmBaseUrl,
    llmApiKey: llmApiKey ?? this.llmApiKey,
    llmModel: llmModel ?? this.llmModel,
    parsePrompt: parsePrompt ?? this.parsePrompt,
    instanceCacheDays: instanceCacheDays ?? this.instanceCacheDays,
    predictExampleCount: predictExampleCount ?? this.predictExampleCount,
    autoScheduleRemind: autoScheduleRemind ?? this.autoScheduleRemind,
    energyLevel: energyLevel ?? this.energyLevel,
    themeSeed: themeSeed ?? this.themeSeed,
    calendarId: calendarId ?? this.calendarId,
    reminderTimeoutSec: reminderTimeoutSec ?? this.reminderTimeoutSec,
  );
}

class SettingsNotifier extends AsyncNotifier<Settings> {
  static const _kBaseUrl = 'llmBaseUrl';
  static const _kApiKey = 'llmApiKey';
  static const _kModel = 'llmModel';
  static const _kParsePrompt = 'parsePrompt';
  static const _kInstanceDays = 'instanceCacheDays';
  static const _kPredictExamples = 'predictExampleCount';
  static const _kAutoScheduleRemind = 'autoScheduleRemind';
  static const _kEnergyLevel = 'energyLevel';
  static const _kThemeSeed = 'themeSeed';
  static const _kCalendarId = 'calendarId';
  static const _kReminderTimeoutSec = 'reminderTimeoutSec';

  /// DeepSeek 默认配置；用户可在设置页改成任意 OpenAI 兼容服务
  static const defaultBaseUrl = 'https://api.deepseek.com';
  static const defaultModel = 'deepseek-flash';

  /// API Key 不入库、不硬编码：自测包以 --dart-define=LLM_API_KEY 注入；
  /// 未注入时为空字符串，界面引导去设置页填
  static const defaultApiKey = String.fromEnvironment('LLM_API_KEY');

  @override
  Future<Settings> build() async {
    final p = await SharedPreferences.getInstance();
    return Settings(
      llmBaseUrl: p.getString(_kBaseUrl) ?? defaultBaseUrl,
      // 存过空串（用户在设置页清空）时也算未配置，不回退默认值
      llmApiKey: p.getString(_kApiKey) ?? defaultApiKey,
      llmModel: p.getString(_kModel) ?? defaultModel,
      parsePrompt: p.getString(_kParsePrompt) ?? '',
      instanceCacheDays: p.getInt(_kInstanceDays) ?? 30,
      predictExampleCount: p.getInt(_kPredictExamples) ?? 20,
      autoScheduleRemind: p.getBool(_kAutoScheduleRemind) ?? true,
      energyLevel: switch (p.getInt(_kEnergyLevel)) {
        0 => EnergyLevel.full,
        2 => EnergyLevel.low,
        _ => EnergyLevel.normal,
      },
      themeSeed: p.getInt(_kThemeSeed) ?? kDefaultThemeSeedValue,
      calendarId: p.getString(_kCalendarId),
      reminderTimeoutSec: p.getInt(_kReminderTimeoutSec) ?? 30,
    );
  }

  Future<void> _write(Future<void> Function(SharedPreferences p) fn) async {
    final p = await SharedPreferences.getInstance();
    await fn(p);
    // 写完 prefs 后重建状态：冷启动（loading）时 requireValue 会抛，
    // 重新 build 会从 prefs 读到刚写的值
    ref.invalidateSelf();
    await future;
  }

  Future<void> setLlm({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) => _write((p) async {
    await p.setString(_kBaseUrl, baseUrl.trim());
    await p.setString(_kApiKey, apiKey.trim());
    await p.setString(_kModel, model.trim());
  });

  Future<void> setParsePrompt(String v) =>
      _write((p) => p.setString(_kParsePrompt, v));

  Future<void> setInstanceCacheDays(int v) =>
      _write((p) => p.setInt(_kInstanceDays, v));

  Future<void> setPredictExampleCount(int v) =>
      _write((p) => p.setInt(_kPredictExamples, v));

  Future<void> setAutoScheduleRemind(bool v) =>
      _write((p) => p.setBool(_kAutoScheduleRemind, v));

  Future<void> setEnergyLevel(EnergyLevel v) =>
      _write((p) => p.setInt(_kEnergyLevel, v.index));

  Future<void> setThemeSeed(int v) => _write((p) => p.setInt(_kThemeSeed, v));

  Future<void> setCalendarId(String v) =>
      _write((p) => p.setString(_kCalendarId, v));

  Future<void> setReminderTimeoutSec(int v) =>
      _write((p) => p.setInt(_kReminderTimeoutSec, v));
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);
