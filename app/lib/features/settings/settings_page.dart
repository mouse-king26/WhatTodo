import 'dart:io';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../app/ui_kit.dart';
import '../../core/llm/llm_client.dart';

/// 设置页：分组卡片 + 底部固定保存条。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  late final _baseUrl = TextEditingController(
    text:
        ref.read(settingsProvider).asData?.value.llmBaseUrl ??
        SettingsNotifier.defaultBaseUrl,
  );
  late final _apiKey = TextEditingController(
    text:
        ref.read(settingsProvider).asData?.value.llmApiKey ??
        SettingsNotifier.defaultApiKey,
  );
  late final _model = TextEditingController(
    text:
        ref.read(settingsProvider).asData?.value.llmModel ??
        SettingsNotifier.defaultModel,
  );
  late final _parsePrompt = TextEditingController(
    text: ref.read(settingsProvider).asData?.value.parsePrompt ?? '',
  );
  late final _instanceDays = TextEditingController(
    text: (ref.read(settingsProvider).asData?.value.instanceCacheDays ?? 30)
        .toString(),
  );
  late final _examples = TextEditingController(
    text: (ref.read(settingsProvider).asData?.value.predictExampleCount ?? 20)
        .toString(),
  );
  late bool _autoScheduleRemind =
      ref.read(settingsProvider).asData?.value.autoScheduleRemind ?? true;

  // ---- 日历权限状态（回前台重查）----
  CalendarPermissionStatus? _calStatus;

  // ---- 连接检测：成功后按钮变对勾，改了任何连接字段就复原 ----
  bool _checking = false;
  bool _checked = false;
  String? _checkFail;

  // ---- 数据导出：拉起分享面板期间置灰 ----
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future(_refreshCal);
    for (final c in [_baseUrl, _apiKey, _model]) {
      c.addListener(_resetCheck);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从系统设置页回来时重查（授权/关日历通知都发生在离开之后）
    if (state == AppLifecycleState.resumed) Future(_refreshCal);
  }

  Future<void> _refreshCal() async {
    try {
      final s = await DeviceCalendar.instance.hasPermissions();
      if (mounted) setState(() => _calStatus = s);
    } catch (_) {
      if (mounted) setState(() => _calStatus = null);
    }
  }

  void _resetCheck() {
    if (!_checked && _checkFail == null) return;
    setState(() {
      _checked = false;
      _checkFail = null;
    });
  }

  /// 用输入框当前内容（未保存也要能测）发一次最小请求
  Future<void> _check() async {
    setState(() {
      _checking = true;
      _checked = false;
      _checkFail = null;
    });
    final cfg = LlmConfig(
      baseUrl: _baseUrl.text.trim(),
      apiKey: _apiKey.text.trim(),
      model: _model.text.trim(),
    );
    final ok = await LlmClient(cfg).ping();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checked = ok;
      _checkFail = ok ? null : '连接失败：检查 Base URL / Key / 模型名，再确认手机能上网';
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [_baseUrl, _apiKey, _model]) {
      c.removeListener(_resetCheck);
    }
    _baseUrl.dispose();
    _apiKey.dispose();
    _model.dispose();
    _parsePrompt.dispose();
    _instanceDays.dispose();
    _examples.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setLlm(
      baseUrl: _baseUrl.text,
      apiKey: _apiKey.text,
      model: _model.text,
    );
    await notifier.setParsePrompt(_parsePrompt.text);
    final days = int.tryParse(_instanceDays.text.trim());
    if (days != null && days >= 7 && days <= 90) {
      await notifier.setInstanceCacheDays(days);
    }
    final examples = int.tryParse(_examples.text.trim());
    if (examples != null && examples >= 0 && examples <= 50) {
      await notifier.setPredictExampleCount(examples);
    }
    await notifier.setAutoScheduleRemind(_autoScheduleRemind);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已保存')));
      Navigator.of(context).pop();
    }
  }

  /// 导出数据库快照（VACUUM INTO 一致性快照，不关库）到临时目录，
  /// 经系统分享面板存到文件或发给自己。只导 SQLite：
  /// 设置与 API Key 在 shared_prefs，不进备份
  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final dir = await getTemporaryDirectory();
      final path = p.join(
        dir.path,
        'whattodo-${DateFormat('yyyyMMdd').format(DateTime.now())}.sqlite',
      );
      final f = File(path);
      if (await f.exists()) await f.delete();
      await ref.read(dbProvider).exportSnapshot(path);
      await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('导出失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      bottomNavigationBar: _SaveBar(onPressed: _save),
      body: UnfocusOnTap(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: kPagePadding,
          children: [
            _group(
              context,
              title: 'AI 服务',
              icon: Icons.cloud_outlined,
              subtitle: '任意 OpenAI 兼容服务（GLM / DeepSeek / OpenAI），截图解析需要支持视觉的模型',
              children: [
                TextField(
                  controller: _baseUrl,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    hintText: SettingsNotifier.defaultBaseUrl,
                  ),
                ),
                TextField(
                  controller: _apiKey,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'API Key'),
                ),
                TextField(
                  controller: _model,
                  decoration: const InputDecoration(
                    labelText: '模型',
                    hintText: SettingsNotifier.defaultModel,
                  ),
                ),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      key: const Key('btn_check_llm'),
                      onPressed: (_checking || _checked) ? null : _check,
                      icon: _checking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _checked
                                  ? Icons.check_circle
                                  : Icons.wifi_tethering,
                            ),
                      label: Text(
                        _checked
                            ? '连接正常'
                            : _checking
                            ? '检测中…'
                            : '检测连接',
                      ),
                    ),
                  ],
                ),
                if (_checkFail != null)
                  Text(
                    _checkFail!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
            _group(
              context,
              title: '解析',
              icon: Icons.auto_fix_high_outlined,
              children: [
                TextField(
                  controller: _parsePrompt,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: '自定义解析提示词',
                    hintText: '如：校历第 1 周从 9 月 1 日开始，描述里的"第 N 周"按此换算',
                  ),
                ),
                TextField(
                  controller: _instanceDays,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '日程实例缓存天数',
                    hintText: '日程实例预生成的天数窗口，7-90',
                  ),
                ),
                TextField(
                  controller: _examples,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '范例任务条数',
                    hintText: '解析预测参考的最近任务条数，0-50，默认 20',
                  ),
                ),
                SwitchListTile(
                  key: const Key('setting_auto_schedule_remind'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('分享的日程默认提醒'),
                  subtitle: const Text('分享进来的日程默认带提醒，可在表单里改'),
                  value: _autoScheduleRemind,
                  onChanged: (v) => setState(() => _autoScheduleRemind = v),
                ),
              ],
            ),
            _group(
              context,
              title: '日历',
              icon: Icons.calendar_month_outlined,
              children: [
                _calPermissionRow(context),
                Text(
                  '日程与任务 DDL 会镜像到系统日历的独立分组「WhatTodo」，'
                  '提醒由系统日历到点弹出，App 不自己发通知。\n'
                  '收不到提醒时依次检查：系统日历 App 的通知权限、'
                  'WhatTodo 分组未被隐藏。',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(height: 1.5),
                ),
              ],
            ),
            _group(
              context,
              title: '数据',
              icon: Icons.storage,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('btn_export_db'),
                  onPressed: _exporting ? null : _export,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_upload_outlined),
                  label: Text(_exporting ? '导出中…' : '导出数据备份'),
                ),
                Text(
                  '把数据库导成带日期的快照文件，经系统分享面板保存到文件'
                  '或发送给自己。不含设置与 API Key。',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(height: 1.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 日历权限状态行：镜像与提醒的总开关（拒绝 = 两者都不工作）。
  /// 还能弹框时先弹系统框；已拒过只能跳系统设置，回来重查
  Widget _calPermissionRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = _calStatus;
    if (s == null) return const SizedBox.shrink();
    if (s == CalendarPermissionStatus.granted) {
      return Row(
        children: [
          Icon(Icons.check_circle_outline, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          const Text('日历已授权（镜像与提醒开启）'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '日历未授权：日程不镜像、提醒不会响',
                style: TextStyle(color: scheme.error),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('open_calendar_settings'),
            onPressed: _openCalendarSettings,
            child: const Text('去开启'),
          ),
        ),
      ],
    );
  }

  /// 未弹过系统框先请求（还能弹）；已拒过跳系统设置。
  /// 授权成功后立刻收敛一轮镜像
  Future<void> _openCalendarSettings() async {
    try {
      if (_calStatus == CalendarPermissionStatus.notDetermined) {
        await DeviceCalendar.instance.requestPermissions();
      } else {
        await DeviceCalendar.instance.openAppSettings();
      }
    } catch (_) {}
    await _refreshCal();
    if (_calStatus == CalendarPermissionStatus.granted) {
      await ref.read(calendarMirrorSyncProvider).sync();
    }
  }

  /// 一组设置：标题 + 圆角卡片，卡片内字段按固定间距排列
  Widget _group(
    BuildContext context, {
    required String title,
    IconData? icon,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: kGapSection),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: title, icon: icon, subtitle: subtitle),
          const SizedBox(height: 10),
          SurfaceCard(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: kGapField),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 底部固定保存条：设置页很长，保存键不能埋在滚动内容中间
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            height: 46,
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('btn_save_settings'),
              onPressed: onPressed,
              icon: const Icon(Icons.save_outlined, size: 20),
              label: const Text('保存'),
            ),
          ),
        ),
      ),
    );
  }
}
