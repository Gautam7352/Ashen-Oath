# Ashen-Oath — Elaborate Production Master Plan (`P1` → `P8`)

> **Goal:** Evolve **Ashen-Oath** from a polished 3-minute vertical slice into a **rich, story-driven, multi-hour dark-fantasy isometric ARPG** that feels *worth paying for* — with big interconnected maps, interactive puzzles, witty reactive NPCs, a fighting companion, build-defining loot, 3–5 full chapters, and rock-solid automated verification at every phase.

---

## Current Baseline (Completed)
- `AO-001`..`AO-008` **passing**: Godot 4.8 **Forward+ Vulkan** (ACES Filmic + real SSAO + Glow), **312 CC0 KayKit 3D assets**, rigged heroes & skeletons, 17 synthesized WAV SFX + music loops, `DamagePipeline`, `StatsComponent`, `MultiClassManager`, `LootSystem`, `SaveSystem` (31/31 unit tests), live Title Screen, and 4 small single-room zones.

---

## Strategic Phases (`P1` → `P8`)

### Phase 1 (`AO-009`): **Narrative Engine, Dialogue UI, Quest Tracker & Codex** *(High Impact, Foundation)*
- **Build:**
  - `scripts/narrative/story_data.gd` — All **Ashen Village** NPC dialogue trees, reactive triggers (death count, last killer, boss slain, class), Chapter 1 quests, and **6 Chapter 1 Lore Entries**.
  - `scripts/narrative/quest_manager.gd` — Active main/side quests, objective counters, key inventory (`chapel_key`, `cage_key`), Codex unlocks, and save/load serialization.
  - `scripts/ui/dialogue_modal.gd` — Stylish dark-fantasy dialogue box with NPC nameplate, mood tag, **branching response buttons**, and Codex parchment viewer (`[J]`).
  - **Compact HUD Quest Tracker** directly under top-right Minimap (`"Main: Recover the Bronze Clapper"` / `"Side: Free Ser Tomas"`).
  - **Training Dummy** in Ashen Village Smithy showing real-time DPS & combo damage popups.
- **Exit Gate:** Unit tests for `QuestManager` (key collection, branching unlock, save round-trip, reactive death lines); zero script errors; visual check of dialogue UI & quest tracker.

### Phase 2 (`AO-010`): **Interactive World Mechanics Library** *(Makes Every Room Alive!)*
- **Build reusable, data-driven scene components under `scripts/world/props/`:**
  - `locked_gate.gd` (requires key ID or lever/brazier count; swings open smoothly w/ SFX)
  - `shortcut_lever.gd` (one-way loop-back unlock, persisted in `SaveSystem`)
  - `spike_trap.gd` (pressure-plate/timed iron spikes hurting **both** player and enemies!)
  - `explosive_cask.gd` (ignites on strike → fiery AoE chain blast damaging/staggering enemies!)
  - `cracked_wall.gd` (takes 3 hits or heavy spin → shatters into rubble, revealing secret alcove!)
  - `treasure_chest.gd` (lid hinges open, golden beam, fountain of loot/gems/gold!)
  - `cursed_shrine.gd` (locks bounds, spawns 3-wave elite ambush, rewards guaranteed Relic + Oath Shard!)
  - `brazier_puzzle.gd` (twin/triple brazier seal-door controller)
  - `lore_stone.gd` & `hungry_well.gd` (collectible lore & whimsical gold-wish secret!)
- **Exit Gate:** Unit tests for state transitions & persistence (gate unlock, brazier count, cracked wall HP, cursed shrine wave completion).

### Phase 3 (`AO-011`): **Expanded Combat Depth, Ranged Enemies & Companion AI**
- **Build:**
  - **New Enemy Types** in `enemy_ai.gd` + `enemy_rig.gd`:
    - **Skeleton Archer** (aims glowing crimson line telegraph → fires physical arrow!)
    - **Crypt Cultist / Acolyte** (lobs dark fire mortar → ground landing circle telegraph!)
    - **Elite Mini-Bosses** (*Bell-Keeper Ghoul*, *Ossuary Lich-Acolyte*) with golden/violet crown rings & named loot drops!
  - **Real Projectile System (`scripts/combat/projectile.gd`)** usable by *both* enemies and Voidweaver/Nightstalker player skills!
  - **Companion AI (`scripts/ai/companion_ai.gd`):** **Ser Tomas** (unlocked via Ch. 1 rescue!) follows the player, fights enemies, uses Shield Bash on staggered targets, and pops short combat barks (*"Behind you!"*, *"Strike now!"*).
  - **Build-Defining Loot Affixes** in `loot_system.gd` (`chain_spark`, `frost_step`, `soul_reaper`, `executioner`, `vampiric_edge`, `sunbell_grace`) + **Gear Comparison Tooltip** (`▲`/`▼`) + **Blacksmith Upgrading (`+1`→`+5`)**!
- **Exit Gate:** Unit tests for affixes, projectiles, upgrade math, and companion state machine; verified combat screenshot with archers, projectiles, explosive casks & Ser Tomas fighting!

### Phase 4 (`AO-012`): **Massive Multi-Room Chapter 1 Rebuild (3–4x Larger!)**
- **Replace the 4 tiny 28×24 boxes with full, interconnected handcrafted layouts** (`scripts/world/zones/zone_village.gd`, `zone_graveyard.gd`, `zone_crypt.gd`, `zone_sanctum.gd`):
  - **Ashen Village (36×32):** Broken Sunbell monument (tracks shards!), Smithy + Training Dummy, Mystic Terrace + Codex Lectern + Memorial Graves, Pip the Cartographer.
  - **Old Graveyard & Chapel Ruins (76×62):** 6 connected areas, 20+ enemies, Bell-Keeper mini-boss, Ser Tomas cage rescue, Cursed Shrine, Hungry Well, **Sword in the Stone**, cracked wall secret, explosive casks, 2 lore notes, **3 secrets**, one-way shortcut gate!
  - **Abandoned Crypt (84×66):** 7 connected areas, 24+ enemies (Archers, Wraiths, Acolytes), spike traps, **Twin Brazier Seal Door**, **Sliding Bookcase**, hidden sarcophagus wall, Ossuary Lich mini-boss, **3 secrets**, 2 lore notes, one-way shortcut back to entrance!
  - **Warden's Sanctum (40×40):** **3-Phase Crypt Warden** (destructible bone pillars, Phase 2 Wraith summon, Phase 3 storm slams, **Sunbell Shard #1** reward + Act I twist cutscene banner!).
- **Minimap Overhaul:** Support large scrolling zones with **real room floor footprints**, fog-of-war exploration reveal, key/chest/shrine icons, and secret counters (`Secrets: 2 / 3`)!
- **Exit Gate:** All Chapter 1 scenes load with zero errors, full automated screenshot tour covering every wing, and real manual playtest check (~35–45 min of rich Chapter 1 content!).

### Phase 5 (`AO-013`): **UX Polish, Visual Clarity & Iconography**
- **SVG/Custom-Drawn Skill Icons** + radial cooldown overlays + **Combo Hit Counter** (`x12 CHAIN!`)
- **Proper Audio Mix & Footstep/Ambient Beds** (soft wind in Graveyard, dripping echoes in Crypt, crackling Hearth in Village, NPC voice-grunt blips!)
- **Dynamic Camera Wall Occlusion** (walls near camera fade semi-transparent so player is *never* hidden behind tall stone walls!)
- **On-Screen Mobile Touch Controls Toggle** (virtual thumbstick + arcade buttons for Android builds!)
- **Interactive Item Tooltip & Gear Paperdoll** in `[I]` Inventory + **Visual Node World Map** in `[M]`!

### Phase 6 (`AO-014`): **Chapter 2 — The Blighted Abbey & Mire** *(Act I Finale)*
- **2–3 new sprawling zones:** Sunken Swamp (poison hazards, glowing swamp flora, slimes & cultists), Ruined Cloister (**Weeping Statue gaze-freeze puzzle!**), Bell Tower (**The Brood Matriarch** spider/swarm boss & **Sunbell Shard #2**!).
- Add **2 new skill trees:** **Gravekeeper** (Necromancer: raise thralls, soul siphon!) and **Dawnbreaker** (Valkyrie: skyward dive, radiant sweep!).

### Phase 7 (`AO-015`): **Chapters 3 & 4 — Sunken Cove & Vaelor's Clockwork Lab** *(Act II)*
- **Chapter 3 — Sunken Cove:** Tide-gate bridges, cannon barrels, Ghost Swashbuckler **Captain Dreadhollow**, **Swashbuckler/Duelist** tree.
- **Chapter 4 — Vaelor's Clockwork Lab:** **Looking Glass** mirror/beam puzzle, explosive alchemy flasks, **Lord Malcor Vaelor** boss fight + **Hollow Choir twist reveal**!

### Phase 8 (`AO-016`): **Chapter 5, Endgame, Legacy Retirement & Release**
- **Chapter 5 — The Shattered Wastes & Choir Core:** Psychic/Void endgame gear (*Odyssey/Mythic* tier), **Path of Fire** safe-tile gauntlet, **The Hollow Sovereign** multi-phase final boss, **Dual Endings** (*Reforge* vs *Shatter*).
- **Heirloom / Retirement System:** Retire heroes to spawn their **Memorial Grave** in Ashen Village and pass a **Legacy Heirloom** to a fresh run!
- **New Game+ (*Dawn Ascent*):** Higher enemy tiers, guaranteed Mythic chase drops, **Android APK + Windows EXE export presets**, performance profiling (`60 FPS` mobile target).

---

## Execution Discipline & Quality Gates
1. **One phase per focused milestone** — keep every commit clean, testable, and playable.
2. **Never leave dead stubs:** Every map wing, quest, NPC, and prop must actually work and reward the player.
3. **Every phase passes `scripts/verify.ps1`:** Zero GDScript parse/runtime errors + expanding unit test suite + **real Forward+ Vulkan screenshot inspection** across newly added rooms.
4. **Target Commercial Metric:** After **P1–P4**, Chapter 1 alone delivers **35–45 minutes** of handcrafted, replayable, story-driven dark-fantasy ARPG action with genuine NPC personality, companion combat, multi-room exploration, traps, secrets, and a thrilling 3-phase boss.
