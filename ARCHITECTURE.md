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
| 通知 | flutter_local_notifications（精确闹钟） |
| 系统日历 | device_calendar_plus（写入镜像，见 §8） |
| 时区 | timezone + flutter_timezone |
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
│  主页(推荐卡+能量档)│Active聚焦页│添加表单│列表│日历│复盘│设置 │
├────────────────────────────────────────────────┤
│  领域层 (domain/，纯 Dart 可单测)               │
│  推荐漏斗│结算判定与步进│实例生成│解析预测│分享解析│
├────────────────────────────────────────────────┤
│  数据/服务层 (core/)                            │
│  drift DB│LLM 客户端│分享接收│通知/精确闹钟│系统日历│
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
      notifications/          # 通知封装、精确闹钟注册、提醒全量重算
      calendar/               # 系统日历读写与镜像同步
    domain/
      entities/               # 领域枚举与共享值类型（drift 行类型由 core/db 生成）
      recommend/              # 推荐漏斗（紧急保底 + 多维打分，纯函数）
      settlement/             # 结算异常判定、步进基准（纯函数）
      instance/               # 日程实例生成：定义→实例的 LLM 调用与缓存窗口管理
      prediction/             # 描述→结构化 + 默认值预测
      share/                  # 分享解析（kind 判定 + 结构化草稿）
    features/
      home/                   # 首页：空档提示、能量档、3 张推荐卡、换一批
      active/                 # Active 聚焦页 + 步进结算器
      form/                   # 统一添加/编辑表单（含分享快捷表单）
      share/                  # 分享队列与解析进度（app 级状态源）
      task_list/              # 任务列表（已完成/已删除/项目结项）
      schedule/               # 日程列表（已删除/已结束）
      calendar_view/          # 日历视图
      review/                 # 能量账单复盘 + 每日打卡
      settings/               # LLM 配置、自定义提示词、主题色等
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
| remindBeforeStartMin | int? | 开始前多少分钟提醒；null = 不提醒，0 = 开始时刻提醒（=「开始时」） |
| ended | bool | LLM 判定该日程未来不再有任何实例 |
| generatedUntil | DateTime? | 内部簿记：实例已生成到哪一天，决定全量重建还是跨天只补最远一天；null = 还没生成过 |
| deletedAt | DateTime? | 软删除；删除时清掉未来实例与系统日历镜像，撤销删除时重新生成 |

> 首启播种「吃饭/睡觉」等默认重复日程，与普通日程同表同待遇。

### schedule_instances 日程实例

| 字段 | 类型 | 说明 |
|---|---|---|
| id / scheduleId | String | |
| title | String | 从描述解析出的短标题 |
| start | DateTime | 具体日期时间 |
| end | DateTime? | 可空（没有明确结束时间的日程） |
| remindBeforeStartMin | int? | 生成时从定义继承（含 0） |
| systemEventId | String? | 系统日历镜像事件的 id（见 §8） |

实例由 LLM 从定义生成，覆盖未来 `instanceCacheDays`（默认 30）天。用户只能修改定义，不能修改实例。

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
| `energyLevel` | 上次能量档选择（0/1/2） | 1 常规续航 |
| `themeSeed` | 主题种子色 | `#5FB49C` |
| `calendarId` | 本 App 在系统日历创建的独立分组 id | 首启创建后写入 |
| `reminderTimeoutSec` | 提醒通知弹出后自动消退的秒数；0 = 不消退 | 30 |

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

输入日程定义（描述 + 提醒设置）与当前日期，输出未来 `instanceCacheDays` 天内该定义的全部实例（短标题、start、end），可多个定义一次调用。可同时返回 `{"ended": true}`：该日程未来不会再有任何实例，置定义 `ended`；已结束的定义不再生成。

触发时机：

- **表单刷新**：日程表单的刷新按钮重新解析，并预览该描述未来 `instanceCacheDays` 天将生成的实例安排；不满意就改描述再刷新。
- **窗口维护**：App 冷启动补一次，运行中每分钟检查一次——实例窗口前移一天，为所有定义补生成刚进入窗口的那一天。是否「有活要干」全量从库派生（`generatedUntil == null` 或窗口没盖到缓存天数），不在 settings 里存标志。
- **分享解析的日程分支**（§5.3）。

删除定义时清掉未来实例与系统日历镜像，不触发生成。确认保存不调 LLM——定义与实例按表单当前内容落库；改了描述未刷新，实例仍对应上次解析（与任务表单同规则）。LLM 失败的定义保持 `generatedUntil = null`，这既是待办标记也是重试依据：每次尝试后有 5 分钟退避（重启 App 立刻重试一次），主页红横幅点击随时重试。横幅只在「还有待办、本进程真的跑过、当前没在重试」时出现，冷启动那一刻不先闪一下。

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

1. **可用时间窗口**：now → 今日内最近一个日程实例的开始时刻；今日后续无日程则标记为自由时间。主页顶部空档提示展示同一数据。
2. **心理能量档**：0 满血在线（高/中强度）、1 常规续航（中/低强度）、2 脑子已废（低强度/琐事）。预设沿用 `energyLevel` 上次选择，用户切换时写回。
3. **跳过队列**：本轮已跳过的任务 id 集合，内存态（Riverpod），App 重启清空。

### 6.2 排序漏斗

1. **紧急 DDL 保底**：筛选 `距离 DDL ≤ 24 小时`（或已逾期）且不在跳过队列的条目，无视能量与时间窗口限制，按 DDL 升序直接占据前 N 个坑位（N ≤ 3）。
2. **多维软性打分**：剩余 3-N 个坑位由其余候选条目按综合得分填充：
   - **能量匹配分**：intensity 与当前能量档越吻合得分越高。
   - **时间窗口契合分**：琐事在空档 < 25m 时加分；任务的 estimateMinutes 小于空档加分；项目在该项目最小推进阈值 > 空档扣分。
   - **近端 DDL 分**：1-7 天内到期的条目随临近平滑加分。
   - **冷却与积压分**：lastAdvancedAt 越近临时负分冷却；长期积压未动的条目微弱加分。

权重与阈值为 domain 常量表（24h / 25m / 1-7 天等），行为由单测锁定。

### 6.3 翻页与重置

- 点击「换一批」将当前 3 张卡片加入跳过队列，按序推出下 3 个。
- 全部轮询完毕后提示重置，点击清空跳过队列重新开始。

### 6.4 评估时机

打开 App / 回主页、能量档切换、换一批、重置、结算或放一放回主页、任务池变动（新增/编辑/恢复）。

## 7. Active 聚焦页与结算（domain/settlement）

### 7.1 聚焦态生命周期

- **进入**：首页点击任务或项目卡片 → `active_state` 写入 (taskId, startedAt = now)。
- **现场保持**：任何途径打开 App，发现 `active_state` 有行 → 直达该任务的 Active 页。界面：标题、描述、静态锚点「开始于 HH:MM」、底部结算组件、「先放一放」入口。
- **先放一放**：删 `active_state` 行（即回推荐池），不记时长。
- 进程被杀后重开：按 `active_state` 行恢复现场，startedAt 以落库时刻为准，跨度照常参与异常判定。

### 7.2 双模式步进结算器

点击「完成任务」（任务）或「记录推进」（项目）时，先按异常判定切换结算模式：

**异常/遗忘判定（满足任一即触发）**：

1. 任务实际跨度 `now - startedAt > estimateMinutes × 1.5`（无预估时此条不触发）。
2. 项目实际跨度 `now - startedAt > 4 小时`（固定上限）。

**结算交互（同一套步进组件）**：

- **正常模式**：基准值 = `floor_to_5min(now - startedAt)`，提供 `-10m / -30m / -1h` 三个减法按钮（可连点，最低至 0m），实时显示最终确认用时。
- **异常追认模式**：基准值归零（0m），提供 `+10m / +30m / +1h` 三个加法按钮（可连点累加），实时显示最终确认用时。

### 7.3 落库（同事务）

1. settlements 写行：startedAt、endedAt = startedAt + effectiveMinutes、effectiveMinutes。
2. 任务：completedAt = now。项目：lastAdvancedAt = now。
3. 删 `active_state` 行，退回主页（触发重新评估）。

## 8. 系统日历镜像（core/calendar，device_calendar_plus）

本地数据库是主数据源，系统日历是镜像。

- **写入**：首次启动在系统日历创建独立本地分组（名称 WhatTodo，ACCOUNT_TYPE_LOCAL），分组 id 存 `calendarId` 设置。实例生成/删除/恢复时同步 upsert / 删除该分组内的镜像事件，`schedule_instances.systemEventId` 记录映射；重生成时按 scheduleId + start 幂等覆盖。
- **权限**：READ / WRITE_CALENDAR 运行时申请（查找/创建分组与写事件）。拒绝时功能不阻断，授权后由镜像全量收敛补齐；设置页状态行跳系统日历设置，回 App 重查。
- **镜像失败不阻断本地落库**，下轮实例变动时补齐（镜像以本地库为期望集合做全量收敛，同 §9 的重算思路）。

## 9. 通知与后台

所有提醒走**精确闹钟**（Android AlarmManager setExactAndAllowWhileIdle，经 flutter_local_notifications 的 `zonedSchedule` 注册），App 进程被杀也能准时唤醒发通知。

- **渠道**：提醒（日程实例开始、任务 DDL）统一走高重要性渠道，弹出/响铃/锁屏可见，`timeoutAfter` 按设置档位自动消退（30 秒 / 2 分钟 / 10 分钟 / 不消退，即时生效并重算已注册提醒）。
- **时区**：`timezone` + `flutter_timezone` 取设备真实时区名，`TZDateTime` 由库负责跨时区/夏令时换算。
- **权限**：清单声明 `USE_EXACT_ALARM`（Android 13+ 免授权；上架需申报用途）、`RECEIVE_BOOT_COMPLETED`（重启后恢复闹钟）；`POST_NOTIFICATIONS`（Android 13+ 运行时权限）启动时申请一次，用户拒过后系统不再弹框，设置页「提醒」分组顶部状态行跳系统通知设置，回到 App 重查状态。
- **持久提醒全量重算**：触发时把应存在的提醒整个算出来（`planReminders` 纯函数：实例开始 + 任务 DDL），与自己号段内系统里多余的取消、应该有的覆盖写一遍。触发源 = 任务表/实例表任一变动（防抖）、启动、回前台；不做增量记账，幂等，进程被杀或漏掉触发点都不影响收敛。通知 id 由记录 id 稳定派生（同一条记录覆盖注册，不叠加），条数上限 200。
- 无前台服务、无后台周期任务、无 wakelock：提醒全靠系统闹钟；错过提醒时刻（已过点才注册）不补发，打开 App 至少能看到任务与日程。
- **核心功能不依赖后台**：极端情况下通知迟到或丢失，打开 App 即全量重算补齐状态。
- EMUI 上需用户做一次性设置：通知权限 + 应用启动管理手动/最近任务加锁；设置页有说明文案。

## 10. 分享收录流

```
系统分享(文字/图片) → 先同步落盘 pending_shares(防 kill 丢失)
  → 进入 App，打开快捷表单(原文先填进描述，解析中表单顶部转圈)
  → LLM 分享解析(§5.3)：kind + 完整结构化内容 / 实例 → 填进表单(用户改过的字段不覆盖)

快捷表单底部两个选项(内容已在解析时齐备，都不再调 LLM)：
  确认建立 → 按表单内容落库(固定 id，见下)，删暂存，回主页轻提示
  取消丢弃 → 不落库，删暂存
  kind 判不出(unknown) → 表单停在任务分支、描述=原文，由用户自己改成任务或日程
  error(内容有错) → 错误红三角 + 提示展示，确认禁用(修改描述重解析通过后才能存)
  warning → 展示但不阻断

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

页面：主页 / Active 聚焦页 / 统一添加表单 / 任务列表 / 日程列表 / 日历视图 / 复盘页 / 设置页。

**固定竖屏**（Manifest `android:screenOrientation="portrait"`）。

- **主页**：顶部日程空档提示（距下一日程 X 分钟 / 今日自由时间）、能量三档切换、3 张推荐卡片、「换一批」。琐事卡片直接勾选完成；任务/项目卡片点击进入 Active。
- **Active 聚焦页**：标题、描述、锚点「开始于 HH:MM」、底部步进结算器、「先放一放」低调退出入口。结算组件按双模式渲染减法/加法按钮组与实时确认用时。
- **添加表单**：描述 + 刷新解析按钮 + 结构化字段（标题/级别/强度/预计耗时，DDL 可手改）；顶部胶囊分段按钮切换任务/日程（两段共用同一个描述字段，切换不丢已输入内容）；不强制解析；error 禁确认、warning 展示。日程表单：描述 + 提醒设置 + 刷新 + 未来 `instanceCacheDays` 天实例预览（实例列表固定高度、独立滚动）；不提供结构化时间手动填写。分享快捷表单是同一个表单带分享内容打开，底部两按钮「取消丢弃 / 确认建立」。
- **任务列表**：活跃任务（含直接开始，每条提供「删除」软删）；「已完成」入口（含琐事完结与项目结项）；「已删除」入口（软删恢复）；项目条目提供「结项」。
- **日程列表**：普通列表不含已删除/已结束；「已删除日程」入口（恢复定义并重新生成实例）；「已结束日程」入口（可编辑，编辑后重判是否结束）。
- **日历视图**：展示未来 `instanceCacheDays` 天窗口内的日程实例，任务在其 DDL 当天做标记。
- **复盘页**：能量账单 = 按日聚合 Σ(强度权重 × 有效分钟)；今日清理琐事数；每日状态打卡（顺畅/一般/很累）。强度权重为常量表。
- **设置页**：分组卡片（外观 / AI 服务 / 解析 / 提醒），保存键固定在底部条；LLM 配置（baseUrl / apiKey / model）、自定义解析提示词、通知与日历权限状态行；数据导出（复制 SQLite 文件到用户可见位置）。

Material 3 清新浅色主题；页面底色由种子色派生浅调，控件取自 `colorScheme`。主题色从预设色板里选（`themeSeed`），全局生效并记住。列表/设置页共用视觉基元（`app/ui_kit.dart`）。

## 12. 测试策略

不做自动化集成测试；自动化侧只做纯函数单测（`flutter test`），UI 与整机行为由用户在真机上手动验收，助手不模拟 UI 操作（不 `input tap`、不盲点坐标）。

1. **单元测试**（纯函数，`flutter test`）：推荐漏斗（保底占位/打分/跳过队列）、结算异常判定与步进基准、日程实例窗口规划、LLM JSON 解析容错、提醒期望集合（哪些提醒、什么时刻、稳定 id）、分享幂等键。测与当前时间有关的 DAO 行为时用相对真实墙钟的日期：固定年月日的测试数据会随时间推移变成「过去」，软删清未来实例这类查询的结果就变了。
2. **助手侧诊断手段**：`flutter analyze`、`adb logcat` 定位崩溃、直查库与 prefs（`adb exec-out run-as dev.whattodo.app cat app_flutter/…sqlite`）。**大改完成即构建并装机**：`flutter build apk --debug` 后 `adb install -r`（无设备/失败只提示，不阻塞）；之后的小修不跑 build/install/测试，累计到下一次大改再装机。
3. **真机验收**：每个里程碑收尾时，助手产出验收清单（改了什么、应该看到什么、怎么算通过），用户按清单在真机执行。
4. **手机**：Huawei Mate 20 Pro（Android 10，EMUI）与三星新机（Android 16）；`tools/` 下封装 adb 常用操作。模拟“覆盖安装”只能 `adb install -r`；`pm clear` 会连 shared_prefs 一起清掉（v1 设置键不保留），不要用它模拟升级。

## 13. 工程与环境

- **版本与发布**：版本号真源是根目录 `VERSION`，与 `app/pubspec.yaml` 同步，合并到 main 打 `v<版本>` 标签。正式签名密钥（`key.properties` + `whattodo-release.jks`）gitignore 不入库，离线备份。发行包不带 LLM key（`dist.sh` 硬校验签名与包内无 API_Key 内容；自测包由 `deploy.sh` 以 `--dart-define=LLM_API_KEY` 注入根目录 `API_Key`，gitignore）。
- **同包名覆盖安装**：v2 与 v1 同 applicationId，`install -r` 互相覆盖；签名一致才能覆盖，否则需先卸载（卸载即清 v1 数据）。
- **drift**：DateTime 列存秒级整数（表默认 `strftime('%s')`），手工注入测试数据用秒，写毫秒会变成 year 58840、闹钟注册报错。改表后重跑 `dart run build_runner build` 并 bump `schemaVersion`；schema 定基线前迁移用 `destructiveFallback`。drift 的 `watch()` 写库 Future 完成后会先发一次仍含旧数据的过期结果，几十毫秒后新流才发正确结果——刚写完别按流结果决策，判定抽纯函数或直查。单测里依赖库流的 provider 拿不到数据（watch 不发射），判定抽成纯函数测。widget 测试里不要直接 `await` drift 查询（fake async 不推进、永久挂住），包 `tester.runAsync(...)`。
- **adb / Git Bash**：查库备份用 `adb exec-out run-as dev.whattodo.app cat app_flutter/…sqlite`（必须 exec-out，`adb shell cat` 的换行转换会弄坏库）；Git Bash 需 `export MSYS_NO_PATHCONV=1`（否则 `/data` 被转成本地盘路径），此时本地侧路径用 `$(cygpath -w …)`；`/tmp` 是虚拟路径，Python 代码内部写 `/tmp/...` 会被解析成当前盘符根目录。
- **Kotlin 增量编译（Windows）**：`device_calendar_plus_android` 开增量编译会在 Windows 上报 `Could not close incremental caches in …/caches-jvm/jvm/kotlin: class-fq-name-to-source.tab…` 而构建失败，`android/gradle.properties` 里 `kotlin.incremental=false` 后正常。
- **并发会话**：共用 SDK 的 startup lock 与 pub cache（`Waiting for another flutter command…`），互卡时等对方跑完，不 kill `flutter_tester.exe`；Gradle daemon 内存紧张会 JVM crash，`gradlew --stop` 后临时降 `-Xmx` 再 build；偶发 `assembleRelease` 报 `Gradle build daemon has been stopped` 是别的会话跑了 `--stop`，重跑即可。
- **worktree 清理**（Windows）：`git worktree remove` 因 `app/build/` 长文件名报错删不净时，先 `robocopy <空目录> .worktrees/<slug> /MIR /R:0 /W:0` 清空，再 `rm -rf`，最后 `git worktree prune`。
- **release 资源压缩**（默认开）：只在 Dart 里按名字用的资源会被判为不可达删掉（构建不报错、装上才炸，如通知小图标 `invalid_icon` 白屏）。按名字引用的资源加进 `res/raw/keep.xml` 的 `tools:keep`，构建后 `aapt2 dump resources` 确认。状态栏通知小图标必须纯白剪影（`ic_stat_notify.xml`，系统只取 alpha 染色），不能指向彩色 mipmap。
- **Android 13+ 通知权限**：`POST_NOTIFICATIONS` 不申请就一条提醒都发不出且无报错；机制见 §9。

## 14. 里程碑

| 阶段 | 内容 | 验收 |
|---|---|---|
| M0 骨架 | Flutter 工程 + 依赖 + drift schema + 路由/主题 + 设置页（LLM 配置）+ 播种 | 空壳可装机，设置页可存 LLM 配置 |
| M1 录入 | 添加/编辑表单 + 解析预测（含 error/warning）+ 任务列表（已完成/已删除） | 手测录入→解析→落库→列表可见 |
| M2 日程 | 实例生成（窗口维护/退避重试/红横幅）+ 日程列表 + DDL/日程精确闹钟提醒 | 杀后台后真机收到通知 |
| M3 日历镜像 | device_calendar_plus 写入（独立分组镜像）+ 日历视图 | 系统日历见镜像事件 |
| M4 主页 | 推荐漏斗 + 能量档 + 换一批/跳过队列/重置 + 空档提示 | 手测排序符合漏斗规则 |
| M5 Active | 聚焦页 + 双模式步进结算 + 先放一放 + kill 后现场恢复 | kill 重开直达 Active，结算落账正确 |
| M6 分享 | 分享接收（文字/图片）+ 快捷表单（确认/丢弃）+ 幂等 | adb 模拟分享实测（含 kill 后恢复） |
| M7 复盘 | 能量账单 + 每日打卡 + 数据导出 | 账单聚合与打卡手测通过 |
| M8 打磨 | 主题色板、动画走查、真机全流程回归、发布准备 | 全流程通过 |
