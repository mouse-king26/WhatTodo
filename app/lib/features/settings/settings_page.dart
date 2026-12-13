import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/llm/llm_client.dart';
import '../../core/notification_settings.dart';
import '../../core/notifications/notifier.dart';

/// 提醒通知的自动消退档位（秒；0 = 不消退）。即时生效，不走底部保存条
const kReminderTimeoutSecs = [30, 120, 600, 0];

String reminderTimeoutLabel(int sec) => switch (sec) {
      30 => '30 秒',
      120 => '2 分钟',
      600 => '10 分钟',
      _ => '不消退',
    };

/// 设置页：分组卡片 + 底部固定保存条。主题色点选即时生效，
/// 其余字段点保存落 prefs。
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

  // ---- 通知权限状态（回前台重查）----
  bool? _notifAllowed;

  // ---- 连接检测：成功后按钮变对勾，改了任何连接字段就复原 ----
  bool _checking = false;
  bool _checked = false;
  String? _checkFail;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future(_refreshNotif);
    for (final c in [_baseUrl, _apiKey, _model]) {
      c.addListener(_resetCheck);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从系统通知设置页回来时重查
    if (state == AppLifecycleState.resumed) Future(_refreshNotif);
  }

  Future<void> _refreshNotif() async {
    final ok = await AppNotifier.instance.notificationsAllowed();
    if (mounted) setState(() => _notifAllowed = ok);
  }

  /// 改提醒消退档位：即时写 prefs 并重算已注册的提醒
  Future<void> _setTimeout(int sec) async {
    await ref.read(settingsProvider.notifier).setReminderTimeoutSec(sec);
    await ref.read(reminderSyncProvider).sync();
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
              title: '外观',
              icon: Icons.palette_outlined,
              subtitle: '点色点立即生效',
              children: [
                _SeedPicker(
                  selected:
                      ref.watch(settingsProvider).asData?.value.themeSeed ??
                      kDefaultThemeSeedValue,
                  onPick: (v) =>
                      ref.read(settingsProvider.notifier).setThemeSeed(v),
                ),
              ],
            ),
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
              title: '提醒',
              icon: Icons.notifications_active_outlined,
              children: [
                _notifPermissionRow(context),
                Text(
                  '提醒由系统闹钟触发，App 不在前台也能收到。若收不到，依次检查：\n'
                  '① 系统设置里允许本应用通知；\n'
                  '② 华为/EMUI：应用启动管理改为手动管理（允许自启动、关联启动、后台活动），'
                  '并在最近任务列表里下拉加锁。',
                  style:
                      Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                ),
                Text(
                  '在最近任务里强行划掉应用会取消已注册的闹钟（Android 限制），重新打开 App 会自动补齐。',
                  style:
                      Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                ),
                const Text('通知弹出后自动消退：'),
                SegmentedButton<int>(
                  key: const Key('setting_reminder_timeout'),
                  showSelectedIcon: false,
                  segments: [
                    for (final s in kReminderTimeoutSecs)
                      ButtonSegment(
                        value: s,
                        label: Text(reminderTimeoutLabel(s)),
                      ),
                  ],
                  selected: {
                    ref.watch(settingsProvider).asData?.value.reminderTimeoutSec ?? 30,
                  },
                  onSelectionChanged: (v) => _setTimeout(v.first),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 通知权限状态行：Android 13+ 的 POST_NOTIFICATIONS 不申请就一条提醒都发不出去，
  /// 用户拒过后系统不再弹框，只能从这里跳系统设置开（回来时 didChangeAppLifecycleState 重查）
  Widget _notifPermissionRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = _notifAllowed;
    if (ok == null) return const SizedBox.shrink();
    if (ok) {
      return Row(
        children: [
          Icon(Icons.check_circle_outline, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          const Text('通知已开启'),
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
                '通知未开启：提醒不会弹出',
                style: TextStyle(color: scheme.error),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('open_notification_settings'),
            onPressed: () async {
              await openNotificationSettings();
              await _refreshNotif();
            },
            child: const Text('去系统设置开启'),
          ),
        ),
      ],
    );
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

/// 主题色色板（预设色点）：点了立即换（写 prefs 即重建 Theme，不用保存按钮）
class _SeedPicker extends StatelessWidget {
  const _SeedPicker({required this.selected, required this.onPick});
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final c in kThemeSeeds)
          _SeedDot(
            color: c,
            selected: c.toARGB32() == selected,
            onTap: () => onPick(c.toARGB32()),
          ),
      ],
    );
  }
}

class _SeedDot extends StatelessWidget {
  const _SeedDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkResponse(
      key: Key('theme_seed_${color.toARGB32().toRadixString(16)}'),
      onTap: onTap,
      radius: 24,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.onSurface : Colors.transparent,
            width: 2,
          ),
        ),
        child: selected
            ? Icon(Icons.check, size: 20, color: scheme.onPrimary)
            : null,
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
