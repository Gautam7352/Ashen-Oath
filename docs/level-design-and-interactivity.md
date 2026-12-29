# Ashen-Oath — Interconnected Level Design & Interactivity Spec

> **Problem Being Solved:** Right now every zone is a single **28×24 room** with 3 enemies that ends in **45 seconds**. Players pay for games that feel like **adventures**, not single-room tech demos.
> **Target Size & Pacing:** Every chapter consists of **1 expanded Village/Safe Checkpoint + 2–3 interconnected multi-room zones (each 70×55 to 95×70 units, 6–8 distinct spaces, 8–14 minutes per run!) + 1 dramatic Boss Arena**.

---

## 1. Level Design Rules (Blending *Shadowborn*, *Death's Door* & *Torchlight*)

1. **Never a single empty square:** Every zone follows a **Hub-Wing-Loop** layout:
   - **Main Spine** leads forward toward the objective with clear sightlines and leading lights (lanterns, cobblestone paths, banners).
   - **Left & Right Wings** reward curiosity with **keys, side quests, cursed shrines, lore notes, and puzzle secrets**.
   - **One-Way Shortcut Gates** unlock from the far side back to the entrance (*Death's Door* satisfaction — zero tedious empty backtracking!).
2. **Rhythm of Tension & Release:** Alternate `Combat Arena → Quiet Storytelling Alcove / Puzzle → Trap Corridor → Elite Ambush → Treasure Cache → Breather Shrine → Boss`.
3. **Peripheral Blind-Spot Secrets:** Hide secret rooms behind sliding bookshelves, breakable cracked walls, and shadowed pillars — cued subtly by **drifting sparkle motes, glowing rune seams, or floor drafts**.
4. **Interactive Terrain, Not Decoration:** Every room contains at least 1 reactive element: breakable barrels/crates, **explosive oil casks** (shoot/slash to blast nearby skeletons!), **spike floor traps** (bait enemies onto them!), **iron gate levers**, **pressure plates**, **locked brass doors**, **readable lore stones**, or **treasure chests with opening lids & loot fountains**.

---

## 2. Redesigned Chapter 1 Blueprint (3–4x Larger, ~35–45 Minutes Playtime!)

### Zone 1A: **Ashen Village (Expanded Hub — 36×32)**
- **Central Hearth Plaza:** Warm campfire, **The Broken Sunbell** monument right in the center (visually refills with glowing shards as you clear each Chapter!), reactive NPCs (**Bram**, **Vespera**, **Pip**, **Ser Tomas** once rescued!).
- **West Smithy Alcove:** Anvil, weapon rack, forge fire, training dummy (test **real DPS & combo numbers!**).
- **East Mystic Terrace:** Candlelit altar, **Codex Lectern**, **Retired Hero Memorial Graves**.
- **South Road:** Gate to **Eastwood Outskirts** (Chapter 1) + **World Map Signpost**.

### Zone 1B: **Old Graveyard & Chapel Ruins (76×62 — 6 Connected Areas, 3 Secrets)**
```text
                    [To Abandoned Crypt (Locked Gate)]
                                  ▲
                     (Requires Iron Chapel Key)
                                  │
    [NW: Sunken Chapel] ◄── [Central Crossroads] ──► [NE: Bone Orchard]
     • Mini-boss: Bell-      • Winding cobble path    • Explosive casks
       Keeper Ghoul          • Hungry Well (Secret 2) • Lore Note #2
     • Drops Chapel Key      • Shortcut Gate (S)      • Secret 3: Cracked
     • Cursed Shrine         • Skeleton ambush wave     wall alcove (Relic)
            ▲                         ▲                        │
            │                         │                        ▼
    [SW: Keeper's Cage] ◄──── [South Entry Gate] ────► [SE: Sword Clearing]
     • Ser Tomas locked!      • First slime/skel        • Secret 1: Sword
     • Unlocked w/ Cage Key     skirmish + barrels        in the Stone
     • Lore Note #1           • Healing Fountain        • Pip hint scroll
```
- **Target Duration:** `10–14 min` (18–24 enemies across 5 encounters, 1 mini-boss, 1 Cursed Shrine ambush wave, 2 locked gates, 1 side quest rescue, 2 lore notes, **3 secrets**, 4 chests!).

### Zone 1C: **Abandoned Crypt — 2-Wing Catacomb (84×66 — 7 Connected Areas, 3 Secrets)**
```text
                         [To Warden's Sanctum]
                                  ▲
                 (Seal Gate: Light 2 Twin Braziers!)
                                  │
 [W: Library Wing] ◄── [Great Nave Hall] ──► [E: Flooded Ossuary]
  • Sliding Bookcase    • Fluted pillars      • Spike floor traps
    (Secret 1: Gold       (cover vs Wraith      (bait enemies!)
    Chest + Shard)        projectiles!)       • Brazier #2 (East)
  • Brazier #1 (West)   • Cursed Shrine       • Secret 2: Hidden
  • Lore Note #3        • Spectral Wraith       wall behind sarcophagus
    (Vaelor twist!)       ambush + Ethereal   • Mini-boss: Ossuary
                          tutorial cue          Lich-Acolyte
         │                        ▲                   │
         └──► [One-Way Shortcut] ─┴─ [Entry Vestibule] ◄┘
```
- **Target Duration:** `12–16 min` (22–28 enemies including **ranged Skeleton Archers/Mages**, **Mourning Wraiths**, **exploding oil casks**, **toggleable spike traps**, **dual brazier door seal puzzle**, **1 mini-boss**, **3 secrets**, **2 Lore Notes**, **5 chests**!).

### Zone 1D: **Warden's Sanctum (40×40 Dramatic Boss Cathedral)**
- **Phase 1 (100%–55%):** Heavy cleaves, telegraph leap slam, destructible bone pillars blocking charging attacks.
- **Phase 2 (55%–25%):** Ignites crimson flame aura, summons **2 Spectral Wraiths** (forcing quick `Tab` Ethereal weapon swap mid-boss!), launches radial crimson shockwaves.
- **Phase 3 (25%–0%):** Desperate storm of triple ring slams; upon defeat, triggers **Victory Cutscene Banner**, **Shattered Sunbell Shard #1** pickup beam, **Lore Reveal**, and unlocks **Chapter 2: The Blighted Abbey**!

---

## 3. Interactive World Systems Checklist

| Interactive Element | Player Action | Feedback & Reward |
| --- | --- | --- |
| **Dialogue & Branching Choices** | `[E]` near NPCs | Stylish portrait/nameplate box, choices (*Quest / Ask Lore / Buy / Hint / Retire*), reactive lines based on deaths/bosses/class! |
| **Training Dummy (Hub)** | Attack / Skill | Instant DPS readout & combo feel test without risk |
| **Locked Iron Gates & Keys** | Find key → `[E]` Gate | Gate swings open with metallic creak, camera nudge, shortcut chime |
| **One-Way Shortcut Levers** | Pull lever from far side | Permanently opens loop back to entrance / checkpoint |
| **Pressure-Plate Spike Traps** | Walk/bait enemy over | Rising iron spikes, metallic snap, damages *both* player & enemies! |
| **Explosive Oil Casks** | Strike or hit w/ Fire/Skill | Fuse spark → fiery blast, screenshake, kills/staggers clusters |
| **Twin Brazier Seal Doors** | `[E]` or hit with attack | Flames roar to life, rune seals retract, vault unseals |
| **Opening Treasure Chests** | `[E]` near chest | Lid hinges open, golden light beam, fountain of spinning coins + gear! |
| **Cursed Oath Shrines** | `[E]` (Risk/Reward) | Locks room, spawns 3-wave elite ambush → drops guaranteed Relic + Shard |
| **Lore Stones / Journals** | `[E]` to read | Opens parchment overlay, adds entry to **Codex**, grants XP |
| **Cracked Secret Walls** | Attack 3x / Heavy Spin | Crumbles apart into stone rubble, revealing hidden treasure alcove |
| **Hireable Companion (Ser Tomas)** | Rescue in Ch.1 | Follows player, taunts/bashes enemies, reacts with short barks! |
| **Hungry Well (Whimsical)** | Toss `50g` | Water splashes, escalating rewards & secret ring |

---

## 4. Deep RPG & Loot Loop Upgrades (Making Builds Exciting!)

1. **Build-Defining Item Affixes (Not Just `+10 Might`!):**
   - *Chain-Spark:* `20% chance on hit to arc lightning to 2 nearby foes`
   - *Frost-Step:* `Dodging leaves an icy snare chilling nearby enemies`
   - *Soul-Reaper:* `Kills summon a spectral wisp that attacks for 6s`
   - *Executioner:* `+40% damage to staggered or <30% HP foes`
   - *Vampiric Edge:* `Restore 8% damage dealt as HP`
   - *Sunbell's Grace:* `Takedowns restore +0.5 potion charge & trigger a golden shockwave`
2. **Item Comparison Tooltip:** Hovering or selecting a bag item shows green `▲` / red `▼` stat deltas vs. equipped gear.
3. **Blacksmith Gear Upgrading (`+1` → `+5`):** Salvage unwanted gear into **Ash Dust** (or sell at 100% value!) to temper favorite weapons.
4. **Ranged Enemy Variety & Telegraphed Projectiles:** Add **Skeleton Archers** (laser-line aim telegraph → volley arrow!) and **Cultist Mages** (lobbed mortar orb → glowing floor landing circle!).
5. **Heirloom / Retirement System (Shadowborn Signature!):** After defeating Ch. 1+ (or reaching Lv. 8), players can **Retire** at the Village Ember, enshrining their favorite weapon as a **Legacy Heirloom** and raising a Memorial Grave for their hero.
6. **Active Quest Tracker + Story Codex + World Map Screen:** Compact top-right quest objective line (`"Find the Iron Chapel Key (0/1)"`), `[J]` Journal/Codex modal, and visual node-based **World Map** showing chapter progress, secret stars (`3/3`), and boss skulls!
