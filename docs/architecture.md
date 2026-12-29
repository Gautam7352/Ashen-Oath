# Architecture & Stack Decisions

## Stack (Chosen for Agentic Development in Antigravity)
- **Engine:** **Godot 4.x (GDScript)** — MIT-licensed, portable CLI binary, zero license/account walls.
- **Why Godot 4.x beats Unity 6 & Three.js for AI agents:**
  1. **100% text-based assets:** `.tscn` scenes, `.tres` resources, and `.gd` scripts diff cleanly in Git with zero fragile binary `.prefab`/`.meta` GUID breakage.
  2. **Fast headless CLI loop:** Quick cold starts for `--headless --check-only`, automated unit tests, and scripted exports.
  3. **Native multi-platform ARPG ceiling:** Real 3D lighting/navigation/physics/particles/touch UI with direct Android APK, Windows EXE, and optional WebGL export (inspectable by the browser subagent).
  4. **Low friction:** No 10+ GB editor install or license activation blocking CI/autonomous runs.
- **Test runner:** Zero-dependency headless GDScript runner (`tests/run_tests.gd`).
- **Lint / Verification:** `scripts/verify.ps1` (Windows) and `scripts/verify.sh` (Linux).
- **Data tables:** GDScript definitions & JSON persistence (`user://ashen_oath_save.json`, `user://settings.json`).

## Directory Layout
```text
Ashen-Oath/
├── AGENTS.md                 # Lean (<120 lines) agent charter
├── README.md                 # Project overview, controls, verification & credits
├── CLAUDE.md                 # Pointer to AGENTS.md
├── project.godot             # Godot 4.8 Forward+ project configuration
├── assets/                   # CC0 KayKit 3D models, SIL OFL fonts, SVGs, shaders, theme, WAV audio
├── scenes/boot/main.tscn     # Root boot scene
├── scripts/
│   ├── init.ps1 / init.sh    # Environment bootstrap & Godot check
│   ├── verify.ps1 / verify.sh# Deterministic verification gate
│   ├── core/                 # SaveSystem, DifficultyConfig, SettingsManager
│   ├── combat/               # DamagePipeline, Projectile
│   ├── character/            # PlayerController, InputAdapter, StatsComponent, MultiClassManager
│   ├── ai/                   # EnemyAI, CompanionAI, ThrallAI
│   ├── loot/                 # LootSystem (3-color rarity, 10 slots, sets, gems, lock, salvage)
│   ├── narrative/            # QuestManager, StoryData
│   ├── visuals/              # HeroRig, EnemyRig, TextureFactory, FXFactory, SlashVFX
│   ├── ui/                   # Minimap, WorldMapModal, TouchHUD, RadialSkillButton, InventoryModal, SettingsModal
│   └── world/                # Main, IsoCamera, props/, zones/
└── tests/run_tests.gd        # Headless GDScript unit tests
```

## Decision Log
- **2026-12-29:** Adopted the open `AGENTS.md` standard + three-tier harness (`Guides → Sensors → Human Gates`) with default-fail feature tracking and Windows PowerShell scripts.
- **2026-12-29:** Selected and installed **Godot 4.8-stable (GDScript, Forward+ Vulkan)** on both Windows and Linux headless environments, adding `scripts/init.sh` and `scripts/verify.sh`.
- **2026-12-29:** Aligned UI/UX, theme, art style, 3-color loot rarity (Blue/Yellow-Gold/Green), cross-platform controls (PC + Mobile Arcade/Dual-Stick, no lock-on/gamepad), difficulty tiers, and settings menu with *Shadowborn* (`com.onemb.shadowborn`) while keeping original Ashen-Oath IP.
