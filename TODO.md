# New Games TODO

Planned additions to expand the collection from 6 to 10 flight-path friendly, high-addiction `<Theme>craft` mini-games (ordered from fastest/lowest-asset to deepest).

## 1. Sapcraft — *Goblin Sapper Minesweeper*
- **Summary:** `9x9` / `12x12` / `16x16` Minesweeper with guaranteed safe first click, click-number chording, right-click flagging, optional 1-use Goblin Gadget (Scanner/Defuse), and auto-paused timer on hide/combat.
- **Assets:** 100% WoW icons (Goblin Land Mine, Engineering flag, Pickaxe, stone/crater visuals) + WoW sound kits.
- **Tasks:**
  - [x] Pure-Lua engine (`src/Games/Sapcraft/Game.lua`) + unit tests
  - [x] EN/ES `Locale.lua` + `Tutorials.lua`
  - [x] WoW `Board.lua` + `Sapcraft.lua` + `src/Cecile_Games.toc` registration
  - [x] Verify with `scripts/verify.ps1` and test in-game

## 2. Glyphcraft — *Azeroth Nonograms / Picross*
- **Summary:** `5x5` / `10x10` / `15x15` logic clue grids revealing pixel-art WoW icons (Hearthstone, Murloc, Frostmourne, faction crests), left-click fill, right-click mark, instant auto-save mid-puzzle.
- **Assets:** Pure colored UI tiles + curated pure-Lua puzzle pack (zero custom `.tga` textures required beyond optional icon).
- **Tasks:**
  - [x] Pure-Lua engine + puzzle pack (`src/Games/Glyphcraft/Game.lua`, `Puzzles.lua`) + unit tests
  - [x] EN/ES `Locale.lua` + `Tutorials.lua`
  - [x] WoW `Board.lua` + `Glyphcraft.lua` + `src/Cecile_Games.toc` registration
  - [x] Verify with `scripts/verify.ps1` and test in-game

## 3. Peakcraft — *TriPeaks Solitaire*
- **Summary:** Clear three Azeroth card peaks by chaining cards ±1 rank with escalating streak multipliers, Hearthstone wild cards, and fast 1–2 min deals tailored to the 3/4-screen stage.
- **Assets:** Custom `.tga` card faces/backs (or WoW suit/faction icons + stylized card frames).
- **Tasks:**
  - [x] Card/peak assets (`src/Games/Peakcraft/media/`)
  - [x] Pure-Lua engine (`src/Games/Peakcraft/Game.lua`) + unit tests
  - [x] EN/ES `Locale.lua` + `Tutorials.lua`
  - [x] WoW `Board.lua` + `Peakcraft.lua` + `src/Cecile_Games.toc` registration
  - [x] Verify with `scripts/verify.ps1` and test in-game

## 4. Rollcraft — *Tavern Dice Roguelike (Yahtzee × Balatro-lite)*
- **Summary:** Roll 5–6 runed dice (3 rolls per turn) to score poker/Yahtzee hands across 8–10 rounds; pick 1 of 3 WoW Relic passives between rounds to stack score multipliers; saves cleanly mid-roll.
- **Assets:** Small custom `.tga` set (6–8 runed dice faces + game icon) + WoW spell/trinket icons for Relics + WoW dice/coin sounds.
- **Tasks:**
  - [x] Dice face `.tga` assets (`src/Games/Rollcraft/media/`)
  - [x] Pure-Lua engine + Relic catalog (`src/Games/Rollcraft/Game.lua`) + unit tests
  - [x] EN/ES `Locale.lua` + `Tutorials.lua`
  - [x] WoW `Board.lua` + `Rollcraft.lua` + `src/Cecile_Games.toc` registration
  - [x] Verify with `scripts/verify.ps1` and test in-game
