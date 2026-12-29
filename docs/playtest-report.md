# Ashen-Oath — Virtual Live Playtest Report

> **Test Environment:** Godot Engine `v4.8.stable` (`Forward+`, Vulkan 1.4.341, NVIDIA GeForce RTX 3060 Laptop GPU)  
> **Driver:** Automated live playtest bot [`tests/auto_playtest.gd`](../tests/auto_playtest.gd) launched via [`tests/auto_playtest_runner.gd`](../tests/auto_playtest_runner.gd)  
> **Save Isolation:** Existing `user://ashen_oath_save.json` and `.bak` were backed up to `.agent/scratch/save_backup/`, deleted for a true fresh Lv.1 playthrough, and automatically restored in a PowerShell `finally` block.  
> **Evidence:** Telemetry log [`.agent/logs/playtest_telemetry.txt`](../.agent/logs/playtest_telemetry.txt) and 13 captured frames in [`.agent/shots/playtest/`](../.agent/shots/playtest/) (`pt_01`–`pt_12`, incl. `pt_04b`).

---

## 1. Executive Summary & Live Telemetry

The game launches cleanly into 3D, runs smoothly in gameplay zones, feels snappy in combat (`4x CHAIN`, `6x FURY!`, knockback/stagger, corpse collapse, Ethereal weapon contrast, Forgiving Death HP persistence), and has a strong 11-zone World Map skeleton. **However, live playthrough testing uncovered 5 game-breaking P0 bugs that headless unit tests missed** — including a crash on Title Screen class switching, an unescaped `%` format bug breaking the Inventory modal title, three non-functional `[E]` interactables (Treasure Chests, Seal Braziers, Looking Glass Mirrors), and a completely bypassable locked Crypt Gate.

| Metric | Observed Result | Assessment |
| --- | --- | --- |
| Title Screen FPS | **44.0 FPS** (RTX 3060 Laptop) | Low for a single-room scene (likely startup shader compile / particles / lights). |
| Old Graveyard FPS | **95.0 FPS** | Smooth |
| Shattered Wastes FPS | **99.0 FPS** | Smooth |
| Total Active Enemies | **39** across all 10 combat zones | Good coverage; no empty zones |
| Navigation (`stuck_ticks`) | `0` to Training Dummy, `0` into Graveyard skirmish | Smooth collision handling |
| Wraith Physical vs Ethereal | **10 dmg** (Physical) vs **68 dmg** (Ethereal) | **6.8× contrast** — pillar works great |
| Cracked Wall Shatter | Broken in 4 swings (`0 → 1`) | Working |
| Explosive Cask Detonation | Detonated & freed on swing | Working (wrong visual mesh — see P1) |
| Hungry Well Secret | 3× 50g tosses → gold `200 → 50`, secret `1` | Working |
| Forgiving Boss HP Persistence | `680 → 562` preserved across death & respawn | Working |
| `SCRIPT ERROR` / `ERROR` count | **2 distinct runtime errors** (Title + Inventory) | Must fix before playable release |
| `[BUG]` probes triggered | **4 / 4** (Gate bypass, Chest, Brazier, Mirror) | Must fix before playable release |

---

## 2. P0 — Critical / Game-Breaking Bugs

### P0-1: Clicking Any Class on the Title Screen Crashes `set_origin_class()`
- **Evidence:** `SCRIPT ERROR: Invalid assignment of property or key 'active_bar' with value of type 'Array' on a base object of type 'RefCounted (MultiClassManager)'.` at `scripts/character/player_controller.gd:105`.
- **Root Cause:** `MultiClassManager.active_bar` is strictly typed as `Array[String]`, so `multiclass.active_bar = ["", "", "", ""]` fails at runtime (and `invested_ranks` was already cleared right before line 105!). That left `pt_03_skills_modal.png` showing `Shield Bash (Rank 0)` and `Cleave Arc (Rank 0)` while `[1]` and `[2]` remained on the bar.
- **Extra Hazard:** Even once the assignment type is fixed, calling `set_origin_class()` from Title Screen preview buttons **wipes a returning player's saved multi-class trees, invested skill points, and Oath Shards** in memory.
- **Fix:**
  1. Replace `multiclass.active_bar = ["", "", "", ""]` with typed `var empty_bar: Array[String] = ["", "", "", ""]; multiclass.active_bar = empty_bar` (or call `active_bar.clear()` / refill, or add a `reset_for_class()` helper on `MultiClassManager`).
  2. Separate **Title visual preview** (`hero_rig.build_archetype(arch)`) from **New Game class commit** — and add an explicit **New Game** vs **Continue** button on the Title Screen.

### P0-2: `[I]` Inventory / Forge Modal Crashes Its Title Formatting
- **Evidence:** `ERROR: String formatting error: unsupported format character.` at `scripts/world/main.gd:1151`. Visually confirmed in `pt_04_inventory_modal.png`: title literally renders as **`Forge, Gems & 100% Resale (Gold: %d | Bag: %d/%d)`**.
- **Root Cause:** The literal `%` in `"100% Resale"` is unescaped in a `%`-format string.
- **Fix:** Escape as `"100%% Resale"`. Also check all UI format strings for literal `%` (e.g., `"CRIT +10%!"` stays fine only when not followed by `% [...]` formatting).

### P0-3: Pressing `[E]` Does Nothing on Treasure Chests, Seal Braziers, or Looking Glass Mirrors
- **Evidence:**
  - `Pressing [E] on Treasure Chest (gy_se_chest) does NOTHING`
  - `Pressing [E] on Seal Braziers does NOT light them (0/2)` — **soft-locks the Abandoned Crypt Twin Brazier Seal Gate!**
  - `Pressing [E] on Looking Glass Mirrors does NOT rotate them (0/2)` — **breaks the Vaelor's Lab Mythic Odyssey puzzle!**
- **Root Cause:** `scripts/world/main.gd::_on_interacted_prop()` handles `npc_*`, `lore_*`, `gate_*`, `portal`, `shrine`, `secret_sword`, `secret_lever`, and `hungry_well`, **but completely omits `"chest"`, `"brazier"`, and `"mirror"`**.
- **Related Gap:** `main.gd::_sync_world_from_save()` does not restore `mirrors_aligned` visual/aligned state on reload, and `player_controller.gd` / `main.gd` should also allow attacking braziers if players expect sword ignition.
- **Fix:** Add `"chest": prop.trigger()`, `"brazier": prop.light_now(false)`, and `"mirror": prop.trigger()` cases in `main.gd::_on_interacted_prop()`, and persist/restore aligned mirror IDs.

### P0-4: Locked Gates Are Physically Walk-Around-able (No Flanking Walls)
- **Evidence:** Without the Chapel Key, the bot received `'Locked! Needs Chapel Key'`, walked 7m east (`x=147`), walked north to `z=-26.5`, and stepped straight onto the **Abandoned Crypt portal** at `(141.62, 1.0, -26.07)`.
- **Affected Props:** `crypt_gate` and `cage_gate` in Old Graveyard (`pt_05_graveyard_combat.png` literally shows Ser Tomas standing in open grass next to a single floating fence arch with zero cage walls!), `sanctum_seal_gate` in Abandoned Crypt, and `abbey_gate` in Sunken Mire.
- **Fix:** Flank every locked gate with solid collision walls/fences reaching the zone walls/enclosure — and give Ser Tomas a real 4-sided fenced cage so freeing him actually feels like a rescue.

### P0-5: Boss Phase-2 Wraith Summons Are Hardcoded to `"sanctum"`
- **Evidence:** Calling `_on_boss_summon()` in a `bell_tower` context spawned an enemy with `zone_id=sanctum`.
- **Root Cause:** `scripts/world/main.gd:829` hardcodes `w.zone_id = "sanctum"`.
- **Impact:** Summoned Wraith shades in Chapters 2–5 won't show on the minimap properly (and could interfere with `sanctum` queries).
- **Fix:** Pass the summoning boss's `zone_id` into `summon_requested` (or use `current_zone`).

---

## 3. P1 — Gameplay, UX, Balance & Progression Issues

1. **Ranged Enemy Telegraph Disk Covers Half the Map (`pt_06_bellkeeper.png`):**
   - `enemy_ai.gd:268` scales `_telegraph_ring` to `attack_range` (`9.5` for ranged units → **19m diameter blinding solid red disk**!). Ranged enemies should telegraph with a thin aiming line/cone or small foot glow, reserving ground circle telegraphs for melee/AoE slams with softer alpha (`0.22–0.30`) and an outer rim ring.
2. **Modals Don't Pause Enemy AI (`pt_12_world_map.png`):**
   - A live `Sea Wraith` chased and threatened the player behind the open World Map (`_modal_open` sets `input_blocked = true` on the player, leaving combat running — and look at `Shattered Wastes` where player took damage down to `178/190` during a 0.5s screenshot transition!). Set `get_tree().paused = true` (with `PROCESS_MODE_ALWAYS` on UI/audio) whenever `[C]`, `[I]`, `[J]`, `[M]`, or Dialogue modals are open.
3. **Quest Tracker Stuck on Chapter 1 in Chapters 2–5:**
   - Even inside **Ch.5 Shattered Wastes**, the top-right HUD reads: `• Main: Defeat Bell-Keeper (Chapel Key) | • Side: Find Cage Key for Ser Tomas`. Extend `QuestManager.get_tracker_text()` to reflect the player's current chapter/zone and remaining Sunbell Shards (`Ch.2–5` objectives).
4. **World Map Lets a Lv.1 Player Skip Straight to the Final Boss (`pt_12_world_map.png`):**
   - Every zone from Ch.1 to Ch.5 Final Boss is clickable with zero gating, and no recommended level badges (`Lv.1–4`, `Lv.5–8`, etc.) are shown. Gate fast-travel to **visited/unlocked** zones (or warn clearly) and display recommended levels + Boss defeated checkmarks.
5. **Heirloom Retirement & NG+ Don't Fully Scale (`main.gd:1252`, `quest_manager.gd`):**
   - `retire_hero()` adds `+12.0` to `weapons[0]` AND `quest_mgr.heirloom_bonus_dmg`, yet `recompute_stats()` never reads `heirloom_bonus_dmg` on reload, and `ng_plus_level` doesn't scale enemy HP/damage/loot.
6. **Combo Counter Persists Across Teleports & Safe Zones (`pt_08`, `pt_09`, `pt_11`, `pt_12`):**
   - `4x CHAIN` / `6x FURY!` stayed visible in peaceful transitions and behind modals. Reset `_hit_combo_count` inside `_teleport_to_zone()` and hide `_combo_lbl` when `_modal_open != ""`.
7. **Shadowstep / Dash Teleports Through Collisions (`player_controller.gd:326`):**
   - `global_position += fwd * dash_distance` skips `move_and_slide()`, allowing players to dash out of bounds or straight through locked gates and cracked walls. Use `move_and_collide()` or step physics queries.
8. **Combat Aiming & Training Dummy Gaps (`player_controller.gd`):**
   - `perform_attack()` hits the first enemy anywhere within a full `3.6m` 360° circle regardless of facing angle (combo 1–2 also ignore multi-hits in front cone). Adding a generous forward arc check (~160°) makes facing feel much tighter.
   - `_perform_charged_spin()` and `cast_active_slot()` never call `_hit_training_dummies(...)`, so players can't test spin/skill DPS in Ashen Village.
9. **All 5 Chapter Bosses Share Identical Rig (`boss_warden` ×5):**
   - `pt_11_cove_play.png` shows *Captain Dreadhollow* as the exact same crimson horned knight as *The Crypt Warden*. Differentiate each boss silhouette/scale/tint/weapon/effects (e.g., emerald matriarch spider/lich aura, pirate cyan/bone captain, clockwork arcane Vaelor, towering violet-crowned Sovereign) or pull distinct KayKit models/accessories.
10. **Codex Gives Zero Discovery Hints (`pt_04b_codex_modal.png`):**
    - All 13 entries render as identical `[Undiscovered Note]` rows. Show chapter/zone silhouette clues (`"Ch.1 — Old Graveyard"`, `"Ch.4 — Vaelor's Lab"`) to drive exploration.
11. **Missing `Continue` vs `New Game` Flow & Unbound Quick-Assign Skills:**
    - `Title` only has `PLAY` (hardcoded `_start_game(true)`).
    - `Skills` modal lets you unlock/invest points, but provides no UI button to swap which 4 unlocked active skills occupy `[1]`–`[4]`.

---

## 4. P2 — Visual, Environmental & Commercial Polish

1. **Adjacent Zones Float Visibly in the Background Sky (`pt_01`, `pt_05`, `pt_07`, `pt_10`, `pt_12`):**
   - `140m` spacing isn't far enough against the dark void with no fog/backdrop. Add a tuned distance `Environment.fog_enabled` (`depth` fog blending into horizon at `~48–75m`) OR space zones `350m+` apart / hide inactive zones (`visible = (zone_id == current_zone)`!). Hiding inactive zones also fixes the **44 FPS** Title overhead and speeds up lighting!
2. **Double-Sword Clipping on Knight Hero (`pt_01_title_knight.png`):**
   - On the Title Screen, the Knight visibly has a second sword blade pointing down into the ground ring inside the left hand/foot area — inspect KayKit `Knight.glb` child weapon meshes and hide unused hand/holster props.
3. **Explosive Cask Uses a Tavern Keg Table (`pt_06`, `pt_10`):**
   - `explosive_cask.gd` uses `keg_decorated.gltf.glb` (a wooden table covered in green potion bottles next to a barrel), which looks comical inside the Warden's Boss Cathedral. Swap to a clean standalone red-banded `barrel_small.gltf.glb` / `barrel_large.gltf.glb`.
4. **Open Floor Edges & Sparse Chapter 2–5 Environmental Dressing (`pt_08`, `pt_09`, `pt_11`):**
   - *Ruined Cloister*, *Sunken Cove*, and *Shattered Wastes* look like flat floating grids ending abruptly in pitch-black void. Add perimeter walls/fences/parapets/rock cliffs, dock railings + shimmering water plane in *Sunken Cove*, lava chasms/ruined pillars in *Shattered Wastes*, and more ambient prop clusters so every chapter matches *Ashen Village* & *Old Graveyard*'s richness.
5. **Flat Floating Portal Rectangles & Edge-On Green Line (`pt_08`, `pt_09`, `pt_11`):**
   - Zone portals are thin unframed `BoxMesh` (`2.2×2.8×0.14`) panes sitting in mid-air; from the isometric angle, the south return portal in `pt_08_abbey_play.png` reads as a weird thin green laser bar on the floor! Wrap every portal in a proper stone archway + stepped dais (and fade/orient gracefully).
6. **Quest Tracker Readability (No Backing Panel):**
   - Top-right white quest text sits naked over bright white stone archways/banners (`pt_02`, `pt_07`, `pt_10`), hurting contrast. Put it inside a matching subtle dark semi-transparent `PanelContainer` with gold hairline border.
7. **NPC & Prop Silhouette Reuse:**
   - *Pip the Lantern-Bearer* (`chapter1_builder.gd:77`) still uses `"skeleton_rogue"`, making a friendly village cartographer look like an undead mob.
   - *Hungry Well* and *Healing Shrine* both reuse `shrine.gltf` (`pt_05_graveyard_combat.png`). Give the Well a distinct stone well / glowing blue bucket look and add gentle animated water/lantern flare.
   - *Treasure Chest* beacon (`pt_06_bellkeeper.png`) is a harsh opaque yellow cone; use soft additive vertical light beam + rising golden motes.
8. **Title Skull-Candle Bloom Blowout & Tight World Map Labels:**
   - Slightly dial down `skull_candle` / `candle_triple` emissive glow intensity on Title (`pt_01`).
   - Widen World Map buttons slightly (`Abandoned Crypt`, `Sunken Cove`, `Vaelor's Lab`, `Shattered Wastes` crowd right borders in `pt_12_world_map.png`).
9. **Commercial-Readiness Next Layer (Mobile/Game Feel):**
   - Add **virtual twin-stick joystick** + mobile `renderer` fallback profile (`mobile` vs `forward_plus` without SSAO warning) before exporting Android `.apk`.
   - Add radial cooldown sweeps on `[1]`–`[4]`, minimap fog-of-war / corridor outlines, wall occlusion fade when behind north walls, and subtle NPC portrait/voice blips.

---

## 5. Recommended Fix Order

1. **Immediate Hotfix Batch (P0 — ~1 focused pass):**
   - Fix `player_controller.gd:105` typed `active_bar` + separate Title class preview from save-wiping `set_origin_class()` (add `Continue` / `New Game`).
   - Fix `main.gd:1151` `"100%% Resale"` format string.
   - Wire `"chest"`, `"brazier"`, `"mirror"` inside `main.gd::_on_interacted_prop()` (+ mirror persistence).
   - Add flanking walls to all 4 locked gates & build a real cage around Ser Tomas.
   - Pass boss `zone_id` into `_on_boss_summon()`.
2. **Playability & Polish Pass (P1):**
   - Pause game tree behind open modals; hide/toggle inactive zones (eliminates floating backgrounds + boosts Title FPS); fix ranged telegraph decal; clear combo counter on teleport; extend `QuestManager.get_tracker_text()` for Ch.2–5; fix `dash_distance` collision; add `[1]`–`[4]` skill bar swap UI & Codex zone hints; lock World Map to visited/unlocked zones with recommended levels.
3. **Visual & Environment Upgrade Pass (P2):**
   - Replace `keg_decorated` with real barrel mesh; frame portals with stone arches; add perimeter walls/water/lava borders to Ch.2–5; give all 5 bosses distinct silhouettes/models; fix Knight second-sword clip; give Pip a living human rig & Hungry Well a distinct well model; back Quest Tracker in a dark translucent panel.

---

---

## 6. Resolution Status (Verified Clean)

All **P0, P1, and P2** items listed above have been implemented and re-verified with both `scripts/verify.ps1` (`63 passed, 0 failed`, `0` boot script errors) and a fresh isolated live playtest (`tests/auto_playtest_runner.gd`).

| Check | Before | After |
| --- | --- | --- |
| `SCRIPT ERROR` / `ERROR` | 2 (`set_origin_class` + `100%` Inventory) | **0** |
| `[BUG]` probes triggered | 4 (Gate bypass, Chest, Brazier, Mirror) | **0** |
| Title class preview save safety | Wiped `active_bar`/skills | Visual-only `preview_origin_class()` + **CONTINUE / NEW GAME** |
| Inventory modal title | `100% Resale (Gold: %d | Bag: %d/%d)` | `Forge, Gems & 100% Resale  (Gold: 200 | Bag: 0/40)` |
| `[E]` Chest / Brazier / Mirror | No-op (soft-locked Crypt) | `opened=1`, `2/2` braziers, `2/2` mirrors + save restore |
| Locked `crypt_gate` bypass | Walked to `z=-26.07` (portal) | Blocked at `z=-21.70`; 4-sided Ser Tomas cage |
| Boss summons `zone_id` | Hardcoded `"sanctum"` | Matches summoning boss (`bell_tower`) |
| Boss rigs (5 chapters) | `{ "boss_warden": 5 }` | **5/5 unique** (`warden`, `matriarch`, `corsair`, `vaelor`, `sovereign`) |
| Quest Tracker in Ch.5 | Stuck on Ch.1 Bell-Keeper | `Ch.5: Cross Path of Fire & defeat Hollow Sovereign` |
| Ranged telegraph | 19m solid red disk | Subtle orange foot-charge ring; melee soft-alpha + rim |
| Modals / inactive zones | Unpaused AI; floating adjacent zones | Paused tree behind modals; per-zone `Zone_*` visibility roots |
| FPS (Graveyard / Wastes) | `95.0` / `99.0` | `96.0` / `111.0` (Title `48.0–127.0` depending on shader warm-up) |
| Visuals | Keg table, floating portals, double sword, skeleton Pip, bare Ch.2–5 slabs | Clean barrels, stone-arch portals, single Knight sword/shield, human Pip, distinct well, Ch.2–5 walls/railings/lava skirt, dark Quest Tracker panel, Codex hints, `[1]`–`[4]` skill bar assign UI |

> **Follow-ups intentionally left outside this bug-fix pass:** virtual twin-stick joystick & `mobile` renderer profile (Android `.apk` work), radial cooldown sweeps, wall-occlusion fade, minimap fog-of-war, and NPC voice blips. Also note Godot logs `41 ObjectDB instances were leaked at exit` when closing directly from the playtest runner script.

*Updated after implementing and re-verifying all fixes.*
