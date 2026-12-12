import 'package:flutter/material.dart';

import 'theme.dart' show kDefaultThemeSeed, kStartColor, tierColor;
import '../domain/entities/enums.dart';

/// App 图标（牌堆 + 勾）：与 `design/logo/03-stack-check.svg` 同一套几何，
/// 直接画在 512 坐标系里再按 size 缩放，所以和启动图标、商店图标永远一致。
/// [background] 为 null 时只画牌堆（贴在深色/图片上时用）。
/// 改几何要同时改 res/drawable/ic_launcher_foreground.xml（及 monochrome）与主稿 SVG。
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.background = kDefaultThemeSeed,
  });
  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _LogoPainter(background)),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.background);
  final Color? background;

  static const _cards = [
    (Rect.fromLTWH(132, 181, 186, 212), Tier.task), // 后层：蓝
    (Rect.fromLTWH(163, 150, 186, 212), Tier.project), // 中层：紫
    (Rect.fromLTWH(194, 119, 186, 212), null), // 顶牌：白
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512);
    if (background case final bg?) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, 0, 512, 512, const Radius.circular(112)),
        Paint()..color = bg,
      );
    }
    for (final (rect, tier) in _cards) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(27)),
        Paint()..color = tier == null ? Colors.white : tierColor(tier),
      );
    }
    final check = Path()
      ..moveTo(247, 220)
      ..lineTo(282, 259)
      ..lineTo(334, 188);
    canvas.drawPath(
      check,
      Paint()
        ..color = kStartColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) =>
      old.background != background;
}
