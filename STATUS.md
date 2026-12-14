# STATUS

## 未收尾

- 发布 GitHub：仓库未建（建议名 `WhatTodo`）、remote 未配、`v1.0.0` 未提交／打标签／发 Release；发布前重跑 `tools/dist.sh`（现有 `dist/` 包早于主页 logo 与字体改动）
- 签名密钥离线备份：`app/android/whattodo-release.jks` + `app/android/key.properties`（不入库）
- 真机验收：release `1.0.0` 已装，待用户确认主页 logo／标题与全流程

## 备忘

- 装机：`tools/deploy.sh`（build → install --user 0 → 启动）；`-n` 只装不构建、`-u` 先卸载（清数据，签名冲突时用）、`-s <serial>` 指定设备、`tools/deploy.sh release` 出 release 自测包
- 发版包：`tools/dist.sh`（校验正式签名、校验包内无 LLM key，输出 `dist/WhatTodo-v<VERSION>.apk`）
