# CODEMAP

> 代码定位索引：概念对照 + 文件地图。只写位置不写设计（设计见 ARCHITECTURE.md 对应章节）。
> 结构变化（新建/移动/重命名文件、新增重要符号）时同步更新；只改行为不动结构时不碰本文件。

## 概念对照（产品概念 → 代码）

| 概念 | 符号 / 位置 |
|---|---|
| 本地库实例 / 打开位置 | `dbProvider`（app/providers.dart）→ `AppDatabase`（core/db/database.dart），文件 `app_flutter/whattodo.sqlite` |
| 表定义（任务 / 日程定义 / 实例 / 结算 / 聚焦 / 分享暂存 / 打卡） | `Tasks` `Schedules` `ScheduleInstances` `Settlements` `ActiveStates` `PendingShares` `DailyCheckins`（core/db/tables.dart）；行类型 `Task` `ScheduleDef` `ScheduleInstance` `Settlement` `ActiveState` `PendingShare` `CheckIn` |
| 领域枚举（tier / 强度 / 能量档 / 打卡 / 分享 kind） | `Tier` `Intensity` `EnergyLevel` `Mood` `ShareKind`（domain/entities/enums.dart） |
| 首启播种默认日程 | `defaultSchedules` / `seedDefaultSchedules`（core/db/seed.dart） |
| 设置（shared_preferences 键与默认值） | `Settings` / `SettingsNotifier` / `settingsProvider`（app/settings.dart） |
| LLM 客户端（OpenAI 兼容 / JSON 提取 / 检测连接） | `LlmClient` `chatJson` `ping` `extractJson` `LlmConfig`（core/llm/llm_client.dart）；`llmClientProvider`（app/providers.dart） |
| 主题种子色 / 色板 / 主题构造 | `buildTheme` `kThemeSeeds` `kDefaultThemeSeed(+Value)` `seedOr`（app/theme.dart） |
| tier 颜色 / DDL 紧急色 | `tierColor` / `kDdlSoonColor` / `kDdlOverdueColor`（app/theme.dart） |
| 路由（go_router）与路由观察者 | `routerProvider` / `routeObserver`（app/router.dart） |
| 列表/设置的视觉基元 | `SurfaceCard` `SectionHeader` `MetaChip` `GlassChip` `CircleAction` `FlowList` `EmptyHint` `TapBubble` `UnfocusOnTap` + 间距常量（app/ui_kit.dart） |
| App 入口 | `main` / `WhatTodoApp`（main.dart） |

## 文件地图

| 路径 | 职责 | 关键符号 |
|---|---|---|
| `app/lib/main.dart` | 入口：播种、ProviderContainer、MaterialApp.router、主题种子订阅 | `main` `WhatTodoApp` |
| `app/lib/app/providers.dart` | 共享 providers（库实例、LLM 客户端）+ 设置/主题导出 | `dbProvider` `llmClientProvider` |
| `app/lib/app/settings.dart` | 设置状态（shared_preferences 读写） | `Settings` `SettingsNotifier` `settingsProvider` |
| `app/lib/app/theme.dart` | Material 3 主题、种子色板、tier/DDL 色 | `buildTheme` `kThemeSeeds` `seedOr` `tierColor` |
| `app/lib/app/ui_kit.dart` | 列表/设置共用视觉基元 | `SurfaceCard` `SectionHeader` `FlowList` `kPagePadding` |
| `app/lib/app/router.dart` | 路由表与路由观察者 | `routerProvider` `routeObserver` |
| `app/lib/core/db/tables.dart` | drift 表定义（含枚举导出） | `Tasks` `Schedules` `ScheduleInstances` `Settlements` `ActiveStates` `PendingShares` `DailyCheckins` |
| `app/lib/core/db/database.dart` | drift 库、schema 版本、迁移、DAO | `AppDatabase` `newId` `countSchedules` `insertSchedule` `allSchedules` |
| `app/lib/core/db/seed.dart` | 首启播种默认日程 | `defaultSchedules` `seedDefaultSchedules` |
| `app/lib/core/llm/llm_client.dart` | dio + OpenAI 兼容调用、JSON 提取、重试 1 次 | `LlmClient` `chatJson` `ping` `extractJson` |
| `app/lib/domain/entities/enums.dart` | 领域枚举 | `Tier` `Intensity` `EnergyLevel` `Mood` `ShareKind` |
| `app/lib/features/home/home_page.dart` | 主页（M0 只有空状态与设置入口，推荐卡在 M4） | `HomePage` |
| `app/lib/features/settings/settings_page.dart` | 设置页：外观/AI 服务/解析 + 底部保存条 | `SettingsPage` `_SeedPicker` `_SaveBar` |
| `app/test/db/seed_test.dart` | 播种单测（内存库） | — |
