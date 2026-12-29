# Shadowborn Reverse-Engineering Dossier

> **Reference Title:** *Shadowborn*
> **Package ID:** `com.onemb.shadowborn`
> **Developer:** Viva Games Studios
> **Play Store URL:** https://play.google.com/store/apps/details?id=com.onemb.shadowborn&hl=en_IN
> **Target Platform:** Mobile (Android / iOS), landscape isometric Action RPG (ARPG)

Each claim below is tagged by evidence confidence:
- **`[VERIFIED]`** — Confirmed across public store metadata, community wiki, MiniReview, APK structural analysis, or player guides.
- **`[INFERRED]`** — Standard implementation pattern extrapolated from verified behaviors; validate by direct playtest when fine-tuning numbers.

---

## 1. High-Level Identity & Technical Footprint

| Attribute | Finding | Tag |
| --- | --- | --- |
| Genre | Arcade-style dark-fantasy isometric Action RPG / dungeon crawler | `[VERIFIED]` |
| Engine | **Unity** (evidenced by `UnityDataAssetPack` in split APK structure) | `[VERIFIED]` |
| Aesthetic | "Dark and whimsical" stylized 3D dark fantasy (high readability, smooth mobile performance) | `[VERIFIED]` |
| Session Model | Short, bite-sized mission/zone loops (~3–4 minutes per run), offline-friendly | `[VERIFIED]` |
| Monetization | Free-to-play, no mandatory ads, IAP bundles (e.g., Adventure Pack), paid inventory expansion, slow potion recharge / premium top-up | `[VERIFIED]` |
| Critical Reception | MiniReview: Gameplay **8/10**, Graphics **7/10**, Monetization **4/10** | `[VERIFIED]` |

---

## 2. Core Gameplay Loop

```text
[Hub / Fast-Travel Map]
        │
        ▼
[Compact Hand-Crafted Zone (3–4 min)]
  ├── Hack-and-slash wave/room clearing (dodge + active skills + takedowns)
  ├── Environmental puzzle / secret discovery (tracked by zone secret counter)
  ├── Loot drops (weapons, armor, gems, consumables)
  └── Zone / Chapter Boss encounter
        │
        ▼
[Return / Die / Retry]
  ├── Persistent enemy HP on player death (chip-away allowed)
  ├── Sell unwanted gear at full value (experimentation-friendly)
  └── Invest XP into Multi-Class Skill Trees & Gem-Socketed Gear
```

### What Makes It Distinct from Generic Mobile ARPGs
1. **Tight, non-labyrinthine maps** with fast-travel so sessions stay snappy (`[VERIFIED]`).
2. **Dense exploration & puzzles** with an explicit HUD/map **remaining-secrets counter** per zone (`[VERIFIED]`).
3. **Enemy HP persistence across deaths** — bosses/mobs do not fully reset health when the player dies, removing frustrating wipe walls (`[VERIFIED]`).
4. **Full-value gear resale** — players can freely experiment with builds and weapons without punitive vendor loss (`[VERIFIED]`).
5. **True Multi-Classing** — players blend skill trees across archetypes rather than staying locked into one starter class (`[VERIFIED]`).
6. **Situational weapon counters** — e.g., *Wraith* enemies resist normal hits and push players to quick-swap to **Ethereal** weapons (`[VERIFIED]`).

---

## 3. Controls & Combat Feel

| Feature | Observed Behavior | Tag |
| --- | --- | --- |
| Camera | Fixed-angle isometric 3D camera following the player | `[VERIFIED]` |
| Control Layouts | Switchable layouts in settings (e.g., **arcade** vs. **dual-stick**) | `[VERIFIED]` |
| Core Actions | Basic attack, directional **dodge/roll** (essential for telegraph evasion), active **skill bar**, contextual **dynamic takedowns** | `[VERIFIED]` |
| Quick Weapon Swap | Supported so players can switch between damage/element types (e.g., Physical vs. Ethereal) mid-quest | `[VERIFIED]` |
| Game Feel | Fast, responsive input, weighty hit animations, fluid framerate | `[VERIFIED]` |
| Healing in Combat | Potions recharge slowly (or use premium currency); food items **cannot** be used directly in combat | `[VERIFIED]` |
| Dodge i-frames & Hitstop | Short invulnerability window on dodge + brief hitstop/flash on heavy hits & takedowns | `[INFERRED]` |

---

## 4. Classes, Multi-Classing & Skill Trees

Observed archetypes (`[VERIFIED]`):

| Archetype | Fantasy & Role | Primary Combat Style |
| --- | --- | --- |
| **Warrior / Dark Knight** | High durability, forgiving starter | Heavy melee, longsword/shield or dual-wield |
| **Rogue** | High agility, crits, evasion | Fast melee (daggers) & ranged physical (bows) |
| **Sorcerer** | Elemental glass cannon | Ranged AoE spells, positioning-dependent |
| **Necromancer** | Dark summoner | Raise minions from fallen foes, life-drain |
| **Swashbuckler** | Finesse skirmisher | Agile melee positioning & opportunistic strikes |
| **Valkyrie** | Blitz bruiser | High-tempo charge/dive combat |
| **Swiftblade** | Speed melee specialist | Blistering attack speed & rapid dodges |
| **Shadow Mage** | Arcane shadow caster | Dark AoE & battlefield control |

> **Note:** Several newer/hybrid names (e.g., *Swiftblade*, *Shadow Mage*) appear alongside the 6 core listed classes in community guides and updates (`[VERIFIED]`).

- **Multi-Class System `[VERIFIED]`:** Skill trees are modular. Players invest points to unlock active abilities, passive stat boosts, and cross-class synergies (e.g., *Indomitable*-style defense paired with ranged bow or shadow magic).
- **Respec / Experimentation `[INFERRED]`:** Combined with full-value gear resale, low-friction experimentation is a core design pillar.

---

## 5. Loot, Gear, Damage Types & Economy

- **Weapon Categories `[VERIFIED]`:** Longswords, dual-wield setups, heavy two-handed weapons, katanas (e.g., life-drain property), bows, elemental staves/spellbooks, and **Ethereal** weapons (counter to Wraiths).
- **Higher-Tier Gear `[VERIFIED]`:** Named **item sets** and top-tier **Odyssey**-class weapons introduced in later chapters (e.g., Chapter 6).
- **Rarity Tiers `[VERIFIED]`:** Escalating quality tiers determining stat lines and innate perks (such as life-leech or elemental bonus damage).
- **Gem Sockets `[VERIFIED]`:** Weapons and armor can roll sockets; gems add specialized buffs, stat boosts, or elemental properties.
- **Damage Types `[VERIFIED]`:** Physical, Elemental (e.g., Fire), **Ethereal** (required vs. spectral foes), Life-Drain / Leech, and **Psychic** (added in Chapter 6: *The Wasteland*).
- **Economy Friction `[VERIFIED]`:** Tight base inventory/stash that requires significant premium currency to expand; gold/resale itself is generous (full resale value).

---

## 6. World, Campaign Structure & Secrets

- **Structure `[VERIFIED]`:** Divided into **Acts / Chapters** with per-chapter level scaling (e.g., Chapter 6 cap around level 30).
- **Known Biomes `[VERIFIED]`:** Haunted graveyards, pirate caves, abandoned churches, laboratory dungeons (*Baron's Laboratory*), and desert wastelands (*Chapter 6: The Wasteland*).
- **Known Boss Archetypes `[VERIFIED]`:** *Brood Mother* (swarm/poison), *Lich Lord* (undead/magic), *Baron* (dungeon scientist/alchemist), *Hydra*, *Gorgon*, and *Horror Tyrants*.
- **Environmental Puzzles & Secrets `[VERIFIED]`:**
  - Pull-type interactables (*Sword in the Stone*)
  - Hidden passage triggers (*sliding bookcases*)
  - Hazard traversal (*Path of Fire*)
  - Gaze/statue logic puzzles (*Weeping Angel*)
  - Mirror/reflection puzzles (*Looking Glass*)
  - UI displays **secrets found / total secrets** for every zone.

---

## 7. Reverse-Engineered Strengths vs. Flaws to Fix in Ashen-Oath

| Keep Exactly (Core Strengths) | Fix / Improve in Ashen-Oath |
| --- | --- |
| 3–4 min compact, fast-travelable zones | Generous starting inventory + gold-unlockable stash tabs |
| Weighty isometric combat, dodge & takedowns | Fair potion recharge via combat drops/kills (no pay-walling heals) |
| Modular multi-class skill trees | Clearer, concise writing & grounded dark-whimsical dialogue |
| Zone secret counters & interactive puzzles | Transparent enemy resistance badges (e.g., Ethereal icon) |
| Enemy HP persistence option on death | Optional "Hardcore/Purist Reset" toggle for ARPG veterans |
| Full-value vendor resale | Smart auto-compare tooltip & one-tap loadout swap |
| No forced interstitial ads | Cosmetic / supporter-pack monetization if commercialized |
