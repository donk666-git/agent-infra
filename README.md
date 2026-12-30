# agent-infra

本机的 Agent Skill 与 MCP 服务配置仓库。Skill 的入口和配套文件集中维护在 `skills/<name>/`；MCP 服务的版本锁、审批策略和说明集中维护在 `mcp/<name>/`，部署脚本放在 `scripts/`。

| Skill | 上游 | 导入版本 |
| --- | --- | --- |
| `bestpaper-writing` | [Best-Paper-Writing-Skill](https://github.com/gulucaptain/Best-Paper-Writing-Skill) | `b9eff99a2130bea960ef1050eacf9f40cb792dd4` |
| `security-audit` | [Cloudflare security-audit-skill](https://github.com/cloudflare/security-audit-skill) | `c1c8a8c1471069fb0e188eeaff69b8e8db6564a8` |
| `newshub` | [NewsHub Agent 接入](https://wqu.guru/agent) | `0.4.0`，revision `b574f38` |
| `magic-phone` | [tailscale-phone-bridge](https://github.com/donk666-git/tailscale-phone-bridge) | 自用 Magic 入口，兼容本地 CLI 基线 `229605b` |
| `muster` | 本机 Muster 的内置 `runner` 技能 | `0.23.0-muster (382a39b)`，适配独立应用目录 |
| `ctx-doctor` | [mksglu/context-mode](https://github.com/mksglu/context-mode) 附带 Codex 技能 | `2.2.25` |
| `ctx-stats` | [mksglu/context-mode](https://github.com/mksglu/context-mode) 附带 Codex 技能 | `2.2.25` |
| `ctx-upgrade` | [mksglu/context-mode](https://github.com/mksglu/context-mode) 附带 Codex 技能 | `2.2.25` |

## Muster 多 Agent 协作

安装并打开 Muster 后，执行 `bash scripts/link-muster-mac.sh`。这个脚本将 `skills/muster/` 链接到本机技能目录，保留应用自动维护的 `runner`。Codex 可用「$muster 列出团队和成员」，Claude Code 可用「/muster 列出团队和成员」。Antigravity CLI 已有技能目录时也会建立链接。

技能只保存调用规则。Muster 提供应用、命令行和任务服务。外部会话先用 `muster status --json` 确认连接的是 `com.wycstudios.muster/runnerd.sock`。若没有 `muster` 快捷命令，使用 `"$HOME/Library/Application Support/com.wycstudios.muster/bin/runner" status --json`。Mission 成员使用任务自带的 `runner` 命令。

升级应用后，对照本机 `~/.agents/skills/runner/SKILL.md` 与 `muster help agents` 更新协作规则。不要复制用户路径、托管标记、任务数据库、会话记录或账号信息。Windows 目录联接只分发技能文件，当前入口针对 macOS。

## Context Mode（MCP + 入口技能）

Context Mode 本体是本地 MCP 服务（npm 包 `context-mode`）加 Codex hooks，另附带 3 个手动入口技能 `ctx-doctor`、`ctx-stats`、`ctx-upgrade`（上游 `codex/skills/`，含 Elastic-2.0 `LICENSE`）。两部分在本仓库分开维护：

- MCP 服务定义、版本锁（`VERSION`）、高风险工具审批策略（`codex-permissions.toml`）和完整说明在 [`mcp/context-mode/`](mcp/context-mode/README.md)。机器相关的绝对路径、`hooks.json` 信任哈希和本地索引库不入库，由官方 `setup` 在每台机器生成。
- 3 个技能在 `skills/ctx-*`，只软链接到 Codex（`${CODEX_HOME:-~/.codex}/skills`），不链接到 Claude Code 或共享 `.agents/skills`，避免未装 MCP 的客户端加载无效入口。

macOS 一键部署或对齐（自动按 `VERSION` 安装、运行 `context-mode setup`、把内容一致的同名技能目录换成仓库软链接、合并 per-tool 审批覆盖并自检）：

```sh
bash scripts/setup-context-mode-mac.sh
```

也可单独运行 `bash scripts/link-context-mode-mac.sh` 只建立技能软链接（要求 MCP 已配置且无同名冲突）。链接建立后重跑 `context-mode setup` 兼容：它按 `SKILL.md` 文件原子写入，不会拆掉目录链接；因此不要在 `skills/ctx-*` 里手改提示词，否则 doctor 的 `skills` 一致性检查会失败。Windows 只可用文末 Junction 方式链接技能，MCP 部署见 `mcp/context-mode/README.md`。

`ctx_execute` 在宿主机以当前用户直接执行（无权限沙箱），本仓库默认给 `ctx_execute`、`ctx_batch`、`ctx_index`、`ctx_upgrade`、`ctx_purge` 设 `approval_mode = "prompt"` 保留确认。升级和卸载步骤见 [`mcp/context-mode/README.md`](mcp/context-mode/README.md)。只使用本地 npm 包 `context-mode`，不要运行 `npx @context-mode/cli`（那是独立的付费 Gateway 产品）。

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
