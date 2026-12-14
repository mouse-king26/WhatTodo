# STATUS

## 进度

- M0 骨架（工程、依赖、drift schema、路由/主题、设置页、播种、logo 移植、覆盖安装时清 v1 遗留表）
- M1 录入（任务表单、解析预测、任务列表三页）
- M2 日程（实例生成、日程表单/列表）
- M3+M4 日历镜像（含任务 DDL）、提醒整体改由系统日历、主页（推荐漏斗/精力档决定主题色/换一批/空档提示）
- M5 Active（聚焦页、按住充能的结算圆钮 + 半屏结算抽屉、先放一放、返回键宽容期、kill 后现场恢复、主页卡片与任务列表播放按钮入口）
- M6 分享（文字/图片接收 → 落盘 → LLM 解析 → 快捷表单确认建立/取消丢弃、固定 id 幂等、重启恢复重开表单）；Active 进编辑不再给改任务性质
- M7 导出（SQLite 快照 VACUUM INTO → 系统分享面板，设置页「数据」分组）+ 复盘下线（能量账单/打卡/琐事数整块删除，schema v4 为数据基线，v3→v4 仅 drop daily_checkins 保数据）
- 一批交互打磨：结算与完成拆开（任务「累计/完成」双钮、项目只留累计，回主页轻提示）；任务卡/推荐卡四栏 tag 行（强度·DDL·预计时长·上次推进，空位补「无/未开始」）；表单面板主题色分化（任务按属性色、日程按日程绿、其余随精力档）；推荐打分改趁热 +10（≤2h）+ 积压 +12（>3d）；Active 去徽章行、结算圆钮下移

## 备忘

- 装机：`tools/deploy.sh`（build → install --user 0 → 启动）；`-n` 只装不构建、`-u` 先卸载（清数据，签名冲突时用）、`-s <serial>` 指定设备、`tools/deploy.sh release` 出 release 自测包
- 单测里测「与当前时间有关」的 DAO（如软删清未来实例）要用相对真实墙钟的日期，固定年月日会随时间推移变成「过去」而测不准（已踩）

## v1 移植范围（WhatTodo 目录）

- **直接抄**（cp + edit，见 AGENTS）：core/llm、core/sharing、domain/instance、domain/share、domain/prediction、app/ui_kit
- **抄了再改**（读后重写）：core/db（表结构换字段、DAO 摘着抄）、features/form、任务/日程列表页
- **不抄重写**：v1 的牌堆/划牌动画/番茄钟/计时页/LLM 排序/历程页全部丢弃
- 解析结果字段改名：`errMsg` → `error`（`warning` 不变），移植 domain/prediction、domain/share 及对应 prompt 时同步
- 移植纪律：每抄一个文件先编译+测试通过再抄下一个
