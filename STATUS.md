# STATUS

## 进度

- M0 骨架完成并通过真机验收（工程、依赖、drift schema v1、go_router + 主题、设置页、播种、logo 移植、覆盖安装时清 v1 遗留表）
- git：main 单线，里程碑粒度提交，M0 已入库

## 遗留

- 系统日历用 `device_calendar_plus`（原 `device_calendar` 锁 timezone ^0.9 与 flutter_local_notifications 冲突），M3 需真机验证建组与写入
- 设置页「提醒」分组（通知权限状态行、EMUI 说明）随 M2 一起做
- 真机现为 M0 debug 包：prefs 注入了 v1 的 LLM 配置，主题种子色被点成了蓝（设置页可改回）

## v1 移植范围（WhatTodo 目录）

- **直接抄**（cp + edit，见 AGENTS）：core/llm、core/sharing、core/notifications（剪番茄钟部分）、core/notification_settings、domain/instance、domain/share、domain/prediction、app/ui_kit
- **抄了再改**（读后重写）：core/db（表结构换字段、DAO 摘着抄）、features/form、任务/日程列表页
- **不抄重写**：v1 的牌堆/划牌动画/番茄钟/计时页/LLM 排序/历程页全部丢弃
- 解析结果字段改名：`errMsg` → `error`（`warning` 不变），移植 domain/prediction、domain/share 及对应 prompt 时同步
- 移植纪律：每抄一个文件先编译+测试通过再抄下一个

## 待用户拍板

主题色板与卡片配色去留（沿用 v1 色板还是 v2 重定）。
