#!/usr/bin/env bash
# Ashen-Oath: deterministic verification gate (Linux mirror of scripts/verify.ps1).
# Agents MUST run this before marking any feature or task complete.
# Exits 0 only when all enabled checks pass.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

failures=()

echo "== Ashen-Oath verify (Linux) =="

# 1. Validate .agent/feature_list.json is parseable and follows the default-fail contract
FEATURE_FILE="${REPO_ROOT}/.agent/feature_list.json"
if [[ -f "${FEATURE_FILE}" ]]; then
    if command -v python3 >/dev/null 2>&1; then
        val_out="$(python3 - "${FEATURE_FILE}" <<'PY'
import json, sys

path = sys.argv[1]
try:
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
except Exception as exc:
    print(f"feature_list.json failed to parse: {exc}")
    sys.exit(1)

features = data.get("features") if isinstance(data, dict) else None
if not isinstance(features, list):
    print("feature_list.json is missing top-level 'features' array.")
    sys.exit(1)

allowed = {"not_started", "in_progress", "failing", "passing", "blocked"}
seen = set()
errs = []
for f in features:
    fid = f.get("id", "") if isinstance(f, dict) else ""
    if not isinstance(fid, str) or not fid.strip():
        errs.append("A feature entry is missing 'id'.")
    elif fid in seen:
        errs.append(f"Duplicate feature id: {fid}")
    else:
        seen.add(fid)

    status = f.get("status", "") if isinstance(f, dict) else ""
    if status not in allowed:
        errs.append(f"Feature '{fid}' has invalid status '{status}'.")

    evidence = f.get("evidence", "") if isinstance(f, dict) else ""
    if status == "passing" and (not isinstance(evidence, str) or not evidence.strip()):
        errs.append(f"Feature '{fid}' is 'passing' without verification 'evidence'.")

if errs:
    for e in errs:
        print(e)
    sys.exit(1)

print(f"COUNT={len(features)}")
PY
)"
        val_rc=$?
        if [[ ${val_rc} -ne 0 ]]; then
            while IFS= read -r line; do
                [[ -n "${line}" ]] && failures+=("${line}")
            done <<< "${val_out}"
        else
            count="${val_out#COUNT=}"
            echo "[OK] feature_list.json valid (${count} features)"
        fi
    elif command -v jq >/dev/null 2>&1; then
        if jq -e '
            (.features | type == "array")
            and ((.features | map(.id) | length) == (.features | map(.id) | unique | length))
            and all(.features[];
                ((.id // "") | type == "string" and length > 0)
                and (.status as $s | ["not_started","in_progress","failing","passing","blocked"] | index($s) != null)
                and (if .status == "passing" then ((.evidence // "") | type == "string" and (gsub("^\\s+|\\s+$";"") | length > 0)) else true end)
            )
        ' "${FEATURE_FILE}" >/dev/null 2>&1; then
            count="$(jq '.features | length' "${FEATURE_FILE}")"
            echo "[OK] feature_list.json valid (${count} features)"
        else
            failures+=("feature_list.json failed jq schema validation.")
        fi
    else
        failures+=("Neither python3 nor jq is available to validate .agent/feature_list.json.")
    fi
else
    failures+=("Missing .agent/feature_list.json")
fi

# 2. Check AGENTS.md instruction budget (keep lean: <= 120 lines)
AGENTS_FILE="${REPO_ROOT}/AGENTS.md"
if [[ -f "${AGENTS_FILE}" ]]; then
    line_count="$(wc -l < "${AGENTS_FILE}" | tr -d '[:space:]')"
    # Count trailing line without newline to match PowerShell Get-Content .Count
    if [[ -s "${AGENTS_FILE}" && -n "$(tail -c 1 "${AGENTS_FILE}")" ]]; then
        line_count=$((line_count + 1))
    fi
    if [[ ${line_count} -gt 120 ]]; then
        failures+=("AGENTS.md has ${line_count} lines (budget: <= 120). Move details into docs/ or .agent/workflows.md.")
    else
        echo "[OK] AGENTS.md budget (${line_count} / 120 lines)"
    fi
else
    failures+=("Missing AGENTS.md")
fi

# 3. Quick secret-file hygiene check (never track .env / keys)
tracked_secrets="$(git ls-files 2>/dev/null | grep -E '(^|/)\.env($|\.)' | grep -vE '\.env\.example$' || true)"
if [[ -n "${tracked_secrets}" ]]; then
    failures+=("Tracked secret env file(s) detected: $(echo "${tracked_secrets}" | tr '\n' ' ')")
else
    echo "[OK] No tracked .env secret files"
fi

# 4. Stack-specific checks: Godot 4.x (GDScript)
PROJECT_GODOT="${REPO_ROOT}/project.godot"
GODOT_BIN=""
for candidate in \
    "$(command -v godot4 2>/dev/null || true)" \
    "$(command -v godot 2>/dev/null || true)" \
    "${HOME}/.local/bin/godot" \
    "/usr/local/bin/godot" \
    "/usr/local/bin/godot4"; do
    if [[ -n "${candidate}" && -x "${candidate}" ]]; then
        GODOT_BIN="${candidate}"
        break
    fi
done

if [[ -f "${PROJECT_GODOT}" ]]; then
    if [[ -z "${GODOT_BIN}" ]]; then
        failures+=("project.godot exists, but Godot 4 CLI is not installed (checked PATH and ~/.local/bin/godot).")
    else
        echo "[INFO] Using Godot: ${GODOT_BIN} ($("${GODOT_BIN}" --version 2>/dev/null | tail -n 1))"

        if [[ ! -d "${REPO_ROOT}/.godot/imported" ]]; then
            echo "[INFO] .godot/imported missing; running one-time headless import..."
            if ! "${GODOT_BIN}" --headless --path "${REPO_ROOT}" --import >/dev/null 2>&1; then
                failures+=("Godot headless --import failed.")
            fi
        fi

        boot_output="$("${GODOT_BIN}" --headless --path "${REPO_ROOT}" --quit 2>&1)"
        boot_rc=$?
        if [[ ${boot_rc} -ne 0 ]] || echo "${boot_output}" | grep -qE "SCRIPT ERROR|Parse Error|Failed to load script"; then
            failures+=("Godot headless boot check failed (exit ${boot_rc})."$'\n'"${boot_output}")
        else
            echo "[OK] Godot headless boot check passed (zero script errors)"
        fi

        if [[ -f "${REPO_ROOT}/tests/run_tests.gd" ]]; then
            test_output="$("${GODOT_BIN}" --headless --path "${REPO_ROOT}" -s res://tests/run_tests.gd 2>&1)"
            test_rc=$?
            echo "${test_output}"
            if [[ ${test_rc} -ne 0 ]] || echo "${test_output}" | grep -qE "SCRIPT ERROR|Parse Error|Failed to load script"; then
                failures+=("GDScript unit tests failed (exit ${test_rc}).")
            else
                echo "[OK] GDScript unit tests passed"
            fi
        fi
    fi
else
    echo "[INFO] No project.godot yet (pre-scaffold); skipping Godot headless checks."
fi

if [[ ${#failures[@]} -gt 0 ]]; then
    echo ""
    echo "Verification FAILED (${#failures[@]} issue(s)):"
    for f in "${failures[@]}"; do
        echo "  - ${f}"
    done
    exit 1
fi

echo ""
echo "Verification PASSED."
exit 0
