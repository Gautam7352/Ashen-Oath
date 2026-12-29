# On-Demand Agent Workflows (Progressive Disclosure)

Load this file **only** when executing one of the workflows below. Do not copy its contents into `AGENTS.md`.

## 1. Starting a Feature Session
1. Run `powershell -ExecutionPolicy Bypass -File scripts/init.ps1`.
2. Read `.agent/progress.md` and inspect the single target entry in `.agent/feature_list.json`.
3. Explore read-only first; write a 3–6 bullet plan covering exact files to touch and how to verify.
4. Implement the smallest diff that satisfies the acceptance criteria.
5. Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1`.
6. Update `.agent/feature_list.json` (`status` + `evidence`) and append a 2–3 line entry to `.agent/progress.md`.

## 2. Token-Efficient Model & Effort Strategy ("Reasoning Sandwich")
- **High effort:** Initial architectural planning, tricky bug root-cause analysis, and final verification review.
- **Low/medium effort:** Straightforward file edits, mechanical refactors, and doc updates.
- **Subagents:** Delegate broad, noisy searches to read-only subagents so only concise summaries enter the main context.

## 3. Anti-Doom-Loop Protocol
If a command or test fails 3 times on the same approach:
1. Stop making micro-edits.
2. Re-read the exact error output and assumptions.
3. Either switch to a fundamentally simpler approach or mark the feature `blocked` in `.agent/feature_list.json` with a concise note in `.agent/progress.md` and ask the user.

## 4. When Adding a New Stack
Update these 3 places together:
1. `docs/architecture.md` — stack, folder layout, key invariants.
2. `scripts/init.ps1` — dependency/tooling checks.
3. `scripts/verify.ps1` — deterministic lint, typecheck, build, and test gates.
Keep `AGENTS.md` under 120 lines.
