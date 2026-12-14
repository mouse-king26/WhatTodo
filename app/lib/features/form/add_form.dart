import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/instance_gen.dart';
import '../../app/parse_entry.dart';
import '../../app/providers.dart';
import '../../app/theme.dart' show kDdlSoonColor;
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../../domain/instance/instance_generator.dart';

/// 表单顶部的种类：新建时可切，编辑时由条目种类决定
enum AddKind { task, schedule }

/// 打开添加/编辑表单（底部弹层，ARCH §11）：任务与日程共用，顶部胶囊
/// 切换不丢描述。分享快捷表单在 M6 接入。
Future<void> showAddForm(
  BuildContext context,
  WidgetRef ref, {
  Task? existingTask,
  ScheduleDef? existingSchedule,
  AddKind initialKind = AddKind.task,
  bool restore = false,
}) {
  // 必须在打开前取：bottom sheet 内部 MediaQuery 被 removePadding(removeTop: true)，
  // 里面读到的 padding.top 是 0，拿不到状态栏高度
  final topInset = MediaQuery.paddingOf(context).top;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final insets = MediaQuery.viewInsetsOf(ctx).bottom;
      // 键盘弹起时表单会往上长：把可用高度扣掉键盘与顶部安全区，
      // 否则整块表单被顶出屏幕
      final maxH = MediaQuery.sizeOf(ctx).height - insets - topInset - 12;
      return Padding(
        padding: EdgeInsets.only(bottom: insets),
        // 内容比余下空间高时在框内滚动
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: UnfocusOnTap(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: _AddForm(
                existingTask: existingTask,
                existingSchedule: existingSchedule,
                initialKind: initialKind,
                restore: restore,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _AddForm extends ConsumerStatefulWidget {
  const _AddForm({
    this.existingTask,
    this.existingSchedule,
    this.initialKind = AddKind.task,
    this.restore = false,
  });

  final Task? existingTask;

  final ScheduleDef? existingSchedule;

  /// 新建时顶部胶囊的初始段（日程列表的 + 锁定日程段）
  final AddKind initialKind;

  /// 已删除条目的编辑表单：保存键变「恢复」
  final bool restore;

  @override
  ConsumerState<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends ConsumerState<_AddForm> {
  bool get _editing =>
      widget.existingTask != null || widget.existingSchedule != null;

  late AddKind _kind = widget.existingTask != null
      ? AddKind.task
      : widget.existingSchedule != null
          ? AddKind.schedule
          : widget.initialKind;

  /// 描述两段共用：顶部胶囊切换任务/日程时内容不丢
  late final _desc = TextEditingController(
    text: widget.existingTask?.description ??
        widget.existingSchedule?.description ??
        '',
  );
  late final _title = TextEditingController(
    text: widget.existingTask?.title ?? '',
  );
  late final _estimate = TextEditingController(
    text: widget.existingTask?.estimateMinutes?.toString() ?? '',
  );
  late Tier _tier = widget.existingTask?.tier ?? Tier.task;
  late Intensity _intensity =
      widget.existingTask?.intensity ?? Intensity.medium;
  late DateTime? _ddl = widget.existingTask?.ddl;

  /// 新建未解析时按本地基线默认开（ARCH §5.1：提醒默认开、提前 30 分钟）
  late bool _remind = widget.existingTask?.remindAtDdl ?? true;
  late int _lead =
      nearestDdlRemindLead(widget.existingTask?.ddlRemindLeadMin);

  /// 用户改过的字段重解析时保留（§5.1），只更新没动过的解析产物
  bool _titleDirty = false;
  bool _tierDirty = false;
  bool _intensityDirty = false;
  bool _estimateDirty = false;
  bool _ddlDirty = false;
  bool _remindDirty = false;

  /// 解析状态：_parseFailed = 模型访问失败（红横幅，点击重试）；
  /// error/warning = 内容问题，表单内提示
  bool _parsing = false;
  bool _parseFailed = false;

  /// 横幅原因：没配 AI 服务（只能去设置）还是配了但访问不通（可重试）
  bool _notConfigured = false;
  String? _error;
  String? _warning;

  // ---- 日程段 ----
  late int? _sRemind =
      nearestScheduleRemind(widget.existingSchedule?.remindBeforeStartMin) ??
          10;
  bool _previewing = false;
  bool _previewFailed = false;
  DefGeneration? _preview;

  /// 实例列表自己的滚动条：与表单整体滚动互不干扰
  final _instScroll = ScrollController();

  @override
  void dispose() {
    _desc.dispose();
    _title.dispose();
    _estimate.dispose();
    _instScroll.dispose();
    super.dispose();
  }

  /// 描述变了：error/warning 针对旧描述，清掉（刷新是唯一重解析入口）；
  /// 顺带 setState，让保存键的可用态跟着输入走
  void _onDescChanged(String _) {
    setState(() {
      _error = null;
      _warning = null;
    });
  }

  Future<void> _refreshParse() async {
    final desc = _desc.text.trim();
    if (desc.isEmpty || _parsing) return;
    setState(() {
      _parsing = true;
      _parseFailed = false;
      _notConfigured = false;
      _error = null;
      _warning = null;
    });
    final s = await ref.read(settingsProvider.future);
    final client = ref.read(llmClientProvider);
    // 没配 AI 服务：不解析也不拿本地基线垫底（用户要求：设了再自动填），
    // 只给一条导去设置页的横幅
    if (client == null) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _parseFailed = true;
        _notConfigured = true;
      });
      return;
    }
    final res = await parseTaskForForm(
      db: ref.read(dbProvider),
      client: client,
      parsePrompt: s.parsePrompt,
      exampleCount: s.predictExampleCount,
      description: desc,
    );
    if (!mounted) return;
    if (res == null) {
      // 访问失败：横幅重试，不拿本地基线填任何字段（用户拍板：失败就不填）
      setState(() {
        _parsing = false;
        _parseFailed = true;
        _notConfigured = false;
      });
      return;
    }
    setState(() {
      _parsing = false;
      _parseFailed = false;
      _notConfigured = false;
      _error = res.error;
      _warning = res.warning;
      if (!_titleDirty) _title.text = res.title;
      if (!_tierDirty) _tier = res.tier;
      if (!_intensityDirty) _intensity = res.intensity;
      if (!_estimateDirty) {
        _estimate.text = res.estimateMinutes?.toString() ?? '';
      }
      if (!_ddlDirty) _ddl = res.ddl;
      if (!_remindDirty) {
        _remind = res.remindAtDdl;
        _lead = nearestDdlRemindLead(res.ddlRemindLeadMin);
      }
    });
  }

  Future<void> _pickDdl() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _ddl ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _ddl ?? DateTime(now.year, now.month, now.day, 23, 59),
      ),
    );
    if (time == null) return;
    setState(() {
      _ddlDirty = true;
      _ddl = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _error != null) return;
    final desc = _desc.text.trim();
    // 琐事不存时长（表也不该有）：级别切到琐事时预估字段已隐藏
    final estimate =
        _tier == Tier.chore ? null : int.tryParse(_estimate.text.trim());
    // 没有 DDL 就不存提醒：提醒的开与提前量只对 DDL 有意义（M2 闹钟直接读）
    final hasDdl = _ddl != null;
    final remind = hasDdl && _remind;
    final lead = remind ? _lead : null;
    final db = ref.read(dbProvider);
    final existing = widget.existingTask;
    if (existing == null) {
      await db.createTask(
        title: title,
        tier: _tier,
        intensity: _intensity,
        description: desc.isEmpty ? null : desc,
        estimateMinutes: estimate,
        ddl: _ddl,
        remindAtDdl: remind,
        ddlRemindLeadMin: lead,
      );
    } else {
      await db.updateTask(
        existing.id,
        title: title,
        tier: _tier,
        intensity: _intensity,
        description: desc.isEmpty ? null : desc,
        estimateMinutes: estimate,
        ddl: _ddl,
        remindAtDdl: remind,
        ddlRemindLeadMin: lead,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  // ---------------- 日程段 ----------------

  Future<void> _refreshPreview() async {
    final desc = _desc.text.trim();
    if (desc.isEmpty || _previewing) return;
    setState(() {
      _previewing = true;
      _previewFailed = false;
    });
    final res = await ref
        .read(instanceGenProvider.notifier)
        .previewDraft(desc, _sRemind);
    if (!mounted) return;
    setState(() {
      _previewing = false;
      _preview = res;
      _previewFailed = res == null;
    });
  }

  Future<void> _saveSchedule() async {
    final desc = _desc.text.trim();
    if (desc.isEmpty) return;
    final db = ref.read(dbProvider);
    final gen = ref.read(instanceGenProvider.notifier);
    final id = widget.existingSchedule?.id ?? newId();
    final entry = SchedulesCompanion.insert(
      id: id,
      description: desc,
      remindBeforeStartMin: Value(_sRemind),
    );
    if (widget.existingSchedule == null) {
      await db.insertSchedule(entry);
    } else {
      await db.updateSchedule(entry, id);
      // 恢复模式的编辑：编辑内容与恢复一次完成
      if (widget.restore) await db.restoreSchedule(id);
    }
    if (mounted) Navigator.of(context).pop();
    // 实例生成放后台：失败置红横幅，主页可重试
    await gen.regenerateDef(id);
  }

  int _cacheDays() =>
      ref.read(settingsProvider).asData?.value.instanceCacheDays ?? 30;

  /// 实例列表最高高度：超过就在这块内自己滚(带滚动条)，不把表单项顶长
  static const double _instanceListMaxHeight = 220;

  /// 已加载的日程实例：本次刷新预览出的草稿优先；没有预览(编辑已有日程但没刷新)
  /// 时退回库里已生成好的实例
  Widget _instanceSection() {
    final preview = _preview;
    final rows = <({DateTime start, DateTime? end, String title})>[];
    final String header;
    if (preview != null) {
      rows.addAll([
        for (final i in preview.instances)
          (start: i.start, end: i.end, title: i.title),
      ]);
      header = preview.ended && rows.isEmpty
          ? '未来 ${_cacheDays()} 天没有实例，AI 认为这个日程已结束'
          : '未来将生成 ${rows.length} 个实例：';
    } else {
      final id = widget.existingSchedule!.id;
      final loaded = ref.watch(scheduleInstancesProvider(id)).asData?.value;
      rows.addAll([
        for (final i in loaded ?? const <ScheduleInstance>[])
          (start: i.start, end: i.end, title: i.title),
      ]);
      header = rows.isEmpty ? '还没有实例，点右上角解析生成' : '已有 ${rows.length} 个实例：';
    }
    final style = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(header,
              key: const Key('schedule_instance_count'), style: style),
        ),
        if (rows.isNotEmpty)
          ConstrainedBox(
            constraints:
                const BoxConstraints(maxHeight: _instanceListMaxHeight),
            child: Scrollbar(
              controller: _instScroll,
              thumbVisibility: true,
              child: ListView.separated(
                key: const Key('schedule_instance_list'),
                controller: _instScroll,
                shrinkWrap: true,
                padding: const EdgeInsets.only(top: 4, right: 10),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = rows[i];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 0, 6),
                    child: Text(
                      '${fmtInstanceStart(r.start)}'
                      '${r.end != null ? '-${DateFormat('HH:mm').format(r.end!)}' : ''} ${r.title}',
                      style: style,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部胶囊：新建时可在任务/日程间切，切换不丢描述；编辑时种类由条目定
          if (!_editing) ...[
            SegmentedButton<AddKind>(
              key: const Key('form_kind'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: AddKind.task,
                  icon: Icon(Icons.check_circle_outline),
                  label: Text('任务'),
                ),
                ButtonSegment(
                  value: AddKind.schedule,
                  icon: Icon(Icons.event),
                  label: Text('日程'),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                // 切段后旧段的失败横幅不再有意义
                _parseFailed = false;
                _previewFailed = false;
              }),
            ),
            const SizedBox(height: 12),
          ],
          if (_kind == AddKind.task) ..._taskFields(),
          if (_kind == AddKind.schedule) ..._scheduleFields(),
        ],
      ),
    );
  }

  List<Widget> _taskFields() {
    return [
      TextField(
            key: const Key('form_desc'),
            controller: _desc,
            autofocus: !_editing,
            maxLines: 3,
            onChanged: _onDescChanged,
            decoration: InputDecoration(
              labelText: '描述',
              hintText: '用一句话描述这个任务，点右侧按钮让 AI 解析',
              suffixIcon: IconButton(
                key: const Key('form_refresh'),
                tooltip: 'AI 解析',
                onPressed: _parsing ? null : _refreshParse,
                icon: _parsing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
              ),
            ),
          ),
          if (_parseFailed)
            Padding(
              key: const Key('form_llm_banner'),
              padding: const EdgeInsets.only(top: 8),
              child: _LlmBanner(
                onRetry: _refreshParse,
                showRetry: !_notConfigured,
                label: _notConfigured
                    ? '没有配置 AI 服务，右上角「去设置」填写'
                    : '模型访问失败，解析不可用',
              ),
            ),
          if (_error != null)
            Padding(
              key: const Key('form_err'),
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_warning != null)
            Padding(
              key: const Key('form_warning'),
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: kDdlSoonColor,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _warning!,
                      style: const TextStyle(color: kDdlSoonColor),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('form_title'),
            controller: _title,
            onChanged: (_) => setState(() => _titleDirty = true),
            decoration: const InputDecoration(
              labelText: '标题',
              hintText: '要做什么？',
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<Tier>(
            showSelectedIcon: false,
            segments: [
              for (final t in Tier.values)
                ButtonSegment(
                  value: t,
                  label: Text(tierLabel(t), key: Key('tier_${t.name}')),
                ),
            ],
            selected: {_tier},
            onSelectionChanged: (s) => setState(() {
              _tierDirty = true;
              _tier = s.first;
            }),
          ),
          const SizedBox(height: 12),
          SegmentedButton<Intensity>(
            showSelectedIcon: false,
            segments: [
              for (final i in Intensity.values)
                ButtonSegment(
                  value: i,
                  icon: Icon(intensityIcon(i), size: 16),
                  label: Text(
                    intensityLabel(i),
                    key: Key('intensity_${i.name}'),
                  ),
                ),
            ],
            selected: {_intensity},
            onSelectionChanged: (s) => setState(() {
              _intensityDirty = true;
              _intensity = s.first;
            }),
          ),
          const SizedBox(height: 16),
          if (_tier != Tier.chore)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('form_estimate'),
                    controller: _estimate,
                    onChanged: (_) => _estimateDirty = true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _tier == Tier.project ? '建议投入块(分钟)' : '预计耗时(分钟)',
                      hintText: '可不填',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('form_ddl'),
                    onPressed: _pickDdl,
                    icon: const Icon(Icons.event),
                    label: Text(
                      _ddl == null
                          ? '设置 DDL'
                          : DateFormat('M/d HH:mm').format(_ddl!),
                    ),
                  ),
                ),
              ],
            )
          else
            OutlinedButton.icon(
              key: const Key('form_ddl'),
              onPressed: _pickDdl,
              icon: const Icon(Icons.event),
              label: Text(
                _ddl == null
                    ? '设置 DDL'
                    : DateFormat('M/d HH:mm').format(_ddl!),
              ),
            ),
          if (_ddl != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    key: const Key('form_remind'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('DDL 提醒'),
                    value: _remind,
                    onChanged: (v) => setState(() {
                      _remindDirty = true;
                      _remind = v;
                    }),
                  ),
                ),
                IconButton(
                  key: const Key('form_ddl_clear'),
                  tooltip: '清除 DDL',
                  onPressed: () => setState(() {
                    _ddlDirty = true;
                    _ddl = null;
                  }),
                  icon: const Icon(Icons.event_busy_outlined),
                ),
              ],
            ),
            if (_remind)
              DropdownButtonFormField<int>(
                key: const Key('form_remind_lead'),
                initialValue: _lead,
                decoration: const InputDecoration(labelText: '提前多久提醒'),
                items: [
                  for (final m in kDdlRemindLeads)
                    DropdownMenuItem(
                      value: m,
                      child: Text(ddlRemindLeadLabel(m)),
                    ),
                ],
                onChanged: (v) {
                  setState(() {
                    _remindDirty = true;
                    if (v != null) _lead = v;
                  });
                },
              ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('form_save'),
            onPressed:
                _error != null || _title.text.trim().isEmpty ? null : _save,
            child: Text(_editing ? '保存' : '新建任务'),
          ),
    ];
  }

  List<Widget> _scheduleFields() {
    return [
      TextField(
        key: const Key('schedule_desc'),
        controller: _desc,
        onChanged: _onDescChanged,
        autofocus: widget.existingSchedule == null,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: '描述',
          hintText: '时间写在描述里，如：每周一三五 19:00-20:30 健身',
          suffixIcon: IconButton(
            key: const Key('schedule_refresh'),
            tooltip: '解析并预览',
            onPressed: _previewing ? null : _refreshPreview,
            icon: _previewing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
          ),
        ),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int?>(
        key: const Key('schedule_remind'),
        initialValue: _sRemind,
        decoration: const InputDecoration(labelText: '提醒'),
        items: [
          const DropdownMenuItem(value: null, child: Text('不提醒')),
          // 0 = 到开始时刻才提醒：数据层本来就是「开始时 - N 分钟」，0 成立
          const DropdownMenuItem(value: 0, child: Text('开始时')),
          for (final m in kScheduleRemindLeads)
            if (m != 0) DropdownMenuItem(value: m, child: Text('提前 $m 分钟')),
        ],
        onChanged: (v) => setState(() {
          _sRemind = v;
        }),
      ),
      if (_previewFailed)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _LlmBanner(
            key: const Key('schedule_llm_banner'),
            onRetry: _refreshPreview,
            label: '模型访问失败，无法预览',
          ),
        ),
      if (_preview != null || widget.existingSchedule != null) ...[
        const SizedBox(height: 12),
        _instanceSection(),
      ],
      const SizedBox(height: 20),
      FilledButton(
        key: const Key('schedule_save'),
        onPressed: _desc.text.trim().isEmpty ? null : _saveSchedule,
        child: Text(widget.restore
            ? '恢复'
            : widget.existingSchedule == null
                ? '添加日程'
                : '保存'),
      ),
    ];
  }
}

/// 模型访问失败横幅（仅这类问题用横幅；内容错误 error/warning 在表单内提示）
class _LlmBanner extends StatelessWidget {
  const _LlmBanner({
    super.key,
    required this.label,
    required this.onRetry,
    this.showRetry = true,
  });

  final String label;
  final VoidCallback onRetry;

  /// 没配 AI 服务时重试没意义，只给「去设置」
  final bool showRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
          if (showRetry)
            TextButton(
              onPressed: onRetry,
              child: const Text('重试', style: TextStyle(color: Colors.white)),
            ),
          TextButton(
            onPressed: () => context.push('/settings'),
            child: const Text('去设置', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
