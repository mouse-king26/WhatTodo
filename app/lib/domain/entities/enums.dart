library;

/// 领域枚举：drift 与纯函数共用（core/db 依赖 domain，不反向）。

/// 任务三档：琐事 / 任务 / 项目
enum Tier { chore, task, project }

/// 强度：低 / 中 / 高
enum Intensity { low, medium, high }

/// 首页心理能量档：满血在线 / 常规续航 / 脑子已废
enum EnergyLevel { full, normal, low }

/// 每日打卡状态：顺畅 / 一般 / 很累
enum Mood { smooth, ok, tired }

/// 分享解析的 kind 判定（§5.3）
enum ShareKind { task, schedule, unknown }
