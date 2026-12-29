#!/usr/bin/env bash
# Ashen-Oath: Linux deterministic verification gate (mirrors scripts/verify.ps1).
# Exits 0 only when all checks pass.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

FAILURES=()
echo "== Ashen-Oath verify (Linux) =="

# 1. Validate .agent/feature_list.json
if [[ -f ".agent/feature_list.json" ]]; then
  if command -v python3 >/dev/null 2>&1; then
    if python3 - <<'PY'
import json, sys
with open(".agent/feature_list.json", "r", encoding="utf-8") as fh:
    data = json.load(fh)
features = data.get("features")
if not isinstance(features, list):
    print("Missing top-level 'features' array.", file=sys.stderr)
    sys.exit(1)
allowed = {"not_started", "in_progress", "failing", "passing", "blocked"}
seen = set()
for f in features:
    fid = (f.get("id") or "").strip()
    if not fid or fid in seen:
        print(f"Invalid or duplicate feature id: {fid!r}", file=sys.stderr)
        sys.exit(1)
    seen.add(fid)
    st = f.get("status")
    if st not in allowed:
        print(f"Feature {fid} has invalid status: {st!r}", file=sys.stderr)
        sys.exit(1)
    if st == "passing" and not (f.get("evidence") or "").strip():
        print(f"Feature {fid} is 'passing' without verification 'evidence'.", file=sys.stderr)
        sys.exit(1)
print(f"[OK] feature_list.json valid ({len(features)} features)")
PY
    then
      :
    else
      FAILURES+=("feature_list.json validation failed.")
    fi
  else
    FAILURES+=("python3 not available to validate feature_list.json.")
  fi
else
  FAILURES+=("Missing .agent/feature_list.json")
fi

# 2. AGENTS.md instruction budget (<= 120 lines)
if [[ -f "AGENTS.md" ]]; then
  LINE_COUNT="$(wc -l < AGENTS.md | tr -d ' ')"
  if [[ "$LINE_COUNT" -gt 120 ]]; then
    FAILURES+=("AGENTS.md has $LINE_COUNT lines (budget: <= 120).")
  else
    echo "[OK] AGENTS.md budget ($LINE_COUNT / 120 lines)"
  fi
else
  FAILURES+=("Missing AGENTS.md")
fi

# 3. Secret-file hygiene check
TRACKED_SECRETS="$(git ls-files 2>/dev/null | grep -E '(^|/)\.env($|\.)' | grep -vE '\.env\.example$' || true)"
if [[ -n "$TRACKED_SECRETS" ]]; then
  FAILURES+=("Tracked secret env file(s) detected: $TRACKED_SECRETS")
else
  echo "[OK] No tracked .env secret files"
fi

# 4. Godot 4.x headless checks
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

if [[ -f "project.godot" ]]; then
  if [[ -z "$GODOT_BIN" ]]; then
    FAILURES+=("project.godot exists, but Godot 4 CLI is not installed.")
  else
    BOOT_OUT="$("$GODOT_BIN" --headless --quit --path "$REPO_ROOT" 2>&1 || true)"
    BOOT_STATUS=0
    if echo "$BOOT_OUT" | grep -qE "SCRIPT ERROR|Parse Error|Failed to load script"; then
      BOOT_STATUS=1
    fi
    if [[ "$BOOT_STATUS" -ne 0 ]]; then
      FAILURES+=("Godot headless boot check failed:
$BOOT_OUT")
    else
      echo "[OK] Godot headless boot check passed (zero script errors)"
    fi

    if [[ -f "tests/run_tests.gd" ]]; then
      TEST_OUT="$("$GODOT_BIN" --headless --path "$REPO_ROOT" -s res://tests/run_tests.gd 2>&1)" && TEST_RC=0 || TEST_RC=$?
      echo "$TEST_OUT"
      if [[ "$TEST_RC" -ne 0 ]] || echo "$TEST_OUT" | grep -qE "SCRIPT ERROR|Parse Error|Failed to load script"; then
        FAILURES+=("GDScript unit tests failed (exit $TEST_RC).")
      else
        echo "[OK] GDScript unit tests passed"
      fi
    fi
  fi
else
  echo "[INFO] No project.godot yet; skipping Godot checks."
fi

if [[ "${#FAILURES[@]}" -gt 0 ]]; then
  echo ""
  echo "Verification FAILED (${#FAILURES[@]} issue(s)):"
  for item in "${FAILURES[@]}"; do
    echo "  - $item"
  done
  exit 1
fi

echo ""
echo "Verification PASSED."
exit 0
