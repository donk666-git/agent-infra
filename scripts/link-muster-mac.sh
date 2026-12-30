#!/bin/bash
# Link the Muster skill without replacing the app-managed runner skill.
set -euo pipefail
umask 077
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
src="$repo/skills/muster"
test -f "$src/SKILL.md"
test -f "$src/references/runner.md"
roots=("${DSH_AGENTS_HOME:-$HOME/.agents}/skills" "$HOME/.agents/skills"
       "${CODEX_HOME:-$HOME/.codex}/skills" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills")
if [[ -d "$HOME/.gemini/antigravity-cli/skills" ]]; then
    roots+=("$HOME/.gemini/antigravity-cli/skills")
fi
for root in "${roots[@]}"; do
    dst="$root/muster"
    if [[ -e "$dst" || -L "$dst" ]] && ! [[ "$dst" -ef "$src" ]]; then
        echo "目标已存在，未覆盖，请先核对 $dst" >&2
        exit 1
    fi
done
for root in "${roots[@]}"; do
    dst="$root/muster"
    if ! [[ "$dst" -ef "$src" ]]; then
        mkdir -p "$root"
        ln -s "$src" "$dst"
        echo "已连接 $dst"
    fi
done
