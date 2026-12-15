# Cecile_Games (WoW AddOn)
[![License: MIT](https://img.shields.io/badge/License-MIT-22D3EE.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)
[![Conduct](https://img.shields.io/badge/Conduct-Covenant%202.1-22D3EE.svg?style=for-the-badge)](https://www.contributor-covenant.org/version/2/1/code_of_conduct/)
[![Lua 5.1](https://img.shields.io/badge/Lua-5.1-22D3EE.svg?style=for-the-badge&logo=lua&logoColor=white)](https://www.lua.org)
[![World of Warcraft](https://img.shields.io/badge/WoW-Retail%20%7C%20Classic%20%7C%20Forever-22D3EE.svg?style=for-the-badge)](https://worldofwarcraft.blizzard.com)

> **Cecile_Games** is a World of Warcraft multi-game mini-game collection featuring 6 built-in games, interactive tutorials, shared XP progression, and flight-path auto-open.

## Features

- **Shared 3/4-Screen Addon Shell:** Unified header, sidebar controls, game picker cards, settings modal, and saved session persistence across reloads and logouts.
- **Interactive Tutorials:** Built-in step-by-step tutorials per game so players can learn mechanics right inside the addon.
- **Shared XP & Player Ranks:** Every mini-game awards XP toward shared player levels and titles (starting at *Novice Player*).
- **Flight-Path Auto-Open & Combat Safety:** Automatically opens while riding a flight path (optional in settings), hides cleanly on combat start (`PLAYER_REGEN_DISABLED`), and saves game state automatically.
- **Minimap & AddOn Compartment Integration:** Draggable minimap button (compatible with third-party minimap managers) plus native Retail AddOn Compartment support.
- **Multi-Client Support:** Compatible across Retail, Classic Era, and Forever interface versions (`src/Cecile_Games.toc`).

## Included Games

- **Runecraft:** Match-3 elemental rune puzzle with striped, wrapped, and prismatic core combos.
- **Tilecraft:** Sliding image puzzle (`3x3` to `6x6`) with solvable shuffling and an Azeroth art catalog.
- **Matchcraft:** 3D card-matching game (`3x4`, `4x4`, `4x5`) featuring Azeroth creature, mount, and boss decks.
- **Orbcraft:** Hex-grid elemental orb launcher with wall bank shots, cluster pops, and ceiling-anchor avalanches.
- **Forgecraft:** Relic-merging puzzle upgrading Azeroth items up the WoW rarity ladder from Rough Stone to Legendary Sulfuras and beyond.
- **Triadcraft:** Triple Triad card game inspired by Final Fantasy with 20 Azeroth cards (`1★–5★`), Plus/Same/Reverse/Fallen Ace rules, combo cascades, and 3 AI difficulties.

## In-Game Usage

- `/cg`, `/cgames`, or `/cecilegames` — Toggle the Cecile Games window
- `/cg list` (or `hub`, `games`) — Open the Game Picker
- `/cg <game>` — Jump straight into a game (e.g. `/cg runecraft`)
- `/cg tutorial` — Start the active game's interactive tutorial
- `/cg settings` — Open Cecile Games settings
- `/cg reset` — Reset all progress

---

## Development Tools

All developer tooling lives under `scripts/`. Run commands from the repository root in PowerShell.

| Script | Purpose | Underlying Runner |
| :--- | :--- | :--- |
| `scripts/setup_env.ps1` | Installs `lua51`, `stylua`, `luacheck`, and `lua-language-server` via Scoop | `scoop` |
| `scripts/verify.ps1` | Formats (`stylua`), enforces LF endings, lints (`luacheck`), checks LuaLS diagnostics, and runs unit tests | `stylua` + `luacheck` + `lua-language-server` + `lua51` |
| `scripts/test.ps1` | Runs the pure-Lua 5.1 unit test suite under `tests/` | `lua51` (`tests/run.lua`) |
| `scripts/install.ps1` | Mirrors `src/` into a WoW `Interface\AddOns\Cecile_Games` directory | `robocopy /MIR` |

### Environment Setup (`setup_env.ps1`)

Requires [Scoop](https://scoop.sh/). Installs `lua51` (exact Lua 5.1 runtime matching WoW), `stylua`, `luacheck`, and `lua-language-server`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup_env.ps1
```

### Formatting, Linting & Verification (`verify.ps1`)

```powershell
# Format, lint, static-check, and run unit tests for specific files or folders
powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 tests

# Check everything without modifying files
powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 -CheckOnly
```

Flags: `-CheckOnly` (verify formatting/LF without writing), `-SkipTests`, `-SkipLsp`.

### Unit Tests (`test.ps1`)

```powershell
# Run all unit tests
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1

# Run filtered test files matching a substring
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 util
```

### Install to World of Warcraft (`install.ps1`)

Edit files in `src/` only, then mirror `src/` into your WoW AddOns folder and `/reload` in game:

```powershell
# Preview changes without modifying the WoW folder
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -WhatIf

# Install to _forever_ (default)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1

# Install to _retail_ or all installed flavors
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Flavor _retail_
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Flavor all

# Install to a custom AddOns path
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Target "D:\Games\WoW\_retail_\Interface\AddOns\Cecile_Games"
```

## Project Structure

```text
.
├── .agents/        # AI agent guidelines
├── .vscode/        # Recommended extensions, Lua settings, spellcheck, tasks
├── docs/           # Coding standards and documentation
├── scripts/        # Setup, verification, test runner, and WoW install scripts
├── src/            # Addon source installed to Interface\AddOns\Cecile_Games
│   ├── Core/       # Shared shell, UI, pooling, registry, progression, events
│   ├── Games/      # Individual mini-games (Runecraft, Tilecraft, Matchcraft, Orbcraft, Forgecraft, Triadcraft)
│   ├── media/      # Shared addon textures
│   └── Cecile_Games.toc   # WoW addon manifest and load order
└── tests/          # Pure Lua 5.1 unit tests and mock harness
```

## Coding Standards

This project follows the WoW & Lua 5.1 coding standards and philosophy in [docs/coding-standards.md](docs/coding-standards.md).

## License

The source code is licensed under the [MIT License](LICENSE). Community participation is governed by the [Code of Conduct](CODE_OF_CONDUCT.md).
