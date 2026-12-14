import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/instance_gen.dart';
import '../../app/parse_entry.dart';
import '../../app/providers.dart';
import '../../app/theme.dart'
    show kDdlSoonColor, kScheduleSeed, buildTheme, tierColor;
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../../domain/instance/instance_generator.dart';
import '../../domain/schedule_title.dart';
import '../../domain/share/share_parse.dart';
import '../share/share_controller.dart';

/// 表单顶部的种类：新建时可切，编辑时由条目种类决定
enum AddKind { task, schedule }

/// 打开添加/编辑表单（底部弹层，ARCH §11）：任务与日程共用，顶部胶囊
/// 切换不丢描述。带 [share] 时是分享快捷表单（§10）：底部换成
/// 「取消丢弃 / 确认建立」，返回值告诉调用方提示什么。
Future<ShareOutcome?> showAddForm(
  BuildContext context,
  WidgetRef ref, {
  Task? existingTask,
  ScheduleDef? existingSchedule,
  AddKind initialKind = AddKind.task,
  bool restore = false,
  bool lockTier = false,
  ShareRequest? share,
}) {
  // 必须在打开前取：bottom sheet 内部 MediaQuery 被 removePadding(removeTop: true)，
  // 里面读到的 padding.top 是 0，拿不到状态栏高度
  final topInset = MediaQuery.paddingOf(context).top;
  return showModalBottomSheet<ShareOutcome>(
    context: context,
    isScrollControlled: true,
    // 底色由表单自己按主题色画（任务=属性色 / 日程=日程绿）
    backgroundColor: Colors.transparent,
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
                lockTier: lockTier,
                share: share,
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
    this.lockTier = false,
    this.share,
  });

  final Task? existingTask;

  final ScheduleDef? existingSchedule;

  /// 新建时顶部胶囊的初始段（日程列表的 + 锁定日程段）
  final AddKind initialKind;

  /// 已删除条目的编辑表单：保存键变「恢复」
  final bool restore;

  /// 锁住任务性质（Active 页进编辑不给改性质，也不随解析改）
  final bool lockTier;

  /// 分享快捷表单：内容来自分享解析（§10），底部两个选项
  final ShareRequest? share;

  @override
  ConsumerState<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends ConsumerState<_AddForm> {
  bool get _editing =>
      widget.existingTask != null || widget.existingSchedule != null;

  late AddKind _kind = widget.share != null
      ? (widget.share!.parsed?.kind == ShareKind.schedule
          ? AddKind.schedule
          : AddKind.task)
      : widget.existingTask != null
          ? AddKind.task
          : widget.existingSchedule != null
              ? AddKind.schedule
              : widget.initialKind;

  /// 描述两段共用：顶部胶囊切换任务/日程时内容不丢。
  /// 分享时原文先垫进去，等解析结果回来再按脏标记覆盖
  late final _desc = TextEditingController(
    text: widget.share?.rawText ??
        widget.existingTask?.description ??
        widget.existingSchedule?.description ??
        '',
  );
  late final _title = TextEditingController(
    text: widget.existingTask?.title ??
        (widget.share == null ? '' : _headline(widget.share!.rawText)),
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
  bool _descDirty = false;
  bool _kindTouched = false;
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
  /// 分享进来的日程按设置决定默认提醒（autoScheduleRemind：开 = 提前 10 分钟）
  late int? _sRemind = nearestScheduleRemind(
        widget.existingSchedule?.remindBeforeStartMin,
      ) ??
      (widget.share != null && !_autoScheduleRemind ? null : 10);
  bool _previewing = false;
  bool _previewFailed = false;
  DefGeneration? _preview;

  /// 日程名：属于定义，LLM 提炼，用户可手改；改过就不再被解析结果覆盖
  late final _sTitle = TextEditingController(
    text: widget.existingSchedule?.title ?? '',
  );
  bool _sTitleDirty = false;

  /// 保存时先解析，进度期间锁住保存键
  bool _saving = false;

  // ---- 分享快捷表单（§10）----
  bool get _share => widget.share != null;
  ShareParseResult? _appliedParsed;
  bool _shareParsing = false;
  bool _shareFailed = false;
  bool _shareFailedByImages = false;
  int _shareUnreadable = 0;

  bool get _autoScheduleRemind =>
      ref.read(settingsProvider).asData?.value.autoScheduleRemind ?? true;

  /// 实例列表自己的滚动条：与表单整体滚动互不干扰
  final _instScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final share = widget.share;
    if (share == null) return;
    _shareParsing = share.parsing;
    _shareFailed = share.failed;
    _shareFailedByImages = share.failedByImages;
    _shareUnreadable = share.imageUnreadable;
    // 打开时解析结果可能已经在手（重启恢复）：直接填，不等 provider 再发一次
    final parsed = share.parsed;
    if (parsed != null) {
      _appliedParsed = parsed;
      _applyParsed(parsed);
    }
    // provider 里的进度/后续解析结果：首帧后同步一次（此后靠 build 里的 listen）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncShareState(ref.read(shareProvider).byId(share.id));
    });
  }

  /// 分享原文的首行当兜底标题
  static String _headline(String raw) {
    final first = raw.trim().split('\n').first.trim();
    return first.length > 20 ? first.substring(0, 20) : first;
  }

  /// 把分享控制器的最新状态搬进表单：正在解析/失败只影响提示与按钮，
  /// 拿到解析结果则按脏标记填字段（用户改过的不覆盖）
  void _syncShareState(ShareRequest? req) {
    if (req == null) return;
    final parsed = req.parsed;
    final apply = parsed != null && !identical(parsed, _appliedParsed);
    if (apply) _appliedParsed = parsed;
    if (!apply &&
        _shareParsing == req.parsing &&
        _shareFailed == req.failed &&
        _shareFailedByImages == req.failedByImages &&
        _shareUnreadable == req.imageUnreadable) {
      return;
    }
    setState(() {
      _shareParsing = req.parsing;
      _shareFailed = req.failed;
      _shareFailedByImages = req.failedByImages;
      _shareUnreadable = req.imageUnreadable;
      if (apply) _applyParsed(parsed);
    });
  }

  void _applyParsed(ShareParseResult r) {
    _error = r.error;
    _warning = r.warning;
    final task = r.task;
    if (task != null) {
      if (!_kindTouched) _kind = AddKind.task;
      if (!_descDirty) _desc.text = task.description;
      if (!_titleDirty) _title.text = task.title;
      if (!_tierDirty && !widget.lockTier) _tier = task.tier;
      if (!_intensityDirty) _intensity = task.intensity;
      if (!_estimateDirty) {
        _estimate.text = task.estimateMinutes?.toString() ?? '';
      }
      if (!_ddlDirty) _ddl = task.ddl;
      if (!_remindDirty) {
        _remind = task.remindAtDdl;
        _lead = nearestDdlRemindLead(task.ddlRemindLeadMin);
      }
    }
    final schedule = r.schedule;
    if (schedule != null) {
      if (!_kindTouched) _kind = AddKind.schedule;
      if (!_descDirty) _desc.text = schedule.description;
      if (!_sTitleDirty) _sTitle.text = schedule.title;
      _preview = DefGeneration(
        scheduleId: 'draft',
        title: schedule.title,
        ended: schedule.ended,
        instances: schedule.instances,
      );
      _previewFailed = false;
      _previewing = false;
    }
  }

  @override
  void dispose() {
    _desc.dispose();
    _title.dispose();
    _estimate.dispose();
    _sTitle.dispose();
    _instScroll.dispose();
    super.dispose();
  }

  /// 描述变了：error/warning 针对旧描述，清掉（刷新是唯一重解析入口）；
  /// 顺带 setState，让保存键的可用态跟着输入走
  void _onDescChanged(String _) {
    setState(() {
      _descDirty = true;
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
      if (_share) _shareFailed = false;
      _error = res.error;
      _warning = res.warning;
      if (!_titleDirty) _title.text = res.title;
      if (!_tierDirty && !widget.lockTier) _tier = res.tier;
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

  /// 任务落库的统一入口（新建与分享确认共用）：锁具与提醒的取舍只在这里
  Future<void> _createTaskFromForm({String? id}) async {
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    // 琐事不存时长（表也不该有）：级别切到琐事时预估字段已隐藏
    final estimate =
        _tier == Tier.chore ? null : int.tryParse(_estimate.text.trim());
    // 没有 DDL 就不存提醒：提醒的开与提前量只对 DDL 有意义
    final hasDdl = _ddl != null;
    final remind = hasDdl && _remind;
    final lead = remind ? _lead : null;
    await ref.read(dbProvider).createTask(
      id: id,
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

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _error != null) return;
    final existing = widget.existingTask;
    if (existing == null) {
      await _createTaskFromForm();
    } else {
      final desc = _desc.text.trim();
      final estimate =
          _tier == Tier.chore ? null : int.tryParse(_estimate.text.trim());
      final hasDdl = _ddl != null;
      final remind = hasDdl && _remind;
      await ref.read(dbProvider).updateTask(
        existing.id,
        title: title,
        tier: _tier,
        intensity: _intensity,
        description: desc.isEmpty ? null : desc,
        estimateMinutes: estimate,
        ddl: _ddl,
        remindAtDdl: remind,
        ddlRemindLeadMin: remind ? _lead : null,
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
      if (res != null && !_sTitleDirty) _sTitle.text = res.title;
    });
  }

  /// 保存日程（ARCH §5.2）：
  /// - 新建、或描述被改过 → **先解析**（名字 + 实例），结果显示进表单再落库；
  ///   解析失败就不落库，留红横幅重试
  /// - 只改了名字/提醒 → 不解析：名字直接写，提醒变更同步到已生成实例
  Future<void> _saveSchedule() async {
    final desc = _desc.text.trim();
    if (desc.isEmpty || _saving) return;
    final existing = widget.existingSchedule;
    final needParse = existing == null || _descDirty;
    setState(() {
      _saving = true;
      // 保存触发的解析与点刷新是同一件事：描述旁那个按钮转起来，
      // 否则点了保存之后界面要静等一次 LLM 往返
      if (needParse) _previewing = true;
    });
    var preview = _preview;
    if (needParse) {
      final res = await ref
          .read(instanceGenProvider.notifier)
          .previewDraft(desc, _sRemind);
      if (!mounted) return;
      if (res == null) {
        setState(() {
          _saving = false;
          _previewing = false;
          _previewFailed = true;
        });
        return;
      }
      preview = res;
      setState(() {
        _previewing = false;
        _previewFailed = false;
        _preview = res;
        if (!_sTitleDirty) _sTitle.text = res.title;
      });
    }
    final db = ref.read(dbProvider);
    final id = existing?.id ?? newId();
    final title = scheduleTitleOf(desc, _sTitle.text);
    final entry = SchedulesCompanion.insert(
      id: id,
      title: title,
      description: desc,
      remindBeforeStartMin: Value(_sRemind),
    );
    if (existing == null) {
      await db.insertSchedule(entry);
    } else {
      final remindChanged = existing.remindBeforeStartMin != _sRemind;
      await db.updateSchedule(entry, id);
      // 恢复模式的编辑：编辑内容与恢复一次完成
      if (widget.restore) await db.restoreSchedule(id);
      // 提醒改了而实例没重建：提前量跟着改，别让系统日历留着旧提醒
      if (!needParse && remindChanged) await db.setInstancesRemind(id, _sRemind);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    final done = preview;
    if (done == null) return; // 只改了名字/提醒：实例原样保留
    // 解析结果已在手：直接落库，不再第二次调 LLM
    final today = dayStart(DateTime.now());
    await db.applyGeneration(
      id,
      today,
      today.add(Duration(days: _cacheDays() - 1)),
      ended: done.ended,
      rows: done.instances,
    );
  }

  // ---------------- 分享快捷表单（§10） ----------------

  /// 模型没解析成功（访问不通 / 图片全读不出来）：只能落成未结构化任务。
  /// 内容有错（error）不在此列——那时确认是禁用的
  bool get _shareAsUnparsed => _shareFailed;

  /// 解析进行中、内容有错、或任务标题空 → 不能确认
  bool get _shareConfirmEnabled =>
      !_shareParsing &&
      !_shareAsUnparsed &&
      _error == null &&
      (_kind == AddKind.schedule
          ? _desc.text.trim().isNotEmpty
          : _title.text.trim().isNotEmpty);

  /// 确认建立：按表单当前内容落库（不再调 LLM），由调用方删 pending 行。
  /// 落库用推导自分享 id 的固定 id：上次已建、只是没来得及删行时，
  /// 恢复后重开表单再确认也不会多出第二条（§10）
  Future<void> _submitShare() async {
    final share = widget.share!;
    final db = ref.read(dbProvider);
    if (await db.shareResolved(share.id)) {
      if (mounted) Navigator.of(context).pop(ShareOutcome.duplicate);
      return;
    }
    final taskId = db.shareTaskId(share.id);
    ShareOutcome outcome;
    if (_shareAsUnparsed) {
      final desc =
          _desc.text.trim().isEmpty ? share.rawText.trim() : _desc.text.trim();
      final headline = _headline(share.rawText);
      final title = _title.text.trim();
      await db.createTask(
        id: taskId,
        title: title.isEmpty
            ? (headline.isEmpty ? '分享内容' : headline)
            : title,
        tier: Tier.task,
        intensity: Intensity.medium,
        description: desc.isEmpty ? '（图片分享未能解析）' : desc,
      );
      outcome = ShareOutcome.unparsed;
    } else if (_kind == AddKind.task) {
      await _createTaskFromForm(id: taskId);
      outcome = ShareOutcome.task;
    } else {
      await _createScheduleFromParsed(id: db.shareScheduleId(share.id));
      outcome = ShareOutcome.schedule;
    }
    if (mounted) Navigator.of(context).pop(outcome);
  }

  /// 分享里的日程：实例已随解析一次生成好，确认时直接用（不调 LLM）；
  /// 用户改过描述又刷新过则以最新预览为准，没预览才退回重新生成
  Future<void> _createScheduleFromParsed({required String id}) async {
    final db = ref.read(dbProvider);
    final desc = _desc.text.trim();
    final title = scheduleTitleOf(desc, _sTitle.text);
    final preview = _preview;
    await db.insertSchedule(SchedulesCompanion.insert(
      id: id,
      title: title,
      description: desc,
      remindBeforeStartMin: Value(_sRemind),
    ));
    if (preview == null) {
      await ref.read(instanceGenProvider.notifier).regenerateDef(id);
      return;
    }
    final today = dayStart(DateTime.now());
    await db.applyGeneration(
      id,
      today,
      today.add(Duration(days: _cacheDays() - 1)),
      ended: preview.ended,
      rows: preview.instances,
    );
  }

  /// 分享表单顶部：解析进度/失败横幅（内容错误走字段里的 error），
  /// 再加一行图片读取失败提示——图丢了不能静默成「解析成功」
  List<Widget> _shareHeader() {
    if (_shareParsing) {
      return [
        Row(
          key: const Key('share_parsing'),
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text('AI 正在读取分享…', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 12),
      ];
    }
    if (_shareFailed) {
      return [
        _LlmBanner(
          key: const Key('share_llm_banner'),
          onRetry: () => ref.read(shareProvider.notifier).retry(widget.share!.id),
          label: _shareFailedByImages ? '图片读取失败，无法解析分享' : '模型访问失败，无法解析分享',
          showSettings: !_shareFailedByImages,
        ),
        const SizedBox(height: 12),
      ];
    }
    if (_shareUnreadable > 0) {
      return [
        Row(
          key: const Key('share_image_lost'),
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              size: 16,
              color: kDdlSoonColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '有 $_shareUnreadable 张图片读取失败，已忽略',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: kDdlSoonColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ];
    }
    return const [];
  }

  /// 分享表单底部两个选项（§10）：内容已在解析时齐备，都不再调 LLM
  List<Widget> _shareActions() {
    return [
      const SizedBox(height: 20),
      Row(
        children: [
          TextButton(
            key: const Key('share_cancel'),
            onPressed: () => Navigator.of(context).pop(ShareOutcome.discarded),
            child: const Text('取消丢弃'),
          ),
          const Spacer(),
          FilledButton(
            key: const Key('share_confirm'),
            onPressed: _shareConfirmEnabled ? _submitShare : null,
            child: const Text('确认建立'),
          ),
        ],
      ),
    ];
  }

  int _cacheDays() =>
      ref.read(settingsProvider).asData?.value.instanceCacheDays ?? 30;

  /// 实例列表最高高度：超过就在这块内自己滚(带滚动条)，不把表单项顶长
  static const double _instanceListMaxHeight = 220;

  /// 已加载的日程实例：本次刷新预览出的草稿优先；没有预览(编辑已有日程但没刷新)
  /// 时退回库里已生成好的实例。
  /// 只列未来：过去的实例留在库里（历史与镜像用），不在编辑栏里露出来
  Widget _instanceSection() {
    final preview = _preview;
    final all = <({DateTime start, DateTime? end})>[];
    if (preview != null) {
      all.addAll([
        for (final i in preview.instances) (start: i.start, end: i.end),
      ]);
    } else if (widget.existingSchedule != null) {
      final id = widget.existingSchedule!.id;
      final loaded = ref.watch(scheduleInstancesProvider(id)).asData?.value;
      all.addAll([
        for (final i in loaded ?? const <ScheduleInstance>[])
          (start: i.start, end: i.end),
      ]);
    }
    final now = DateTime.now();
    final rows = [
      for (final r in all)
        if (!r.start.isBefore(now)) r,
    ];
    // 两种入口同一句文案：解析后的预览与直接打开编辑栏看到的是同一回事
    final String header;
    if (rows.isNotEmpty) {
      header = '未来将生成 ${rows.length} 个实例：';
    } else if (preview != null && preview.ended) {
      header = '未来 ${_cacheDays()} 天没有实例，AI 认为这个日程已结束';
    } else {
      header = '未来没有实例，点右上角解析生成';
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
                      '${r.end != null ? '-${DateFormat('HH:mm').format(r.end!)}' : ''}',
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
    final share = widget.share;
    if (share != null) {
      // 解析结果由分享控制器单向下发，表单只订阅
      ref.listen<ShareState>(shareProvider, (_, next) {
        if (mounted) _syncShareState(next.byId(share.id));
      });
    }
    // 表单主题色分化（§11）：日程表单用日程绿，任务表单跟当前属性色，
    // 随表单里的选择实时切换；面板底色也取该种子派生
    final seed = _kind == AddKind.schedule ? kScheduleSeed : tierColor(_tier);
    final theme = buildTheme(seed);
    return Theme(
      data: theme,
      child: Material(
        color:
            theme.bottomSheetTheme.backgroundColor ??
            Color.lerp(Colors.white, seed, 0.05)!,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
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
                    _kindTouched = true;
                    // 切段后旧段的失败横幅不再有意义
                    _parseFailed = false;
                    _previewFailed = false;
                  }),
                ),
                const SizedBox(height: 12),
              ],
              if (_share) ..._shareHeader(),
              if (_kind == AddKind.task) ..._taskFields(),
              if (_kind == AddKind.schedule) ..._scheduleFields(),
              if (_share) ..._shareActions(),
            ],
          ),
        ),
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
          // 锁住时（Active 进编辑）保留形状与选中态，只是不接点击：
          // 用 onSelectionChanged: null 会整排变灰，看不出当前是哪一项
          IgnorePointer(
            ignoring: widget.lockTier,
            child: SegmentedButton<Tier>(
              key: const Key('form_tier'),
              showSelectedIcon: false,
              segments: [
                for (final t in Tier.values)
                  ButtonSegment(
                    value: t,
                    label: Text(tierLabel(t), key: Key('tier_${t.name}')),
                  ),
              ],
              selected: {_tier},
              onSelectionChanged: widget.lockTier
                  ? (_) {}
                  : (s) => setState(() {
                        _tierDirty = true;
                        _tier = s.first;
                      }),
            ),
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
          if (!_share) ...[
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('form_save'),
              onPressed:
                  _error != null || _title.text.trim().isEmpty ? null : _save,
              child: Text(_editing ? '保存' : '新建任务'),
            ),
          ],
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
            onPressed: _previewing || _saving ? null : _refreshPreview,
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
      TextField(
        key: const Key('schedule_title'),
        controller: _sTitle,
        onChanged: (_) => setState(() => _sTitleDirty = true),
        decoration: const InputDecoration(
          labelText: '名称',
          hintText: '列表与日历上显示的名字，可手改',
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
      if (!_share) ...[
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('schedule_save'),
          onPressed:
              _desc.text.trim().isEmpty || _saving ? null : _saveSchedule,
          child: Text(widget.restore
              ? '恢复'
              : widget.existingSchedule == null
                  ? '添加日程'
                  : '保存'),
        ),
      ],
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
    this.showSettings = true,
  });

  final String label;
  final VoidCallback onRetry;

  /// 没配 AI 服务时重试没意义，只给「去设置」
  final bool showRetry;

  /// 图片读不出来不是模型配置问题，去设置没用
  final bool showSettings;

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
          if (showSettings)
            TextButton(
              onPressed: () => context.push('/settings'),
              child: const Text('去设置', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }
}
