# Progress Log

Rolling handoff file for autonomous agent sessions. Keep entries **short and factual** so fresh sessions orient in seconds without burning tokens.

## Current State
- **Repo:** All **22/22 features passing** (`AO-001`..`AO-022`), verified on **Godot Engine v4.8.stable** (Linux headless) with **`107 passed, 0 failed`** and zero script/parse errors.
- **Harness:** `AGENTS.md` (39 lines), `scripts/init.ps1` + `scripts/init.sh`, `scripts/verify.ps1` + `scripts/verify.sh`, root `README.md`, synced `docs/`.

## Next Exact Step
- Install and playtest **`build/android/Ashen-Oath.apk`** (54 MB, `arm64-v8a`, `sensorLandscape`, v2/v3 signed) on a physical Android device to visually verify Mobile `Arcade`/`Dual-Stick` touch HUD, `Cinzel` fonts, 3-color drops, 5 unique boss silhouettes, Ser Tomas `Knight.glb` fix, portal vortex shaders, and Settings camera toggles.

## Session Log
### 2026-12-29 — Playable Android Debug APK Built & Verified (`build/android/Ashen-Oath.apk`)
- **Setup:** Downloaded Godot `4.8.stable` Android export templates (`~/.local/share/godot/export_templates/4.8.stable/`), installed `build-tools;36.1.0` via `sdkmanager`, generated debug keystore (`/home/antigravity/.local/share/godot/keystores/debug.keystore`).
- **Config:** Enabled `renderer/rendering_method.mobile="mobile"`, `textures/vram_compression/import_etc2_astc=true`, and `window/handheld/orientation=4` (sensor landscape) in `project.godot`; updated `export_presets.cfg` (`com.ashenoath.arpg`, `arm64-v8a`, `immersive_mode=true`, excluded `.agents/*`, `build/*`, `scripts/*.sh`).
- **Export & Verify:** Built **`build/android/Ashen-Oath.apk`** (`54M`); `apksigner verify` passed (`v2=true`, `v3=true`); `aapt2 dump badging` confirmed `com.ashenoath.arpg` `0.9.0`, `targetSdkVersion=36`, `arm64-v8a`, `screenOrientation=11` (sensor landscape); confirmed `Cinzel.ttf`, `portal_vortex.gdshader`, and `hand_interact.svg` packed with zero `.agents/` leaks.
### 2026-12-29 — Shadowborn Alignment Complete (`AO-017`..`AO-022`, `107/107` tests passing)
- **Toolchain & Docs:** Installed Godot `4.8.stable` Linux headless (`~/.local/bin/godot4`), added `scripts/init.sh` + `scripts/verify.sh`, created root `README.md`, updated `docs/README.md`, `AGENTS.md`, `docs/architecture.md`, `docs/game-design-spec.md`, and `.agent/feature_list.json` (`22/22` passing).
- **Systems:** Added `difficulty_config.gd` (`Easy`/`Medium`/`Hard` + `Oathbound`, Hard `10%` boss death regen), `settings_manager.gd`, `SaveSystem` v2 w/ fog-of-war explored cells; upgraded `loot_system.gd` to strict 3-color **Blue (Magic) / Yellow-Gold (Unique) / Green (Set)** (zero grey Common, legacy migration), 10 equipment slots (Weapon A/B equippable from bag, Offhand, 7 armor/jewelry), 3 Sets (2pc/4pc bonuses), lock/bulk-salvage/free Extract All, and `has_affix()` scanning all slots; fixed boss Phase 2/3 reload & Phase 3 buffs (`enemy_ai.gd`), `end_reforge` immediate NG+, `end_shatter` persistent `+15` Psychic bonus, and Lv.8+/Ch.1 Retire gate + Village Memorial Graves.
- **Controls & Combat Juice:** Added `input_adapter.gd` (`120ms` input buffer, Arcade ~30° soft cone, Dual-Stick deadzone, zero lock-on/gamepad), `touch_hud.gd` (multi-touch virtual joystick, radial charge ring, fixed `ROLL`), InputMap `skill_1..4` + `pause`, basic ranged attacks (Crossbow/Wand/Staff), `frost_step` dodge chill, dash afterimages, and footstep dust.
- **Art, Shaders & UI:** Added `portal_vortex`, `rim_light`, `hit_flash`, `occlusion_fade` shaders; upgraded `hero_rig.gd` (KayKit weapons/offhands, zero `BoxMesh` sword), `enemy_rig.gd` (5 unique boss silhouettes, chill tint, `npc_tomas`), `companion_ai.gd` (`clean_extra_gear`), `projectile.gd` (`arrow.gltf` + crystal bolt), `texture_factory.gd` (normal/roughness + 4 new biome maps), `iso_camera.gd` (Persp/Ortho/Zoom/Occlusion); bundled SIL OFL `Cinzel` + `Lato`, generated 19 SVG icons, built `theme_factory.gd`, `radial_skill_button.gd`, `inventory_modal.gd`, `settings_modal.gd`, fog-of-war `minimap.gd`, and updated Title/Corner HUD in `main.gd`.
- **Verification:** `godot4 --headless --import` succeeded; `bash scripts/verify.sh` **PASSED** (`0` script errors, **`Results: 107 passed, 0 failed`**).
### 2026-12-29 — ALL P0/P1/P2 Playtest Fixes Complete & Re-Verified (`Bugs found: 0`)
- **Fixed P0 (5/5):** Typed `MultiClassManager.reset_for_class()` + save-safe `preview_origin_class()` + **CONTINUE / NEW GAME** on Title; escaped `100%% Resale` in `main.gd`; wired `[E]` handlers for `chest`, `brazier`, `mirror` (+ melee brazier ignition & mirror save restore); added flanking solid walls/fences on `crypt_gate`, `sanctum_seal_gate`, `abbey_gate` + 4-sided fenced cage for Ser Tomas; passed boss `zone_id` into `_on_boss_summon()`.
- **Fixed P1 (11/11):** Ranged foot-charge telegraph + soft-alpha rimmed melee ring; `get_tree().paused` behind modals; Ch.1–5 `QuestManager.get_tracker_text(current_zone)`; World Map visited/boss-defeated gating & level tags; `heirloom_bonus_dmg` + `ng_plus_level` scaling; combo reset on teleport & hide behind modals; physics-safe `move_and_collide()` dash; ~170° forward melee arc + dummy hits for spin/skills; **5/5 unique boss rigs** (`boss_warden`, `boss_matriarch`, `boss_corsair`, `boss_vaelor`, `boss_sovereign`); Codex discovery zone hints; `[1]`–`[4]` skill-bar equip buttons.
- **Fixed P2 (9/9):** Per-zone `Zone_*` visibility roots (eliminates floating adjacent zones); cleaned duplicate KayKit `Knight.glb` swords/shields; swapped `keg_decorated` → `barrel_large`; added perimeter walls/railings/water/lava horizon skirts to Ch.2–5; stone-arch framed portals; dark Quest Tracker backing panel; living human `Rogue.glb` Pip & distinct mossy stone Hungry Well; toned candle bloom; wider World Map nodes with disabled borders.
- **Verification:** `scripts/verify.ps1` **PASSED** (`0` script errors, **`63 passed, 0 failed`**); final live isolated playtest (`tests/auto_playtest_runner.gd`) exited `0` with **`0` `SCRIPT ERROR`, `0` `ERROR`, `Bugs found: 0`**, Graveyard `96.0 FPS`, Wastes `111.0 FPS`, real save restored cleanly.

### 2026-12-29 — Isolated Virtual Live Playtest & Improvement Report (`docs/playtest-report.md`)
- **Environment:** Ran `tests/auto_playtest.gd` via `tests/auto_playtest_runner.gd` inside Godot `v4.8.stable` (`Forward+`, Vulkan 1.4.341, RTX 3060 Laptop) with `%APPDATA%\Godot\app_userdata\Ashen-Oath\ashen_oath_save.json` (and `.bak`) backed up to `.agent/scratch/save_backup/` and restored cleanly via PowerShell `finally`.
- **Telemetry:** Title `44.0 FPS`, Old Graveyard `95.0 FPS`, Shattered Wastes `99.0 FPS`, `39` active enemies across all 10 combat zones, Wraith Physical `10` vs Ethereal `68` (`6.8×`), Cracked Wall shatter OK, Explosive Cask detonation OK, Hungry Well `3×50g` secret OK, Forgiving Boss HP persistence `680 -> 562` OK.
- **Confirmed P0 Bugs (5):** (1) `player_controller.gd:105` `active_bar` typed-array crash on Title class click + save-wipe risk, (2) `main.gd:1151` unescaped `"100% Resale"` format error in `[I]` Inventory modal, (3) `main.gd::_on_interacted_prop()` missing `"chest"`, `"brazier"`, `"mirror"` handlers (soft-locks Crypt Twin Braziers!), (4) locked `crypt_gate` bypassed by walking 7m east (same missing flank/cage walls on `cage_gate`, `sanctum_seal_gate`, `abbey_gate`), (5) `main.gd:829` boss summons hardcode `zone_id = "sanctum"`.
- **Visual Audit:** Inspected all 13 live screenshots (`pt_01`–`pt_12`, incl. `pt_04b`); documented **11 P1** and **9 P2** improvements (incl. 19m solid-red ranged telegraph disk, unpaused World Map AI, Ch.1-stuck Quest Tracker, `keg_decorated` tavern table cask, unframed floating portals, open Ch.2–5 slabs, identical boss rigs, floating adjacent zones, Knight double-sword clip, Pip skeleton rig) in `docs/playtest-report.md`. No `scripts/` files modified.

### 2026-12-29 — P7 & P8 COMPLETE: Full 3-Act / 5-Chapter Campaign, All 8 Archetypes, Dual Endings, Heirloom Legacy & Exports (`AO-015`, `AO-016`)
- **P7 (`AO-015`):** Built `chapter3_4_builder.gd` (**Sunken Cove 72×56** w/ **Captain Dreadhollow**, **Vaelor's Clockwork Lab 72×56** w/ **Looking Glass Mirror Puzzle** & **Lord Malcor Vaelor** Act II twist!), `mirror_puzzle.gd`, and added **Duelist**, **Zephyrblade**, and **Pyromancer** trees (**all 8/8 original archetypes complete!**).
- **P8 (`AO-016`):** Built `chapter5_builder.gd` (**Shattered Wastes 76×58** w/ rhythmic **Path of Fire** lava tiles; **Hollow Choir Core 44×44** w/ **The Hollow Sovereign** final boss & Shard #5), `fire_tile.gd`, **Dual Ending Choice Modal** (*Reforge* Mercy / NG+ Dawn Ascent vs *Shatter* Ruin / Void-Touched), **Heirloom Legacy Retirement** (`+12` weapon dmg & Memorial tracking), full **13-entry Story Codex**, **11-Zone Node World Map** (`world_map_modal.gd`), and `export_presets.cfg` (Windows x86_64 + Android arm64).
- **Verification:** `scripts/verify.ps1` **PASSED** (`0` script errors, **`Results: 63 passed, 0 failed`**); visually verified `p7_cove.png`, `p7_lab_mirrors.png`, `p8_wastes.png`, `p8_sovereign.png`, `p8_full_map.png` on Forward+ Vulkan 1.4 RTX 3060.

### 2026-12-29 — P5 (UX Polish & World Map) & P6 (Chapter 2: Blighted Abbey & Mire) (`AO-013`, `AO-014`)
- **P5 (`AO-013`):** Added skill glyph icons, **Combo Hit Counter** (`+10%` crit at 8+ chain), 4 synthesized **ambient zone audio beds** (`amb_village/graveyard/crypt/swamp.wav`, 21 WAVs total), visual **Node-Based World Map** (`world_map_modal.gd` connecting all 7 zones across Ch.1 & Ch.2 w/ secret stars & boss skulls), and `[T]` optional mobile touch controls toggle.
- **P6 (`AO-014`):** Added **Gravekeeper (Necromancer)** (`raise_thrall`, `bone_snare`, `harvest`) & **Dawnbreaker (Valkyrie)** (`skyward_dive`, `radiant_sweep`, `vanguard_grace`) skill trees; `thrall_ai.gd` (allied Skeletal Thrall summon); `gaze_statue.gd` (**Weeping Angel** gaze-freeze hazard); `poison_pool.gd` (toxic marsh hazard); `chapter2_builder.gd` (**Sunken Mire 72×58**, **Ruined Cloister 72×58**, **Brood Bell Tower 42×42** w/ **The Brood Matriarch** boss & **Sunbell Shard #2**); Ch.2 Codex lore.
- **Asset Cache Fix & Polish:** Re-imported `.godot/` (`1,090` cached files) after the history squash; widened World Map modal (`675px`) so zero nodes overlap; dimmed poison pool emission for rich marsh tone.
- **Verification:** `scripts/verify.ps1` **PASSED** (`0` script errors, **`Results: 53 passed, 0 failed`**); visually verified `p6_01_mire.png` .. `p6_04_world_map.png` on Forward+ Vulkan 1.4 RTX 3060.

### 2026-12-29 — Phases P1–P4 Complete: Story, Interactivity, Ranged Combat, Companion & Massive Chapter 1 (`AO-009`..`AO-012`)
- **P1 (`AO-009`):** Built `story_data.gd`, `quest_manager.gd`, `training_dummy.gd`, reactive NPC dialogue modal (**Bram**, **Vespera**, **Pip**, **Ser Tomas** reacting to deaths/last killer/boss/secrets), `[J]` Story Codex, and HUD Quest Tracker.
- **P2 (`AO-010`):** Built reusable interactive prop library under `scripts/world/props/`: `locked_gate.gd`, `explosive_cask.gd`, `spike_trap.gd`, `cracked_wall.gd`, `treasure_chest.gd`, `brazier_interact.gd`, plus **Hungry Well**, **Sword in the Stone**, **Sliding Bookcase**, and **Lore Stones**.
- **P3 (`AO-011`):** Built `projectile.gd` (ranged arrows/dark bolts), `companion_ai.gd` (**Ser Tomas** rescue + follow/fight/barks), **Bell-Keeper Ghoul** & **Ossuary Lich-Acolyte** mini-bosses, **3-phase Crypt Warden** (summons spectral Wraiths in Phase 2!), **6 build-defining loot affixes**, stat delta comparison (`M:+/- HP:+/-`), and **Blacksmith `+1..+5` upgrading** preserving 100% resale.
- **P4 (`AO-012`):** Built `chapter1_builder.gd` expanding Chapter 1 **3–4× larger**: **Ashen Village (36×30)**, **Old Graveyard & Chapel Ruins (76×62, 6 wings, 3 secrets)**, **Abandoned Crypt (84×66, 7 wings, 3 secrets, Twin Braziers)**, and **Warden's Sanctum (40×40)**; upgraded `minimap.gd` w/ companion dot.
- **Verification:** `scripts/verify.ps1` **PASSED** (`0` script errors, **`Results: 47 passed, 0 failed`**). Visually inspected `p4_01_village.png` .. `p4_05_sanctum_big.png` on Forward+ Vulkan 1.4 RTX 3060.

### 2026-12-29 — Deep Narrative, Level Design & P1–P8 Production Master Plan
- **Completed:** Researched *Shadowborn*'s full scope (5+ chapters, 8–10 hrs, Heirloom retirement, mercenaries, riddles/lore notes) plus *Hades*/*Death's Door*/*Torchlight* level-design & retention loops. Authored 3 master planning docs under `docs/`:
  - `docs/story-and-world-bible.md` (*The Dimming & Broken Sunbell* premise, Hollow Choir twist, gameplay-narrative death integration, reactive cast Bram/Vespera/Pip/Ser Tomas, 5-chapter arc, dual endings, Heirloom graves)
  - `docs/level-design-and-interactivity.md` (3–4x larger multi-room ASCII blueprints for Village 36×32, Graveyard 76×62, Crypt 84×66, 3-phase Sanctum 40×40; 13 interactive world mechanics; build-defining loot affixes & +1..+5 upgrades)
  - `docs/production-master-plan.md` (elaborate 8-phase roadmap `P1`→`P8` seeded into `.agent/feature_list.json` as `AO-009`..`AO-016`).
- **Open questions:** Awaiting user green light (or tweaks to story/scope) to start implementing **P1 (`AO-009`)**.

### 2026-12-29 — Commercial-Grade CC0 KayKit 3D Overhaul (`AO-008`)
- **Completed:** Replaced all boxy placeholder meshes with **312 imported CC0 1.0 Public Domain KayKit assets** (`assets/models/kaykit/`, license preserved in `LICENSE_CC0.txt`):
  - **Real rigged & animated Heroes (`hero_rig.gd`):** `Knight.glb`, `Rogue_Hooded.glb`, `Mage.glb` with smooth crossfaded skeletal clips (`Idle`, `Running_A`, `1H_Melee_Attack_Slice_Diagonal`, `1H_Melee_Attack_Slice_Horizontal`, `1H_Melee_Attack_Chop`, `2H_Melee_Attack_Spin`, `Dodge_Forward`, `Spellcast_Raise`, `Cheer`, `Death_A`) + `handslot.r` Ethereal blade attachment & ground selection ring.
  - **Real rigged Enemies, Boss & NPCs (`enemy_rig.gd`):** `Skeleton_Warrior.glb`, `Skeleton_Rogue.glb`, translucent violet `Skeleton_Mage.glb` Wraiths, 1.85x obsidian-and-crimson **Skeleton King — The Crypt Warden** (Phase 2 fire particles & ring), `Barbarian.glb` Blacksmith, `Mage.glb` Mystic.
  - **Diorama Worlds (`main.gd`):** Built 4 rich scenes using Dungeon Remastered (`203 .glb`) + Halloween Cemetery (`63 .gltf`) kits: **Ashen Village**, **Old Graveyard** (mausoleum, fences, graves, coffins, dead trees, jack-o'-lanterns, Sword in the Stone), **Abandoned Crypt** (shielded gothic pillars, crimson doorway, sliding bookcase w/ gold chest & coin stacks), **Warden's Sanctum** (cathedral arena, skull candles, rubble, rim-lit boss spotlight).
  - **Post-FX, Particles & Combat Juice (`fx_factory.gd`, `enemy_ai.gd`, `player_controller.gd`, `main.tscn`):** **Forward+ Vulkan 1.4** with **ACES Filmic tone mapping, real SSAO, Bloom/Glow, Color Grading**, `GPUParticles3D` flames/motes/portal glow, **mouse-cursor aiming**, real `Death_A` corpse collapse, and sleek **floating 3D HP bar quads**.
- **Visual QA Fixes:** Tuned Wraith shader emission (`1.45 -> 0.52`) to reveal hood/robe/skull silhouette; cleared Title Screen campfire/portal sightline; rotated Boss Arena pillars clear of southern camera; added translucent glowing portal gateway panes; verified zero warnings/errors.
- **Verification:** `scripts/verify.ps1` **PASSED** (0 script errors, **31/31 unit tests**); visually verified `v2_01_title.png` .. `v2_05_boss.png` under Forward+ SSAO on RTX 3060.

### 2026-12-29 — Real 3D Game Upgrade & Visual QA (`AO-007`)
- **Completed:** Replaced prototype capsules/slabs with a complete stylized dark-fantasy ARPG grounded in deeper *Shadowborn* research:
  - **Real 3D Characters (`hero_rig.gd`, `enemy_rig.gd`):** Articulated **Vanguard**, **Nightstalker**, and **Voidweaver** heroes (live class preview on Title Screen, weapon mesh morph Iron Longsword ↔ Phantom Fang, flowing capes, glowing visors, shields/daggers/staves); **Crypt Skeleton**, **Mourning Wraith**, **Moss/Blight Slime**, towering 2-phase **The Crypt Warden** boss, hammering **Blacksmith**, and robed **Mystic** NPCs.
  - **Art & Atmosphere (`texture_factory.gd`, `slash_vfx.gd`, `main.gd`):** Seamless procedural cobble, mossy turf, crypt tile, sanctum stone, brick, and wood textures; crescent melee slash arcs & shatter bursts; flickering campfire & braziers; golden fireflies; gothic arches, pillars, sarcophagi, tombstones, Sword in the Stone, sliding bookcase chest, breakable crates/urns, and 3D rarity loot beams.
  - **Audio (`generate_audio.py`, `audio_manager.gd`):** Synthesized & imported 17 WAV SFX + seamless explore/boss ambient music loops.
  - **Combat Feel & UI (`player_controller.gd`, `iso_camera.gd`, `minimap.gd`, `main.gd`):** 3-hit melee combo, **hold-to-charge spin cleave**, dash-roll tumble with i-frames, hitstop, camera shake & takedown zoom punch, ornate gold-bordered HUD, live **Minimap**, gem socketing & unsocketing UI, and Title Screen.
- **Visual QA Fixes (from real Vulkan 1.4 screenshots):** Fixed `receive_shadow` runtime error, `_spawn_floating_text` tree ordering, `BoxMesh` UV tiling (`uv1_scale` X/Y), zone spacing (`0/120/240/360`) + dark horizon skirts so zones no longer float in view, crisp `Label3D` sizes, and `"Boss Arena"` subtitle in Warden's Sanctum.
- **Verification:** `scripts/verify.ps1` **PASSED** (0 script errors, **31 passed, 0 failed**); captured & visually inspected `.agent/shots/01_title_screen.png` .. `04_boss_sanctum.png` with zero Vulkan errors.

### 2026-12-29 — M2 & M3 Playable Vertical Slice (`AO-005`, `AO-006`)
- **Completed:** Built full playable **Shadowborn-inspired Chapter 1 vertical slice**:
  - `MultiClassManager` (Vanguard, Nightstalker, Voidweaver trees, cross-class active bar, Oath Shards, free respec)
  - `LootSystem` (Common→Mythic drops, 40-slot bag, gem sockets with free extraction, 100% full-value resale)
  - `SaveSystem` (versioned JSON offline save + `.bak` fallback, idempotent secrets, Forgiving-mode enemy HP persistence)
  - `EnemyAI` (chase, crimson telegraph wind-ups, knockback, stun/stagger, 2-phase **The Crypt Warden** boss)
  - `FloatingText`, `Interactable`, upgraded `PlayerController` (4 active skills, dodge i-frames, takedowns, XP/leveling, passive+kill potion refill)
  - `main.gd` procedural 4-area world (**Sanctuary Hub**, **Ashen Courtyard** w/ *Relic Sword* secret, **Haunted Nave** w/ spectral Wraiths & *Sliding Crypt Wall* lever secret, **Warden's Sanctum** boss arena), boss HP bar, and modal menus (`[C]` Skills, `[I]` Bag/Resale, `[M]` Fast-Travel & Oathbound Reset).
- **Fixes:** Fixed 2 strict GDScript type-inference errors in `main.gd`; hardened `scripts/verify.ps1` to prefer `godot_console` and fail on `SCRIPT ERROR` / `Parse Error`.
- **Verification:** `scripts/verify.ps1` exited **0** (zero script errors, **31 passed, 0 failed**).

### 2026-12-29 — Godot 4.8 install, project scaffold & M1 Combat Sandbox (`AO-002`, `AO-004`)
- **Completed:** Installed **Godot Engine v4.8.stable** via `winget`. Scaffolded `project.godot`, `scenes/boot/main.tscn`, `DamagePipeline`, `StatsComponent`, `PlayerController` (movement, dodge i-frames, Physical ↔ Ethereal swap, contextual takedown, kill-refilled potions), `EnemyDummy` (Crypt Skeleton + spectral Mourning Wraith), `IsoCamera`, `Main` HUD, and zero-dependency `tests/run_tests.gd`.
- **Verification:** `scripts/init.ps1` found `godot.exe`; `scripts/verify.ps1` exited **0** (headless boot check + unit tests passed).
- **Open questions:** Playtest feel & camera angle tuning before expanding into M2 systems.

### 2026-12-29 — Engine selection: Godot 4.x (GDScript) (`AO-002` in progress)
- **Completed:** Evaluated Unity 6 LTS, Godot 4.x, and Three.js specifically for autonomous Antigravity agents. Selected **Godot 4.x (GDScript)** (100% text `.tscn`/`.tres`/`.gd` assets, zero GUID/meta fragility, fast headless CLI checks, native Android/PC/Web export). Updated `docs/architecture.md`, `docs/technical-architecture.md`, `AGENTS.md`, `scripts/init.ps1`, and `scripts/verify.ps1`.
- **Machine probe:** `node`, `npm`, `dotnet`, `python`, `git` installed; `godot`/`godot4` and Unity Editor not installed.
- **Open questions:** Approval to install Godot 4.x globally (`winget`) so we can scaffold and run headless tests.

### 2026-12-29 — Shadowborn reverse-engineering & docs (`AO-003`)
- **Completed:** Researched *Shadowborn* (`com.onemb.shadowborn`, Viva Games Studios, Unity) and wrote complete clean-room implementation docs under `docs/`:
  - `docs/README.md` (index + legal clean-room note)
  - `docs/shadowborn-reverse-engineering.md` (verified vs. inferred teardown, core loop, classes, loot, economy, strengths/flaws)
  - `docs/game-design-spec.md` (Ashen-Oath GDD: 8 original archetypes, multi-classing, controls, combat/takedowns, damage types, gems/rarity, 6-chapter campaign, 5 reusable puzzle types, QoL improvements)
  - `docs/technical-architecture.md` (Unity 6 URP layout, core systems, JSON data schemas, combat/XP/potion formulas, mobile performance budgets, M0–M4 roadmap)
- **Open questions:** Confirm engine choice (`Unity 6 LTS URP` vs `Godot 4.x` vs other) before starting `AO-002`.

### 2026-12-29 — Harness setup
- **Completed:** Created cost-effective, result-oriented autonomous agent harness (`AO-001`).
- **Open questions:** Target engine/language/framework not yet specified; commit/push left for user confirmation.
