# Ashen-Oath — Fun Research & Upgrade Plan

> **Purpose:** Ground Ashen-Oath's next wave of gameplay, combat-feel, loot, exploration, and audio upgrades in **real player reviews, critiques, and published game-design postmortems** across dark-fantasy isometric ARPGs — cross-referenced directly against Ashen-Oath's current codebase and docs (`docs/quality-checklist.md`, `docs/playtest-report.md`, `docs/game-design-spec.md`).
>
> **Evidence tags used in Section 1:**
> - **`[VERIFIED]`** — Directly observed in real player/critic reviews, store pages, or published developer devlogs retrieved during this research pass.
> - **`[SYNTHESIS]`** — Cross-title design conclusion distilled from multiple verified sources and tailored to Ashen-Oath's scope.

---

## 1. Executive Summary of Real Research Findings

### 1.1 Reference Games: Verified Praise vs. Real Player Complaints

| Reference Game | Verified What Players Love | Verified Frustrations & Critiques | Sources |
| --- | --- | --- | --- |
| **Shadowborn** (`com.onemb.shadowborn`, Viva Games) | Fluid, weighty arcade combat (`Gameplay 8/10`, `Controls 8/10`); snappy 3–4 min zones; offline-friendly; rewarding exploration/puzzles; **100% full-value gear resale**; enemy HP persistence on death (`"don't even fully heal when we die"`); heirloom/retirement replay loop. | **Monetization `4/10`**: health potions recharge very slowly or push premium currency (`"basic things such as health potions and reviving after death... require diamonds"`); food unusable in combat; **tiny base inventory** requiring IAP expansion; **unavoidable enemy attacks**; cheesy story/dialogue (`"laughably cheesy"`, `"story was not engaging enough"`); uneven class balance & puzzle variety; early stuck/softlock patches (`Deep Well`, `Catacombs`, `Rapid Shot`). | [MiniReview (Apr 2026)](https://minireview.io/role-playing/shadowborn), [Apple App Store UK Reviews](https://apps.apple.com/gb/app/6738343504?see-all=reviews&platform=ipad), [Google Play Listing](https://play.google.com/store/apps/details?id=com.onemb.shadowborn&hl=en_IN) |
| **Hades** (Supergiant Games) | Fluid state machine where **Dash cancels almost every recovery animation** and **stun has low priority** (only interrupts idle/walk, rarely locking out player control); toggleable **aim assist** + dead-zone tuning for hectic crowds; **God Mode** (progressive DR `20% → 80%` on death, toggleable anytime, zero content locked); **narrative cushions failure** (new story/upgrades every death); training dummy + mechanic reminders in hub; Boon/Duo synergies feel transformative. | Small subset of players criticize chaotic late-room projectile clutter and endless dash-spam overwriting tactical positioning; modest enemy variety across repeated runs. | [Hades Melee Combat Breakdown (r/HadesTheGame)](https://www.reddit.com/r/HadesTheGame/comments/pweevi/hades_melee_combat_system_breakdown/), [Game Accessibility Nexus](https://www.gameaccessibilitynexus.com/blog/2020/09/27/deaf-hoh-game-review-hades/), [Ability Machines / IU Press](https://publish.iupress.indiana.edu/read/ability-machines/section/48587bdf-7ac5-4d30-ad94-bf86ce421e68), [DiVA Thesis — Underworld Unfolded](https://uu.diva-portal.org/smash/get/diva2:1965991/FULLTEXT01.pdf), [Sullla Review](https://sullla.com/hades.html) |
| **Death's Door** (Acid Nerve) | Decisive, snappy strike-and-roll combat; tight dungeon puzzle loops + **loop-back shortcuts** (`ladder`/`gate`); charming dark-whimsical tone; memorable secrets that reward curiosity with **meaningful weapons & upgrades** rather than filler; Life Seed → Greed Pot healing gives exploration direct combat value. | Control-mapping friction for Souls veterans (e.g., wanting `B` as dodge); some players dislike sparse mid-fight healing if they miss secrets. | [IGN Review](https://www.ign.com/articles/deaths-door-review), [Rock Paper Shotgun Review](https://www.rockpapershotgun.com/deaths-door-review), [IGN Healing Guide](https://www.ign.com/wikis/deaths-door/How_to_Heal) |
| **Curse of the Dead Gods** (Passtech Games) | Skill-focused, weighty combat where **hammers feel heavy** and **interrupt/knockback** work cleanly; **parrying costs 0 stamina** while creating high-reward payoffs; **light/environment synergy** (setting enemies alight, using traps); **Elites gain new attacks**, not just inflated HP; cohesive risk/reward choices (Greed/Corruption). | **Non-shield parry timing feels punishingly tight**; uneven Curse RNG (some curses spike difficulty far harder than others; 5th curse ends runs); runs grow long and **recycle bosses** across tiers; passive upgrades can feel *"underwhelming... not always outwardly visible."* | [Gideon's Gaming Review](https://gideonsgaming.com/curse-of-the-dead-gods-review/), [Xbox Tavern Review](https://www.xboxtavern.com/curse-of-the-dead-gods-review/), [r/Games Review](https://www.reddit.com/r/Games/comments/lz61b6/curse_of_the_dead_gods_review/), [Steam User Review](https://steamcommunity.com/id/Kanashi810/recommended/1123770) |
| **Tunic** (Andrew Shouldice / Finji) | Steep **oblique perspective camera** (slight vanishing convergence) makes isometric depth vastly more readable than flat ortho; **low-poly clean geometry** keeps enemy swing silhouettes and arcs legible with zero texture noise; **warm-dominant vs. cool-shadow palette** solves figure-ground separation without busy outlines; **consistent directional light** lets ground shadows double as attack telegraphs; biome hue shifts aid navigation subconsciously; discovery *"aha!"* moments from manual clues & NG+ knowledge carry-over. | Late-game difficulty spikes can frustrate players; deliberate opacity/lack of handholding causes *"floundering"* for players who don't enjoy cryptic puzzles without gentle signposting. | [Labs Retro — Tunic Art Style Analysis](https://retrostyle-games1.artstation.com/blog/rD22V/tunic-art-style-isometric-charm-and-readability), [r/Games Review Thread](https://www.reddit.com/r/Games/comments/tfmzii/tunic_review_thread/), [r/patientgamers Critique](https://www.reddit.com/r/patientgamers/comments/154ber7/i_dont_get_the_love_for_tunic/) |
| **Diablo II & Torchlight II** (Blizzard North / Runic) | Players deeply remember **distinct, exciting item drops** (PoE2/D2 style: *"first legendary drop had me amped"*) and offline playability/controller QoL (auto gold pickup, clear bars). D2 items matter because uniques/rares feel **structurally distinct**, not uniform stat sticks. | **Loot apathy / "pile of meaningless rares"** (modern ARPG critique): when gear levels out uniformly and rares/uniques lack distinct build identity, players stop looking at drops (`"nothing to look for in the piles"`). | [r/Diablo_2_Resurrected Discussion](https://www.reddit.com/r/Diablo_2_Resurrected/comments/1wgz36k/seeing_the_recent_announcement_for_diablo_5_made/), [r/Diablo QoL Notes](https://www.reddit.com/r/Diablo/comments/1nshfir/blizzard_north_the_creators_of_diablo_1_and_2_are/) |
| **Game Feel / Juice Engineering** (Godot 4.5.1 devlog) | **Measured melee impact recipe:** hitstop **~4 ticks (67 ms)** freezing **attacker + target together** (NOT `Engine.time_scale = 0`, which freezes shake & slows every `Timer`); take `max(stop)` on multi-hit instead of stacking; **linearly decaying shake** over **~14 ticks (233 ms)** starting on tick 1 *inside* the freeze; **knockback after freeze** (not during); **4-tick white hit flash** + squash/stretch (`0.7×1.3` spring back); **3-layer audio** (12 ms noise click + 220→70 Hz thump + delayed 640 Hz ring) with `±6%` pitch jitter; **accessibility toggle** for shake & flash. | Over-juicing breaks tempo: 233 ms hitstop freezes a 5-hit combo for >1 s; excessive shake hides telegraphs; excessive knockback pushes enemies out of follow-up combo range. | [MEKAI Games — Game Feel Checklist (Godot 4.5.1)](https://mekaigames.com/devlog/game-feel-juice-checklist), [Cobo Makes Games — Screen Shake](https://cobomakesgames.com/blog/screen-shake-in-games/) |

### 1.2 Key Synthesis Principles for Ashen-Oath `[SYNTHESIS]`
1. **Responsiveness beats realism every frame:** Input buffering + dash-cancel priority (Hades) + non-global per-entity hitstop (MEKAI Godot 4 guide) make combat *feel* 2× snappier without changing raw DPS.
2. **Every hit, drop, and secret must visibly change how you play:** Players remember *Frost-Step chilling attackers*, *Chain-Spark arcing lightning*, or *equipping a dropped Mythic Blade* — never `+3% Might` stat soup.
3. **Fairness means "I saw why I got hit and could have reacted":** Directional enemy hit cones, aiming lines for ranged projectiles, locked attack trajectories on windup, and accessible timing windows eliminate *Shadowborn*'s #1 combat complaint ("unavoidable hits").
4. **Respect the player's build fantasy:** A Nightstalker or Voidweaver must actually *feel* distinct (projectiles, ranged aim-assist, `Focus`/`Agility` loot affixes, equippable dropped weapons!) instead of playing like a re-skinned melee Knight.
5. **Preserve Ashen-Oath's proven unfair advantages:** Don't throw out what already works well (100% resale, Forgiving Boss HP persistence, Ethereal vs. Physical Wraith contrast, 5 unique boss rigs, 11-zone compact world, zero paywalls/ads, and automated playtest rigor).

---

## 2. Already Strong in Ashen-Oath (Do NOT Rebuild)

Cross-referenced against `docs/playtest-report.md` (§6) and current `scripts/`:
- **0 runtime script errors / 0 `[BUG]` probes** across Title class preview (`preview_origin_class()`), `CONTINUE / NEW GAME`, Inventory `100%%` format string, `[E]` Chests/Braziers/Mirrors, non-bypassable locked gates, and boss `zone_id` summons.
- **5 unique boss rigs** (`warden`, `matriarch`, `corsair`, `vaelor`, `sovereign`) + zone-specific Quest Tracker text + inactive zone visibility culling.
- **Ethereal vs. Physical counter pillar** verified live (`10` vs `68` dmg = `6.8×` contrast).
- **Kill-fed potion loop already exists:** `scripts/world/main.gd:980` refills `+0.25` charge on takedown and `+0.10` on normal kill (plus `1 charge / 42s` passive regen in `player_controller.gd:167`).
- **Forgiving death HP persistence**, **100% vendor resale + free gem extraction**, **free weapon A/B quick-swap**, **3-hit combo + hold-to-charge spin cleave**, **modal `tree.paused = true` safety**, **solid audio bed** (15 SFX, 4 ambient loops, explore/boss music).

---

## 3. Top 12 Concrete "Fun Upgrades" for Ashen-Oath

### P0 — Critical Fun Blockers (High Impact, Fix First)

#### U1. Make Dropped Weapons Actually Equippable (+ Set A/B Swap UI)
- **Why players care:** In `scripts/loot/loot_system.gd:194` (`if slot == "weapon": return {}`) and `scripts/world/main.gd:1351` (`if it["slot"] != "weapon":` hides the Equip button), **every dropped Rare/Epic/Mythic weapon is literally vendor trash**. Getting a gleaming *Odyssey Blade (Ethereal)* that you cannot swing destroys the #1 ARPG dopamine hit (*Diablo II* / *Torchlight II*).
- **Target files:** `scripts/loot/loot_system.gd` (`equip_weapon_from_bag()`), `scripts/character/player_controller.gd` (`weapons[0..1]`), `scripts/world/main.gd` (`_rebuild_modal()` inventory section).
- **Concrete design spec:**
  - Add `Equip A` and `Equip B` buttons on every `"weapon"` item in Inventory (`main.gd:1351`), swapping the replaced weapon back into `inventory` (preserving sockets, upgrades, and `affix`!).
  - Propagate weapon `affix` into `has_affix()` (`loot_system.gd:151`) — currently it only scans `equipped_armor`, ignoring weapon affixes.
  - Refresh `hero_rig.set_weapon_visual(w["damage_type"])` immediately on equip and show damage delta (`DMG:+X`, `Type`) in compare tooltip.
- **Virtual-player acceptance metric:** `brawler` / `caster` loots a weapon, equips it to Slot A or B, verifies `weapons[idx].name` updates, previous weapon returns to bag (zero item loss), `dmg` delta matches expected formula, and weapon `affix` triggers live.

#### U2. Input Buffering + Dash Animation-Cancel + Edge-Triggered Skill Keys
- **Why players care:** *Hades*'s fluid combat hinges on high-priority Dash canceling recovery frames and zero swallowed inputs. Today `player_controller.gd:205-236` silently drops Attack/Dodge pressed during cooldown/recovery, holds `_is_charging` rigidly, and uses `Input.is_key_pressed(KEY_1..KEY_4)` (fires continuously while held rather than clean edge-press).
- **Target files:** `scripts/character/player_controller.gd` (`_physics_process`, `_start_dodge`, `perform_attack`, `cast_active_slot`).
- **Concrete design spec:**
  - **Input buffer queue:** Store last pressed action (`"attack"`, `"dodge"`, `"skill_0..3"`, `"interact"`) with TTL **`140 ms`** (`0.14s`). On the first eligible physics tick, consume & execute immediately.
  - **Dash cancel:** Allow `"dodge"` to cancel melee swing recovery (after first `0.10s` of swing) and charged windup instantly, granting **`280 ms` i-frames** (`dodge_duration = 0.28`, full overlap with `240 ms` grace or keep full `280 ms` clear visual tumble) and **`460 ms` cooldown**.
  - **Edge-triggered skill keys:** Track previous key state (or register `skill_1..4` input actions) so `[1]`–`[4]` use `just_pressed` + `140 ms` buffer.
  - **Auto-step combo window:** Keep combo reset at `950 ms`; add subtle forward micro-lunge (`+0.35m` on combo 1/2, `+0.75m` on leaping combo 3, collision-safe via `move_and_collide`) so combos stick to knocked-back foes.
- **Virtual-player acceptance metric:** `brawler` sending buffered Dodge `90 ms` before swing ends executes dodge on exact frame 1 of cancel window (`buffered_inputs_fired > 0`, `dropped_inputs == 0`), and `novice` reaction rate improves when dodging mid-attack.

#### U3. True Per-Entity Hitstop + Directional Shake + Activate Dead `frost_step` Affix
- **Why players care:** Currently `main.gd:357-359` sets `Engine.time_scale = 0.08`, which freezes camera shake, particle motion, and timers along with the world (the exact pitfall highlighted by MEKAI Games' Godot 4.5.1 devlog). Meanwhile `frost_step` is declared in `loot_system.gd:32` with **zero runtime implementation**.
- **Target files:** `scripts/world/main.gd` (`_on_impact_feel`, `_process`), `scripts/world/iso_camera.gd` (add `shake_enabled` / `shake_scale`), `scripts/character/player_controller.gd` (attacker freeze + `frost_step` on dodge), `scripts/ai/enemy_ai.gd` (target freeze + chill debuff + white hit flash/squash).
- **Concrete design spec:**
  - Replace `Engine.time_scale = 0.08` with per-entity `_hitstop_timer` on player + hit target only (`max()` on multi-hit, never stacked):
    - Light hit: **`0 ms`** (keep flow breezy)
    - Combo 3 finisher / Heavy skill: **`45–50 ms`** (~3 ticks @ 60 Hz)
    - Crit: **`55–65 ms`** (~4 ticks @ 60 Hz)
    - Charged spin / Takedown: **`80 ms`** (~5 ticks @ 60 Hz)
  - Keep camera shake & sparks **alive during hitstop**; expose `shake_scale: float = 1.0` toggle (`0.0 / 0.5 / 1.0`) in Settings (`docs/quality-checklist.md` §3).
  - Add brief **squash/stretch** pulse (`scale = Vector3(1.18, 0.82, 1.18)` lerping back over `120 ms`) on hit enemies alongside existing `flash_hit()`.
  - Wire **`frost_step`** in `_start_dodge()`: chill enemies within **`4.2m`** for **`2.5s`** (`move_speed * 0.55`, cyan tint + burst) so dodging feels aggressively synergistic!
- **Virtual-player acceptance metric:** `Engine.time_scale` stays `1.0` throughout combat; heavy/crit/takedown triggers hitstop `45–80 ms` and camera trauma; `frost_step` slows nearby enemies by `45%` for `2.5s` on dodge.

#### U4. Class-Weighted Smart Loot + `Focus`/`Agility` Stats + Meaningful Affixes
- **Why players care:** A direct verified *Shadowborn* review complaint (and `docs/quality-checklist.md` §2) is **mage loot starvation**. Today `loot_system.gd:83-130` drops pure random `might_bonus` + `hp_bonus` items regardless of `origin_class`, and `player_controller.gd:396` ignores `Focus` and `Agility` entirely!
- **Target files:** `scripts/loot/loot_system.gd` (`generate_loot`, `get_stat_delta_vs_equipped`, `apply_gear_to_stats`, `AFFIX_DEFS`), `scripts/character/player_controller.gd` (`recompute_stats`, `_deal_hit_to_enemy`), `scripts/combat/damage_pipeline.gd`.
- **Concrete design spec:**
  - Pass `origin_class: String` into `generate_loot(level, guaranteed_rarity, origin_class)`.
  - Weight drop affixes & base names **`70%` class-relevant / `30%` cross-class** (preserves multi-class discovery without starving mains!):
    - Caster (`voidweaver` / `pyromancer` / `gravekeeper`): weight staves/wands/tomes/robes, `focus_bonus` (spell power + max mana + CDR cap `35%`), `ethereal`/`psychic` weapons.
    - Rogue (`nightstalker` / `duelist` / `zephyrblade`): weight daggers/bows/light armor, `agility_bonus` (crit chance + attack speed cap `+35%` + dodge CDR).
    - Bruiser (`vanguard` / `dawnbreaker`): weight blades/halberds/heavy armor, `might_bonus` + `hp_bonus` + stagger.
  - Add 2–3 playstyle-changing affixes (`ember_dodge`: dodge leaves burning trail; `arcane_echo`: skills have `22%` chance to cast a `50%`-power echo; `stagger_surge`: crits deal `+40%` stagger).
  - Add **bad-luck protection** (pity counter): after `6` consecutive kills with zero Rare+ drops, guarantee a Rare+; after `1` Chapter Boss kill, guarantee `1` Epic/Relic matched to `origin_class`.
- **Virtual-player acceptance metric:** Across `100` simulated drops for `caster` (`voidweaver`), **`>= 65%`** of items are Focus/Ethereal/Psychic/Mana/CDR relevant (up from ~33% blind random today). Every class has viable upgrade cadence in inventory.

---

### P1 — High-Value Combat Feel, Aiming & Fairness Upgrades

#### U5. Ranged Soft Lock-On Cone + Real Spell/Ranged Projectiles for Casters
- **Why players care:** *Hades*'s aim assist toggle is widely praised for keeping isometric action fun under pressure. Currently in `player_controller.gd:381-390`, single-target skills grab pure closest enemy regardless of facing/cursor, and casters (`Voidweaver`, `Nightstalker`) literally execute melee-centered `SlashVFX` arcs instead of launching visible bolts/comets/arrows!
- **Target files:** `scripts/character/player_controller.gd` (`_find_soft_lock_target()`, `cast_active_slot()`, `perform_attack()`), `scripts/combat/projectile.gd` (ensure player-owned homing option).
- **Concrete design spec:**
  - Add **soft lock-on helper** `_find_soft_lock_target(max_dist, cone_half_deg = 28.0)`: score enemies inside `±28°` of cursor/facing direction (distance + angle weight), falling back to nearest within `3.5m` if none in cone.
  - Support **`"projectile"`** skill/weapon mode: launch visible `Projectile` with **gentle magnetic turn rate** (`<= 14°/s` soft homing inside target cone, toggleable `aim_assist` bool) for Voidweaver/Nightstalker/ranged skills so kiting feels crisp and rewarding instead of whiffs or melee cloning.
  - Add subtle glowing ground **target reticle** ring under the soft-locked enemy.
- **Virtual-player acceptance metric:** `caster` persona achieves **`>= 80%` projectile/skill hit rate** against moving targets at `5–8m` range with soft lock-on enabled (and visibly kites while dealing damage).

#### U6. Fair Enemy Attack Cones, Ranged Aim Lines & Locked Windups
- **Why players care:** Directly eliminates *Shadowborn*'s *"some enemy attacks feel unavoidable"* critique and makes *Curse of the Dead Gods* / *Tunic* mastery rewarding. Today `enemy_ai.gd:246` uses a full **360° circle** (`distance_to <= hit_r`) for melee hits, and ranged enemies telegraph only with a foot ring (no shot direction!).
- **Target files:** `scripts/ai/enemy_ai.gd` (`_start_windup`, `_execute_attack`, `_build_telegraph_decal`).
- **Concrete design spec:**
  - **Lock aim direction** at `65%` of `attack_windup` so enemies commit cleanly (no unfair last-frame snapping while you dodge sideways!).
  - **Melee directional cone:** Restrict standard melee hits to **`130°` forward cone** (`dot >= 0.42`) unless the attack is explicitly flagged as an AoE slam (`is_boss` slam / radial ring). Circle/flank stepping now *works*!
  - **Ranged thin aiming laser:** Draw a subtle translucent orange/violet beam decal (`0.12m` wide, length `attack_range`, alpha `0.38`) from ranged enemy muzzle along locked direction during windup, matching *exact* projectile speed (`11.0–12.5 m/s`) and radius.
  - **Minimum reaction floors:** Normal melee windup **`>= 550 ms`**, ranged windup **`>= 650 ms`**, heavy/boss slams **`>= 750 ms`** (Phase 2/3 speed-ups never drop below **`500 ms`**!).
  - **Stagger-interrupt reward:** Interrupting a windup with `Shield Bash` / heavy hit grants a crisp `"INTERRUPT!"` floating callout + `1.0s` stun.
- **Virtual-player acceptance metric:** `novice` persona (with `250–400 ms` delayed dodge reaction) can dodge **`>= 85%`** of single telegraphed attacks with **`0` unavoidable instant hits** (no windup `< 500 ms`, zero invisible hitboxes outside decal).

#### U7. Multi-Phase Boss Choreography (Distinct Patterns, Not Just Stat Inflation)
- **Why players care:** *Death's Door* and *Curse of the Dead Gods* reviews rave about bosses that feel like readable *dances* with phase quirks. Today `enemy_ai.gd:133-143` upgrades boss Phase 2/3 mainly by scaling `hit_r`, `damage`, `move_speed`, and spawning 2 Wraiths.
- **Target files:** `scripts/ai/enemy_ai.gd` (boss pattern sequencer), `scripts/world/zones/chapter*_builder.gd` (per-boss pattern tags).
- **Concrete design spec:**
  - Give each boss phase transition a **brief `0.8s` telegraphed phase roar** (invulnerable transition pulse + clear arena warning ring) and **3 alternating choreographed moves** keyed by boss archetype:
    1. **Overhead Slam** (`0.85s` windup, narrow AoE rim decal, high punish window after)
    2. **Sweeping Cleave / Charge Line** (`0.75s` windup, linear strip decal, sidestep reward)
    3. **Signature Phase 2/3 Hazard** (e.g., *Warden*: 2 spectral Wraith adds + expanding shockwave ring; *Matriarch*: 3 telegraphed poison pools; *Corsair*: mortar barrage circles; *Vaelor*: rotating arcane beam/flask arcs; *Hollow Sovereign*: twin rift orbs + safe-lane void wave).
  - Never allow two overlapping unavoidable AoEs covering the player's entire dodge distance simultaneously (maintain **`>= 40%` safe floor** within `6m` of player).
- **Virtual-player acceptance metric:** `boss_rusher` verifies each boss transitions through Phases `1 → 2 → 3` with distinct pattern IDs, no instant phase-burst damage spikes, and target boss TTK in **`45–110 s`** range (Ch.1 ~45–75s, Final Boss ~80–120s).

#### U8. Radial Cooldown Sweeps, Smart Quick-Equip Toast & Toggleable Accessibility
- **Why players care:** Players in fast ARPGs hate glancing away from the center arena to read cooldown text or digging into `[I]` mid-run for every loot drop.
- **Target files:** `scripts/world/main.gd` (HUD skill slots + pickup toast), `scripts/world/iso_camera.gd` (shake toggle), `scripts/character/player_controller.gd` (`aim_assist` toggle).
- **Concrete design spec:**
  - Draw **smooth radial cooldown sweep overlay** (dark translucent arc sweeping clockwise + bold integer seconds when `>1.0s`, `"0.6"` when `<1.0s`) + **mana-shortage tint** on skill buttons `[1]`–`[4]`.
  - When player loots a **strict upgrade** (`might + hp + focus` delta positive or higher rarity), show a compact **non-blocking 4-second bottom-left toast** with rarity color + `[Equip]` button (safe, zero modal pause needed!).
  - Add compact **Settings drawer (`[O]` / gear button)**: `Music`, `SFX`, `Ambient` sliders, `Screen Shake` (`Off / 50% / 100%`), `Aim Assist` (`On / Off`), `Control Mode` (`PC / Touch Arcade / Dual-Stick`), and **Oathbound / Forgiving** toggle — plus *Hades*-inspired optional **Resolve Grace** (Forgiving bonus: optional `+20%` DR cap per repeat boss death, toggleable with zero story lock).
- **Virtual-player acceptance metric:** HUD exposes accurate radial cooldown progress `[0.0..1.0]` and mana-ready state; settings toggles persist in save JSON and immediately alter camera shake / aim-assist behavior.

#### U9. Dynamic Audio Polish (Combo Pitch Escalation, Crossfades, Voice Blips & Rarity Chimes)
- **Why players care:** Audio is half of "feels expensive." Right now `audio_manager.gd:80-101` hard-cuts explore ↔ boss music and has no NPC voice blips, combo pitch escalation, or loot rarity audio cues.
- **Target files:** `scripts/audio/audio_manager.gd`, `scripts/world/main.gd` (dialogue open / loot spawn / combo tick hooks).
- **Concrete design spec:**
  - **Smooth music & ambience crossfade:** Tween old player down to `-40 dB` and new player up over **`1.2 s`** instead of hard-cut restarts.
  - **Combo pitch escalation:** On `combo_changed`, subtly shift `hit_light` / `hit_heavy` base pitch by `+0.02` per hit up to cap **`+0.18`** (`1.00 → 1.18`), resetting smoothly on combo drop.
  - **Rarity-scaled loot chime:** Common/Uncommon soft `coin` (`-10 dB`, `1.0x`), Rare crisp harmonic ping (`1.15x`), Epic/Relic/Mythic shimmering double-chime (`secret` layer blended soft `-6 dB`).
  - **Short NPC voice blips:** 2–3 pitch-tuned 45 ms synth blips per NPC archetype when dialogue opens (warm low for Blacksmith/Tomas, bright playful for Pip, eerie hollow for Crypt ghosts).
- **Virtual-player acceptance metric:** Zero audio clipping/hard-cut state leaks across zone swaps & boss transitions; `play()` respects pitch bounds `[0.85..1.25]` and voice-pool cap (`8` players) cleanly.

---

### P2 — Atmosphere, Exploration Depth & Ship-Readiness Polish

#### U10. Minimap Fog-of-War, Secret Discovery Signposting & Environmental Depth
- **Why players care:** Currently `main.gd:290` reveals every secret as a bright gold dot on the minimap immediately upon entering a zone (undercutting *Tunic* / *Death's Door*'s *"aha!"* exploration rush). Conversely, zero clues leave players floundering (*Tunic* critique).
- **Target files:** `scripts/ui/minimap.gd`, `scripts/world/main.gd`.
- **Concrete design spec:**
  - Add lightweight **grid fog-of-war** (`16×16` visited bitmask per zone, persisted in save) so exploring rooms paints the minimap cleanly.
  - Switch gold secret dots from "always revealed" to **smart signposting**:
    - Always show the **`Secrets: X / Y`** counter in HUD/minimap header.
    - Reveal a secret's **subtle pulsing shimmer** on the minimap once the player enters within **`12 m`**, OR after lighting a zone shrine / talking to Pip (optional cartographer hint for completionists!).
  - **Wall-occlusion fade:** Raycast/distance-check tall north walls between camera and player; smoothly lerp overlapping wall material `alpha` to **`0.28`** over `150 ms` so hero & telegraphs are never hidden.
- **Virtual-player acceptance metric:** `explorer` verifies fog-of-war reveals tiles as player traverses, `Secrets: X/Y` persists across reload, **100% of secrets pay out meaningful rewards**, and hero remains unobstructed behind north walls.

#### U11. Mobile Twin-Stick Joystick & Visual Readability Tuning
- **Why players care:** *Shadowborn*'s `Controls 8/10` comes from supporting both **Arcade (auto-target)** and **Dual-Stick (manual aim)** smoothly. Also *Tunic*'s art-direction analysis confirms slight perspective warmth + clean floor-vs-figure contrast beat dark noisy grit on small screens.
- **Target files:** `scripts/world/main.gd` (`_touch_root` controls), `scripts/character/player_controller.gd`, `project.godot` (mobile renderer preset when exporting APK).
- **Concrete design spec:**
  - Add left **floating virtual thumbstick** (deadzone `15%`, max radius `68 px`) + optional right aim-stick in **Dual-Stick Mode**; Arcade Mode uses Attack button + soft lock-on cone (`U5`).
  - Ensure **figure-ground contrast**: hero cape/weapon highlight & enemy telegraph rims always stay at least `1.8×` brighter/higher saturation than desaturated floor tiles; keep center **65–70%** of viewport unobstructed.
  - Add **out-of-combat sprint / auto-gold magnet** (`pickup radius 3.2m`, snaps gold/orbs toward hero smoothly — praised in D2/DevilutionX QoL feedback!).
- **Virtual-player acceptance metric:** Touch input vectors map cleanly to isometric movement (`(x+y, 0, y-x)`) without stuck stick states; gold pickups magnetize smoothly within `3.2m`.

#### U12. Zero Exit Leaks + Performance Warm-Up & First-Minute Pacing
- **Why players care:** `docs/playtest-report.md:161` flags `41 ObjectDB instances were leaked at exit` when closing from the runner script, and Title Screen FPS fluctuated (`48–127 FPS`) on shader warm-up. Fast, hitch-free startup keeps the **"First 30 Seconds Test"** crisp.
- **Target files:** `scripts/world/main.gd` (cache cleanup in `_exit_tree()`), `scripts/visuals/slash_vfx.gd` / `fx_factory.gd` (pool or free ephemeral materials/tweens), `scripts/world/zones/chapter1_builder.gd` (first-minute breadcrumbing).
- **Concrete design spec:**
  - Clear static/instance caches (`_model_cache`, cached materials, active timers/lambdas) in `_exit_tree()` and verify ephemeral VFX nodes always `queue_free()` on scene exit so **ObjectDB leaked count == 0**.
  - **First-minute pacing hook (Ashen Village → Old Graveyard):** Place a glowing lantern trail + Training Dummy directly along spawn sightline (`<= 3s` walk), and ensure the **first skirmish** happens within **`<= 12–18 s`** after entering Old Graveyard, dropping a **guaranteed Uncommon+ weapon/gear upgrade** on the first killed enemy pack or chest (`<= 45 s` to first upgrade!).
- **Virtual-player acceptance metric:** Clean exit logs **`0 ObjectDB instances leaked`**; `novice` reaches first combat in `<= 25s` and first loot/upgrade in `<= 60s`.

---

## 4. Measurable "Fun & Balance KPI Targets"

These targets give virtual players (`tests/virtual_players.gd`) and future human blind playtesters objective pass/fail gates:

| KPI Metric | Target Range | Fail Threshold | Measurement Source |
| --- | --- | --- | --- |
| **Time to First Combat** (from pressing `NEW GAME` → first enemy hit) | **15–30 s** | `> 50 s` | `novice` persona |
| **Time to First Meaningful Upgrade** (loot drop or skill unlock equipped) | **30–75 s** | `> 120 s` | `novice` / `brawler` |
| **Dodge i-Frame Window** | **240–300 ms** (`0.28s` current) | `< 180 ms` or `> 400 ms` | `player_controller.gd` |
| **Input Buffer Window** (attack / dodge / skill / interact) | **120–160 ms** (`140 ms` spec) | `0 ms` (unbuffered) | `player_controller.gd` + `brawler` |
| **Dodge Cooldown** | **420–550 ms** (`0.48s` current) | `> 900 ms` | `player_controller.gd` |
| **Hitstop Duration** (per-entity, NOT `Engine.time_scale`) | Light `0 ms` · Heavy `45–50 ms` · Crit `55–65 ms` · Takedown `80 ms` | `> 120 ms` or global freeze | `main.gd` / `player_controller.gd` |
| **Camera Shake Decay** (accessible `Off/50%/100%`) | **180–260 ms** linear decay | `> 450 ms` sustained shake | `iso_camera.gd` |
| **Telegraph Reaction Window** (windup before damage) | Melee **`≥ 550 ms`** · Ranged **`≥ 650 ms`** · Boss Slam **`≥ 750 ms`** | Any hit `< 500 ms` (unavoidable) | `enemy_ai.gd` + `novice` |
| **Novice Telegraphed Dodge Rate** (250–400 ms reaction delay) | **`≥ 80%`** single-target attacks | `< 60%` | `novice` persona |
| **Caster Hit Rate** (with Soft Lock-On `±28°` cone) | **`≥ 80%`** at `5–8m` | `< 60%` | `caster` persona |
| **Normal Mob TTK** (at recommended zone level) | **2.5–6.0 s** | `< 1.0 s` (trivial) or `> 12 s` (sponge) | `boss_rusher` |
| **Chapter Boss TTK** (Phase 1→3, gear-appropriate) | Ch.1 **45–75 s** · Ch.2–4 **60–100 s** · Final **80–120 s** | `< 25 s` or `> 180 s` | `boss_rusher` |
| **Wraith Ethereal vs. Physical Contrast** | **4.5×–7.0×** (currently `6.8×`) | `< 2.5×` | `brawler` |
| **Class-Relevant Loot %** (over 100 drops per origin class) | **`≥ 65%`** matching main stat/weapon/type | `< 45%` (mage starvation) | `caster` / `brawler` |
| **Weapon Equip Integrity** | **100%** dropped weapons equippable to Slot A or B | Any weapon stuck sell-only | `brawler` / `caster` |
| **Potion Rhythm** (charges per fight / kill refill) | **3 base** · **`+0.10`** kill · **`+0.25`** takedown · passive `≤ 42s` | `0` refill on kills or paid gate | `brawler` / `boss_rusher` |
| **Secret Payoff Ratio** (`secrets_with_meaningful_reward / total_secrets`) | **100%** (`16/16` across 7 secret zones, persisted on reload) | Any empty/unpersisted secret | `explorer` |
| **Combo Satisfaction** (max chain in pack fight + clean reset on zone change) | **`6x–12x`** chain reachable · **`0`** leak across teleport | Combo persists in town/modals | `brawler` |
| **Modal Pause Safety** (`[C]/[I]/[J]/[M]` pauses live combat) | **0 dmg taken** while any modal is open | `> 0` dmg behind modal | `novice` |
| **Framerate Target** (mid-range desktop / mobile) | **`≥ 60 FPS`** sustained | `< 45 FPS` | Runtime telemetry |
| **Error & Leak Hygiene** | **`0` SCRIPT/Parse errors · `0` stuck ticks · `0` ObjectDB leaks on exit** | Any error or `> 0` leaks | `verify.sh` + runner exit |

---

## 5. Recommended Implementation Split

To land these upgrades cleanly with minimal merge conflicts and fast verification:

1. **Stream A — Combat Feel & Responsiveness (`player_controller.gd`, `iso_camera.gd`, `enemy_ai.gd`):**
   - `U2` (Input buffering `140 ms`, dash cancel, edge-triggered `[1]`–`[4]`, micro-lunge)
   - `U3` (Per-entity hitstop replacing `Engine.time_scale`, squash/stretch, `shake_scale` toggle, activate `frost_step`)
   - `U5` (Soft lock-on cone `±28°` + real player projectile casting)
   - `U6` (Enemy `130°` melee hit cone, ranged aim laser decal, windup direction lock, reaction floors)
2. **Stream B — Loot, Weapons & Multi-Class Progression (`loot_system.gd`, `damage_pipeline.gd`, `stats_component.gd`):**
   - `U1` (Equippable dropped weapons in Slot A/B + weapon affixes in `has_affix()`)
   - `U4` (Class-weighted smart loot `70/30`, `Focus`/`Agility` stats, pity counter, 3 new build-defining affixes)
3. **Stream C — Boss Choreography & Pacing (`enemy_ai.gd` boss state block, `chapter*_builder.gd`):**
   - `U7` (Distinct Phase 1–3 attack pattern sequencer with `0.8s` phase roar & `≥ 40%` safe floor)
   - `U12` (First-minute sightlines & guaranteed early gear drop tuning)
4. **Stream D — UI, Audio, Fog-of-War & Leak Cleanup (`main.gd`, `minimap.gd`, `audio_manager.gd`, `slash_vfx.gd`):**
   - `U8` (Radial cooldown sweeps, quick-equip toast, Settings drawer incl. Shake/Aim-Assist/Control Mode)
   - `U9` (Music/ambience `1.2s` crossfades, combo pitch escalation, rarity loot chimes, NPC voice blips)
   - `U10` (Minimap fog-of-war, proximity secret shimmer, wall-occlusion fade)
   - `U11` (Virtual twin-stick joystick + `3.2m` gold magnet)
   - `U12` (`_exit_tree()` cache/material cleanup → `0 ObjectDB leaks`)
5. **Verification Loop (`tests/virtual_players.gd`):**
   - After each stream merges, run `scripts/verify.sh` AND `virtual_players_runner.gd` across all 5 personas (`brawler`, `caster`, `explorer`, `boss_rusher`, `novice`) to validate the KPI table numerically, followed by a human blind playtest (`5+` strangers) for humor, pacing, and pure *"feel"*!
