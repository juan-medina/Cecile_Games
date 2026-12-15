# Agent guidelines for Cecile_Games (WoW AddOn)

## Start here

- **Coding standards & philosophy:** Read `docs/coding-standards.md` before writing or refactoring any Lua code. Formatting, naming, Lua 5.1 compatibility, performance, and error handling rules apply to all code in `src/` and `tests/`.
- **TOC load order:** Check `src/Cecile_Games.toc` before adding, renaming, or moving files under `src/`. Whenever you add, rename, or remove a `.lua` file in `src/`, update `src/Cecile_Games.toc` in strict dependency order.
- **Pure-Lua vs WoW-UI boundary:** Keep `src/Core/Locale.lua`, `src/Core/Util.lua`, `src/Core/Pool.lua`, `src/Core/Registry.lua`, all `src/Games/*/Locale.lua`, and all `src/Games/*/Game.lua` files 100% pure Lua 5.1 with zero WoW API calls (`CreateFrame`, `C_Timer`, `UIParent`, etc.) so they run headlessly under `lua51` unit tests.
- **Formatting, Linting & Unit Tests:** Always run the verification pipeline on modified Lua files using:
  `powershell -ExecutionPolicy Bypass -File .\scripts\verify.ps1 <file>...`
  (this runs `stylua`, enforces LF line endings, runs `luacheck`, runs `lua-language-server --check` if available, and runs `scripts/test.ps1`). Never chain other commands (such as `install.ps1`, `git` commands, or multi-step scripts) onto `verify.ps1` or `test.ps1`—always invoke them as separate standalone commands.
- **Install workflow:** Never edit the installed copy inside `C:\Program Files (x86)\World of Warcraft\...\Interface\AddOns\Cecile_Games` directly. Make all changes in `src/` in this repository, verify and test locally, and install via:
  `powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1`
  (supports `-Flavor _forever_|_retail_|_classic_era_|all`, `-Target <path>`, and `-WhatIf`), then run `/reload` in World of Warcraft.
- **Lua 5.1 & WoW runtime safety:** Never use Lua 5.2+ or 5.3+ syntax (`goto`, `table.unpack`, `//`, native bitwise operators). Guard UI state changes with `InCombatLockdown()` / `Addon:GuardCombat()` and avoid per-frame allocations inside `OnUpdate` handlers.
- **Scope & Restraint (Strict):** Never overextend the scope of what the user asks. Never implement, wire up, or 'tidy up' unasked systems (e.g., refactoring unrelated games, adding new mechanics, or modifying assets ahead of time). If you find unhandled stubs or related work, ask the user first instead of implementing them on your own.

## Localization & Translation

- **File structure & side-by-side format:** Shell strings live in `src/Core/Locale.lua` (`ns.L`); each game owns `src/Games/<Game>/Locale.lua` (`ns.<Game>.L`), loaded first in its block in `src/Cecile_Games.toc`. Keep entries side-by-side per key (`KEY = { enUS = "...", esES = "..." }`) with 100% key and `%d`/`%s` format-specifier parity (`tests/core/test_locale.lua`).
- **Spanish (Spain) for all `es*` clients:** Translate into natural **Spanish (Spain) (`esES`)**; `ns.Locale.IsSpanish()` serves `esES` to every Spanish client (`esES`, `esMX`, etc.). Duplicate `esES` metadata into both `-esES` and `-esMX` tags in `src/Cecile_Games.toc`.
- **Live switching & canonical keys:** Keep SavedVariables and logic keys canonical English (localize display labels only). Use `ns.Locale.OnChange` for pure-Lua tables, implement `<Game>:RefreshLocale()` for UI widgets, and use `ns.Locale.Upper()` for uppercase Spanish accented text.
- **Natural Spain Spanish (no literal translations):** Translate meaning rather than English words verbatim—avoid calques, LatAm phrasing, and gender clashes (e.g., `Destapa cartas` not `Voltea cartas`, `Ver tutorial` not `Jugar tutorial`, `Al azar` not `Aleatoria`, `Vistazo` not `Espiar`, `al empezar el vuelo` not `al montar`, `Movimientos` / `MOVS.` / `¡No quedan movimientos!` not `Jugadas` / `¡Sin jugadas!`, `capturan sus cartas` not `voltean al rival`, `míticas`/`emblemáticas` instead of `icónicas`, and `Todas (%d)` instead of `Arte: Todas (%d)`).
- **Concise, player-facing copy (EN & ES):** Drop `"interactive"` / `"interactivo"` (a tutorial is just a tutorial), strip dev jargon (`"game state"` → `"game"` / `"partida"`), omit redundant `"Games"` / `"mini-games"` self-references inside the addon, and keep button, sidebar, and XP-bar labels short and punchy.
- **WoW-consistent & clear terminology:** Use official WoW `esES` names for zones, creatures, items, and systems (`rutas de vuelo`, `Abisario`, `Kóbold`, `Múrloc`, etc.). Avoid PvP-implied terms for solo progression ranks (`Adepto`, not `Retador`) and avoid WoW spell names whose class or element baggage clashes with multi-element mechanics (`Blast` / `explosiva` instead of `Nova`, `Surge` / `descarga` instead of `oleada`).

## GitHub Issues

When instructed to review, edit, or modify GitHub issues (e.g., reviewing a specific issue number), use the GitHub CLI tool (`gh`) directly instead of manually querying the GitHub API or scraping web pages (e.g., `gh issue view <number>`, `gh issue edit <number>`, `gh issue comment <number>`).

- **Parent Release Issues:** Group releases under parent tracking issues titled `Release vX.Y.Z: <Summary>` and tagged with the `release` label (`gh issue list --label release`).
- **Ordered Sub-Issues:** List each release's issues as an ordered checklist (`1. - [ ] #<number>`) under `## Implementation Order` in the parent issue, and link them as native GitHub Sub-issues in that exact execution order (`gh api repos/:owner/:repo/issues/<parent_number>/sub_issues -X POST -F sub_issue_id=<issue_database_id>`).
- **Priority & Execution Order:** Work release-by-release (lowest open `Release vX.Y.Z` parent first) and top-to-bottom through its sub-issues (`gh api repos/:owner/:repo/issues/<parent_number>/sub_issues`). When adding new issues to the roadmap, attach them to the appropriate `Release vX.Y.Z` parent issue in implementation order.
- **Closing Completed Issues:** When updating an issue and all of its tasks/checklist items are now checked off (`[x]`), close the issue as completed (`gh issue close <number> --reason completed`) and check it off (`- [x] #<number>`) in its parent `Release vX.Y.Z` tracking issue—never leave an issue open with every task marked done.

## Git Commit Rules

When generating git commit messages, strictly follow these constraints:
- Must be exactly 1 line (no multi-line body or bullet points).
- Must start with a lowercase letter.
- Maximum length is 150 characters.
- Do NOT use Conventional Commits prefixes (e.g., do not use `feat:`, `fix:`, `feat(scope):`).
- Keep it concise, descriptive, and focused on the key change.
- When working on a GitHub issue, reference the issue number at the end of the commit message with a single hash (e.g., `add triadcraft plus rule unit tests #12`).

## Binary & Texture Asset Handling (`.tga`, `.blp`, `.ico`)
- Never use the direct file-read or visual inspection tool on `.tga`, `.blp`, or `.ico` files (this can trigger an `image/x-icon` MIME-type error in tool responses).
- When you need to inspect dimensions, headers, pixels, or generate/convert `.tga` or `.blp` assets, run a script or shell command instead and inspect only the text/code output.