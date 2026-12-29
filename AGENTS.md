# AGENTS.md

Lean repository charter for autonomous coding agents. Keep this file **under 120 lines**—move detailed specs, API notes, or domain rules into `docs/` or `.agent/workflows.md` and read them only when relevant (progressive disclosure).

## Project Snapshot
- **Name:** Ashen-Oath (Shadowborn-inspired dark-fantasy isometric ARPG)
- **Stack:** **Godot 4.8 (GDScript, Forward+ Vulkan)** — text scenes/resources (`.tscn`/`.tres`/`.gd`) and fast headless CLI checks; see `docs/architecture.md`.
- **OS / Shell:** Cross-platform — Windows PowerShell (`scripts/*.ps1`) and Linux bash (`scripts/*.sh`).

## Essential Commands
- **Bootstrap / health check:** `powershell -ExecutionPolicy Bypass -File scripts/init.ps1` (Windows) or `bash scripts/init.sh` (Linux)
- **Verify (required before marking work done):** `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` (Windows) or `bash scripts/verify.sh` (Linux)
- **Feature backlog:** `.agent/feature_list.json` (read the active item only; keep edits surgical)
- **Session handoff log:** `.agent/progress.md`

## Core Working Loop (Atomic, One Task per Session)
1. **Orient:** Run `scripts/init.ps1`, read `.agent/progress.md`, and check `git log -n 5 --oneline`.
2. **Select:** Pick **one** unfinished item from `.agent/feature_list.json` (or the user's exact request).
3. **Explore → Plan:** Read only the files needed for that task. Write a short plan before editing.
4. **Implement:** Make minimal, localized changes. Do not refactor unrelated code or add speculative features.
5. **Verify:** Run `scripts/verify.ps1` and any feature-specific checks. Never mark a feature `passing` without real command output confirming it.
6. **Handoff:** Update `.agent/progress.md` (what changed, verification result, exact next step) and `.agent/feature_list.json` status. Leave the working tree clean/commit-ready.

## Cost & Context Discipline
- **Disk state > transcript state:** Write plans, findings, and open questions to `.agent/progress.md` or `docs/` instead of keeping everything in chat history.
- **Just-in-time reading:** Load `docs/architecture.md` or `.agent/workflows.md` only when the current task needs them.
- **Offload noisy searches:** Use targeted searches or read-only subagents for broad codebase exploration so the main context stays lean.
- **Anti-doom-loop rule:** If the same fix or approach fails **3 times**, stop editing, re-read the error/root cause from scratch, or ask the user instead of retrying micro-variations.

## Safety & Quality Boundaries
- **Toolchain over prose:** Enforce formatting, linting, types, and tests via `scripts/verify.ps1`, not long prompt checklists.
- **Never weaken verification:** Do not delete, skip, or loosen failing tests/checks just to turn a run green.
- **Protect secrets & data:** Never read, print, or commit `.env`, API keys, tokens, or credentials.
- **Human gate for high blast radius:** Ask before deleting files in bulk, running destructive git commands, installing global tools, pushing to remotes, or changing deployment/auth config.

## On-Demand References
- Game design & reverse-engineering docs index: `docs/README.md`
- Architecture & stack decisions: `docs/architecture.md`
- Detailed autonomous workflows & templates: `.agent/workflows.md`
