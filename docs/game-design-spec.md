# Ashen-Oath — Game Design Specification (GDD)

> **Vision:** Build an original, dark-whimsical isometric Action RPG with the exact combat feel, 3–4 minute zone pacing, multi-class freedom, and secret-hunting charm of *Shadowborn* — while fixing its inventory, potion, and writing friction points.

---

## 1. Design Pillars

1. **Snappy 3–4 Minute Runs:** Every zone is a compact, hand-crafted loop with zero filler corridors and instant fast travel.
2. **Weighty, Readable Combat:** Responsive controls, clear enemy telegraphs, active dodge i-frames, quick weapon swaps, and visceral dynamic takedowns.
3. **Limitless Hybrid Builds:** Start with an archetype, then freely cross-class into any skill tree. Full-value gear resale makes experimentation joyful.
4. **Curiosity Rewarded:** Every map hides secrets and micro-puzzles tracked directly by a diegetic **Secrets: X / Y** counter.
5. **Respect the Player's Time:** Enemies can keep partial damage across deaths (default *Forgiving* mode), no forced ads, and generous base bag space.

---

## 2. Core Game Loop

- **Macro Loop (Campaign):** Hub Sanctuary → Select Act/Chapter Zone on World Map → Clear Enemies + Hunt Secrets + Solve Puzzle → Defeat Boss → Return to Hub to Upgrade Gear, Socket Gems, & Spend Skill Points.
- **Micro Loop (Combat Moment):** Read telegraph → Dodge roll / reposition → Combo or Active Skill → Trigger Contextual Takedown on staggered/low-HP foe → Scoop loot & elemental orbs → Quick-swap weapon if resistant enemy appears.
- **Difficulty Modes:**
  - *Forgiving (Default — matches Shadowborn):* Enemy HP persists on respawn (bosses regenerate only 0%–10% or keep current phase).
  - *Oathbound (Optional):* Enemies reset on player death for bonus loot rarity/cosmetic badges.

---

## 3. Camera, Controls & UI/HUD

### Camera
- Fixed isometric perspective (pitch ~45°, yaw 45°), smooth follow with slight look-ahead toward movement/aim vector.
- Micro camera shake on crits, boss slams, and takedowns (toggleable in settings).
- No UI clutter: unobstructed center combat arena.

### Control Schemes (Player-Selectable)
1. **Arcade Mode (Default Mobile):** Left floating virtual stick to move; right contextual Attack button with auto-target cone, dedicated Dodge button, 3–4 Active Skill slots, Weapon Swap icon, Takedown prompt (replaces/pulses over Attack when available), Potion button.
2. **Dual-Stick Mode:** Left stick moves, right stick aims/fires continuously (ideal for ranged/spell builds).
3. **PC / Controller Support (Bonus):** WASD/Left Stick move, Mouse/Right Stick aim, Space dodge, LMB attack, Q/E/R/F skills, Tab weapon swap.

### HUD Layout
- **Top-Left:** Compact HP bar, Resource bar (Mana/Stamina/Energy), active status icons, quick Weapon Slot A/B indicator.
- **Top-Right:** Minimap + **Secrets Counter (`2/5`)** + Pause/Menu button.
- **Bottom-Left:** Virtual joystick (touch).
- **Bottom-Right:** Attack (contextual Takedown ring), Dodge (cooldown arc), 4 Active Skills, Potion charges.
- **Floating World UI:** Color-coded damage numbers (Physical white, Fire orange, Frost cyan, Ethereal violet, Psychic magenta, Crit gold/bold), enemy telegraph decals, staggered takedown icon.

---

## 4. Character Classes & Multi-Class System

Players pick 1 **Origin Class** at creation (determines starting gear, base stats, and initial tree unlock). From Level 3 onward, players can unlock **Secondary Trees** using earned Skill Points or *Oath Shards* (earned purely via gameplay).

### 8 Original Archetypes (6 Core + 2 Unlockable/Hybrid)

| Origin / Tree | Fantasy | Signature Active Skills (Examples) | Key Passive Synergy |
| --- | --- | --- | --- |
| **Vanguard** *(Warrior)* | Armored bruiser | Shield Bash (stagger), Cleave Arc, Iron Bastion | *Unbreakable* (flat mitigation & HP) |
| **Nightstalker** *(Rogue)* | Agile crit hunter | Shadowstep, Volley Shot, Bleed Flurry | *Weakpoint* (+crit chance & crit dmg) |
| **Pyromancer / Arcanist** *(Sorcerer)* | Elemental caster | Cinder Nova, Frost Lance, Storm Conduit | *Elemental Resonance* (AoE radius & burn) |
| **Gravekeeper** *(Necromancer)* | Summoner & drain | Raise Thrall, Soul Siphon, Bone Snare | *Harvest* (heal + summon power on kill) |
| **Duelist** *(Swashbuckler)* | Finesse skirmisher | Riposte Lunge, Pistol/Dagger Fan, Parry Spin | *Momentum* (attack speed per dodge) |
| **Dawnbreaker** *(Valkyrie)* | Blitz spear-knight | Skyward Dive, Radiant Sweep, War Cry | *Vanguard Grace* (damage bonus after dash) |
| **Zephyrblade** *(Swiftblade)* | Blistering melee | Phantom Flurry, Gale Dash, Razor Ring | *Relentless* (CDR on basic hit) |
| **Voidweaver** *(Shadow Mage)* | Dark control caster | Rift Pulse, Dread Tether, Umbral Comet | *Psychic Echo* (bonus Void/Psychic dmg) |

### Multi-Class Rules
- **Active Bar:** 4 equipped active skills drawn from **any** unlocked tree.
- **Passive Slots:** 4–6 active passive nodes (or invested point tiers) across any trees.
- **Free/Low-Cost Respec:** Full respec available at the Sanctuary Altar for a modest gold fee.

---

## 5. Combat, Stats & Damage Types

### Primary Attributes
- **Might:** Physical damage, stagger force, carry poise.
- **Agility:** Attack speed, dodge cooldown, crit chance, ranged damage.
- **Focus:** Elemental/Psychic/Ethereal spell damage, max resource, CDR.
- **Vitality:** Max HP, armor rating, potion efficacy.

### Damage Types & Counter Matrix
| Type | Role | Special Interaction |
| --- | --- | --- |
| **Physical** | Baseline melee & arrows | Reduced by enemy Armor |
| **Elemental (Fire/Frost/Storm)** | AoE & DoT/CC | Ignites, chills, or shocks; triggers resistances |
| **Ethereal** | Spectral/spirit weapons | **Required** for full damage vs. Wraith/Phantom enemies |
| **Psychic / Void** | Endgame Act II+ type | Bypasses standard Armor; high stagger vs. eldritch foes |
| **Life-Drain** | Sustain perk on gear/skills | Restores % of damage dealt as HP |

### Contextual Dynamic Takedown
- Every enemy has a hidden or visible **Stagger Gauge** depleted by heavy attacks, Shield Bash, or post-dodge counters.
- When an enemy hits Stagger = 0 or HP ≤ 20% (non-boss), a glowing **Execute/Takedown prompt** flashes.
- Triggering it performs a brief invulnerable cinematic strike (~0.4–0.6s) that deals massive AoE shockwave damage and restores a small potion charge fraction.

---

## 6. Loot, Equipment, Gems & Economy

### Equipment Slots (9 Total)
1. **Weapon Set A** (Main Hand + Off-Hand *or* 2-Handed)
2. **Weapon Set B** (Quick-swap slot for elemental/ethereal counters)
3. **Helm**
4. **Chest Armor**
5. **Gloves**
6. **Boots**
7. **Amulet**
8. **Ring 1**
9. **Ring 2**

### Rarity Tiers
| Tier | Color | Affix Lines | Special Trait |
| --- | --- | --- | --- |
| Common | `#B8B8B8` | 0–1 | Baseline stat item |
| Uncommon | `#4CD964` | 1–2 | Single stat boost |
| Rare | `#4DA6FF` | 2–3 | Potential 1 Gem Socket |
| Epic | `#B266FF` | 3–4 | 1–2 Gem Sockets + innate perk |
| Set / Relic | `#FF9F1C` | 4 | 2/4-piece Set Bonus |
| Mythic *(Odyssey-tier)* | `#FF3B5C` | 4 + Unique | Build-defining passive, max sockets |

### Gem Socket System
- Weapons & Armor may roll **1–3 sockets**.
- **Gem Types:** Ruby (Fire/Dmg), Sapphire (Resource/CDR), Emerald (Crit/Leech), Amethyst (Ethereal/Psychic), Diamond (Armor/HP).
- Gems can be **extracted freely** at the Sanctuary Jeweler (no penalty for swapping builds).

### Economy & QoL Improvements
- **100% Resale Value:** Every standard weapon/armor piece sells back for its purchase/base gold value.
- **Potion System:** 3 base charges that refill **both** passively over time AND on enemy kills/takedowns/shrines. Food items remain out-of-combat full heals/buffs.
- **Inventory:** 40 base slots + expandable tabs purchased with **in-game gold**.

---

## 7. World, Chapters, Bosses & Secrets

### Campaign Blueprint (6 Chapters across 2 Acts)

| Chapter | Biome Theme | Level Range | Signature Boss | Secret/Puzzle Motif |
| --- | --- | --- | --- | --- |
| Ch. 1 — *Ashen Village* | Dusk hamlet & graveyard | 1–6 | **The Crypt Warden** (undead knight) | Pullable Relic Sword, hidden crypt wall |
| Ch. 2 — *Sunken Cove* | Coastal caves & wrecks | 6–11 | **The Dread Corsair** (swashbuckler boss) | Sliding rock doors, cannon switch |
| Ch. 3 — *Blighted Abbey* | Ruined gothic church | 11–16 | **The Brood Matriarch** (swarm/poison) | Gaze-reactive statues (*Weeping* mechanic) |
| Ch. 4 — *The Alchemist's Vault* | Dark clockwork lab | 16–21 | **Lord Vaelor** (alchemist/constructs) | Sliding bookshelves, pressure valves |
| Ch. 5 — *Cinder Spire* | Volcanic ridge & bridge | 21–26 | **Ashen Hydra** (multi-head elemental) | Safe-tile *Path of Fire* gauntlet |
| Ch. 6 — *The Shattered Wastes* | Eerie twilight wasteland | 26–30 | **The Hollow Sovereign** (psychic/void) | Mirror/light-beam *Looking Glass* puzzle |

Each Chapter contains **4–6 compact zones** (3–4 min each) plus **1 hidden secret room** per chapter.

### Secret System Contract
- Every zone tracks `secretsFound / secretsTotal`.
- Secrets reward: Relic gear, Oath Shards (multi-class unlocks), permanent minor stat tonics (+2% crit, +15 HP), or lore fragments.
- Secret types reuse 5 modular puzzle components:
  1. `InteractablePull` (Sword in Stone / lever)
  2. `SlidingWallTrigger` (Hidden bookcase / cracked wall)
  3. `GazeFreezeEntity` (Moves only when player faces away)
  4. `SafeTileSequence` (Path of Fire / floor runes)
  5. `BeamMirrorPuzzle` (Rotate mirrors to unlock seal)

---

## 8. Audio-Visual Direction
- **Tone:** Moody silhouettes (indigo/slate shadows) contrasted with whimsical saturated accents (amber lanterns, emerald moss, violet rift glow).
- **Readability Rule:** Player attacks use crisp pale/gold arcs; enemy telegraphs always render high-contrast crimson ground decals before impact.
- **Audio:** Punchy low-end hit thuds, distinct metallic/ethereal clash SFX, subtle dynamic music shifting smoothly between exploration and boss phases.
