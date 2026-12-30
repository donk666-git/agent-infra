#!/bin/bash
# Link Context Mode's Codex command skills without touching other clients' skill directories.
set -euo pipefail
umask 077
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
codex_home="${CODEX_HOME:-$HOME/.codex}"
root="$codex_home/skills"
skills=(ctx-doctor ctx-stats ctx-upgrade)

command -v context-mode >/dev/null 2>&1 || {
    echo "未找到 context-mode 命令，请先 npm i -g context-mode" >&2
    exit 1
}
grep -q '\[mcp_servers\.context-mode\]' "$codex_home/config.toml" 2>/dev/null || {
    echo "$codex_home/config.toml 未配置 context-mode MCP，请先运行 context-mode setup --agents codex" >&2
    exit 1
}

for name in "${skills[@]}"; do
    src="$repo/skills/$name"
    dst="$root/$name"
    test -f "$src/SKILL.md"
    test -f "$src/LICENSE"
    if [[ -e "$dst" || -L "$dst" ]] && ! [[ "$dst" -ef "$src" ]]; then
        echo "目标已存在且非本仓库链接，未覆盖：${dst}（若是 context-mode setup 生成的同名目录，核对内容一致并备份移走后再运行）" >&2
        exit 1
    fi
done

for name in "${skills[@]}"; do
    src="$repo/skills/$name"
    dst="$root/$name"
    if ! [[ "$dst" -ef "$src" ]]; then
        mkdir -p "$root"
        ln -s "$src" "$dst"
        echo "已连接 $dst"
    fi
done
