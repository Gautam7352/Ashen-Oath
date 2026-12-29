# Architecture & Stack Decisions

## Stack (Chosen for Agentic Development in Antigravity)
- **Engine:** **Godot 4.x (GDScript)** — MIT-licensed, portable CLI binary, zero license/account walls.
- **Why Godot 4.x beats Unity 6 & Three.js for AI agents:**
  1. **100% text-based assets:** `.tscn` scenes, `.tres` resources, and `.gd` scripts diff cleanly in Git with zero fragile binary `.prefab`/`.meta` GUID breakage.
  2. **Fast headless CLI loop:** Quick cold starts for `--headless --check-only`, automated unit tests, and scripted exports.
  3. **Native multi-platform ARPG ceiling:** Real 3D lighting/navigation/physics/particles/touch UI with direct Android APK, Windows EXE, and optional WebGL export (inspectable by the browser subagent).
  4. **Low friction:** No 10+ GB editor install or license activation blocking CI/autonomous runs.
- **Test runner:** **GUT** (Godot Unit Test) or headless GDScript test runner (to be installed in `addons/gut/` when scaffolding).
- **Lint / Formatter:** `gdtoolkit` (`gdformat`, `gdlint`) via Python when installed.
- **Data tables:** JSON / `.tres` Resources (Skills, Items, Gems, Enemies, Zones).

## Directory Layout
```text
Ashen-Oath/
├── AGENTS.md                 # Lean (<120 lines) agent charter
├── CLAUDE.md                 # Pointer to AGENTS.md
├── .agent/
│   ├── feature_list.json     # Default-fail feature backlog with evidence contract
│   ├── progress.md           # Rolling session handoff log
│   └── workflows.md          # On-demand progressive-disclosure playbook
├── docs/
│   ├── README.md             # Docs index
│   ├── architecture.md       # Stack & architectural decisions (this file)
│   ├── shadowborn-reverse-engineering.md
│   ├── game-design-spec.md
│   └── technical-architecture.md
├── scripts/
│   ├── init.ps1              # Session bootstrap & Godot tool check
│   └── verify.ps1            # Deterministic verification gate
└── (planned on scaffold)
    ├── project.godot
    ├── scenes/               # Boot, Hub_Sanctuary, Ch01..Ch06 zones, UI, Prefabs
    ├── scripts/              # Core, Combat, Character, AI, Loot, World, UI
    ├── data/                 # JSON / .tres definitions
    └── tests/                # Headless unit tests (GUT / GDScript)
```

## Decision Log
- **2026-12-29:** Adopted the open `AGENTS.md` standard + three-tier harness (`Guides → Sensors → Human Gates`) with default-fail feature tracking and Windows PowerShell scripts.
- **2026-12-29:** Selected **Godot 4.x (GDScript)** over Unity 6 LTS and pure Web/Three.js as the optimal engine for autonomous Antigravity coding agents (text-only scenes/resources, fast headless CLI checks, zero GUID/meta fragility, native Android/PC/Web export). Pending human approval to install Godot 4.x locally.
