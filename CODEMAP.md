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
| 任务解析与预测（描述→结构化+默认值，一次调用） | `TaskParseResult` `parseTaskDescription` `taskParseFromJson`（domain/prediction/task_parse.dart）；表单入口 `parseTaskForForm`（app/parse_entry.dart） |
| prompt 正文与占位填充 | `Prompts` `fillPrompt`（domain/prompts.dart，正文在 assets/prompts/*.md）；动态片段 `currentTimeLine` `customPromptBlock` `exemplarsBlock`（domain/prompt_text.dart）；模型输出纠偏日志 `logLlmFixed`（domain/llm_note.dart） |
| 日程实例生成（定义→实例） | `DefGeneration` `GenWindow` `planWindows` `planHasWork` `generateInstances` `instanceGenPrompt` `dayStart`（domain/instance/instance_generator.dart，正文在 assets/prompts/instance.md）；生成器纯数据 `GeneratedInstance`（core/db/database.dart） |
| 实例生成控制器（窗口维护/退避/单定义重建/草稿预览） | `InstanceGenNotifier` `InstanceGenState` `instanceGenProvider` `kGenRetryBackoff` `needsGeneration` `pendingGenProvider` `instanceGenBannerVisibleProvider` `scheduleInstancesProvider` `allScheduleDefsProvider`（app/instance_gen.dart） |
| 任务状态派生（活跃/已完成/已删除） | 全量由列派生不设状态列：`watchActiveTasks` `watchCompletedTasks` `watchDeletedTasks` `softDeleteTask` `restoreTask` `completeTask` `undoCompleteTask`（core/db/database.dart） |
| 日程定义/实例 DAO | `watchSchedules` `watchAllSchedules` `softDeleteSchedule` `restoreSchedule` `applyGeneration` `watchInstancesOf` `watchNextInstanceOfEach` `scheduleById`（core/db/database.dart） |
| 通知与精确闹钟 | `AppNotifier` `init` `notificationsAllowed` `schedule` `cancel` `pendingIds`（core/notifications/notifier.dart）；跳系统通知设置 `openNotificationSettings`（core/notification_settings.dart，MethodChannel 在 MainActivity.kt） |
| 提醒期望集合（全量重算纯函数） | `PlannedReminder` `planReminders` `reminderId` `isPersistentReminderId` `reminderSegInstance` `reminderSegDdl` `maxPersistentReminders`（core/notifications/reminder_plan.dart） |
| 提醒全量重算（触发/防抖/收敛） | `ReminderSync` + `reminderSyncProvider`（core/notifications/reminder_sync.dart，装配在 app/providers.dart） |
| 主页红横幅（实例生成失败重试） | `instanceGenBannerVisibleProvider`（app/instance_gen.dart），展示在 home_page |
| 主题种子色 / 色板 / 主题构造 | `buildTheme` `kThemeSeeds` `kDefaultThemeSeed(+Value)` `seedOr`（app/theme.dart） |
| tier 颜色 / DDL 紧急色 / 卡片紧急色 | `tierColor` `kDdlSoonColor` `kDdlOverdueColor` `cardColor`（app/theme.dart） |
| 路由（go_router）与路由观察者 | `routerProvider` / `routeObserver`（app/router.dart） |
| 列表/设置的视觉基元 | `SurfaceCard` `SectionHeader` `MetaChip` `GlassChip` `CircleAction` `FlowList` `EmptyHint` `TapBubble` `UnfocusOnTap` + 间距常量（app/ui_kit.dart） |
| 任务标签与格式化 | `tierLabel` `intensityLabel` `formatDdl` `ddlTagStyle` `formatEstimate` `kDdlRemindLeads` `nearestDdlRemindLead` `ddlRemindLeadLabel` `kScheduleRemindLeads` `nearestScheduleRemind` `fmtInstanceStart`（app/ui_kit.dart） |
| 统一添加表单（任务/日程，胶囊切换） | `showAddForm` + `_AddForm` + `AddKind`（features/form/add_form.dart） |
| 任务列表三页 | `TaskListPage` `CompletedTasksPage` `DeletedTasksPage` + `activeTasksProvider` 等三个 StreamProvider（features/task_list/task_list_page.dart） |
| 日程列表三页 | `ScheduleListPage` `DeletedSchedulesPage` `EndedSchedulesPage` + `schedulesProvider` 等四个 StreamProvider（features/schedule/schedule_page.dart） |
| 设置页提醒分组（权限状态/EMUI 说明/消退档位） | `_notifPermissionRow` `kReminderTimeoutSecs` `reminderTimeoutLabel`（features/settings/settings_page.dart） |
| App 入口与装配 | `main`（通知初始化+权限申请、窗口维护定时器、ReminderSync 启动）`_watchInstanceWindow` / `WhatTodoApp`（main.dart） |

## 文件地图

| 路径 | 职责 | 关键符号 |
|---|---|---|
| `app/lib/main.dart` | 入口：播种、prompt 加载、通知初始化与权限申请、窗口维护定时器、ReminderSync、ProviderContainer、MaterialApp.router、主题种子订阅 | `main` `_watchInstanceWindow` `WhatTodoApp` |
| `app/lib/app/providers.dart` | 共享 providers（库实例、LLM 客户端、提醒重算）+ 设置/主题导出 | `dbProvider` `llmClientProvider` `reminderSyncProvider` |
| `app/lib/app/settings.dart` | 设置状态（shared_preferences 读写） | `Settings` `SettingsNotifier` `settingsProvider` |
| `app/lib/app/instance_gen.dart` | 实例生成控制器与红横幅判定 | `InstanceGenNotifier` `instanceGenProvider` `pendingGenProvider` |
| `app/lib/app/theme.dart` | Material 3 主题、种子色板、tier/DDL 色 | `buildTheme` `kThemeSeeds` `seedOr` `tierColor` |
| `app/lib/app/ui_kit.dart` | 列表/设置共用视觉基元；任务/日程标签与格式化 | `SurfaceCard` `SectionHeader` `FlowList` `kPagePadding` `tierLabel` `formatDdl` `kDdlRemindLeads` `kScheduleRemindLeads` `fmtInstanceStart` |
| `app/lib/app/router.dart` | 路由表与路由观察者 | `routerProvider` `routeObserver` |
| `app/lib/core/db/tables.dart` | drift 表定义（含枚举导出） | `Tasks` `Schedules` `ScheduleInstances` `Settlements` `ActiveStates` `PendingShares` `DailyCheckins` |
| `app/lib/core/db/database.dart` | drift 库、schema 版本、迁移、任务/日程 DAO、生成器纯数据 | `AppDatabase` `newId` `countSchedules` `insertSchedule` `allSchedules`；任务：`createTask` `updateTask` `watchActiveTasks` `softDeleteTask` `restoreTask` `completeTask` `recentTasks` `spentMinutesOf`；日程：`watchSchedules` `applyGeneration` `softDeleteSchedule` `upcomingRemindInstances` `ddlReminderTasks`；`GeneratedInstance` |
| `app/lib/core/db/seed.dart` | 首启播种默认日程 | `defaultSchedules` `seedDefaultSchedules` |
| `app/lib/core/llm/llm_client.dart` | dio + OpenAI 兼容调用、JSON 提取、重试 1 次 | `LlmClient` `chatJson` `ping` `extractJson` |
| `app/lib/core/notifications/notifier.dart` | 系统通知 + 精确闹钟注册（高重要性渠道） | `AppNotifier` `init` `notificationsAllowed` `schedule` `pendingIds` |
| `app/lib/core/notifications/reminder_plan.dart` | 提醒期望集合纯函数（号段派生 id、排序、封顶） | `PlannedReminder` `planReminders` `reminderId` `maxPersistentReminders` |
| `app/lib/core/notifications/reminder_sync.dart` | 提醒全量重算（触发源防抖、回前台补齐） | `ReminderSync` `sync` |
| `app/lib/core/notification_settings.dart` | 跳系统通知设置（MethodChannel whattodo/notify） | `openNotificationSettings` |
| `app/lib/domain/entities/enums.dart` | 领域枚举 | `Tier` `Intensity` `EnergyLevel` `Mood` `ShareKind` |
| `app/lib/domain/instance/instance_generator.dart` | 实例生成纯函数（窗口规划/prompt/容错） | `planWindows` `generateInstances` `instanceGenPrompt` `DefGeneration` |
| `app/lib/features/home/home_page.dart` | 主页（M0-M2：+ 录入、任务列表/日程/设置入口、生成失败红横幅；推荐卡在 M4） | `HomePage` |
| `app/lib/features/form/add_form.dart` | 统一添加/编辑表单（任务+日程，底部弹层） | `showAddForm` `AddKind` |
| `app/lib/features/task_list/task_list_page.dart` | 任务列表三页（活跃/已完成/已删除） | `TaskListPage` `CompletedTasksPage` `DeletedTasksPage` |
| `app/lib/features/schedule/schedule_page.dart` | 日程列表三页（普通/已删除/已结束） | `ScheduleListPage` `DeletedSchedulesPage` `EndedSchedulesPage` |
| `app/lib/features/settings/settings_page.dart` | 设置页：外观/AI 服务/解析/提醒 + 底部保存条 + 消退档位 | `SettingsPage` `_SeedPicker` `_SaveBar` `kReminderTimeoutSecs` |
| `app/lib/app/parse_entry.dart` | 表单解析入口（db+设置+LLM 装配） | `parseTaskForForm` |
| `app/lib/domain/prediction/task_parse.dart` | 任务解析与预测（纯函数） | `TaskParseResult` `taskParseFromJson` |
| `app/lib/domain/prompts.dart` | prompt 正文加载与占位填充 | `Prompts` `fillPrompt` |
| `app/lib/domain/prompt_text.dart` | prompt 动态片段（时间/补充说明/范例表） | `currentTimeLine` `exemplarsBlock` `kExemplarsBudget` |
| `app/lib/domain/llm_note.dart` | 模型输出纠偏日志 | `logLlmFixed` |
| `app/test/flutter_test_config.dart` | 全部测试的统一前置（加载 prompt assets） | `testExecutable` |
| `app/test/db/seed_test.dart` | 播种单测（内存库） | — |
| `app/test/db/task_dao_test.dart` | 任务 DAO 单测（内存库） | — |
| `app/test/db/schedule_dao_test.dart` | 日程 DAO 单测（视图过滤/生成替换/软删清实例） | — |
| `app/test/domain/task_parse_test.dart` | 解析容错单测 | — |
| `app/test/domain/prompt_text_test.dart` | 范例表截断/片段/填充单测 | — |
| `app/test/app/instance_gen_test.dart` | 生成控制器单测（退避/失败留痕/窗口规划/容错） | — |
| `app/test/notifications/reminder_plan_test.dart` | 提醒期望集合单测（号段/过滤/封顶） | — |
