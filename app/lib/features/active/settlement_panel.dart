import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../domain/settlement/settlement.dart';

/// 双模式步进结算面板（ARCHITECTURE §7.2）。模式由调用方在「点开这一刻」
/// 判定后传入，面板内不再重判；确认回传有效分钟数，取消回 null。
class SettlementPanel extends StatefulWidget {
  const SettlementPanel({
    super.key,
    required this.task,
    required this.startedAt,
    required this.span,
    required this.mode,
    required this.height,
    required this.onCancel,
    required this.onConfirm,
  });

  final Task task;
  final DateTime startedAt;
  final Duration span;
  final SettlementMode mode;
  final double height;
  final VoidCallback onCancel;
  final ValueChanged<int> onConfirm;

  @override
  State<SettlementPanel> createState() => _SettlementPanelState();
}

class _SettlementPanelState extends State<SettlementPanel> {
  late int _minutes = settlementBase(widget.mode, widget.span);

  bool get _abnormal => widget.mode == SettlementMode.abnormal;

  void _step(int delta) {
    HapticFeedback.selectionClick();
    setState(() => _minutes = stepMinutes(_minutes, delta));
  }

  void _confirm() {
    HapticFeedback.mediumImpact();
    widget.onConfirm(_minutes);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox(
      height: widget.height,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _abnormal ? '这次实际做了多久？' : '确认本次用时',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _abnormal
                  ? '开始于 ${DateFormat('HH:mm').format(widget.startedAt)}，'
                        '跨度超出'
                        '${widget.task.tier == Tier.project ? '单次上限' : '预计耗时'}，'
                        '按 0 起算'
                  : '开始于 ${DateFormat('HH:mm').format(widget.startedAt)}'
                        ' · 已过去 ${formatSpan(widget.span)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 140),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.88, end: 1).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    '$_minutes',
                    key: ValueKey(_minutes),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text('分钟', style: theme.textTheme.bodyMedium),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                for (final delta in settlementSteps(widget.mode))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton.tonal(
                        key: Key('settle_step_$delta'),
                        onPressed: () => _step(delta),
                        child: Text(
                          stepLabel(delta),
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('settle_cancel'),
                    onPressed: widget.onCancel,
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    key: const Key('settle_confirm'),
                    onPressed: _confirm,
                    child: const Text('确认用时'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 步进按钮文案：−10m / −30m / −1h（加法同构）
String stepLabel(int delta) {
  final abs = delta.abs();
  final unit = abs >= 60 && abs % 60 == 0 ? '${abs ~/ 60}h' : '${abs}m';
  return '${delta < 0 ? '−' : '+'}$unit';
}

/// 跨度的口语说法：45 分钟 / 2 小时 / 2 小时 15 分钟
String formatSpan(Duration span) {
  final m = span.inMinutes;
  if (m < 60) return '$m 分钟';
  final h = m ~/ 60;
  final rest = m % 60;
  return rest == 0 ? '$h 小时' : '$h 小时 $rest 分钟';
}
