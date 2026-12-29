# Ashen-Oath — Technical Architecture Blueprint

> Engine-agnostic data-driven blueprint calibrated for mobile + PC isometric ARPG performance.
> **Committed Engine (Agent-Optimal):** **Godot 4.x (GDScript)** — chosen for 100% text-based `.tscn`/`.tres`/`.gd` files, fast headless CLI verification, MIT license, and native Android/PC/Web export. See [architecture.md](architecture.md) for the rationale vs. Unity 6 LTS and Three.js.

---

## 1. Recommended Project Layout (Godot 4.x)

```text
Ashen-Oath/
├── project.godot
├── assets/
│   ├── art/                 # Stylized meshes, shaders, VFX, UI sprites
│   └── audio/               # SFX pools, music stems
├── data/                    # JSON & .tres Resources (Classes, Skills, Items, Gems, Enemies, Zones)
├── scenes/
│   ├── boot/                # Boot / main menu
│   ├── hub/                 # Hub_Sanctuary
│   ├── zones/               # Ch01..Ch06 compact zones
│   ├── prefabs/             # Player, enemies, bosses, interactables, VFX
│   └── ui/                  # HUD, SkillBar, Minimap, InventoryUI, Tooltip
├── scripts/
│   ├── core/                # GameManager, SaveSystem, ServiceLocator, ObjectPool
│   ├── combat/              # DamagePipeline, Hitbox, Stagger, TakedownSystem, StatusEffects
│   ├── character/           # PlayerController, InputAdapter, MultiClassManager, StatsComponent
│   ├── ai/                  # EnemyBrain, BossPhaseController, TelegraphSystem
│   ├── loot/                # LootGenerator, InventorySystem, GemSocketSystem, VendorSystem
│   └── world/               # ZoneTracker, SecretTrigger, PuzzleComponents, FastTravel
└── tests/
    ├── unit/                # Pure GDScript formula, loot, save, and multi-class tests (GUT)
    └── integration/         # Combat loop, scene load, and secret trigger tests
```

---

## 2. Core Runtime Systems & Responsibilities

| System | Responsibility | Key Invariant |
| --- | --- | --- |
| `InputAdapter` | Abstracts **Arcade**, **Dual-Stick**, and **Keyboard/Gamepad** into a unified `Move`, `Aim`, `Attack`, `Dodge`, `Skill[0..3]`, `Swap`, `Potion`, `Interact` frame struct. | Zero combat code reads raw touch/mouse APIs directly. |
| `StatsComponent` | Aggregates Base + Attribute + Gear + Gem + Passive Tree modifiers using deterministic **Flat → Additive% → Multiplicative%** order. | Recomputes only on dirty flag (equip/level/buff change). |
| `DamagePipeline` | Single pure function evaluating Hit → Crit → Type Multiplier (e.g., Ethereal vs Wraith) → Armor Mitigation → Shield/Drain → Hitstop/FloatingText. | Unit-testable without a scene. |
| `Stagger & Takedown` | Depletes enemy stagger gauge on heavy hits/counters; surfaces contextual takedown window when `stagger == 0 || (hpPct <= 0.2 && !isBoss)`. | Player gains i-frames for full takedown animation duration. |
| `MultiClassManager` | Manages unlocked trees, invested skill points, 4 active bar slots, and passive nodes across any unlocked archetype. | Supports full respec without data loss. |
| `EnemyPersistenceStore` | Serializes remaining enemy/boss HP per zone when player dies in *Forgiving* mode; clears on zone completion or *Oathbound* reset. | Never corrupts boss phase triggers on reload. |
| `SecretTracker` | Tracks boolean completion IDs per zone (`zoneId + secretId`), updates HUD counter `found/total`, and grants one-time rewards. | Idempotent: secrets never double-reward. |
| `LootGenerator` | Weighted roll from Chapter Drop Table → Rarity → Affix pool → Socket count → Unique/Set check. | Guaranteed upgrade floor on first boss clear. |
| `SaveSystem` | Versioned JSON save file (atomic write + `.bak` fallback) stored locally for 100% offline play. | Schema migration hook from `v1` onward. |

---

## 3. Data Schemas (JSON / ScriptableObject Contract)

### Skill Definition
```json
{
  "id": "vanguard_shield_bash",
  "treeId": "vanguard",
  "name": "Shield Bash",
  "type": "active",
  "damageType": "physical",
  "cooldownSec": 6.0,
  "resourceCost": 18,
  "powerRatio": 1.65,
  "staggerDamage": 45,
  "range": 3.2,
  "telegraphDurationSec": 0.15,
  "effects": ["stun_1.2s", "knockback_short"],
  "maxRank": 5
}
```

### Equipment Item Definition
```json
{
  "id": "wpn_ethereal_fang",
  "name": "Phantom Fang",
  "slot": "weapon",
  "subtype": "katana",
  "rarity": "epic",
  "damageType": "ethereal",
  "baseDamage": 48,
  "attackSpeed": 1.35,
  "innatePerks": [{ "stat": "life_drain_pct", "value": 6.0 }],
  "sockets": 2,
  "setId": null,
  "sellValueRatio": 1.0
}
```

### Zone & Secret Definition
```json
{
  "zoneId": "ch03_abbey_nave",
  "chapter": 3,
  "recommendedLevel": [11, 14],
  "bossId": "boss_brood_matriarch",
  "secrets": [
    { "id": "sec_weeping_statue", "puzzleType": "GazeFreezeEntity", "reward": "oath_shard_1" },
    { "id": "sec_altar_bookcase", "puzzleType": "SlidingWallTrigger", "reward": "chest_rare" }
  ]
}
```

---

## 4. Core Combat & Progression Formulas

### Damage Pipeline (Pure Function)
```text
rawDamage   = (weaponBase + skillFlat) * skillPowerRatio * (1 + primaryAttrBonus)
critMult    = isCrit ? (1.5 + bonusCritDmg) : 1.0
typeMult    = getTypeResistanceMultiplier(damageType, target.resistances)
              // e.g., Non-Ethereal vs Wraith = 0.20x; Ethereal vs Wraith = 1.25x
armorMit    = damageType == "psychic" ? 1.0 : 100.0 / (100.0 + max(0, target.armor))
finalDamage = max(1, round(rawDamage * critMult * typeMult * armorMit))
healOnHit   = finalDamage * (attacker.lifeDrainPct / 100.0)
```

### XP Curve (Levels 1–30, Act I–II Target)
```text
xpToNextLevel(L) = round(100 * (L ^ 1.75))
```
- L1 → L2: `100 XP`
- L10 → L11: `~5,623 XP`
- L20 → L21: `~18,928 XP`
- L29 → L30: `~36,243 XP`

### Potion Recharge Rule (Improved QoL)
- Base max charges: `3` (upgradable to `5` in Sanctuary).
- Passive recharge: `1 charge / 45s` out of paywalls.
- Active refill: `+0.10 charge` per normal kill, `+0.25 charge` per Takedown, `+1.0` on Shrine.

---

## 5. Performance Targets (Mobile Baseline)
- **Target Framerate:** Locked `60 FPS` mid-range Android (Snapdragon 7xx / Dimensity equivalent), `30 FPS` fallback option.
- **Memory Budget:** `< 800 MB` active RAM.
- **Draw Calls:** `< 120` batched draw calls per zone (URP SRP Batcher + static terrain baking).
- **Zero GC Spikes in Combat:** Pre-pool projectiles, floating damage text, loot orbs, and VFX particles at zone load.

---

## 6. Vertical Slice & Milestone Roadmap

| Milestone | Scope | Exit Criterion |
| --- | --- | --- |
| **M0 — Stack & Harness** | Commit engine choice (`AO-002`: Unity 6 LTS or Godot 4), wire `scripts/verify.ps1` to run EditMode/unit tests & lint. | Blank build launches; `verify.ps1` passes. |
| **M1 — Combat Sandbox** | 1 graybox arena, Isometric camera, Arcade + Dual-Stick controls, 1 Origin class, Dodge i-frames, Takedown, 2 enemy types (1 Wraith requiring Ethereal swap). | Combat feels snappy at 60 FPS; unit tests pass for `DamagePipeline`. |
| **M2 — Multi-Class & Loot** | 2+ Skill trees with cross-class equipping, LootGenerator, Gem sockets, 100% resale vendor, JSON save/load. | Build persists across restart; respec & gem extraction work cleanly. |
| **M3 — Chapter 1 Vertical Slice** | Sanctuary Hub + 3 compact zones + 2 secrets (`InteractablePull`, `SlidingWallTrigger`) + *Crypt Warden* boss + Enemy HP persistence on death. | Full 10–15 min playable loop matching *Shadowborn* feel. |
| **M4 — Full Content (Ch. 2–6)** | Remaining 6 archetypes, 5 chapters, remaining 3 puzzle modules, Set/Mythic items, audio/VFX polish, mobile QA pass. | All 6 chapters playable offline with zero critical bugs. |
