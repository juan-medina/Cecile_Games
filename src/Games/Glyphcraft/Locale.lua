-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GlyphcraftLocale: Localization strings for Glyphcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Glyphcraft = ns.Glyphcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Glyphcraft", esES = "Glyphcraft" },
    SHORT_DESC = {
        enUS = "Solve Azeroth Nonogram logic grids to reveal hidden pixel-art relics, crests, and creatures.",
        esES = "Resuelve nonogramas de Azeroth para revelar glifos de reliquias, emblemas y criaturas.",
    },
    TUT_OFFER_BODY = {
        enUS = "Use row and column number clues to fill the hidden Azeroth glyph!\n\n"
            .. "Choose 5x5, 10x10, or 15x15 puzzles. Would you like a quick tutorial?",
        esES = "Usa las pistas numéricas de filas y columnas para descubrir el glifo oculto.\n\n"
            .. "Elige tableros de 5x5, 10x10 o 15x15. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Glyphcraft!\n\nPick any grid size and glyph to begin.",
        esES = "¡Ya dominas Glyphcraft!\n\nElige tamaño y glifo para empezar.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Use the highlighted row and column clues to fill or mark tiles!",
        esES = "¡Usa las pistas resaltadas para pintar o marcar las casillas!",
    },

    -- Tutorial steps
    TUT_STEP_1_TITLE = { enUS = "Read the Numbers", esES = "Lee los números" },
    TUT_STEP_1_PROMPT = {
        enUS = "Numbers count connected tiles in each row or column. "
            .. "Row 3 asks for 5 on a 5-tile row, so every tile fits — left-drag across Row 3!",
        esES = "Los números cuentan casillas seguidas por línea. "
            .. "La fila 3 pide 5 en un tablero de 5, así que se llena entera: ¡arrastra por la fila 3!",
    },
    TUT_STEP_1_GUIDE = {
        enUS = "Each number = one unbroken run of filled tiles.\n\nA '5' on a 5-tile row fills the entire row! Left-click and drag across row 3.",
        esES = "Cada número es un grupo seguido de casillas.\n\nUn «5» en una fila de 5 la llena entera. Arrastra con clic izquierdo por la fila 3.",
    },
    TUT_STEP_2_TITLE = { enUS = "Gaps Between Groups", esES = "Huecos entre grupos" },
    TUT_STEP_2_PROMPT = {
        enUS = "Multiple numbers mean separate groups with at least 1 empty tile between them. 2 + gap + 2 = 5, so Row 2's pairs lock to the edges!",
        esES = "Varios números son grupos separados por al menos 1 hueco. 2 + hueco + 2 = 5: ¡las dos parejas van a los extremos de la fila 2!",
    },
    TUT_STEP_2_GUIDE = {
        enUS = "Clue '2 2' needs two pairs with a space in the middle.\n\nOnly the glowing outer pairs fit in a 5-tile row!",
        esES = "La pista «2 2» requiere dos parejas separadas.\n\n¡En una fila de 5 solo caben en los extremos brillantes!",
    },
    TUT_STEP_3_TITLE = { enUS = "Mark Empty Tiles (X)", esES = "Marca huecos con X" },
    TUT_STEP_3_PROMPT = {
        enUS = "Green clues mean a line is finished, so any blank left must be empty. "
            .. "Right-click Row 1's empty ends to mark X and avoid mistakes!",
        esES = "Las pistas verdes indican líneas completas: lo libre va vacío. "
            .. "¡Clic derecho en los extremos de la fila 1 para marcar X y evitar errores!",
    },
    TUT_STEP_3_GUIDE = {
        enUS = "Marking X doesn't affect victory, but it locks out impossible tiles so you never misclick.\n\nRight-click to place X.",
        esES = "Marcar X evita errores al bloquear casillas vacías y facilita deducir las columnas.\n\nUsa clic derecho para poner X.",
    },
    TUT_STEP_4_TITLE = { enUS = "Cross-Check Lines", esES = "Cruza filas y columnas" },
    TUT_STEP_4_PROMPT = {
        enUS = "Rows and columns solve each other! Cols 1 & 5 are already X'd out in Row 4, so Row 4's 3 connected tiles only fit in the middle!",
        esES = "¡Filas y columnas se ayudan! Las col. 1 y 5 tienen X en la fila 4, así que sus 3 seguidas solo caben en el centro: ¡píntalas!",
    },
    TUT_STEP_4_GUIDE = {
        enUS = "Always cross-check rows against columns.\n\nWhen X marks block the edges, the remaining space forces where the tiles go!",
        esES = "Cruza siempre filas y columnas.\n\nCuando las X cierran los bordes, el espacio libre te dice dónde van las casillas.",
    },
    TUT_STEP_5_TITLE = { enUS = "Reveal the Glyph", esES = "Revela el glifo" },
    TUT_STEP_5_PROMPT = {
        enUS = "White clues still need tiles while green clues are complete. Row 3 needs '2 2' and Col 3 needs '1 1 1' — fill the 4 glowing tiles!",
        esES = "Las pistas blancas piden casillas y las verdes ya están listas. La fila 3 pide «2 2» y la col. 3 «1 1 1»: ¡pinta los 4 puntos!",
    },
    TUT_STEP_5_GUIDE = {
        enUS = "Green clues are done; white clues still need tiles.\n\nLeft-click to fill the 4 highlighted spots and complete the picture!",
        esES = "Las pistas verdes están listas; las blancas aún necesitan casillas.\n\n¡Pinta los 4 puntos brillantes para completar la imagen!",
    },

    -- Sidebar & puzzle switcher
    HDR_GRID_SIZE = { enUS = "GRID SIZE", esES = "TAMAÑO" },
    HDR_PUZZLE = { enUS = "GLYPH", esES = "GLIFO" },
    MYSTERY_GLYPH_FMT = { enUS = "Mystery Glyph #%d", esES = "Glifo oculto #%d" },
    SOLVED_GLYPH_FMT = { enUS = "#%d · %s", esES = "#%d · %s" },
    PACK_PROGRESS_FMT = { enUS = "Solved: %d / %d", esES = "Resueltos: %d / %d" },
    STAT_PROGRESS = { enUS = "PROGRESS", esES = "PROGRESO" },
    STAT_MOVES = { enUS = "MOVES", esES = "MOVS." },
    STAT_TIME = { enUS = "TIME", esES = "TIEMPO" },
    BTN_HINT = { enUS = "Hint", esES = "Pista" },
    HINT_TT_TITLE = { enUS = "Arcane Hint", esES = "Pista arcana" },
    HINT_TT_LINE1 = {
        enUS = "Highlights a row or column with a logical move (or mistake).",
        esES = "Resalta una fila o columna con jugada lógica (o error).",
    },
    HINT_TT_LINE2 = {
        enUS = "Guides your deduction without filling tiles. Solve hint-free for +15 XP.",
        esES = "Te guía sin pintar casillas. Resuelve sin pistas para ganar +15 EXP extra.",
    },
    CONTROLS_HINT = { enUS = "L-Drag: Fill · R-Drag: Mark X", esES = "Izq.: Pintar · Der.: Marcar X" },
    BEST_SIZE_FMT = { enUS = "BEST %dx%d TIMES", esES = "MEJORES %dx%d" },
    CLEARED_FMT = { enUS = "Solved: %d", esES = "Resueltos: %d" },
    EMPTY_CLEARS = { enUS = "No glyphs solved yet", esES = "Aún no hay glifos resueltos" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %s", esES = "#%d  %s" },
    BTN_RESET_PUZZLE = { enUS = "Reset Puzzle", esES = "Reiniciar" },
    BTN_NEXT_GLYPH = { enUS = "Next Glyph", esES = "Siguiente glifo" },

    -- Status, picker, popups & results
    STATUS_FMT = { enUS = "%dx%d · %s", esES = "%dx%d · %s" },
    PICKER_BEST_FMT = { enUS = "%dx%d Best: %s", esES = "%dx%d Récord: %s" },
    SIZE_POPUP_FMT = { enUS = "%dx%d Glyphs", esES = "Glifos %dx%d" },
    POPUP_HINT_ROW_FMT = { enUS = "CHECK ROW %d!", esES = "¡MIRA LA FILA %d!" },
    POPUP_HINT_COL_FMT = { enUS = "CHECK COL %d!", esES = "¡MIRA LA COL. %d!" },
    POPUP_CONFLICT_ROW_FMT = { enUS = "CONFLICT IN ROW %d!", esES = "¡ERROR EN FILA %d!" },
    POPUP_CONFLICT_COL_FMT = { enUS = "CONFLICT IN COL %d!", esES = "¡ERROR EN COL. %d!" },
    POPUP_SOLVED_FMT = { enUS = "%s!", esES = "¡%s!" },
    RESULT_BEST_TITLE = { enUS = "New Best Time!", esES = "¡Nuevo récord!" },
    RESULT_WIN_TITLE = { enUS = "Glyph Revealed!", esES = "¡Glifo revelado!" },
    RESULT_DETAIL_FMT = {
        enUS = "%s (%dx%d)\nTime: %s · Moves: %d\nHints used: %d",
        esES = "%s (%dx%d)\nTiempo: %s · Movs.: %d\nPistas usadas: %d",
    },

    -- Curated Azeroth puzzle names
    PUZ_5_HEARTHSTONE = { enUS = "Hearthstone", esES = "Piedra de hogar" },
    PUZ_5_SWORD = { enUS = "Shortsword", esES = "Espada corta" },
    PUZ_5_POTION = { enUS = "Health Potion", esES = "Poción de salud" },
    PUZ_5_SHIELD = { enUS = "Buckler", esES = "Broquel" },
    PUZ_5_CROWN = { enUS = "Crown", esES = "Corona" },
    PUZ_5_CANDLE = { enUS = "Kobold Candle", esES = "Vela de kóbold" },
    PUZ_5_GEM = { enUS = "Arcane Gem", esES = "Gema arcana" },
    PUZ_5_KEY = { enUS = "Dungeon Key", esES = "Llave de mazmorra" },
    PUZ_5_AXE = { enUS = "Battleaxe", esES = "Hacha de batalla" },
    PUZ_5_HELM = { enUS = "Plate Helm", esES = "Yelmo de placas" },

    PUZ_10_HEARTHSTONE = { enUS = "Hearthstone", esES = "Piedra de hogar" },
    PUZ_10_MURLOC = { enUS = "Murloc", esES = "Múrloc" },
    PUZ_10_FROSTMOURNE = { enUS = "Frostmourne", esES = "Agonía de Escarcha" },
    PUZ_10_HORDE = { enUS = "Horde Crest", esES = "Emblema de la Horda" },
    PUZ_10_ALLIANCE = { enUS = "Alliance Lion", esES = "León de la Alianza" },
    PUZ_10_CHEST = { enUS = "Treasure Chest", esES = "Cofre del tesoro" },
    PUZ_10_DRAGON = { enUS = "Dragon Whelp", esES = "Cría de dragón" },
    PUZ_10_WOLF = { enUS = "Timber Wolf", esES = "Lobo gris" },
    PUZ_10_MUG = { enUS = "Tavern Mug", esES = "Jarra de taberna" },
    PUZ_10_SKULL = { enUS = "Scourge Skull", esES = "Calavera de la Plaga" },

    PUZ_15_HEARTHSTONE = { enUS = "Grand Hearthstone", esES = "Gran piedra de hogar" },
    PUZ_15_MURLOC = { enUS = "Murloc Raider", esES = "Asaltante múrloc" },
    PUZ_15_FROSTMOURNE = { enUS = "Frostmourne", esES = "Agonía de Escarcha" },
    PUZ_15_HORDE = { enUS = "Horde Banner", esES = "Estandarte de la Horda" },
    PUZ_15_ALLIANCE = { enUS = "Alliance Crest", esES = "Emblema de la Alianza" },
    PUZ_15_SULFURAS = { enUS = "Sulfuras", esES = "Sulfuras" },
    PUZ_15_ONYXIA = { enUS = "Onyxia", esES = "Onyxia" },
    PUZ_15_THUNDERFURY = { enUS = "Thunderfury", esES = "Furiatrueno" },
    PUZ_15_PORTAL = { enUS = "Dark Portal", esES = "Portal Oscuro" },
    PUZ_15_DOMINATION = { enUS = "Helm of Domination", esES = "Yelmo de Dominación" },
}

ns.Glyphcraft.L = ns.Locale.Register("Glyphcraft", STRINGS)
