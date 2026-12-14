import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/focus.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../app/ui_kit.dart';
import '../../core/db/database.dart';
import '../../domain/settlement/settlement.dart';
import '../form/add_form.dart';
import 'settlement_panel.dart';

/// 按住圆钮多久触发结算（ARCHITECTURE §7.2）。625ms ≈ 旧版 500ms 速度的 0.8x
const Duration kChargeDuration = Duration(milliseconds: 625);

/// 充满后缩回原大小的时长（同比例放慢）
const Duration kChargeResetDuration = Duration(milliseconds: 250);

/// 充能/缩回的节奏：先快后慢（不是线性）
const Curve kChargeCurve = Curves.easeOutCubic;

/// Active 聚焦页（ARCHITECTURE §7）：决策与执行隔离 —— 进了这里全屏只有
/// 这一件事。左上 × 先放一放、右上编辑、上半是任务档案，底部是一个浅色
/// 结算圆钮：按住约 0.6 秒充能（按钮向外涨满外圈 + 渐强的轻震），充满后重震
/// 一次并向上展开成半屏结算抽屉。
class ActivePage extends ConsumerStatefulWidget {
  const ActivePage({super.key});

  @override
  ConsumerState<ActivePage> createState() => _ActivePageState();
}

class _PanelData {
  const _PanelData({
    required this.task,
    required this.startedAt,
    required this.span,
    required this.mode,
  });

  final Task task;
  final DateTime startedAt;
  final Duration span;
  final SettlementMode mode;
}

class _ActivePageState extends ConsumerState<ActivePage>
    with SingleTickerProviderStateMixin {
  static const _panelIn = Duration(milliseconds: 320);
  static const _panelOut = Duration(milliseconds: 220);

  Timer? _ticker;
  bool _leaving = false;
  late final AnimationController _panelAnim;
  _PanelData? _panel;
  bool _panelOpen = false;

  @override
  void initState() {
    super.initState();
    _panelAnim = AnimationController(
      vsync: this,
      duration: _panelIn,
      reverseDuration: _panelOut,
    );
    // 走时（开始时间旁边的「已 X 分钟」）每秒重算
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _panelAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(activeStateProvider);
    final state = stateAsync.asData?.value;
    final task = ref.watch(focusedTaskProvider).asData?.value;
    // 首帧流还没发射：不能当成「现场没了」（否则刚进页就被踢回主页）
    if (!stateAsync.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (state == null) {
      // 现场确实不存在（结算完成 / 先放一放 / 数据失效）→ 回主页
      _backHome();
      return const Scaffold();
    }
    if (task == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // 浅主题色底（比主页底色深一档，进 Active 一眼就换了氛围）
    final bg = Color.lerp(Colors.white, scheme.primary, 0.45)!;
    final startedAt = state.startedAt;
    final span = DateTime.now().difference(startedAt);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _onBack(startedAt);
            },
            child: Stack(
              children: [
                Column(
                  children: [
                    _TopBar(task: task),
                    // 上半：任务档案，自然高度；太长才在里面滚
                    Flexible(
                      fit: FlexFit.loose,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Badges(task: task),
                            const SizedBox(height: 16),
                            Text(
                              task.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                                color: scheme.onSurface,
                              ),
                            ),
                            if (task.description?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 10),
                              Text(
                                task.description!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              key: const Key('active_anchor'),
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '开始于 ${DateFormat('HH:mm').format(startedAt)}'
                                  ' · 已 ${formatSpan(span)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 下半：结算钮落在「内容下方空白」的正中
                    Expanded(
                      child: Center(
                        child: _SettleButton(
                          onCharged: () => _openPanel(task, startedAt),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_panel != null) _buildPanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 面板从圆钮位置向上展开（对齐底部中心 + 缩放 + 上滑 + 淡入）
  Widget _buildPanel() {
    final panel = _panel!;
    final scheme = Theme.of(context).colorScheme;
    final anim = CurvedAnimation(
      parent: _panelAnim,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final height = MediaQuery.sizeOf(context).height * 0.5;
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: FadeTransition(
              opacity: anim,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closePanel,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.28),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(anim),
              child: ScaleTransition(
                alignment: Alignment.bottomCenter,
                scale: Tween<double>(begin: 0.7, end: 1).animate(anim),
                child: FadeTransition(
                  opacity: anim,
                  child: Material(
                    color: scheme.surface,
                    elevation: 8,
                    clipBehavior: Clip.antiAlias,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: SettlementPanel(
                      task: panel.task,
                      startedAt: panel.startedAt,
                      span: panel.span,
                      mode: panel.mode,
                      height: height,
                      onCancel: _closePanel,
                      onConfirm: (minutes) => _settle(panel, minutes),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 充能完成：判定模式 → 展开面板
  void _openPanel(Task task, DateTime startedAt) {
    final span = DateTime.now().difference(startedAt);
    final mode = settlementMode(
      tier: task.tier,
      span: span,
      estimateMinutes: task.estimateMinutes,
    );
    setState(() {
      _panel = _PanelData(
        task: task,
        startedAt: startedAt,
        span: span,
        mode: mode,
      );
    });
    _panelOpen = true;
    _panelAnim.forward(from: 0);
  }

  Future<void> _closePanel() async {
    if (!_panelOpen) return;
    _panelOpen = false;
    await _panelAnim.reverse();
    if (!mounted) return;
    setState(() => _panel = null);
  }

  Future<void> _settle(_PanelData panel, int minutes) async {
    await ref
        .read(dbProvider)
        .settleFocus(
          task: panel.task,
          startedAt: panel.startedAt,
          effectiveMinutes: minutes,
        );
    if (!mounted) return;
    _backHome();
  }

  /// 返回键：进页 30 秒内视为误触 = 先放一放（清现场回主页），之后一律拦下
  Future<void> _onBack(DateTime startedAt) async {
    if (!isEscapeGrace(DateTime.now().difference(startedAt))) return;
    await leaveFocus(context, ref);
  }

  /// 退回主页（结算后 / 现场失效）。go 而非 pop：主页在栈底，跳过中间的
  /// 列表页直接落主页
  void _backHome() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/');
    });
  }
}

/// 顶部：× 先放一放 / 编辑
class _TopBar extends ConsumerWidget {
  const _TopBar({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        IconButton(
          key: const Key('btn_shelve'),
          tooltip: '先放一放',
          icon: const Icon(Icons.close),
          color: scheme.onSurfaceVariant,
          onPressed: () => leaveFocus(context, ref),
        ),
        const Spacer(),
        IconButton(
          key: const Key('btn_edit_active'),
          tooltip: '编辑',
          icon: const Icon(Icons.edit_outlined),
          color: scheme.onSurfaceVariant,
          onPressed: () =>
              showAddForm(context, ref, existingTask: task, lockTier: true),
        ),
      ],
    );
  }
}

/// 任务档案：性质 / 强度 / 单次投入 / DDL
class _Badges extends StatelessWidget {
  const _Badges({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        MetaChip(
          label: tierLabel(task.tier),
          color: tierColor(task.tier),
        ),
        MetaChip(
          label: intensityLabel(task.intensity),
          icon: intensityIcon(task.intensity),
          color: intensityColor(task.intensity),
        ),
        if (task.estimateMinutes != null)
          MetaChip(
            label: formatEstimate(task.estimateMinutes!),
            icon: Icons.hourglass_bottom,
          ),
        if (task.ddl != null)
          MetaChip(
            label: formatDdl(task.ddl!),
            icon: ddlTagStyle(scheme, task.ddl!).icon,
            color:
                ddlTagStyle(scheme, task.ddl!).color ?? scheme.onSurfaceVariant,
          ),
      ],
    );
  }
}

/// 结算圆钮：按住充能（按钮向外涨到外圈 + 渐强的轻震），充满后重震并回调
class _SettleButton extends StatefulWidget {
  const _SettleButton({required this.onCharged});
  final VoidCallback onCharged;

  @override
  State<_SettleButton> createState() => _SettleButtonState();
}

class _SettleButtonState extends State<_SettleButton>
    with SingleTickerProviderStateMixin {
  /// 轻震的间隔逐段变短：线性马达的「逐渐增强」用节奏近似（跟着充能时长缩放）
  static const _hapticSteps = [190, 145, 115, 90, 70];

  late final AnimationController _charge;
  Timer? _haptic;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _charge = AnimationController(vsync: this, duration: kChargeDuration)
      ..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        HapticFeedback.heavyImpact();
        widget.onCharged();
        // 满了之后先快后慢地缩回原位（面板接管）
        _charge.animateBack(
          0,
          duration: kChargeResetDuration,
          curve: kChargeCurve,
        );
      });
  }

  @override
  void dispose() {
    _haptic?.cancel();
    _charge.dispose();
    super.dispose();
  }

  void _pressStart() {
    _tick = 0;
    _charge.forward(from: 0);
    _nextHaptic();
  }

  void _nextHaptic() {
    if (_tick >= _hapticSteps.length) return;
    _haptic = Timer(Duration(milliseconds: _hapticSteps[_tick]), () {
      HapticFeedback.lightImpact();
      _tick++;
      _nextHaptic();
    });
  }

  void _pressEnd() {
    _haptic?.cancel();
    if (_charge.status != AnimationStatus.completed) _charge.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 浅底上的一枚实心主题色圆钮：全页唯一的重色块
    return GestureDetector(
      key: const Key('btn_settle'),
      onTapDown: (_) => _pressStart(),
      onTapUp: (_) => _pressEnd(),
      onTapCancel: _pressEnd,
      child: AnimatedBuilder(
        animation: _charge,
        builder: (context, _) {
          // 曲线先快后慢：按住时一下就胀起来，后半段慢慢补满
          final p = kChargeCurve.transform(_charge.value);
          // 充能 = 按钮自己胀到外圈（静止时小一圈，按住向上长到贴外环）
          final size = 156 + (212 - 156) * p;
          return SizedBox(
            width: 216,
            height: 216,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 216,
                  height: 216,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                ),
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primary,
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(
                          alpha: 0.18 + 0.20 * p,
                        ),
                        blurRadius: 16 + 10 * p,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 3),
                      child: Text(
                        '结算',
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}


