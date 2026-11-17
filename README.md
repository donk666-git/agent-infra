# agent-infra

本机的 Agent Skill 仓库。所有 Skill 的入口和配套文件集中维护在 `skills/<name>/`。

| Skill | 上游 | 导入版本 |
| --- | --- | --- |
| `bestpaper-writing` | [Best-Paper-Writing-Skill](https://github.com/gulucaptain/Best-Paper-Writing-Skill) | `b9eff99a2130bea960ef1050eacf9f40cb792dd4` |
| `security-audit` | [Cloudflare security-audit-skill](https://github.com/cloudflare/security-audit-skill) | `c1c8a8c1471069fb0e188eeaff69b8e8db6564a8` |
| `newshub` | [NewsHub Agent 接入](https://wqu.guru/agent) | `0.4.0`，revision `b574f38` |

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
