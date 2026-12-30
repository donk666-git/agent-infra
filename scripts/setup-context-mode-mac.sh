#!/bin/bash
# Deploy Context Mode MCP + Codex hooks from agent-infra's pinned version and approval policy.
set -euo pipefail
umask 077

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
mcp_dir="$repo/mcp/context-mode"
version="$(tr -d '[:space:]' < "$mcp_dir/VERSION")"
codex_home="${CODEX_HOME:-$HOME/.codex}"
skills=(ctx-doctor ctx-stats ctx-upgrade)

case "$version" in
    ''|*[!0-9a-zA-Z.+-]*)
        echo "无效的版本号：$mcp_dir/VERSION" >&2
        exit 1
        ;;
esac

for cmd in node npm codex; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "未找到命令：$cmd" >&2
        exit 1
    }
done

node -e 'const [a,b]=process.versions.node.split(".").map(Number); process.exit(a>24||(a===24&&b>=15)?0:1)' || {
    echo "context-mode 需要 Node >= 24.15.0，当前为 $(node --version)" >&2
    exit 1
}

test -f "$mcp_dir/codex-permissions.toml"

installed_version=""
if command -v context-mode >/dev/null 2>&1; then
    installed_version="$(context-mode --version 2>/dev/null | head -n 1 | tr -d '[:space:]' || true)"
fi
if [[ "$installed_version" != "$version" ]]; then
    echo "安装 context-mode@${version}（当前：${installed_version:-未安装}）"
    npm install -g "context-mode@${version}" --ignore-scripts
fi

# Preflight skill targets before setup, which itself overwrites differing SKILL.md files.
mkdir -p "$codex_home/skills"
for name in "${skills[@]}"; do
    src="$repo/skills/$name"
    dst="$codex_home/skills/$name"
    test -f "$src/SKILL.md"
    if [[ -L "$dst" ]]; then
        if ! [[ "$dst" -ef "$src" ]]; then
            echo "已存在指向其他位置的符号链接，未运行 setup 也未覆盖：$dst" >&2
            exit 1
        fi
    elif [[ -e "$dst" ]]; then
        if ! [[ -d "$dst" && -f "$dst/SKILL.md" ]] || ! cmp -s "$src/SKILL.md" "$dst/SKILL.md"; then
            echo "已存在与本仓库内容不同的目录，未运行 setup 也未覆盖：$dst" >&2
            exit 1
        fi
    else
        ln -s "$src" "$dst"
        echo "已连接 $dst"
    fi
done

context-mode setup --yes --agents codex

# Replace identical setup-generated real directories with repo symlinks; never overwrite edits.
backup_dir="$(mktemp -d)"
cleanup() {
    for name in ctx-doctor ctx-stats ctx-upgrade; do
        if [[ -e "$backup_dir/$name" && ! -e "$codex_home/skills/$name" ]]; then
            mv "$backup_dir/$name" "$codex_home/skills/$name"
        fi
    done
    rm -rf "$backup_dir"
}
trap cleanup EXIT

for name in "${skills[@]}"; do
    src="$repo/skills/$name"
    dst="$codex_home/skills/$name"
    if [[ -e "$dst" || -L "$dst" ]] && ! [[ "$dst" -ef "$src" ]]; then
        if [[ -d "$dst" && ! -L "$dst" && -f "$dst/SKILL.md" ]] && cmp -s "$src/SKILL.md" "$dst/SKILL.md"; then
            mv "$dst" "$backup_dir/$name"
        else
            echo "目标已存在且与本仓库内容不同，未覆盖：$dst" >&2
            exit 1
        fi
    fi
done

bash "$repo/scripts/link-context-mode-mac.sh"
node "$repo/scripts/apply-context-mode-permissions.mjs" "$codex_home/config.toml" "$mcp_dir/codex-permissions.toml"

if context-mode doctor --agents codex; then
    echo "Context Mode 部署完成（Codex）。"
else
    echo "doctor 报告存在未通过项：全新安装若仅 hook-seen 未通过，启动一次 Codex 会话后重跑 context-mode doctor --agents codex。" >&2
fi
