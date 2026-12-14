# CODEMAP

> 代码定位索引：概念对照 + 文件地图。只写位置不写设计（设计见 ARCHITECTURE.md 对应章节）。
> 结构变化（新建/移动/重命名文件、新增重要符号）时同步更新；只改行为不动结构时不碰本文件。

## 概念对照（产品概念 → 代码）

| 概念 | 符号 / 位置 |
|---|---|
| 本地库实例 / 打开位置 | `dbProvider`（app/providers.dart）→ `AppDatabase`（core/db/database.dart），文件 `app_flutter/whattodo.sqlite` |
| 表定义（任务 / 日程定义 / 实例 / 结算 / 聚焦 / 分享暂存） | `Tasks` `Schedules` `ScheduleInstances` `Settlements` `ActiveStates` `PendingShares`（core/db/tables.dart）；行类型 `Task` `ScheduleDef` `ScheduleInstance` `Settlement` `ActiveState` `PendingShare` |
| 领域枚举（tier / 强度 / 能量档 / 分享 kind） | `Tier` `Intensity` `EnergyLevel` `ShareKind`（domain/entities/enums.dart） |
| 首启播种默认日程 | `defaultSchedules` / `seedDefaultSchedules`（core/db/seed.dart） |
| 设置（shared_preferences 键与默认值） | `Settings` / `SettingsNotifier` / `settingsProvider`（app/settings.dart） |
| LLM 客户端（OpenAI 兼容 / JSON 提取 / 检测连接） | `LlmClient` `chatJson` `ping` `extractJson` `LlmConfig`（core/llm/llm_client.dart）；`llmClientProvider`（app/providers.dart） |
| 任务解析与预测（描述→结构化+默认值，一次调用） | `TaskParseResult` `parseTaskDescription` `taskParseFromJson`（domain/prediction/task_parse.dart）；表单入口 `parseTaskForForm`（app/parse_entry.dart） |
| prompt 正文与占位填充 | `Prompts` `fillPrompt`（domain/prompts.dart，正文在 assets/prompts/*.md）；动态片段 `currentTimeLine` `customPromptBlock` `exemplarsBlock`（domain/prompt_text.dart）；模型输出纠偏日志 `logLlmFixed`（domain/llm_note.dart） |
| 日程实例生成（定义→实例+名字） | `DefGeneration`（含定义 title）`GenWindow` `planWindows` `planHasWork` `generateInstances` `instanceGenPrompt` `dayStart`（domain/instance/instance_generator.dart，正文在 assets/prompts/instance.md）；生成器纯数据 `GeneratedInstance`（core/db/database.dart） |
| 实例生成控制器（窗口维护/退避/单定义重建/草稿预览） | `InstanceGenNotifier` `InstanceGenState` `instanceGenProvider` `kGenRetryBackoff` `needsGeneration` `pendingGenProvider` `instanceGenBannerVisibleProvider` `scheduleInstancesProvider` `allScheduleDefsProvider`（app/instance_gen.dart） |
| 任务状态派生（活跃/已完成/已删除） | 全量由列派生不设状态列：`watchActiveTasks` `watchCompletedTasks` `watchDeletedTasks` `softDeleteTask` `restoreTask` `completeTask` `undoCompleteTask`（core/db/database.dart） |
| 聚焦态与结算 DAO | `startFocus` `clearFocus` `settleFocus` `restoreFocus` `activeStateRow` `watchActiveState` `taskById` `watchTask` `kActiveStateId`（core/db/database.dart） |
| 结算判定与步进（纯函数） | `SettlementMode` `isForgetfulSpan` `settlementMode` `settlementBase` `settlementSteps` `stepMinutes` `kSubtractSteps` `kAddSteps` `kSessionCap` `kTaskOvershootRatio` `kRoundMinutes` `kEscapeGrace` `isEscapeGrace`（domain/settlement/settlement.dart） |
| 聚焦状态与进出入口 | `activeStateProvider` `focusedTaskProvider` `initialLocationProvider` `kActiveRoute` `enterFocus` `leaveFocus`（app/focus.dart） |
| Active 页与结算抽屉 | `ActivePage` `_TopBar` `_SettleButton` `kChargeDuration`（features/active/active_page.dart）；`SettlementPanel` `stepLabel` `formatSpan`（features/active/settlement_panel.dart） |
| 日程定义/实例 DAO | `watchSchedules` `watchAllSchedules` `softDeleteSchedule` `restoreSchedule` `applyGeneration` `setInstancesRemind` `watchInstancesOf` `watchNextInstanceOfEach` `scheduleById`（core/db/database.dart） |
| 日程名称兜底/清洗（定义级名字） | `scheduleTitleOf`（domain/schedule_title.dart） |
| 定义 id → 名字映射（空档提示用） | `scheduleTitleMapProvider`（features/home/home_providers.dart） |
| 日历镜像收敛规划（纯函数） | `MirrorEvent` `MirrorEventKind` `MirrorPlan` `planMirror` `instanceMirrorEvents` `taskDdlMirrorEvents` `kDefaultDdlRemindLeadMin`（core/calendar/mirror_plan.dart） |
| 日历镜像同步（分组/权限/收敛/防抖） | `CalendarMirrorSync` + `calendarMirrorSyncProvider`（core/calendar/mirror_sync.dart，装配在 app/providers.dart） |
| 推荐漏斗（纯函数） | `recommend` `RecommendContext` `RecommendResult` `ScoreWeights` `kWeights` `kRecommendSlots` `scoreTask` `energyScore` `gapScore` `nearDdlScore` `recencyScore` `isUrgent` `minutesUntilNextInstance` `nextStartToday` `nextInstanceToday` `fmtGapHours`（domain/recommend/recommend.dart） |
| 主页状态（今日实例/跳过队列/精力档/推荐结果/30 分钟节拍） | `todayInstancesProvider` `SkippedQueue` `skippedProvider` `EnergyNotifier` `energyProvider` `recommendProvider` `HomeTick` `homeTickProvider` `kHomeRefreshPeriod`（features/home/home_providers.dart） |
| 精力档文案与图标 / 强度图标 | `energyLabel` `energyIcon` `intensityLabel` `intensityIcon`（app/ui_kit.dart） |
| 主页红横幅（实例生成失败重试） | `instanceGenBannerVisibleProvider`（app/instance_gen.dart），展示在 home_page |
| 主题构造（种子色由精力档决定，表单面板另按内容分化） | `buildTheme` `energySeed` `kDefaultThemeSeed` `kScheduleSeed`（app/theme.dart） |
| tier 颜色 / DDL 紧急色 / 卡片紧急色 | `tierColor` `kDdlSoonColor` `kDdlOverdueColor` `cardColor`（app/theme.dart） |
| 路由（go_router）与路由观察者 | `routerProvider` / `routeObserver` / `rootNavigatorKey`（app/router.dart） |
| 列表/设置的视觉基元 | `SurfaceCard` `SectionHeader` `MetaChip` `GlassChip` `CircleAction` `FlowList` `EmptyHint` `TapBubble` `UnfocusOnTap` + 间距常量（app/ui_kit.dart） |
| 任务标签与格式化 | `TaskTagRow`（卡片四栏 tag 行，任务列表与主页共用）+ `tierLabel` `intensityLabel` `formatDdl` `ddlTagStyle` `formatEstimate` `formatLastAdvanced` `kDdlRemindLeads` `nearestDdlRemindLead` `ddlRemindLeadLabel` `kScheduleRemindLeads` `nearestScheduleRemind` `fmtInstanceStart`（app/ui_kit.dart） |
| 统一添加表单（任务/日程，胶囊切换） | `showAddForm` + `_AddForm` + `AddKind`（features/form/add_form.dart） |
| 任务列表三页 | `TaskListPage` `CompletedTasksPage` `DeletedTasksPage` + 分组条目 `_Row` `_GroupRow` `_TaskRow` `_groupByTier` `_GroupHeader` + `activeTasksProvider` 等三个 StreamProvider（features/task_list/task_list_page.dart） |
| 日程列表三页 | `ScheduleListPage` `DeletedSchedulesPage` `EndedSchedulesPage` + `schedulesProvider` 等四个 StreamProvider（features/schedule/schedule_page.dart） |
| 分享接收（系统 intent → 文字/图片路径） | `ShareIntake` `SharedPayload`（core/sharing/share_intake.dart） |
| 分享图片私有副本（cacheDir → appSupport/shares/<id>） | `ShareFiles` `adopt` `purge` `purgeOrphans`（core/sharing/share_files.dart） |
| 分享图片 → data URL（缩到 1280 长边） | `ImageBatch` `imageDataUrls`（core/sharing/image_payload.dart） |
| 分享解析（kind 判定 + 任务/日程草稿，一次调用） | `ShareTaskDraft` `ShareScheduleDraft` `ShareParseResult` `parseShare`（domain/share/share_parse.dart，正文 assets/prompts/share.md） |
| 分享闭环状态源（落盘/解析/失败重试/出队） | `ShareNotifier` `ShareState` `ShareRequest` `ShareOutcome` `shareProvider` `shareImagesLost`（features/share/share_controller.dart） |
| 分享暂存 DAO 与幂等键 | `insertPendingShare` `unfinishedShares` `setPendingParsed` `deletePendingShare` `shareTaskId` `shareScheduleId` `shareResolved`（core/db/database.dart） |
| 设置页日历分组（权限状态/引导） | `_calPermissionRow` `_openCalendarSettings`（features/settings/settings_page.dart） |
| App 入口与装配 | `main`（播种、prompt 加载、日历权限申请、冷启动落点、窗口维护定时器、镜像启动）`_watchInstanceWindow` / `WhatTodoApp`（main.dart） |

## 文件地图

| 路径 | 职责 | 关键符号 |
|---|---|---|
| `app/lib/main.dart` | 入口：播种、prompt 加载、日历权限、冷启动落点（有聚焦行直达 Active）、窗口维护定时器、镜像启动、分享接收启动、分享快捷表单入口、ProviderContainer、MaterialApp.router、主题种子订阅 | `main` `_watchInstanceWindow` `WhatTodoApp` `_maybeShowShareForm` |
| `app/lib/app/providers.dart` | 共享 providers（库实例、LLM 客户端、日历镜像）+ 设置/主题导出 | `dbProvider` `llmClientProvider` `calendarMirrorSyncProvider` |
| `app/lib/app/settings.dart` | 设置状态（shared_preferences 读写） | `Settings` `SettingsNotifier` `settingsProvider` |
| `app/lib/app/instance_gen.dart` | 实例生成控制器与红横幅判定 | `InstanceGenNotifier` `instanceGenProvider` `pendingGenProvider` |
| `app/lib/app/focus.dart` | 聚焦态 providers + 进入/退出入口 + 冷启动落点 | `activeStateProvider` `focusedTaskProvider` `initialLocationProvider` `enterFocus` `leaveFocus` `kActiveRoute` |
| `app/lib/app/theme.dart` | Material 3 主题、种子色板、tier/DDL 色 | `buildTheme` `kThemeSeeds` `seedOr` `tierColor` |
| `app/lib/app/ui_kit.dart` | 列表/设置共用视觉基元；任务/日程标签与格式化 | `SurfaceCard` `SectionHeader` `FlowList` `kPagePadding` `tierLabel` `formatDdl` `kDdlRemindLeads` `kScheduleRemindLeads` `fmtInstanceStart` |
| `app/lib/app/router.dart` | 路由表、路由观察者、根 Navigator key | `routerProvider` `routeObserver` `rootNavigatorKey` |
| `app/lib/core/db/tables.dart` | drift 表定义（含枚举导出） | `Tasks` `Schedules` `ScheduleInstances` `Settlements` `ActiveStates` `PendingShares` |
| `app/lib/features/share/share_controller.dart` | 分享闭环：接收 → 落盘 → 解析 → 出队 | `ShareNotifier` `shareProvider` `ShareOutcome` |
| `app/lib/core/sharing/share_intake.dart` | 系统分享接收（冷启动 + 运行中） | `ShareIntake` `SharedPayload` |
| `app/lib/core/sharing/share_files.dart` | 分享图片私有副本与孤儿清理 | `ShareFiles` |
| `app/lib/core/sharing/image_payload.dart` | 图片 → OpenAI data URL | `imageDataUrls` `ImageBatch` |
| `app/lib/domain/share/share_parse.dart` | 分享解析（kind + 草稿 + 容错回读） | `parseShare` `ShareParseResult` `ShareTaskDraft` `ShareScheduleDraft` |
| `app/lib/core/db/database.dart` | drift 库、schema 版本、迁移、任务/日程/分享暂存 DAO、生成器纯数据 | `AppDatabase` `newId` `countSchedules` `insertSchedule` `allSchedules`；任务：`createTask` `updateTask` `watchActiveTasks` `softDeleteTask` `restoreTask` `completeTask` `recentTasks` `spentMinutesOf`；日程：`watchSchedules` `applyGeneration` `softDeleteSchedule` `activeTasksWithDdl` `allInstances` `watchInstancesBetween` `setInstanceSystemEventIds` `setTaskSystemEventIds`；`GeneratedInstance`；导出 `exportSnapshot`（VACUUM INTO 快照） |
| `app/lib/core/db/seed.dart` | 首启播种默认日程 | `defaultSchedules` `seedDefaultSchedules` |
| `app/lib/core/llm/llm_client.dart` | dio + OpenAI 兼容调用、JSON 提取、重试 1 次 | `LlmClient` `chatJson` `ping` `extractJson` |
| `app/lib/core/calendar/mirror_plan.dart` | 镜像收敛规划纯函数（期望集合 × 实际 id） | `MirrorEvent` `planMirror` `instanceMirrorEvents` `taskDdlMirrorEvents` |
| `app/lib/core/calendar/mirror_sync.dart` | 日历镜像全量收敛（分组收养/权限/防抖/写回 id） | `CalendarMirrorSync` `sync` `mirrorCalendarName` |
| `app/lib/domain/entities/enums.dart` | 领域枚举 | `Tier` `Intensity` `EnergyLevel` `ShareKind` |
| `app/lib/domain/settlement/settlement.dart` | 结算异常判定、步进基准、返回键宽容期（纯函数） | `SettlementMode` `isForgetfulSpan` `settlementBase` `settlementSteps` `isEscapeGrace` |
| `app/lib/domain/instance/instance_generator.dart` | 实例生成纯函数（窗口规划/prompt/容错/定义短名） | `planWindows` `generateInstances` `instanceGenPrompt` `DefGeneration` |
| `app/lib/domain/schedule_title.dart` | 日程名称兜底与清洗 | `scheduleTitleOf` |
| `app/lib/features/home/home_page.dart` | 主页（空档提示/精力档/推荐卡/换一批/红横幅） | `HomePage` `_GapHint` `_EnergySwitch` `_RecommendCard` `_RecommendHeader` |
| `app/lib/features/home/home_providers.dart` | 主页状态源（今日实例、跳过队列、精力档、推荐结果、30 分钟节拍） | `recommendProvider` `energyProvider` `skippedProvider` `todayInstancesProvider` `homeTickProvider` |
| `app/lib/features/active/active_page.dart` | Active 聚焦页（×/编辑、标题+描述+走时、按住充能涨到外圈的结算圆钮、展开半屏抽屉、返回键拦截） | `ActivePage` `_TopBar` `_SettleButton` `kChargeDuration` |
| `app/lib/features/active/settlement_panel.dart` | 双模式步进结算抽屉内容（模式已定、步进按钮、确认） | `SettlementPanel` `stepLabel` `formatSpan` |
| `app/lib/features/form/add_form.dart` | 统一添加/编辑表单（任务+日程，底部弹层）+ 分享快捷表单（取消丢弃/确认建立） | `showAddForm` `AddKind` `_submitShare` |
| `app/lib/features/task_list/task_list_page.dart` | 任务列表三页（活跃按属性分组/已完成/已删除） | `TaskListPage` `CompletedTasksPage` `DeletedTasksPage` `_groupByTier` `_GroupHeader` |
| `app/lib/features/schedule/schedule_page.dart` | 日程列表三页（普通/已删除/已结束） | `ScheduleListPage` `DeletedSchedulesPage` `EndedSchedulesPage` |
| `app/lib/features/settings/settings_page.dart` | 设置页：AI 服务/解析/日历/数据导出 + 底部保存条 | `SettingsPage` `_SaveBar` `_calPermissionRow` `_export` |
| `app/lib/app/parse_entry.dart` | 表单解析入口（db+设置+LLM 装配） | `parseTaskForForm` |
| `app/lib/domain/prediction/task_parse.dart` | 任务解析与预测（纯函数） | `TaskParseResult` `taskParseFromJson` |
| `app/lib/domain/prompts.dart` | prompt 正文加载（task/instance/share）与占位填充 | `Prompts` `fillPrompt` |
| `app/lib/domain/prompt_text.dart` | prompt 动态片段（时间/补充说明/范例表） | `currentTimeLine` `exemplarsBlock` `kExemplarsBudget` |
| `app/lib/domain/llm_note.dart` | 模型输出纠偏日志 | `logLlmFixed` |
| `app/test/flutter_test_config.dart` | 全部测试的统一前置（加载 prompt assets） | `testExecutable` |
| `app/test/db/seed_test.dart` | 播种单测（内存库） | — |
| `app/test/db/task_dao_test.dart` | 任务 DAO 单测（内存库） | — |
| `app/test/db/schedule_dao_test.dart` | 日程 DAO 单测（视图过滤/生成替换/软删清实例） | — |
| `app/test/domain/task_parse_test.dart` | 解析容错单测 | — |
| `app/test/domain/prompt_text_test.dart` | 范例表截断/片段/填充单测 | — |
| `app/test/app/instance_gen_test.dart` | 生成控制器单测（退避/失败留痕/窗口规划/容错） | — |
| `app/test/calendar/mirror_plan_test.dart` | 镜像收敛规划单测（建删/提醒提前量/DDL 点事件） | — |
| `app/test/domain/recommend_test.dart` | 推荐漏斗单测（保底/打分/跳过/空档） | — |
| `app/test/domain/settlement_test.dart` | 结算单测（异常判定/取整基准/步进/宽容期） | — |
| `app/test/db/focus_dao_test.dart` | 聚焦与结算 DAO 单测（进出/落库/删聚焦中任务/失效恢复） | — |
| `app/test/db/export_test.dart` | 快照导出与 v3→v4 迁移单测 | — |
| `app/test/domain/share_parse_test.dart` | 分享解析容错/回读、幂等键、暂存 DAO 单测 | — |
