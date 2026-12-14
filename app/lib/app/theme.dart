import 'package:flutter/material.dart';

import '../core/db/database.dart' show Task;
import '../domain/entities/enums.dart';

/// 精力档决定全局主题色（§11）：切档即整棵树换肤，不设独立的主题色设置
Color energySeed(EnergyLevel e) => switch (e) {
  EnergyLevel.full => const Color(0xFF5FB49C), // 绿（薄荷）
  EnergyLevel.normal => const Color(0xFF4F8FD4), // 蓝（天蓝）
  EnergyLevel.low => const Color(0xFFC2584C), // 红（砖红）
};

/// 中精力档（默认档）的种子色：AppLogo 默认底色、buildTheme 缺省参数等
/// 无处取档时的兜底
const Color kDefaultThemeSeed = Color(0xFF4F8FD4);

/// 日程色（绿，与系统日历镜像分组同色）：日程表单面板的主题色
const Color kScheduleSeed = Color(0xFF5FB49C);

/// Material 3 清新浅色主题：底色取种子极浅调，控件取自 colorScheme
ThemeData buildTheme([Color seed = kDefaultThemeSeed]) {
  final bg = Color.lerp(Colors.white, seed, 0.10)!;
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.12)),
  );
  return ThemeData(
    useMaterial3: true,
    colorSchemeSeed: seed,
    brightness: Brightness.light,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Color.lerp(Colors.white, seed, 0.05),
    ),
    // 输入框统一填充圆角皮：设置页/表单/各处 TextField 共用
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Color.lerp(Colors.white, seed, 0.03),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: seed, width: 1.6),
      ),
    ),
    fontFamilyFallback: const ['Noto Sans SC', 'Microsoft YaHei'],
  );
}

/// 列表/卡片里的属性色：tier 定色相
Color tierColor(Tier t) => switch (t) {
  Tier.chore => const Color(0xFF7FC8A9), // 薄荷绿
  Tier.task => const Color(0xFF6FA8DC), // 天蓝
  Tier.project => const Color(0xFFB08BD4), // 淡紫
};

/// 强度色：低→高依次转暖，与 tier 的青/蓝/紫拉开（标签底色取它的浅调）
Color intensityColor(Intensity i) => switch (i) {
  Intensity.low => const Color(0xFF4FA98C), // 凉青
  Intensity.medium => const Color(0xFFC98A21), // 琥珀
  Intensity.high => const Color(0xFFC2584C), // 砖红
};

/// 卡片左侧色条用的紧急色：tier 定色相，DDL 临期加深、过期变红
Color cardColor(Task t, {DateTime? now}) {
  final base = tierColor(t.tier);
  final ddl = t.ddl;
  if (ddl == null) return base;
  final left = ddl.difference(now ?? DateTime.now());
  if (left.isNegative) return kDdlOverdueColor;
  if (left.inHours < 24) {
    return Color.lerp(base, kDdlOverdueColor, 0.45)!;
  }
  if (left.inHours < 72) {
    return Color.lerp(base, kDdlOverdueColor, 0.2)!;
  }
  return base;
}

/// 卡片列表里左侧色条用的紧急色（DDL 分级，ARCH §11）
const kDdlSoonColor = Color(0xFFC77700);
const kDdlOverdueColor = Color(0xFFE57373);

/// 图标里的「完成勾」绿（与 design/logo/03-stack-check.svg 同值）
const kStartColor = Color(0xFF34C759);
