# agent-infra

本机的 Agent Skill 仓库。所有 Skill 的入口和配套文件集中维护在 `skills/<name>/`。

| Skill | 上游 | 导入版本 |
| --- | --- | --- |
| `bestpaper-writing` | [Best-Paper-Writing-Skill](https://github.com/gulucaptain/Best-Paper-Writing-Skill) | `b9eff99a2130bea960ef1050eacf9f40cb792dd4` |
| `security-audit` | [Cloudflare security-audit-skill](https://github.com/cloudflare/security-audit-skill) | `c1c8a8c1471069fb0e188eeaff69b8e8db6564a8` |
| `newshub` | [NewsHub Agent 接入](https://wqu.guru/agent) | `0.4.0`，revision `b574f38` |
| `magic-phone` | [tailscale-phone-bridge](https://github.com/donk666-git/tailscale-phone-bridge) | 自用 Magic 入口，兼容本地 CLI 基线 `229605b` |

## Magic 手机和 Mac

`skills/magic-phone/` 只保存个人操作约定。CLI、安卓助手和面向其他用户的通用技能在独立仓库开发。不要将设备配置、密码、同步码、签名文件或手机媒体加入此仓库。

在 Mac 安装并配置自己的 `jamy` 入口后，在仓库根目录执行 `bash scripts/link-magic-mac.sh`。脚本仅创建缺失的技能链接，发现同名冲突会退出。Codex、Claude Code、DeepSeek Harness 默认共享这份技能，若本机已有 Antigravity CLI 技能目录也会链接。客户端能否操作屏幕还取决于本地命令和图片查看能力。用 `jamy doctor` 检查连通性。Windows 上的目录联接只分发说明，当前没有验证原生 Windows 控制端。

## Windows 本机加载

每个 Skill 目录只存一份。用户级入口用 Windows 目录联接（Junction）指向本仓库。

| 客户端 | 用户级入口 | 试用 |
| --- | --- | --- |
| [Codex](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills) | `~/.agents/skills` | 在输入框选 Skill 或输入 `$newshub` |
| [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/skill/skill-filesystem/README.zh.md) | 默认共用 `~/.agents/skills`（自定义时为 `$DSH_AGENTS_HOME/skills`） | 在支持 Skill 的会话里输入「使用 newshub 查最近一周的开发依赖更新」 |
| [Claude Code](https://code.claude.com/docs/en/skills) | `~/.claude/skills`（自定义时为 `$CLAUDE_CONFIG_DIR/skills`） | 输入 `/newshub` 加查询内容 |

迁移本仓库或添加新 Skill 后，可在 PowerShell 中为新目录建立联接。下例以 `newshub` 为例，已存在的入口需先检查其目标。

```powershell
$skill = 'newshub'
$source = Join-Path 'E:\repo\agent-infra\skills' $skill
$roots = @(
    (Join-Path $env:USERPROFILE '.agents\skills')
    (Join-Path $env:USERPROFILE '.claude\skills')
)
foreach ($root in $roots) {
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    $entry = Join-Path $root $skill
    if (-not (Get-Item -LiteralPath $entry -Force -ErrorAction SilentlyContinue)) {
        New-Item -ItemType Junction -Path $entry -Target $source | Out-Null
    }
}
```

改动现有 Skill 时，在 `skills/<name>/` 编辑即可。更新上游时，下载完整 Skill 目录，检查差异后更新上表的版本。新增目录时，为它建立一次联接。目录联接在每台本机各自建立，远程或隔离运行环境需要能访问对应 Skill 文件。

`newshub` 的公开资讯查询需要访问 wqu.guru。Cloudflare 全量安全审计需要客户端提供其工作流使用的子代理和本地校验脚本执行能力。
