---
name: muster
description: 在 Mac 上操作 Muster，查看或配置 Crew 和 Role，启动、跟进和协调 Mission，检查会话或排查连错 Runner 实例。适用于用户指定 Muster 或调用 $muster 的请求。仅询问方案或用法时不启动任务。
---

# Muster

Muster 沿用 Runner 的 CLI 语法。Crew 是可复用团队，Role 定义成员的运行时、模型和职责，Mission 是一次运行。先区分自己在任务内还是任务外。

## 在任务外确认实例

1. 用 `muster status --json` 读取 `socket`。确认路径以 `/com.wycstudios.muster/runnerd.sock` 结尾。同名团队、相同 ID 或应用版本都可能来自另一套数据。
2. 命令找不到或实例不对时，改用 `"$HOME/Library/Application Support/com.wycstudios.muster/bin/runner" status --json`。若验证成功，本次操作始终使用该完整路径。若仍无法连接，报告具体原因，不向旧实例写入。应用未运行时提示打开 Muster。
3. 用同一入口执行 `muster help agents` 获取配套说明。使用 `--help` 核对参数，优先读取 `--json`。下文和参考文件中任务外的命令都使用已验证入口。

## 选择并执行任务

- 查看团队用 `muster crew list --json`、`muster crew show "团队名" --json`。核对实际席位、模型覆盖和协作约定。改共享 Role 前检查其他团队是否也引用它。
- 用户要求运行指定团队时，先确认项目和目标。用 `muster mission start --crew "团队名" --title "任务名" --cwd "项目绝对路径" --goal "目标和验收条件" --json`。已登记项目可用 `--project`。仅请求分析或规划时不要启动实现流程。
- 启动、关联或增员后报告任务 ID 和回报去向。仅当 `mission list --linked-here` 确认当前聊天已关联，且 `linked_chat.reports` 为真，才承诺自动回报。外部 Codex 会话通常在 Muster 查看进度。交接后结束本轮，不自行启动轮询。
- 查进度用 `muster mission show <id> --json` 和 `muster mission feed <id>`。任务通知仅指示状态。只有用户作出决定后才代答待决问题。在任务外发消息会以用户身份出现。

## 已是 Mission 成员

沿用会话自带的 `runner` 命令和身份。不要清除会话变量、切到外部实例或用 `--as` 冒充同事。收到 `[inbox]` 用 `runner msg read`，需要恢复上下文时用 `runner msg read --all`。用 `runner msg post --to <队内句柄>` 发送交接、证据和未决项。交给发起人时不加 `--to`。无独立工作时结束本轮，等消息推送。

需要处理成员通信、会话控制、远程节点或关联回报的细节时，参阅[随附的 Runner 协作规则](references/runner.md)。这份副本来自 Muster 的内置技能，参数变化以当前安装版本的帮助为准。
