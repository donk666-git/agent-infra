#!/bin/bash
# Link a single personal skill. Preserve unrelated entries and client defaults.
set -euo pipefail
umask 077
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
src="$repo/skills/magic-phone"
test -f "$src/SKILL.md"
roots=("${DSH_AGENTS_HOME:-$HOME/.agents}/skills" "$HOME/.agents/skills"
       "${CODEX_HOME:-$HOME/.codex}/skills" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills")
if [[ -d "$HOME/.gemini/antigravity-cli/skills" ]]; then
    roots+=("$HOME/.gemini/antigravity-cli/skills")
fi
for root in "${roots[@]}"; do
    dst="$root/magic-phone"
    if [[ -e "$dst" || -L "$dst" ]] && ! [[ "$dst" -ef "$src" ]]; then
        echo "目标已存在，未覆盖，请先核对 $dst" >&2
        exit 1
    fi
done
for root in "${roots[@]}"; do
    dst="$root/magic-phone"
    if ! [[ "$dst" -ef "$src" ]]; then
        mkdir -p "$root"
        ln -s "$src" "$dst"
        echo "已连接 $dst"
    fi
done
