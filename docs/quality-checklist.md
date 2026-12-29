# Shadowborn-Inspired ARPG Quality & Production Checklist

> **Purpose:** Exhaustive end-to-end checklist for building a dark-fantasy isometric ARPG like *Shadowborn* (`com.onemb.shadowborn`) that players genuinely enjoy and recommend. Grounded in *Shadowborn*'s verified strengths, real player/reviewer critiques, and findings from [shadowborn-reverse-engineering.md](shadowborn-reverse-engineering.md) and [playtest-report.md](playtest-report.md).
>
> Treat every `- [ ]` as a real gate rather than a suggestion.

---

## 1. Vision, Tone & Market Fit ("Why Would Someone Care?")
- [ ] Write a 1-sentence hook explaining how the game differs from generic Diablo clones (e.g., *bite-sized 3–4 min zones, true multi-classing, secret-hunting puzzles, offline-first, zero pay-to-win*).
- [ ] Lock the emotional tone — *Shadowborn*'s charm comes from **dark fantasy + whimsy** (haunted crypts alongside quirky wells, riddles, and memorable NPCs), not pure grimdark monotony.
- [ ] Choose a clear business model upfront: **paid once**, **free demo + one-time unlock**, or **purely cosmetic/supporter packs** — never hide progress behind paywalls.
- [ ] Support **true offline single-player** with zero login walls, zero forced ads, and instant launch into gameplay.
- [ ] Scope **v1.0 to tight, handcrafted hours** (e.g., 5–8 great hours beats 25 hours of copy-pasted corridors).

---

## 2. Player-Respect & Anti-Frustration Rules (Fix Shadowborn's Worst Reviews)
Players forgive rough indie graphics; they do not forgive friction that feels like a cash grab or wastes their time.
- [ ] **Fair healing loop:** Potions refill via kills, combat orbs, shrines, or short out-of-combat timers — *never* real-time wait gates or premium currency.
- [ ] **No gem-walled respecs:** Allow free or affordable gold respecs so players actually enjoy experimenting with builds.
- [ ] **Generous starting inventory + gold-unlockable stash:** Never choke bag space to push IAPs; include bulk sell/salvage for junk.
- [ ] **Full-value vendor resale (100%):** Let players buy, test, and swap weapons freely without punishment.
- [ ] **Smart class/build loot weighting:** If someone plays a Mage/Caster, don't starve them of staves/robes or force heavy armor drops (a major real complaint in *Shadowborn* App Store reviews).
- [ ] **Indestructible, non-consumable quest items:** Make puzzle/key items impossible to drop, sell, delete, or lose inside half-finished interactions (like *Shadowborn*'s infamous *two-eye statue* softlock).
- [ ] **Difficulty respect toggle:**
  - *Forgiving (Default):* Partial/full enemy HP persistence across deaths so players can chip past walls without misery.
  - *Purist / Hardcore (Optional):* Full reset on death for veteran ARPG players seeking extra challenge/prestige.
- [ ] **No mandatory "only viable stat":** Avoid balance traps where *only* socketed weapons or life-leech rolls can clear late content.

---

## 3. Controls, Aiming & Combat Feel ("The First 30 Seconds Test")
- [ ] **Multiple control schemes** that all feel native:
  - *Mobile Arcade Mode:* Left floating stick + right Attack/Dodge/Skills with smart auto-target cone.
  - *Mobile Dual-Stick Mode:* Manual aim/fire for bows, spells, and precision kiting.
  - *PC / Controller:* WASD/Left Stick, Mouse/Right Stick aiming, crisp keybinds & button glyphs.
- [ ] **Soft lock-on / aim-assist for ranged & spell builds** so casters don't whiff shots in hectic fights.
- [ ] **Input buffering & animation canceling:** Pressing Dodge or Attack ~100–150ms early still executes cleanly when the current action finishes.
- [ ] **Responsive Dodge/Roll with true i-frames**, cooldown indicator, and **collision-safe movement** (never clip through locked gates, walls, or out of bounds).
- [ ] **Directional melee arcs** (generous ~150–170° forward cone) so facing and positioning actually matter instead of blind 360° hits.
- [ ] **Tactile game feel ("juice"):** 3-hit combo rhythm, hold-to-charge heavy/spin move, subtle hitstop on heavy/crit hits, directional knockback, micro screen shake (with a toggle), flash frames, and corpse collapse.
- [ ] **Fair, readable enemy telegraphs:**
  - Ground decals match the *exact* hitbox size and timing (never oversized opaque circles blocking vision).
  - Ranged enemies telegraph with thin aiming lines/muzzle glows; AoE slams use soft rims.
  - **Zero unavoidable damage** — every big hit must be dodgeable, interruptible, or out-rangeable on reaction.
- [ ] **Contextual Dynamic Takedowns:** Stagger/low-HP enemies flash a clear prompt; executing them triggers a short invulnerable finisher + reward (AoE pulse, bonus potion charge).
- [ ] **Instant Weapon Set A/B Swap:** One button flips loadouts mid-fight for **situational damage counters** (e.g., Physical vs. Ethereal against spectral Wraiths), backed by visible enemy resistance badges.
- [ ] **Live Training Dummy** in the hub showing real-time hit/DPS feedback for basic swings, charged attacks, and skills.

---

## 4. Character Progression, Multi-Classing & Build Craft
- [ ] **Distinct starting archetypes** (start small and crisp — e.g., 3 core starters first, expandable to 6–8 trees) with clearly different silhouettes, starting kits, and movement feel.
- [ ] **True cross-class / multi-class unlocking:** Let players blend active skills and passive nodes from *any* unlocked tree onto a shared bar (e.g., 4 active slots + passive slots).
- [ ] **Playstyle-changing upgrades, not "stat soup":**
  - Good: *dodge leaves a frost clone*, *crits chain lightning*, *kills raise a skeleton thrall*, *post-dash strikes stagger*.
  - Bad: *+3% fire damage*, *+2% armor rating*.
- [ ] **One-click skill-bar assignment UI** inside the Skills menu so players never wonder how to equip what they unlocked.
- [ ] **Readable core stats** (keep to ~4 clear primary stats: Might, Agility, Focus, Vitality) with transparent tooltip math showing what each point actually changes.
- [ ] **Deterministic damage pipeline:** Single documented formula (`Base → Flat → Additive % → Multiplicative % → Resistance/Mitigation → Crit/Caps`) shared across player, companions, summons, and enemies.
- [ ] **Viable archetype parity:** Verify Melee, Ranged/Rogue, Caster, and Summoner can *each* comfortably beat Chapter 1 and the final boss without cheesing.

---

## 5. Loot, Gear, Economy & Crafting
- [ ] **Clearly differentiated rarity tiers** (Common → Uncommon → Rare → Epic → Set/Relic → Mythic) with distinct ground light beams, drop SFX, and colorblind-friendly icons/labels.
- [ ] **Build-defining affixes & item sets** on Epic+ gear (procs, movement effects, elemental conversions, summon buffs, life-drain alternatives).
- [ ] **Gem socket system** with **free extraction** so players slot gems immediately instead of hoarding them out of fear.
- [ ] **Upgrade/Forge progression (`+1` to `+5`)** using gold/materials earned in regular play, preserving resale/experimentation value.
- [ ] **Smart auto-compare tooltips** (`▲` green / `▼` red deltas) plus a quick-equip button for newly looted upgrades.
- [ ] **Flavorful valuables / treasures:** If you include vendor trophies (e.g., golden idols), either give them a fast "Sell Junk" button or let them decorate the player's hub/memorial.
- [ ] **Balanced gold & XP curves:** Gear upgrades, potions, and vendor items feel exciting throughout the entire campaign — no dead currency late game.

---

## 6. World Structure, Level Design & Secrets
- [ ] **Compact 3–4 minute handcrafted zones** accessed from a central Hub + fast-travel World Map. Zero empty travel padding.
- [ ] **Distinct biome progression** (color palette, lighting, props, hazards, music shift per chapter — e.g., Village → Graveyard → Crypt → Mire/Abbey → Cove → Lab → Wastes).
- [ ] **Real spatial enclosure & landmarks:** Every room has perimeter walls/cliffs/water/parapets (no bare floating slabs in void), clear sightlines toward the goal, and **locked gates with solid flanking walls** (never bypassable).
- [ ] **Interconnected dungeon pacing:** Mix combat rooms, breather shrines, risk/reward detours, and **one-way loop-back shortcuts** back to entrances or bosses.
- [ ] **Explicit Zone Secret Counter (`Secrets: X / Y`)** visible in the HUD/map to trigger curiosity.
- [ ] **Varied, repeatable environmental mechanics/puzzles:**
  - Cracked walls / destructible cover revealing hidden alcoves
  - Explosive barrels/casks that hurt enemies *and* chain-detonate
  - Timed/pressure traps that damage **both** player and enemies (allows tactical kiting)
  - Brazier/lever seal doors & sliding bookcases
  - Distinct signature puzzles per chapter (Pull-weapon shrine, Hungry Well, Weeping/Gaze statues, Mirror beams, Safe-tile fire gauntlet, NPC riddles)
- [ ] **100% reward integrity:** Every unlocked room, secret, key, chest, brazier, mirror, and lever actually triggers, animates, plays SFX, pays out a meaningful reward, and **persists across reloads**.

---

## 7. Enemies, Bosses & Companions
- [ ] **Complementary enemy roles** per zone (minimum mix):
  - *Swarm / Fodder* (satisfies cleave/AoE power fantasy)
  - *Bruiser / Heavy* (tests dodging and stagger)
  - *Ranged / Artillery* (pressures movement and targeting)
  - *Resistant / Specialist* (e.g., spectral Wraiths nudging weapon swaps)
  - *Mini-bosses / Elites* with distinct crown rings, affixes, and guaranteed loot
- [ ] **Unique boss silhouettes, rigs, arenas & music** for every chapter — never reuse the exact same boss model across multiple chapters.
- [ ] **Multi-phase boss choreography:** Phase transitions introduce a visible new pattern (arena hazard, add spawn using the *correct zone ID*, speed/element shift) rather than just inflating HP.
- [ ] **Companions / Mercenaries / Summons** (if included) actually help without cluttering combat visibility: responsive follow/leash teleport, clear target selection, distinct allied indicator on the minimap, and non-annoying short combat barks.

---

## 8. Narrative, Dialogue & World Charm
- [ ] **Keep dialogue tight, punchy, and human:** 1–3 snappy sentences per beat. Skip lore dumps and cheesy melodrama — let tone and wit carry the scene.
- [ ] **Reactive NPCs** who remember what happened (death count, who killed you, current chapter, secrets found, class choice, retired heroes).
- [ ] **Environmental storytelling:** Burned camps, caged allies, memorial graves, shattered monuments, and prop clusters that visually evolve as you progress.
- [ ] **Optional Codex / Lore Notes** kept short and skimmable, with **zone hints for undiscovered entries** so completionists know where to look.
- [ ] **Clear main hook + memorable twist + satisfying ending** (ideally a meaningful final choice or dual ending).

---

## 9. UI, HUD, Readability & Accessibility
- [ ] **Clean combat viewport:** Center 65–70% of the screen completely unobstructed.
- [ ] **Dark translucent backing panels** behind all overlay text (quest tracker, modals, tooltips) so bright stone/FX never break legibility.
- [ ] **Context-aware Quest Tracker** that updates accurately for every chapter/zone — never stuck on Chapter 1 text.
- [ ] **Modals pause the game world** (`tree.paused = true`) so players never die while reading inventory, skills, codex, or map.
- [ ] **True Minimap & World Map:**
  - Minimap shows real room footprints (plus fog-of-war exploration), player/companion/exit/chest/shrine icons, and zone secret count.
  - World Map gates unvisited zones (or warns clearly), shows **recommended levels**, boss defeated checkmarks, and secret completion stars.
- [ ] **Skill Bar clarity:** Distinct icons (not raw letters/numbers alone), crisp radial cooldown sweeps, active resource cost cues, and a subtle combo counter that resets cleanly on teleport/safe zones.
- [ ] **Accessibility & Settings:** Separate Music/SFX/Ambient sliders, Screen Shake toggle, Control Layout toggle, Colorblind-friendly rarity/damage indicators (icon + label + color), legible font scaling on phones, and Wall-Occlusion fading whenever the player walks behind tall north walls.

---

## 10. Art Direction, Lighting, Audio & Performance
- [ ] **Readable stylized art over raw realism:** High figure-ground contrast — hero/enemies/projectiles/telegraphs *always* pop instantly against floor textures.
- [ ] **Controlled bloom & lighting:** Torch/candle glow enhances mood without washing out silhouettes or UI text.
- [ ] **Inactive zone culling / distance fog:** Never render adjacent zones floating in the background sky.
- [ ] **Cohesive audio bed** (often half of "feels expensive"):
  - Distinct ambient loop per biome (village hearth, graveyard wind, dripping crypt, marsh)
  - Layered combat SFX (whoosh swing variations, light/heavy/crit/resisted impacts, takedown punch, dodge rustle, loot chime scaled by rarity, secret fanfare)
  - Short NPC voice blips + distinct explore vs. boss music transitions
- [ ] **Solid performance budgets:** Locked 60 FPS on target mid-range devices (mobile thermal check over 20+ minutes), pre-warmed shaders/materials to eliminate first-hit stutters, clean mobile renderer fallback (e.g., disable heavy SSAO/post-FX when needed).

---

## 11. Engineering, Saves & Softlock Prevention
- [ ] **Data-driven content definitions** (items, affixes, skills, enemies, loot tables, quests, dialogue) separated from gameplay logic.
- [ ] **Versioned, atomic offline save system** with `.bak` backup fallback, schema migration hook, and autosave on zone transitions/loot/quests.
- [ ] **Clean `Title Screen` lifecycle:** Separate visual class preview from `New Game` commit, and always show `Continue` when a save exists (never accidentally overwrite progress).
- [ ] **Strict error hygiene:** Zero runtime script errors, zero unescaped format strings, zero leaked instances/orphaned nodes on exit.
- [ ] **Two-layer automated verification:**
  1. Unit tests for damage math, affixes, quest transitions, loot weighting, multi-class respec, save round-trip, and NG+/heirloom scaling.
  2. Live automated playtest bot covering fresh Lv.1 playthrough, every `[E]` interactable, locked-gate collision checks, death persistence, and FPS telemetry.

---

## 12. Blind Playtesting & Balance ("Does Anyone Actually Enjoy It?")
- [ ] Run **silent playtests with 5+ strangers** who aren't your friends — watch without explaining *anything*.
  - [ ] Do they understand Move / Attack / Dodge / Swap / Interact in the **first 60 seconds** without a tutorial wall?
  - [ ] Do they smile or lean in during the **first 3–5 minutes** (first combat + first secret + first loot upgrade)?
  - [ ] Where do they get lost, miss a button, skip dialogue, or die feeling cheated?
- [ ] Check **build & economy telemetry:** Average boss TTK (aim ~60–120s for chapter bosses, exciting without sponge boredom), potion usage rate, weapon-swap clarity against Wraiths, and drop distribution across all classes.
- [ ] **Cut ruthlessly:** Remove any zone, puzzle, stat, or cutscene that testers find tedious or confusing.

---

## 13. Replayability & Endgame Loop
- [ ] **Heirloom / Legacy Retirement system** (a standout *Shadowborn* hook): Retire a finished hero to pass a named heirloom item + visual memorial into a fresh run.
- [ ] **New Game+ / Ascended Tiers** that *actually* scale enemy HP, damage, AI density, and Mythic drop chances — verify the math works end-to-end.
- [ ] **Completionist goals:** Achievements, secret-hunt stars (`X/Y` across every zone), alternate endings, and full Codex completion.

---

## 14. Packaging, Store Presence & Launch
- [ ] Clean signed builds tested on **real target hardware** (low/mid-range Android phone if mobile, clean PC machine without dev tools if desktop).
- [ ] **15–30 second gameplay trailer & screenshots** showing *action first*: crisp combo → dodge → takedown → secret wall shatter → multi-class skill swap → towering boss.
- [ ] **Honest store listing:** Highlight *"Offline • No Forced Ads • Fair Progression • Bite-Sized 3–4 Min Runs • True Multi-Classing"*.
- [ ] Simple in-game **version number + bug-report / export-log button** so early players can send reproducible issues fast.
- [ ] Post-launch rhythm ready: fast hotfix window for softlocks/crashes in Week 1, then community-driven balance + polish patches.

---

## Ashen-Oath Snapshot (as of 2026-12-29)
Cross-referenced against [../.agent/progress.md](../.agent/progress.md) and [playtest-report.md](playtest-report.md):
- **Already strong / verified:** Core combat loop, 8 multi-class archetypes, 100% resale, Forgiving HP persistence, Ethereal weapon contrast, 5-chapter campaign + unique boss rigs, interactive props/puzzles, reactive NPCs, and automated unit + live playtest checks (`63/63` tests, `Bugs found: 0`).
- **Remaining priority gaps:**
  1. **Real human blind playtests** (bots verify mechanics, not pacing, humor, or "fun").
  2. **Mobile feel & polish follow-ups** noted in [playtest-report.md](playtest-report.md): virtual twin-stick joystick, `mobile` renderer profile + Android `.apk` device test, radial cooldown sweeps, wall-occlusion fade, minimap fog-of-war, NPC voice blips, and cleaning up the `41 ObjectDB instances` exit leak.
  3. **Targeted balance audits:** Class-weighted loot drops (no mage starvation), soft lock-on for ranged/spell aiming, and clean commit/push of the latest fixes.
