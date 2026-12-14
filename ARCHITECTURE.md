# WhatTodo-v2 架构设计

> 依据 DESIGN.md 制定。单机应用，无自建后端，唯一网络依赖是用户自备的 LLM API。当前进度与遗留见 STATUS.md。

## 1. 技术选型

| 项 | 选择 |
|---|---|
| 框架 | **Flutter (Dart)** |
| 包名 | `dev.whattodo.app`（与 v1 同名，覆盖安装；无数据迁移，升级即清库重建） |
| 状态管理 | Riverpod |
| 本地数据库 | drift (SQLite) |
| 路由 | go_router |
| 网络 | dio |
| 分享接收 | receive_sharing_intent |
| 提醒 | 系统日历事件自带提醒（见 §8/§9） |
| 系统日历 | device_calendar_plus（镜像写入，见 §8） |
| 键值存储 | shared_preferences（设置项，随软件更新保留） |

**LLM 接入方式**：OpenAI 兼容协议（`baseURL + apiKey + model` 均在设置页配置），兼容 GLM / OpenAI / DeepSeek 等。截图分享的多模态调用用同一个模型（需支持视觉），不单独配置 vision 模型。

## 2. 总体架构

本地优先（local-first），所有数据在本机 SQLite，单设备单用户。LLM 只做两类事：

- **解析**：任务描述 / 分享内容 → 结构化字段与默认值（预测打包在同一次调用，见 §5.1）
- **实例生成**：日程定义 → 未来实例（见 §5.2）

主页推荐排序 **本地确定性规则**（见 §6），不调 LLM。解析与实例生成失败无降级：界面红色横幅、点击重试。核心功能离线可用。

```
┌────────────────────────────────────────────────┐
│  UI 层 (features/)                             │
│  主页(推荐卡+精力档)│Active聚焦页│添加表单│列表│复盘│设置 │
├────────────────────────────────────────────────┤
│  领域层 (domain/，纯 Dart 可单测)               │
│  推荐漏斗│结算判定与步进│实例生成│解析预测│分享解析│
├────────────────────────────────────────────────┤
│  数据/服务层 (core/)                            │
│  drift DB│LLM 客户端│分享接收│系统日历镜像（含提醒）│
└────────────────────────────────────────────────┘
```

## 3. 目录结构

```
app/
  lib/
    main.dart
    app/                      # 入口、路由、Material 3 主题、共享 providers
    core/
      db/                     # drift 表定义、DAO、迁移
      llm/                    # LlmClient(dio + OpenAI 兼容)、JSON 提取校验
      sharing/                # 分享 Intent 接收、图片私有副本
      calendar/               # 系统日历镜像（纯函数规划 + 全量收敛，含提醒）
    domain/
      entities/               # 领域枚举与共享值类型（drift 行类型由 core/db 生成）
      recommend/              # 推荐漏斗（紧急保底 + 多维打分，纯函数）
      settlement/             # 结算异常判定、步进基准（纯函数）
      instance/               # 日程实例生成：定义→实例的 LLM 调用与缓存窗口管理
      prediction/             # 描述→结构化 + 默认值预测
      share/                  # 分享解析（kind 判定 + 结构化草稿）
    features/
      home/                   # 首页：空档提示、精力档、3 张推荐卡、换一批
      active/                 # Active 聚焦页 + 步进结算器
      form/                   # 统一添加/编辑表单（含分享快捷表单）
      share/                  # 分享队列与解析进度（app 级状态源）
      task_list/              # 任务列表（已完成/已删除/项目结项）
      schedule/               # 日程列表（已删除/已结束）
      review/                 # 能量账单复盘 + 每日打卡
      settings/               # LLM 配置、自定义提示词、日历权限
  test/                       # 纯函数单测 + widget 测试
```

## 4. 数据模型（drift 表）

### tasks 任务

| 字段 | 类型 | 说明 |
|---|---|---|
| id | String (uuid) | |
| description | String? | 自然语言描述；解析时的原文上下文 |
| title | String | LLM 提取的短标题，卡片/列表显示，可手改 |
| tier | int 0/1/2 | 琐事 / 任务 / 项目 |
| intensity | int 0/1/2 | 强度：低 / 中 / 高 |
| estimateMinutes | int? | 任务=单次预计耗时；项目=单次建议投入块；琐事=null |
| ddl | DateTime? | LLM 解析预填，表单可手改 |
| remindAtDdl | bool | DDL 是否提醒（默认值由 AI 预测，可改） |
| ddlRemindLeadMin | int? | DDL 提前多久提醒 |
| createdAt / completedAt / deletedAt | DateTime? | deletedAt 置位 = 软删除，行从各视图隐藏；恢复 = 清 deletedAt（完成与否由 completedAt 照旧派生），与日程同一套机制 |
| lastAdvancedAt | DateTime? | 最近推进时刻（结算时刷新；推荐冷却分输入） |
| systemEventId | String? | 系统日历镜像事件 id（DDL 点事件，见 §8） |

- 任务状态不设列，全量派生：完成 = completedAt 非空；聚焦中 = active_state.taskId 指向本行；软删除 = deletedAt 非空；其余即推荐池中的待办。
- 项目累计已投入时长 = 按 taskId 聚合 settlements，不设列。
- 今日清理琐事数 = tier=0 且 completedAt 落在当日，不设列。
- 琐事在首页卡片直接勾选完成：completedAt = now，不写结算流水。
- 删除：软删只置 deletedAt；删除聚焦中的任务先清 active_state（不记时长），再置 deletedAt。
- 项目结项（任务列表入口）：completedAt = now，不经结算器。

### schedules 日程（定义）

| 字段 | 类型 | 说明 |
|---|---|---|
| id / description | | 描述含发生时间与重复模式的一切语义 |
| title | String | 定义级短名：LLM 从描述提炼，表单里可手改（改过即 dirty，重解析不覆盖）；生成轮次不写它 |
| remindBeforeStartMin | int? | 开始前多少分钟提醒；null = 不提醒，0 = 开始时刻提醒（=「开始时」） |
| ended | bool | LLM 判定该日程未来不再有任何实例 |
| generatedUntil | DateTime? | 内部簿记：实例已生成到哪一天，决定全量重建还是跨天只补最远一天；null = 还没生成过 |
| deletedAt | DateTime? | 软删除；删除时清掉未来实例与系统日历镜像，撤销删除时重新生成 |

> 首启播种「吃饭/睡觉」等默认重复日程，与普通日程同表同待遇。

### schedule_instances 日程实例

| 字段 | 类型 | 说明 |
|---|---|---|
| id / scheduleId | String | |
| start | DateTime | 具体日期时间 |
| end | DateTime? | 可空（没有明确结束时间的日程） |
| remindBeforeStartMin | int? | 生成时从定义继承（含 0） |
| systemEventId | String? | 系统日历镜像事件的 id（见 §8） |

实例由 LLM 从定义生成，覆盖未来 `instanceCacheDays`（默认 30）天。用户只能修改定义，不能修改实例。**名字属于定义**：实例只有时间，展示处（列表/日历镜像/主页空档提示/表单预览）一律取定义 title。

### settlements 结算流水

Active 聚焦页结算的产物，能量账单与项目累计的记账单位。

| 字段 | 类型 | 说明 |
|---|---|---|
| id / taskId | String | |
| startedAt / endedAt | DateTime | 本次聚焦的进入时刻与账面结束时刻 |
| effectiveMinutes | int | 步进结算器确认的有效分钟数 |

- **endedAt = startedAt + effectiveMinutes（账面区间），不存结算墙钟**。正常结算：实际时长取整后步进式减，endedAt 随确认时长同步；补结算：从 0 步进式加，endedAt 由追认时长估算，不随结算动作拖到次日。
- 能量账单按 startedAt 所在日归账。

### active_state 聚焦状态（单行内部表）

| 字段 | 说明 |
|---|---|
| id | 固定 `current` |
| taskId | 正在聚焦的任务 |
| startedAt | 进入时刻 |

写入与删除均与结算/退出同事务，是进程被杀后恢复「现场保持」的唯一锚点。

### pending_shares 分享暂存（内部表，无 UI）

收到分享**先同步落盘**再处理。**行在 = 未完成**：快捷表单确认/取消落库后即删行，重启发现还有行就重新解析并重新打开表单。

| 字段 | 说明 |
|---|---|
| id / receivedAt | |
| rawText | 分享原文；纯图片分享时为空 |
| imagePaths | 分享图片路径（JSON 数组），指向 App 私有目录副本 |
| parsed | 解析缓存（JSON）；null = 还没解析成功 |

### daily_checkins 每日打卡（单行内部表）

| 字段 | 说明 |
|---|---|
| id | 固定 `current` |
| day | String (yyyy-MM-dd)：最近一次打卡的日期 |
| mood | int 0/1/2：顺畅 / 一般 / 很累 |

> 单行只存最近一次打卡：打卡写/改本行（day = 今日）。行缺失或 day ≠ 今日 = 今日未打卡，按「顺畅」对待——新的一天自然回位，无定时切换任务；不保留打卡历史。

### 设置（键值，shared_preferences）

| 键 | 说明 | 默认 |
|---|---|---|
| `llmBaseUrl` / `llmApiKey` / `llmModel` | OpenAI 兼容服务配置（设置页可改） | DeepSeek |
| `parsePrompt` | 自定义解析提示词，注入所有解析与实例生成调用 | 空 |
| `instanceCacheDays` | 日程实例缓存窗口天数 | 30 |
| `predictExampleCount` | 解析预测时 prompt 附带的最近任务条数 | 20 |
| `autoScheduleRemind` | 分享进来的日程默认带提醒与否 | 提醒 |
| `energyLevel` | 上次精力档选择（0/1/2，同时决定主题色） | 1 中精力 |
| `calendarId` | 本 App 在系统日历创建的独立分组 id | 首启创建后写入 |

## 5. LLM 集成设计（core/llm + domain）

所有调用走同一个 `LlmClient.chatJson(messages)`：强制 JSON 输出 → 提取 → 按 schema 校验 → 失败重试 1 次 → 仍失败返回 null，调用方红横幅重试。

- **提示词注入**：`parsePrompt` 注入所有解析与实例生成调用。
- **error / warning**：解析结果除正常字段外可携带 `error`（阻断确认）与 `warning`（展示在表单但不阻断）。

### 5.1 任务解析与预测（描述 → 结构化 + 默认值，一次调用）

由任务表单的**刷新按钮**触发，新建与编辑皆然，一次调用同时完成解析与预测：

```json
{ "title": "交高数作业", "ddl": "2026-11-03T23:59:00 或 null",
  "remindAtDdl": true, "ddlRemindLeadMin": 30,
  "tier": 1, "intensity": 1, "estimateMinutes": 60,
  "error": "... 可选", "warning": "... 可选" }
```

- **刷新是唯一的重解析入口**：改了描述不点刷新，保存时编辑场景维持结构化字段旧值，新建场景按表单手填值落库——表单不强制解析。
- **重新解析保留用户改过的字段**，只更新 title / ddl 等解析产物。
- **描述含重复语义时返回 error**，表单禁用确认，提示「重复的任务请建成日程」。
- **解析失败不预填**（含未配置 AI）：表单红横幅，未配置时只引导去设置页；字段一个都不自动填，用户手填。
- **预测（与解析打包）**：tier / intensity / estimateMinutes（按 tier 语义填预计耗时或建议投入块）/ 提醒设置为 AI 预测的默认值，用户在表单可改。prompt 附最近 `predictExampleCount` 条（默认 20）任务（title/tier/intensity/estimate/提醒设置）作范例，并明确指示——「仿照最近一次相同（或类似）任务的设置；没有相似记录时用全局默认」。输入截断保护：范例条数和单条长度设上限，总长超限只保留最近的。

### 5.2 日程实例生成（定义 → 实例）

输入日程定义（描述 + 提醒设置）与当前日期，输出未来 `instanceCacheDays` 天内该定义的全部实例（start、end）与该定义的短名（title，每个定义一个），可多个定义一次调用。可同时返回 `{"ended": true}`：该日程未来不会再有任何实例，置定义 `ended`；已结束的定义不再生成。

触发时机：

- **表单刷新**：日程表单的刷新按钮重新解析，并预览该描述未来 `instanceCacheDays` 天将生成的实例安排；不满意就改描述再刷新。
- **窗口维护**：App 冷启动补一次，运行中每分钟检查一次——实例窗口前移一天，为所有定义补生成刚进入窗口的那一天。是否「有活要干」全量从库派生（`generatedUntil == null` 或窗口没盖到缓存天数），不在 settings 里存标志。
- **分享解析的日程分支**（§5.3）。

重建只替换窗口内的实例（`start >= 窗口起点`），**过去的实例留在库里**（历史与日历镜像用，不进编辑栏列表）。删除定义时清掉未来实例与系统日历镜像，不触发生成。

**保存日程**：新建、或描述被改过 → **先解析**（定义短名 + 实例），结果显示进表单后落库；解析失败不落库，留红横幅重试。只改了名字/提醒 → 不解析：名字直接写定义行，提醒变更同步到已生成实例（`setInstancesRemind`，不调 LLM）。生成轮次（含每日补窗口）**不写 title**，免覆盖手改的名字。LLM 失败的定义保持 `generatedUntil = null`，这既是待办标记也是重试依据：每次尝试后有 5 分钟退避（重启 App 立刻重试一次），主页红横幅点击随时重试。横幅只在「还有待办、本进程真的跑过、当前没在重试」时出现，冷启动那一刻不先闪一下。

实例落库后同步写系统日历镜像（§8）。

### 5.3 分享解析（分享 → 结构化）

输入分享文本 + 图片（图片按 data URL 随同一条请求发给当前模型，多张一起发），一次调用判定 kind 并直接产出可落库的内容：

- **kind = task**：返回完整结构化内容——description（整理后的描述）、title、ddl、tier、intensity、estimateMinutes、提醒设置，即 §5.1 的打包解析与预测（prompt 同样附最近任务范例）。
- **kind = schedule**：解析出日程描述，并直接生成未来 `instanceCacheDays` 天实例（即 §5.2 的输出）。
- **kind = unknown**：判不出是任务还是日程。

结果可带 `error` 与 `warning`。结果缓存进 `pending_shares.parsed`，不重复调用。kind 决定快捷表单预切到任务还是日程。**确认落库不再调 LLM**——表单打开时内容已完整，落库只用表单当前值。

## 6. 推荐引擎（domain/recommend，本地纯函数）

每次输出 **3 个**条目（只做加权排序，不隐藏未匹配项），评估即时计算、无缓存。候选池 = 未完成、未删除、非当前聚焦的全部任务（派生规则见 §4）。

### 6.1 上下文输入

1. **可用时间窗口**：now → 今日内最近一个日程实例的开始时刻（窗口到当日 24:00 为止）；今日后续无日程则标记为自由时间。主页顶部空档提示展示同一数据。
2. **精力档**：0 高精力（高/中强度）、1 中精力（中/低强度）、2 低精力（低强度/琐事）。预设沿用 `energyLevel` 上次选择，用户切换时写回，并决定全局主题色（§11）。
3. **跳过队列**：本轮已跳过的任务 id 集合，内存态（Riverpod），App 重启清空。

### 6.2 排序漏斗

1. **紧急 DDL 保底**：筛选 `距离 DDL ≤ 24 小时`（或已逾期）且不在跳过队列的条目，无视精力与时间窗口限制，按 DDL 升序直接占据前 N 个坑位（N ≤ 3）。
2. **多维软性打分**：剩余 3-N 个坑位由其余候选条目按综合得分填充：
   - **精力匹配分**：intensity 与当前精力档偏好序位吻合（第 1 位满分、第 2 位一半、第 3 位 0）。
   - **时间窗口契合分**：琐事在空档 < 25m 时加分；任务 estimateMinutes 放得下加分、放不下按超出比例扣分；项目建议投入块大于空档扣分。自由时间一律不加不减。
   - **近端 DDL 分**：1-7 天内到期的条目随临近平滑加分（已逾期的走保底，不重复计）。
   - **冷却与积压分**：12 小时内推进过的条目负分冷却；超过 3 天未推进（无推进记录按创建时间）微弱加分。

权重与阈值为 `ScoreWeights` 常量表（24h / 25m / 1-7 天 / 12h / 3 天等），行为由单测锁定。

### 6.3 翻页与重置

- 点击「换一批」将当前 3 张卡片加入跳过队列，按序推出下 3 个。
- 全部轮询完毕后提示重置，点击清空跳过队列重新开始。

### 6.4 评估时机

打开 App / 回主页、精力档切换、换一批、重置、结算或放一放回主页、任务池变动（新增/编辑/恢复），以及**每 30 分钟一次的时间节拍**（对齐整点 / :30，回前台立刻补一次）：空档与近端 DDL 都以「现在」为输入，库不动也要随时钟重算。评估是 Provider 即时计算，无缓存。

## 7. Active 聚焦页与结算（domain/settlement）

### 7.1 聚焦态生命周期

- **进入**：主页任务/项目卡片点击、任务列表播放按钮 → `active_state` 写入 (taskId, startedAt = now)，再 `push` 到 `/active`。琐事没有聚焦这一步。
- **现场保持**：`main` 启动时查 `active_state`，有行就把路由落点设为 `/active`。界面：浅主题色底（比主页深几档），左上 × 先放一放、右上编辑，上半是任务档案（徽章行 + 标题 + 描述 + 「开始于 HH:MM · 已 X 分钟」），下半部分正中一个实心主题色结算圆钮。
- **先放一放**：顶部 × 或宽限期内按返回键 → 删 `active_state` 行（即回推荐池），不记时长，`go('/')` 回主页。
- **编辑**：右上按钮打开同一个编辑表单（`showAddForm(existingTask:)`），保存后流刷新当场更新，聚焦不变。
- **返回键**：由 `PopScope` 拦下，进页 30 秒内（`kEscapeGrace`）等同先放一放，之后不响应。
- 进程被杀后重开：按 `active_state` 行恢复现场，startedAt 以落库时刻为准，跨度照常参与异常判定。聚焦行在但其任务不存在/已完成/已删除时，启动时清行落主页。

### 7.2 双模式步进结算器

结算圆钮不直接点击生效：按住充能约 0.6 秒（`kChargeDuration` 625ms，曲线 `easeOutCubic` 先快后慢；停止时圆钮比外圈小一圈，按住则向外涨到贴外环，同时间隔递减的 `lightImpact` 轻震）→ 充满时 `heavyImpact`、面板展开，圆钮再用同曲线缩回（250ms）。提前松手也缩回。异常判定在**展开面板这一刻**做（模式定了就不再重判）：

**异常/遗忘判定（满足任一即触发）**：

1. 任务实际跨度 `now - startedAt > estimateMinutes × 1.5`（无预估时此条不触发）。
2. 项目实际跨度 `now - startedAt > 4 小时`（固定上限）。

**结算交互（同一套步进组件）**：

- **正常模式**：基准值 = `floor_to_5min(now - startedAt)`，提供 `-10m / -30m / -1h` 三个减法按钮（可连点，最低至 0m），实时显示最终确认用时。
- **异常追认模式**：基准值归零（0m），提供 `+10m / +30m / +1h` 三个加法按钮（可连点累加），实时显示最终确认用时。

确认允许 0 分钟（异常模式的默认值就是「其实没干什么」）。项目在 Active 页只能「记录推进」，结项仍走任务列表。

面板是 `Stack` 里的内联抽屉（`SettlementPanel`，高 = 半屏），从底部中心缩放 + 上滑 + 淡入展开（“从圆钮长出来”），点遮罩或取消反向收回；不是 `showModalBottomSheet`，故收起动效与圆钮位置对得上。

### 7.3 落库（同事务）

1. settlements 写行：startedAt、endedAt = startedAt + effectiveMinutes、effectiveMinutes。
2. 任务：completedAt = now。项目：lastAdvancedAt = now。
3. 删 `active_state` 行，退回主页（触发重新评估）。

## 8. 系统日历镜像（core/calendar，device_calendar_plus）

本地数据库是主数据源，系统日历是镜像；**提醒也由系统日历事件自带**（§9）。

- **分组**：首启在系统日历创建独立本地分组（名称 WhatTodo，ACCOUNT_TYPE_LOCAL，色 `#5FB49C`），id 存 `calendarId` 设置。prefs 里的 id 失效（重装/清数据/用户删组）时按名收养旧组，找不到才新建。
- **镜像内容**：日程实例（`ScheduleInstance.start/end`，无结束时间的 end = start）与有 DDL 的活跃任务（DDL 时刻的点事件）。提醒提前量取实例的 `remindBeforeStartMin` / 任务的 `remindAtDdl + ddlRemindLeadMin`（lead 为空按 30 分钟），日历提醒为 0 表示开始时刻提醒。
- **全量收敛**：`planMirror`（纯函数）拿期望集合 × 分组内实际事件 id 算差集——缺失的建、多余的删；映射记在 `schedule_instances.systemEventId` / `tasks.systemEventId`。触发源 = 任务表/实例表任一变动（500ms 防抖）、启动、回前台。写回 systemEventId 会多跑一轮空收敛，收敛即停。
- **用户手改以本地库为准**：手删镜像事件会被重建，手删改内容待该定义下次重新生成时覆盖，手建在 WhatTodo 分组里的事件会被清掉；其它日历一概不碰。
- **权限**：READ + WRITE_CALENDAR 运行时申请（列事件要完整访问）。未授权时镜像与提醒都不工作，本地功能照常；设置页「日历」分组有状态行与引导，回到 App 重查并收敛一轮。
- **镜像失败不阻断本地落库**：单条/整轮失败都只打日志，下轮触发补齐。

## 9. 提醒（系统日历）

提醒完全交给系统日历：App 不申请通知权限、不注册闹钟、不留后台服务。

- **能力**：日历提醒只有「开始前 X 分钟」（0 = 开始时刻）一种形态，任务 DDL 用 DDL 时刻的点事件表达，与归档位一一对应。
- **声音/振动/锁屏/自动消退**归系统日历 App 与系统通知设置管，App 不提供这些设置项。
- **点提醒进的是系统日历**，不是本 App。
- **错过不补**：已过提醒时刻才写入的事件，日历不补发；打开 App 即可在主页与列表看到内容。
- 可靠性来源：CalendarProvider 是系统组件，事件写完不依赖本 App 存活。

## 10. 分享收录流

```
系统分享(文字/图片) → 先同步落盘 pending_shares(防 kill 丢失)
  → 进入 App，任意页面弹出快捷表单(根 Navigator；原文先填进描述，解析中表单顶部转圈)
  → LLM 分享解析(§5.3)：kind + 完整结构化内容 / 实例 → 填进表单(用户改过的字段不覆盖)

快捷表单底部两个选项(内容已在解析时齐备，都不再调 LLM)：
  确认建立 → 按表单内容落库(固定 id，见下)，删暂存，回主页轻提示
  取消丢弃 → 不落库，删暂存
  kind 判不出(unknown) → 表单停在任务分支、描述=原文，由用户自己改成任务或日程
  error(内容有错) → 错误红三角 + 提示展示，确认禁用(修改描述重解析通过后才能存)
  warning → 展示但不阻断
  解析失败(模型不可用 / 图片全读不出) → 确认建立落成普通任务(标题=原文首行、描述=表单内容)，不阻断收录

图片：分享方给的是 content://，接收插件用 contentResolver 把它复制进 cacheDir；
  拿到路径后立刻搬进 App 私有目录 <appSupport>/shares/<pending_id>/，pending_shares
  只存这份私有路径。解析成功之后(或处理完)连目录删掉，启动时清孤儿目录。
  图读不出来必须报出来：全没读到且没有文字 = 解析失败(不请求 LLM)、横幅写图片原因；
  部分读到则表单顶部一行提示剩下几张已忽略——不能静默成「解析成功」

落库用由 pending_shares.id 推导的固定 id(任务/日程各一个)：
  落库之后、删暂存行之前被杀，重启会再弹一次同一份分享表单；
  确认时先查这个 id 在不在库，在就什么都不建只关表单，不会多出第二条

重启时发现 pending_shares 里还有行(上次没确认/取消) → 重新解析并重新打开表单
```

LLM 不可用时表单上方红色横幅引导去设置 API，已填内容保留不丢失。

## 11. UI 与主题

页面：主页 / Active 聚焦页 / 统一添加表单 / 任务列表 / 日程列表 / 复盘页 / 设置页。不画 App 内日历视图——日历与提醒都交给系统日历（§8）。

**固定竖屏**（Manifest `android:screenOrientation="portrait"`）。

- **主页**：顶部空档提示（两行：「下一日程：标题」加粗 + 「还有 X 小时」，四舍五入到 0.5h，不足 15 分钟写「不到 15 分钟」；今日无后续则写「今日没有更多日程」）、精力三档切换（带电量图标）、3 张推荐卡片、推荐区标题行右侧「换一批」/「重置」。琐事卡片直接勾选完成；任务/项目卡片点击进入 Active；任一推荐卡长按进编辑表单。卡片不标「琐事/任务/项目」文字，属性看左侧色条颜色。
- **Active 聚焦页**：无 AppBar，背景 = 白混 45% 主色的浅主题色（**比主页底色深几档**，状态栏图标仍为深色）。左上 ×（先放一放）、右上编辑；徽章行（性质 / 强度带图标 / 单次投入 / DDL）、主标题、灰色描述、「开始于 HH:MM · 已 X 分钟」；下半部分空白正中一个实心主色大圆钮「结算」（白字）+ 一圈主色 25% 透明轮廓，按住约 0.6 秒充能（圆钮涨到外圈 + 渐强轻震）后展开半屏结算抽屉（抽屉仍用浅色 surface）：模式说明 + 大号确认用时 + 三个步进按钮 + 取消/确认。
- **添加表单**：描述 + 刷新解析按钮 + 结构化字段（标题/级别/强度/预计耗时，DDL 可手改）；顶部胶囊分段按钮切换任务/日程（两段共用同一个描述字段，切换不丢已输入内容）；不强制解析；error 禁确认、warning 展示。日程表单：描述 + 名称 + 提醒设置 + 刷新 + 未来 `instanceCacheDays` 天实例预览（实例列表固定高度、独立滚动；只列未来实例、每行只有时间，表头统一「未来将生成 N 个实例」）；不提供结构化时间手动填写。分享快捷表单是同一个表单带分享内容打开，底部两按钮「取消丢弃 / 确认建立」。
- **任务列表**：活跃任务按属性分组展示，小标题 = 色点（同卡片色条）+ 属性名 + 条数（项目 → 任务 → 琐事，空组不出标题），组内按创建序；每条提供「开始」（非琐事）与「删除」软删；「已完成」入口（含琐事完结与项目结项）；「已删除」入口（软删恢复）；项目条目提供「结项」。卡片上不标属性文字，只靠左侧色条。
- **日程列表**：卡片主文案 = 定义 title（不显示描述），副信息 = 下次时间与提醒；普通列表不含已删除/已结束；「已删除日程」入口（恢复定义并重新生成实例）；「已结束日程」入口（可编辑，编辑后重判是否结束）。
- **复盘页**：能量账单 = 按日聚合 Σ(强度权重 × 有效分钟)；今日清理琐事数；每日状态打卡（顺畅/一般/很累）。强度权重为常量表。
- **设置页**：分组卡片（AI 服务 / 解析 / 日历），保存键固定在底部条；LLM 配置（baseUrl / apiKey / model）、自定义解析提示词、日历权限状态行（未授权时引导请求/跳系统设置）；数据导出（复制 SQLite 文件到用户可见位置）。

Material 3 清新浅色主题；页面底色由种子色派生浅调，控件取自 `colorScheme`。主题色由精力档决定（高绿 `#5FB49C` / 中蓝 `#4F8FD4` / 低红 `#C2584C`），不设独立的主题色设置。列表/设置页共用视觉基元（`app/ui_kit.dart`）。

## 12. 测试策略

不做自动化集成测试；自动化侧只做纯函数单测（`flutter test`），UI 与整机行为由用户在真机上手动验收，助手不模拟 UI 操作（不 `input tap`、不盲点坐标）。

1. **单元测试**（纯函数，`flutter test`）：推荐漏斗（保底占位/打分/跳过队列/空档）、结算异常判定与步进基准、日程实例窗口规划、LLM JSON 解析容错、日历镜像收敛（期望集合 × 实际 id 的建删、提醒提前量、DDL 点事件）、分享幂等键。测与当前时间有关的 DAO 行为时用相对真实墙钟的日期：固定年月日的测试数据会随时间推移变成「过去」，软删清未来实例这类查询的结果就变了。
2. **助手侧诊断手段**：`flutter analyze`、`flutter test`（含假数据的临时 widget 测试，用完删；不算验收）、`adb logcat` 定位崩溃、**只读**直查库与 prefs（`adb exec-out run-as dev.whattodo.app cat app_flutter/…sqlite`）。**边界：助手不改设备数据、不注入数据库行、不截图、不输入点击，不把任何设备侧观察当验收依据**——设备上看到的一切由用户判定。**大改完成即构建并装机**：`flutter build apk --debug` 后 `adb install -r`（无设备/失败只提示，不阻塞）；之后的小修不跑 build/install/测试，累计到下一次大改再装机。
3. **真机验收**：每个里程碑收尾时，助手产出验收清单（改了什么、应该看到什么、怎么算通过），用户按清单在真机执行。
4. **手机**：Huawei Mate 20 Pro（Android 10，EMUI）与三星新机（Android 16）；`tools/` 下封装 adb 常用操作。模拟“覆盖安装”只能 `adb install -r`；`pm clear` 会连 shared_prefs 一起清掉（v1 设置键不保留），不要用它模拟升级。

## 13. 工程与环境

- **版本与发布**：版本号真源是根目录 `VERSION`，与 `app/pubspec.yaml` 同步，合并到 main 打 `v<版本>` 标签。正式签名密钥（`key.properties` + `whattodo-release.jks`）gitignore 不入库，离线备份。发行包不带 LLM key（`dist.sh` 硬校验签名与包内无 API_Key 内容；自测包由 `deploy.sh` 以 `--dart-define=LLM_API_KEY` 注入根目录 `API_Key`，gitignore）。
- **同包名覆盖安装**：v2 与 v1 同 applicationId，`install -r` 互相覆盖；签名一致才能覆盖，否则需先卸载（卸载即清 v1 数据）。
- **drift**：DateTime 列存秒级整数（表默认 `strftime('%s')`），手工注入测试数据用秒，写毫秒会变成 year 58840。改表后重跑 `dart run build_runner build` 并 bump `schemaVersion`；schema 定基线前迁移用 `destructiveFallback`。drift 的 `watch()` 写库 Future 完成后会先发一次仍含旧数据的过期结果，几十毫秒后新流才发正确结果——刚写完别按流结果决策，判定抽纯函数或直查。单测里依赖库流的 provider 拿不到数据（watch 不发射），判定抽成纯函数测。widget 测试里不要直接 `await` drift 查询（fake async 不推进、永久挂住），包 `tester.runAsync(...)`。
- **StreamProvider 首帧是 AsyncLoading**：`asData?.value == null` 同时意味着「真的没数据」和「还没发射」，拿它做「现场不存在 → 踢回主页」这类分支，会把刚进页的首帧误判掉。必须先看 `hasValue` 再判 null。另外这类「进入即读现状」的 provider 要 `autoDispose`：页面卸载后 provider 仍抱旧值，下次进入首帧会把旧值当现状（旧值 null → 刚推进的页立刻被踢回）——表现为“要点两次才能进”。
- **adb / Git Bash**：查库备份用 `adb exec-out run-as dev.whattodo.app cat app_flutter/…sqlite`（必须 exec-out，`adb shell cat` 的换行转换会弄坏库）；Git Bash 需 `export MSYS_NO_PATHCONV=1`（否则 `/data` 被转成本地盘路径），此时本地侧路径用 `$(cygpath -w …)`；`/tmp` 是虚拟路径，Python 代码内部写 `/tmp/...` 会被解析成当前盘符根目录。
- **Kotlin 增量编译（Windows）**：`device_calendar_plus_android` 开增量编译会在 Windows 上报 `Could not close incremental caches in …/caches-jvm/jvm/kotlin: class-fq-name-to-source.tab…` 而构建失败，`android/gradle.properties` 里 `kotlin.incremental=false` 后正常。
- **并发会话**：共用 SDK 的 startup lock 与 pub cache（`Waiting for another flutter command…`），互卡时等对方跑完，不 kill `flutter_tester.exe`；Gradle daemon 内存紧张会 JVM crash，`gradlew --stop` 后临时降 `-Xmx` 再 build；偶发 `assembleRelease` 报 `Gradle build daemon has been stopped` 是别的会话跑了 `--stop`，重跑即可。
- **worktree 清理**（Windows）：`git worktree remove` 因 `app/build/` 长文件名报错删不净时，先 `robocopy <空目录> .worktrees/<slug> /MIR /R:0 /W:0` 清空，再 `rm -rf`，最后 `git worktree prune`。
- **release 资源压缩**（默认开）：只在 Dart 里按名字用的资源会被判为不可达删掉（构建不报错、装上才炸）。按名字引用的资源加进 `res/raw/keep.xml` 的 `tools:keep`，构建后 `aapt2 dump resources` 确认。本 App 无常驻通知图标资源（提醒走系统日历）。

## 14. 里程碑

| 阶段 | 内容 | 验收 |
|---|---|---|
| M0 骨架 | Flutter 工程 + 依赖 + drift schema + 路由/主题 + 设置页（LLM 配置）+ 播种 | 空壳可装机，设置页可存 LLM 配置 |
| M1 录入 | 添加/编辑表单 + 解析预测（含 error/warning）+ 任务列表（已完成/已删除） | 手测录入→解析→落库→列表可见 |
| M2 日程 | 实例生成（窗口维护/退避重试/红横幅）+ 日程列表 | 日程定义→实例生成落库、列表可见 |
| M3 日历镜像 | device_calendar_plus 写入（独立分组镜像，含任务 DDL）+ 提醒改由系统日历（拆除 App 内通知子系统） | 系统日历见镜像事件、到点收到日历提醒 |
| M4 主页 | 推荐漏斗 + 精力档（决定主题色）+ 换一批/跳过队列/重置 + 空档提示 | 手测排序符合漏斗规则 |
| M5 Active | 聚焦页 + 双模式步进结算 + 先放一放 + kill 后现场恢复 | kill 重开直达 Active，结算落账正确 |
| M6 分享 | 分享接收（文字/图片）+ 快捷表单（确认/丢弃）+ 幂等 | adb 模拟分享实测（含 kill 后恢复） |
| M7 复盘 | 能量账单 + 每日打卡 + 数据导出 | 账单聚合与打卡手测通过 |
| M8 打磨 | 动画走查、真机全流程回归、发布准备 | 全流程通过 |
