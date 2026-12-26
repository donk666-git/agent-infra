---
name: magic-phone
description: 用户指定自己的荣耀 Magic 或 jamy 安卓手机时，使用本地 jamy 命令经 Tailscale 诊断连接、查看或操作屏幕、只读获取相册照片和视频。适用于具有本机命令执行能力的 Agent。其他人的手机和纯本地文件整理不使用此技能。
---

# 我的 Magic

本技能指定我自己的 Magic，通用工具由独立的 tailscale-phone-bridge 项目维护。只为用户当前要求使用相应能力，不为读相册先截屏。

## 找到已配置的设备

- 在 Mac 优先用已配置的 `jamy`。如果 PATH 没加载，使用 `"$HOME/.local/bin/jamy"`。只有在已确认该命令对应本机设置的 Magic 时才能执行手机操作。
- 其他电脑即使同步了此技能，也需要本机能访问正确的工具、Tailscale 节点与凭据。没有专用入口时，先报告缺失项，不要猜测目标、改用其他默认手机或自行复制凭据。当前工具的控制端已验证 macOS，不能据此宣称 Windows 原生可用。
- 只检查连接时用 `jamy doctor`。它分别检查 Tailscale、屏幕远控、启动助手，不读屏、不重启。不要向用户索取明文密码、同步码或含密钥的截图。

## 操作屏幕

- 要看屏幕直接运行 `jamy screen`，用当前 Agent 的本地图片查看能力打开返回的临时 PNG。无法看图时不盲点。仅验证认证和画面用 `jamy status`。用户要求保持服务关闭时只用 `doctor`。
- 多步操作优先 `jamy session --idle 90`。在同一终端进程的标准输入逐行发送指令，先发 `screen`。使用最新画面的像素坐标，按需发送 `tap X Y --after`、`swipe X1 Y1 X2 Y2 --after`、`back --after`、`home --after` 或 `recents --after`。逐步检查新截图，结束发送 `quit`。没有交互终端时逐次调用 `jamy tap X Y --after` 等单步命令。
- 遇到占用，等待原会话释放。读屏断开会尝试重连一次，手势不会自动重发。卡顿或结果不明时先核实当前画面。锁屏、付款、敏感授权和秘密输入交给用户本人。仅清理本次创建且不需交付的临时截图。

## 恢复连接

远控使用 5900，助手使用 5901，两者可独立运行。助手在线且远控明确拒绝时，已开启按需恢复的本机可自动尝试重启一次。若不希望自动重启，用 `jamy --no-recover status`。认证失败则停止重试。若两项都关闭，让用户保持 Tailscale 在线，在手机「jamy 启动助手」点「启动照片同步服务」或直接点「启动远控」。确认卡屏且排除锁屏、静态页面和受保护内容后，退出会话再用 `jamy restart-vnc`。不要自行更改 Clash、VPN 常开、安卓权限、后台耗电或调试设置。

## 只读相册

用 `jamy photos status` 和 `jamy photos list --since YYYY-MM-DD --tailscale-only --json`。加 `--video` 会同时包含视频与照片。根据 `jamy photos sync --help` 确认筛选能力，备份优先用 `--tailscale-only --strict-sha-only`，先 `--dry-run`。仅视频或限定结束日期时，若当前版本不支持直接筛选，按媒体类型、拍摄时间和相册过滤清单，只获取匹配的原件。备份应在目标盘读回比对手机端 SHA-256 后再报告结果，保留手机原件。
