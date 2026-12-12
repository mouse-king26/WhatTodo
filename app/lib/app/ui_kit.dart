import 'dart:async';

import 'package:flutter/material.dart';

/// 视觉基准：页面留白、间距、圆角。各页面只引用这里，不散写数字。
const double kRadiusCard = 12;
const double kRadiusChip = 7;

/// 左色带宽 = 卡片圆角半径：色带刚好铺满圆角那一段，不会在弧内露出白
const double kAccentBarWidth = kRadiusCard;
const double kGapSection = 26;
const double kGapField = 12;
const EdgeInsets kPagePadding = EdgeInsets.fromLTRB(14, 10, 14, 28);

/// 有「+」浮动按钮的列表底部额外留白：滚到底时最后一项不被按钮压住
const double kFabClearance = 72;

/// 圆角面卡片：设置页的分组、列表页的每一条都走这层皮。
/// [accent] 为左侧竖向色条，[dim] 用于已结束/已删除等弱化条目。
/// 有 [accent] 时 [padding] 的 left 表示「内容离色带多远」（色带宽由卡片自动让出）。
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.accent,
    this.dim = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? accent;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final contentPadding = accent == null
        ? padding
        : padding.add(const EdgeInsets.only(left: kAccentBarWidth));
    return Material(
      color: dim ? scheme.surfaceContainerLow : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusCard),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Padding(padding: contentPadding, child: child),
            if (accent != null)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: kAccentBarWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent!,
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(kRadiusCard),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 设置页/列表页的区块标题：小图标 + 标题 + 可选说明
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
            ],
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: icon == null ? 0 : 26),
            child: Text(subtitle!, style: theme.textTheme.bodySmall),
          ),
        ],
      ],
    );
  }
}

/// 小号属性标签：tier / 预计时长 / DDL / 状态
class MetaChip extends StatelessWidget {
  const MetaChip({super.key, required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(kRadiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: c),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}

/// 彩色底上的标签：底色取语义色的浅调，字与图标同色
class GlassChip extends StatelessWidget {
  const GlassChip({super.key, required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;

  /// 文字、图标与底色的语义色；null = 中性(onSurfaceVariant)
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        // 底色只取语义色的浅调，不半透明：半透明会跟牌底混，颜色跑掉
        color: Color.lerp(c, Colors.white, 0.85),
        borderRadius: BorderRadius.circular(kRadiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: c.withValues(alpha: 0.85)),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: c.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片右侧的动作圆圈：视觉直径 [diameter]、图标 [iconSize]，
/// 外面再套一圈透明触摸区（够 44 才好按）
class CircleAction extends StatelessWidget {
  const CircleAction({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.color,
    this.diameter = 32,
    this.iconSize = 18,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final double diameter;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    final visual = SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: iconSize, color: c),
        ),
      ),
    );
    final button = onPressed == null
        ? visual
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: visual,
          );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// 列表空状态：图标 + 一句话，居中
class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    required this.text,
    this.icon = Icons.inbox_outlined,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 44,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 10),
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 载入/出错占位（页面共用）
class LoadingPlaceholder extends StatelessWidget {
  const LoadingPlaceholder({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ErrorPlaceholder extends StatelessWidget {
  const ErrorPlaceholder({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      '出错了：$error',
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

/// 点一下在 [child] 正上方冒一个浅底小气泡，[duration] 后自动消失。
/// 不用 Tooltip：它的 manual 显示路径（ensureTooltipVisible）不按 showDuration 隐藏。
class TapBubble extends StatefulWidget {
  const TapBubble({
    super.key,
    required this.child,
    required this.message,
    this.duration = const Duration(seconds: 2),
  });

  final Widget child;
  final String message;
  final Duration duration;

  @override
  State<TapBubble> createState() => _TapBubbleState();
}

class _TapBubbleState extends State<TapBubble> {
  final _controller = OverlayPortalController();
  final _link = LayerLink();
  Timer? _timer;

  void _show() {
    _controller.show();
    _timer?.cancel();
    _timer = Timer(widget.duration, () {
      if (mounted) _controller.hide();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return OverlayPortal(
      controller: _controller,
      overlayChildBuilder: (ctx) => Align(
        alignment: Alignment.topLeft,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.topCenter,
          followerAnchor: Alignment.bottomCenter,
          offset: const Offset(0, -6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              widget.message,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _show,
        child: CompositedTransformTarget(link: _link, child: widget.child),
      ),
    );
  }
}

/// 流数据驱动的列表：条目随数据增删做高度塌陷+淡出 / 展开+淡入。
/// 数据源（通常是 drift 流）只管发新列表——页内按钮、表单、别的页面写的都一样，
/// diff 出增删后驱动 AnimatedList。动画只跟流走，drift 的过期发射
/// （先发一份仍含旧数据的快照）不产生 diff，天然无害。
class FlowList<T> extends StatefulWidget {
  const FlowList({
    super.key,
    required this.items,
    required this.idOf,
    required this.itemBuilder,
    this.emptyBuilder,
    this.scrollable = true,
    this.padding,
    this.itemPadding = const EdgeInsets.only(bottom: 10),
  });

  final List<T> items;
  final String Function(T item) idOf;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// 真正空了（没有条目、退出动画也放完）时整块换成它；不给则什么都不渲染
  final WidgetBuilder? emptyBuilder;

  /// true（默认）= 自己滚动占满；false = shrinkWrap 嵌进外层列表
  final bool scrollable;

  /// scrollable 时的列表留白
  final EdgeInsetsGeometry? padding;

  /// 每行外距：算进行高，塌陷时跟着一起收，列表底不留一截空白
  final EdgeInsets itemPadding;

  @override
  State<FlowList<T>> createState() => _FlowListState<T>();
}

/// 条目增删动画时长（insertItem/removeItem 与退出计数兜底都用它）
const Duration kFlowItemMotion = Duration(milliseconds: 240);

class _FlowListState<T> extends State<FlowList<T>> {
  /// 顺序变了要整块重建时换一把 key（AnimatedList 没有「移动条目」）
  GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  /// 渲染真相源：与 AnimatedList 的条目数严格同步
  final List<T> _current = <T>[];

  /// 退出动画未播完的条数：清零才算「真空」，emptyBuilder 才接手
  int _exiting = 0;

  /// id → 最近一次正常渲染的行。退出中的行冻结用它：itemBuilder 可能
  /// 引用页面上其它活数据，条目消失后活数据先变，不冻结会闪出错误内容
  final _lastBuilt = <String, Widget>{};

  @override
  void initState() {
    super.initState();
    // 首帧已有的条目不播入场动画（页面打开就是完整列表）
    _current.addAll(widget.items);
  }

  @override
  void didUpdateWidget(covariant FlowList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.items, widget.items)) return;
    final next = widget.items;
    final nextIds = {for (final t in next) widget.idOf(t)};
    // 先删（从后往前，下标不漂），删一条动一条
    for (var i = _current.length - 1; i >= 0; i--) {
      if (!nextIds.contains(widget.idOf(_current[i]))) _remove(i);
    }
    // 再插：按新列表的下标逐个 insertItem
    for (var i = 0; i < next.length; i++) {
      final id = widget.idOf(next[i]);
      if (!_current.any((t) => widget.idOf(t) == id)) {
        _current.insert(i, next[i]);
        _listKey.currentState?.insertItem(i, duration: kFlowItemMotion);
      }
    }
    // 最后换数据：id 没变也算更新（编辑条目的描述/提醒/标题等）。
    // 只按 id 比对增删会让条目一直渲染第一次拿到的旧快照
    final byId = {for (final t in next) widget.idOf(t): t};
    for (var i = 0; i < _current.length; i++) {
      final updated = byId[widget.idOf(_current[i])];
      if (updated != null && updated != _current[i]) _current[i] = updated;
    }
    // 次序变了（id 集合相同但顺序不同）：AnimatedList 只能增删不能移动，
    // 直接换 key 整块重建，否则显示的是旧次序
    final orderChanged =
        _current.length != next.length ||
        [
          for (var i = 0; i < _current.length; i++)
            widget.idOf(_current[i]) != widget.idOf(next[i]),
        ].any((changed) => changed);
    if (orderChanged) {
      _listKey = GlobalKey<AnimatedListState>();
      _current
        ..clear()
        ..addAll(next);
      _lastBuilt.clear();
      _exiting = 0;
    }
  }

  void _remove(int i) {
    final item = _current.removeAt(i);
    final id = widget.idOf(item);
    final frozen = _lastBuilt.remove(id) ?? widget.itemBuilder(context, item);
    _exiting++;
    _listKey.currentState?.removeItem(
      i,
      (context, animation) => _wrap(frozen, animation),
      duration: kFlowItemMotion,
    );
    // 退出中的条目可能滚出视口（builder 不再被调），不能靠 animation 的
    // status 回调计数，按动画时长兜底清账（重排重建时计数器已归零，不能减成负）
    Future.delayed(kFlowItemMotion, () {
      if (mounted && _exiting > 0) setState(() => _exiting--);
    });
  }

  Widget _wrap(Widget row, Animation<double> animation) => SizeTransition(
    sizeFactor: animation,
    alignment: Alignment.topCenter,
    child: FadeTransition(
      // 淡入淡出在前半段走完，后半段专心塌陷：「先虚掉再合拢」
      opacity: animation.drive(CurveTween(curve: const Interval(0, 0.5))),
      child: Padding(padding: widget.itemPadding, child: row),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_current.isEmpty && _exiting == 0) {
      return widget.emptyBuilder?.call(context) ?? const SizedBox.shrink();
    }
    return AnimatedList(
      key: _listKey,
      initialItemCount: _current.length,
      itemBuilder: (context, i, animation) {
        final item = _current[i];
        final row = widget.itemBuilder(context, item);
        _lastBuilt[widget.idOf(item)] = row;
        return _wrap(row, animation);
      },
      shrinkWrap: !widget.scrollable,
      physics: widget.scrollable ? null : const NeverScrollableScrollPhysics(),
      padding: widget.padding,
    );
  }
}

/// 包一层：点空白处收起键盘（文本框失焦）。
/// 用 translucent 而不是 opaque——子控件先命中并赢得手势竞技场，
/// 只有点在没有交互的区域时才由这层接手，不会吞掉正常点击。
class UnfocusOnTap extends StatelessWidget {
  const UnfocusOnTap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
