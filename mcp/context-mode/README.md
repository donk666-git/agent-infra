# Context Mode（Codex MCP 服务）

Context Mode（上游 [mksglu/context-mode](https://github.com/mksglu/context-mode)，许可证 Elastic-2.0）是本地 MCP 服务加宿主 hooks，用来把大段命令输出和文件检索留在本地索引里，只把摘要送进模型上下文。它附带 3 个手动入口技能，单独维护在仓库的 `skills/ctx-doctor`、`skills/ctx-stats`、`skills/ctx-upgrade`。

本目录只保存**跨机器一致的 MCP 定义和策略**，不保存某台机器的路径或运行数据：

| 文件 | 作用 |
| --- | --- |
| `VERSION` | 锁定的 npm 包 `context-mode` 版本，目前只启用 Codex |
| `codex-permissions.toml` | 合并进 `~/.codex/config.toml` 的 per-tool 审批覆盖 |

## 安装与部署（macOS）

前置条件：Node `>= 24.15.0`、npm、Codex CLI。在仓库根目录运行：

```sh
bash scripts/setup-context-mode-mac.sh
```

脚本可重复执行，依次完成：

1. 读取 `VERSION`，本机未安装或版本不一致时执行 `npm install -g context-mode@<VERSION> --ignore-scripts`（该包本身无 lifecycle scripts 和外部依赖）。
2. **先预检** `~/.codex/skills/ctx-*`：若是链接到别处的软链接、或 `SKILL.md` 与本仓库逐字节不同的真实目录，直接报错退出（官方 `context-mode setup` 本身会覆盖内容不同的 `SKILL.md`，所以必须在运行 `setup` 前拦截）。尚不存在的入口先建软链接指向本仓库。
3. 运行官方 `context-mode setup --yes --agents codex` 生成本机 MCP、hooks 和信任哈希。随后把仍为真实目录（且 `SKILL.md` 与本仓库一致）的 `ctx-*` 移入临时备份并换成本仓库软链接。
4. 运行 `scripts/link-context-mode-mac.sh` 核对链接，再用 `scripts/apply-context-mode-permissions.mjs` 把 `codex-permissions.toml` 幂等合并进 `${CODEX_HOME:-~/.codex}/config.toml`（只替换 `[mcp_servers.context-mode.tools.*]` 子表，不动其他配置，保留文件权限，内容不变时不写盘）。
5. 运行 `context-mode doctor --agents codex` 做自检。

脚本只改 Codex，不改 Claude Code 或 `~/.agents/skills`。临时隔离验证可用 `CODEX_HOME=/tmp/... bash scripts/setup-context-mode-mac.sh`。Windows 未提供部署脚本：技能目录可用根 README 的 Junction 方式链接，MCP 与 hooks 需按上游 Windows 文档手动配置，本仓库的 `codex-permissions.toml` 可直接复用。

## 哪些东西不进仓库

`context-mode setup` 会按本机环境写入以下内容，因此**不要**把生成结果复制进仓库：

- `~/.codex/config.toml` 里 `[mcp_servers.context-mode]` 的绝对 `node` 与 `server.mjs` 路径（脚本运行 `setup` 时由官方合并生成，`setup` 重跑也会保留本目录的 `tools.*` 覆盖）。
- `~/.codex/hooks.json` 与 `config.toml` 中的 `[hooks.state."..."] trusted_hash`：哈希绑定命令字符串和绝对路径，换机器或换安装位置即失效。Codex 的 4 个 hook 事件为 `SessionStart`、`UserPromptSubmit`、`PreToolUse`、`PostToolUse`。
- `~/.context-mode/`：本地 SQLite 索引库（按项目分库）和 `setup` 自动生成的配置备份（`~/.context-mode/backups`）。清理索引优先用 `ctx_purge` 工具或 `setup --remove`，不要直接 `rm -rf ~/.context-mode`（里面有回滚备份）。

## 安全边界

`ctx_execute` 在本机以当前用户身份直接 `spawn` 子进程，**没有操作系统级权限沙箱**：它能访问你的文件、网络和 shell 环境，默认最长运行 10 分钟。“Sandbox”在上游文档里只表示输出留在本地索引、不进入模型上下文。另外官方 `setup` 给 Codex 写入的是 `default_tools_approval_mode = "approve"`（全部工具免确认）。

因此本仓库的 `codex-permissions.toml` 给 5 个有副作用或高权限的工具单独设 `approval_mode = "prompt"`：`ctx_execute`、`ctx_batch`、`ctx_index`（可抓 URL）、`ctx_upgrade`（会跑 `npm i -g`）、`ctx_purge`（删索引）。`ctx_search`、`ctx_resume`、`ctx_stats`、`ctx_doctor` 保持官方默认。注意 Codex 在 `approval_policy = "never"` 且完全关闭沙箱限制等非交互全自动模式下仍可能自动放行审批请求，不要把 per-tool `prompt` 当作无人值守环境下的隔离边界。

PreToolUse hook 会拦截部分原生大输出命令（如直接 `cat` 超大文件）并提示改用 `ctx_execute` 等工具，这是上下文优化提示而非安全沙箱。只安装本地 npm 包 `context-mode`，**不要运行 `npx @context-mode/cli`**（那是独立的付费 Private AI Gateway 产品）。

## 升级与卸载

升级版本：

1. 修改本目录 `VERSION` 为新版本号。
2. 运行 `bash scripts/setup-context-mode-mac.sh`。`setup` 会通过软链接把新版 `SKILL.md` 写回 `skills/ctx-*`。
3. 审查 `git diff`（确认 `skills/ctx-*` 与上游渲染结果一致，没有混入自定义改动），把根 `README.md` 技能表中 3 个 `ctx-*` 的版本号同步为新版本并重启 Codex。如果在 Codex 内用 `$ctx-upgrade` 升级，它会自行执行 `npm i -g`，升级后把实际版本回填到 `VERSION`。

卸载（仅 Codex）：

```sh
context-mode setup --remove --yes --agents codex
unlink ~/.codex/skills/ctx-doctor
unlink ~/.codex/skills/ctx-stats
unlink ~/.codex/skills/ctx-upgrade
```

`setup --remove` 可能恢复或移除 `~/.codex/skills` 下的同名入口；仓库内 `skills/ctx-*` 和本目录文件不受影响。全局 npm 包如不再使用可另行 `npm uninstall -g context-mode`。
