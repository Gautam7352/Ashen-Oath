#!/usr/bin/env bash
# Ashen-Oath: Linux environment bootstrap & health check (mirrors scripts/init.ps1).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "== Ashen-Oath init (Linux) =="

if [[ -d ".git" ]]; then
  echo "Branch: $(git branch --show-current 2>/dev/null || echo 'detached')"
  echo "Last commits:"
  git log -n 5 --oneline 2>/dev/null || true
else
  echo "Not a git repository (skipping git status)."
fi

MISSING=0
for f in "AGENTS.md" "scripts/verify.sh" "scripts/verify.ps1" ".agent/feature_list.json" ".agent/progress.md"; do
  if [[ ! -f "$f" ]]; then
    echo "[MISSING] $f"
    MISSING=1
  fi
done
if [[ "$MISSING" -eq 0 ]]; then
  echo "[OK] Harness files present."
fi

# Toolchain probe
GODOT_BIN=""
for candidate in godot4 godot "$HOME/.local/bin/godot4" "$HOME/.local/bin/godot"; do
  if command -v "$candidate" >/dev/null 2>&1; then
    GODOT_BIN="$(command -v "$candidate")"
    break
  elif [[ -x "$candidate" ]]; then
    GODOT_BIN="$candidate"
    break
  fi
done

if [[ -n "$GODOT_BIN" ]]; then
  echo "[OK] Godot: $("$GODOT_BIN" --version 2>/dev/null | head -n 1) ($GODOT_BIN)"
else
  echo "[MISSING] Godot 4.x binary not found (checked PATH and ~/.local/bin/godot4)."
fi

for cmd in python3 node jq rg; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "[OK] $cmd: $(command -v "$cmd")"
  else
    echo "[INFO] $cmd not found"
  fi
done

if [[ -f ".agent/feature_list.json" ]] && command -v jq >/dev/null 2>&1; then
  NEXT_TASK="$(jq -r '.features[] | select(.status != "passing") | "[\(.status)] \(.id): \(.title)"' .agent/feature_list.json | head -n 1)"
  if [[ -n "$NEXT_TASK" ]]; then
    echo "Next pending feature: $NEXT_TASK"
  else
    echo "All features in .agent/feature_list.json are passing."
  fi
fi

echo "Next step: run 'bash scripts/verify.sh' before marking work complete."
