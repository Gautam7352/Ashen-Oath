# Ashen-Oath

Dark-and-whimsical isometric 3D Action RPG built with **Godot 4.8 (GDScript, Forward+ Vulkan)** and **CC0 KayKit 3D** assets.

Ashen-Oath uses **original IP, characters, bosses, story, and world lore** (*The Broken Sunbell*), while faithfully mirroring the **UI/UX structure, controls, theme tone, and combat feel** of *Shadowborn* (`com.onemb.shadowborn`).

## Features
- **3-Act, 5-Chapter Campaign** — Ashen Village hub, Old Graveyard, Abandoned Crypt, Warden's Sanctum, Sunken Mire, Ruined Cloister, Brood Bell Tower, Sunken Cove, Vaelor's Clockwork Lab, Shattered Wastes, and Hollow Choir Core (8–16 min multi-room zones with puzzles, shortcuts, secrets, and reactive NPC dialogue).
- **Multi-Classing (8 Skill Trees)** — Vanguard, Nightstalker, Voidweaver, Gravekeeper, Dawnbreaker, Duelist, Zephyrblade, and Pyromancer; cross-class active bar & free respec.
- **Shadowborn 3-Color Loot System** — Strictly **Blue (Magic)**, **Yellow-Gold (Unique)**, and **Green (Set)** items (zero grey Common), 10 equipment slots (Weapon Set A & B equippable from bag, Offhand, Helm, Chest, Gloves, Boots, Amulet, Ring 1 & 2), lockable items, 2-piece/4-piece set bonuses, comparison tooltips, gem picker, free gem extraction, 100% full-value resale, and `+1..+5` Blacksmith upgrades.
- **Cross-Platform Controls (Strict No Lock-On / No Gamepad):**
  - **PC:** `WASD`/Arrows move, `LMB`/`J` tap combo & hold (`0.42s`) charge spin cleave, `Space` dodge roll, `Tab` swap Weapon Set A/B, `Q` potion, `E` contextual interact/takedown, `1–4` active skills, `C`/`I`/`J`/`M` modals, `T` toggle Touch HUD, `Esc` Pause/Settings.
  - **Mobile Touch (`Arcade` & `Dual-Stick`):** Auto-shown on touch/mobile (toggleable on PC). Floating virtual joystick, soft ~30° directional cone (`Arcade`) or continuous ranged basic fire (`Dual-Stick`), radial hold-charge ring, and full right-thumb cluster.
- **Difficulty & Persistence:** **Easy (Story)**, **Medium (Standard)**, and **Hard (Oathsworn)** + independent **Oathbound** full-reset toggle, Forgiving boss HP persistence (Hard regens 10% on death), dual endings (*Reforge* NG+ Dawn Ascent / *Shatter* persistent Psychic bonus), and Heirloom Legacy retirement with Village Memorial Graves.
- **Configurable Pause & Settings Menu (`Esc` / Gear Icon):** Perspective ↔ Orthographic camera toggle, bounded Scroll/Pinch Zoom (or fixed), Wall/Pillar Occlusion (`Fade` / `Cutaway` / `Off`), Screen Shake, Audio sliders, Damage Numbers scale, Font scale, Fog quality, and FPS cap.

## Quick Verification
- **Windows (PowerShell):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/init.ps1
  powershell -ExecutionPolicy Bypass -File scripts/verify.ps1
  ```
- **Linux (bash):**
  ```bash
  bash scripts/init.sh
  bash scripts/verify.sh
  ```

## Credits & Licenses
- **3D Models:** CC0 1.0 Public Domain **KayKit** asset packs (`assets/models/kaykit/LICENSE_CC0.txt`).
- **Fonts:** SIL Open Font License 1.1 **Cinzel** (`assets/fonts/Cinzel_OFL.txt`) and **Lato** (`assets/fonts/Lato_OFL.txt`).
- **Icons & Shaders:** Original SVGs (`assets/ui/icons/`) and GDScript shaders (`assets/shaders/`).
- **Audio:** Procedurally synthesized via `scripts/tools/generate_audio.py`.
