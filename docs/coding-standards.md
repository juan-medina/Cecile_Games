# WoW & Lua 5.1 Coding Standards & Philosophy

Welcome to the project! This document outlines the coding conventions and philosophy we follow for the **Cecile_Games** World of Warcraft addon. Please review these guidelines before contributing to ensure consistency, runtime safety, and maintainability across the codebase.

## 1. Guiding Philosophy

- **Understand code before you change it.** Read the surrounding file and its `src/Cecile_Games.toc` load order before making modifications.
- **Keep it simple (YAGNI).** Add shared abstractions or helpers to `src/Core/` only when multiple games or shell modules share a concrete need. Start simple and extract when warranted.
- **Write meaningful comments.** Code should be self-documenting through clear naming. Use comments to explain the *why*—such as WoW client quirks, combat lockdown constraints, math invariants, or non-obvious frame layering—rather than the *what*.
- **Keep changes focused.** Keep commits and pull requests focused on a single feature or bug fix. Avoid reformatting or refactoring unrelated files outside the scope of your task.
- **Respect established conventions.** Follow the existing patterns in `src/Core/` and `src/Games/` (such as `GameBase` inheritance, `ns` namespace wiring, and pure-Lua `Game.lua` separation).

## 2. Lua 5.1 & WoW Runtime Constraints

- **Target Lua 5.1 strictly.** World of Warcraft embeds a sandboxed Lua 5.1 runtime.
  - Never use Lua 5.2+ features (`goto`, `_ENV`, `table.unpack`, bit32) or Lua 5.3+ features (integer division `//`, native bitwise operators `&`, `|`, `~`, `<<`, `>>`).
  - Use `unpack` instead of `table.unpack`, and WoW's `bit` library (`bit.band`, `bit.bor`, `bit.lshift`, etc.) when bitwise math is required.
- **Never pollute `_G`.** Every addon file receives its shared addon table via `local ADDON, ns = ...` (or `local _, ns = ...`). Attach internal modules to `ns` rather than creating globals.
- **Document interfaces with LuaCATS annotations.** Use LuaLS (`sumneko.lua`) annotations (`---@class`, `---@field`, `---@param`, `---@return`, `---@type`) on public APIs, `GameBase` contracts, and complex state tables so static analysis catches mismatches early.
- **Treat linter and static-analysis diagnostics as errors.** Ensure `luacheck` and LuaLS report zero errors on your modified files before finishing.

## 3. Formatting & Linting

- **Indentation:** Use **4 spaces** (enforced by `.editorconfig` and `stylua.toml`). Never mix tabs and spaces.
- **Line endings:** Use **LF** (`\n`).
- **Quotation marks:** Use double quotes `""` by default (`quote_style = "AutoPreferDouble"`).
- **Parentheses on calls:** Always include parentheses on function calls (`call_parentheses = "Always"`).
- **Line length: 150 characters max.** Enforced by `stylua.toml` and `.luacheckrc`. If a line exceeds 150 characters, extract a named local variable or split into clean statements instead of awkward hand-wrapping.
- **Canonical file declaration order:**
  1. SPDX license headers (`-- SPDX-FileCopyrightText: ...`, `-- SPDX-License-Identifier: MIT`) and module header comment (`-- ModuleName: concise purpose.`)
  2. Namespace unpacking (`local ADDON, ns = ...`)
  3. Module imports & cached upvalues (`local UI = ns.UI`, `local floor = math.floor`)
  4. Module constants & lookup tables (`local MIN_COLORS = 4`, `local ORTHO_DIRS = { ... }`)
  5. Module / class table and metatable (`local Game = {}; Game.__index = Game`)
  6. Private local helpers (`local function Key(r, c)`)
  7. Public functions & methods (`function Game.New()`, `function Game:InBounds(r, c)`)
  8. WoW event registration, slash commands, or `Registry:RegisterGame(...)` call
- **Lint, format & test (The Boy Scout Rule):** Before finishing your work, run:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 <file>...
  ```
  This runs `stylua`, enforces LF line endings, runs `luacheck`, checks LuaLS diagnostics, and executes the Lua 5.1 unit test suite.

## 4. Naming (Idiomatic WoW & Lua)

- **Files, modules & classes:** `PascalCase` (`Core/GameBase.lua`, `Games/Runecraft/Board.lua`, `Util`, `Game`, `Board`).
- **Functions & methods:** `PascalCase` (`Util.Clamp`, `Game.New`, `Game:InBounds`, `local function Place`), matching Blizzard FrameXML and existing addon conventions.
- **Local variables, parameters & table fields:** `camelCase` (`nextPieceId`, `movesMade`, `savedGame`, `tutorialStep`).
- **Constants & enum tables:** `UPPER_SNAKE_CASE` (`MIN_COLORS`, `GRID_SIZE`, `STATE`, `ORTHO_DIRS`, `PLAYER_RANKS`).
- **Unused parameters:** Prefix with `_` (`_`, `_event`, `_step`).
- **Necessary WoW globals:** Strictly prefix every unavoidable global (SavedVariables, slash command globals, AddOn Compartment callbacks, named frames) with `CecileGames` (`CecileGamesDB`, `SLASH_CECILEGAMES1`, `CecileGames_OnAddonCompartmentClick`, `CecileGamesMinimapButton`).

## 5. Architecture & Separation of Concerns

- **Strict pure-Lua vs WoW-UI split:**
  - `src/Core/Util.lua`, `src/Core/Pool.lua`, `src/Core/Registry.lua`, `src/Core/Animator.lua`, and every `src/Games/<Name>/Game.lua` must remain **100% pure Lua 5.1** with zero WoW FrameXML/API calls (`CreateFrame`, `C_Timer`, `UIParent`, `wipe`, etc.) so they execute headlessly in unit tests.
  - All WoW UI frames, textures, animations, sound, and input handling live in `Board.lua`, `Tutorials.lua`, `<Name>.lua`, `Tilecraft/ArtCatalog.lua`, `Matchcraft/Creatures.lua`, `Core/UI.lua`, `Core/FX.lua`, `Core/Sidebar.lua`, `Core/GameBase.lua`, `Core/Minimap.lua`, `Core/Shell.lua`, `Core/Progression.lua`, `Core/Picker.lua`, `Core/Modals.lua`, `Core/Lifecycle.lua`, and `Core/Events.lua`.
- **Game registration & `GameBase` contract:** Games register via `ns.Registry:RegisterGame(gameDef)` and inherit shared lifecycle defaults via `ns.GameBase.Apply(gameDef)`.
- **Dependency injection for determinism:** Pure game engines accept an optional `randomFn` (defaulting to `math.random`) so unit tests can inject deterministic seeded RNGs.
- **Strict TOC load order:** `src/Cecile_Games.toc` defines file load order. Core utilities load before `Shell`/`GameBase`, which load before individual games. Keep dependencies strictly acyclic.

## 6. Performance & Memory in WoW

- **Zero per-frame allocations in `OnUpdate`:** Never allocate tables, strings, or closures inside `OnUpdate` or animation loops. Lua 5.1 garbage collection pauses cause visible frame hitches in WoW.
- **Pool frames and textures:** WoW `Frame` and `Texture` objects are never garbage collected once created. Reuse them via `ns.CreatePool(createFn, resetFn)`.
- **Cache hot lookups as local upvalues:** Cache frequently accessed stdlib functions (`math.floor`, `math.max`), `ns.*` modules, and `UI.COLORS` references as file-scope locals.
- **Append with `#list + 1`:** Prefer `list[#list + 1] = item` over `table.insert(list, item)` in tight loops.

## 7. Addon & Folder Structure

- `src/` mirrors `Interface\AddOns\Cecile_Games\` directly and is installed verbatim via `scripts/install.ps1`:
  - `src/Cecile_Games.toc`: Addon manifest and explicit Lua load order.
  - `src/Core/`: Shared shell, UI helpers, animator, pooling, registry, progression, minimap, modals, and events.
  - `src/Games/<Name>/`: Self-contained mini-game modules (`Game.lua`, `Tutorials.lua`, `Board.lua`, `<Name>.lua`, optional data catalogs such as `ArtCatalog.lua` / `Creatures.lua`, and optional `media/`).
  - `src/media/`: Shared addon textures (`.tga`).
- `tests/` mirrors `src/`:
  - `tests/lib/harness.lua`: Pure Lua 5.1 BDD test runner and `WowMock` helpers.
  - `tests/core/`: Unit tests for `src/Core/` pure-Lua modules.
  - `tests/games/`: Unit tests for `src/Games/*/Game.lua` engines.
- `scripts/`: Developer setup, verification, test runner, and WoW install scripts.

## 8. Error Handling, Combat Lockdown & Client Compatibility

- **Developer/contract errors: fail fast.** Invalid registration calls or broken internal invariants should raise `error(...)` immediately rather than silently falling back.
- **External / `SavedVariables` boundaries: sanitize and clamp.** Saved data (`CecileGamesDB`) can come from older addon versions or edited files. Always validate and clamp persisted numbers and enums with `Util.ClampInt` and `Util.ClampEnum` on load.
- **Respect Combat Lockdown:** Never show, hide, resize, or re-anchor protected UI elements during combat. Guard user actions with `InCombatLockdown()` / `Addon:GuardCombat()` and cleanly hide on `PLAYER_REGEN_DISABLED`.
- **Multi-client compatibility:** Support both modern Retail and Classic/Forever clients (`Cecile_Games.toc` multi-interface list) through explicit feature detection (e.g., `Settings and Settings.RegisterCanvasLayoutCategory` with `InterfaceOptions_AddCategory` fallback, `C_Item and C_Item.GetItemIconByID` with `GetItemIcon` fallback inside `UI.GetItemIconSafe`).

## 9. Unit Testing

- Every pure-Lua module under `src/Core/` and `src/Games/*/Game.lua` should have unit tests under `tests/`.
- Load real unmodified addon source files via `WowMock.LoadAddonFile("Games/Runecraft/Game.lua", ns)` and drive randomness with `WowMock.SeededRng(seed)`.
- Run tests standalone with:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1
  ```

## 10. Git Commits

- **Single line, lowercase start:** Commit messages must be 1 line (max 150 characters), start with a lowercase letter, and avoid Conventional Commits prefixes (`feat:`, `fix:`, `chore:`, etc.).
- **Reference active issues:** When working on a GitHub issue, append the issue number at the end with a single hash (e.g., `add runecraft cascade unit tests #4`).
