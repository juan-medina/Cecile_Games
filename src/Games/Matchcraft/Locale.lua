-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftLocale: Localization strings for Matchcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Matchcraft = ns.Matchcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Matchcraft", esES = "Matchcraft" },
    SHORT_DESC = {
        enUS = "Flip cards to match 3D Azeroth NPCs, creatures, mounts, and bosses.",
        esES = "Destapa cartas para emparejar PNJ, criaturas, monturas y jefes de Azeroth en 3D.",
    },
    TUT_OFFER_BODY = {
        enUS = "Flip cards to reveal 3D Azeroth creatures and match every pair!\n\n"
            .. "Choose 3x4, 4x4, or 4x5 boards. Would you like a quick tutorial?",
        esES = "Destapa cartas para revelar criaturas de Azeroth en 3D y encuentra todas las parejas.\n\n"
            .. "Elige tableros de 3x4, 4x4 o 4x5. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Matchcraft!\n\nPick a board size and creature deck to begin.",
        esES = "¡Ya dominas Matchcraft!\n\nElige tamaño de tablero y mazo para empezar.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Click two cards to reveal 3D Azeroth creatures and match every pair!",
        esES = "¡Haz clic en dos cartas para revelar criaturas de Azeroth y encontrar las parejas!",
    },

    -- Sidebar & status
    HDR_BOARD_SIZE = { enUS = "BOARD SIZE", esES = "TAMAÑO" },
    HDR_CREATURE_DECK = { enUS = "CREATURE DECK", esES = "MAZO DE CRIATURAS" },
    STAT_PAIRS = { enUS = "PAIRS", esES = "PARES" },
    STAT_TURNS = { enUS = "TURNS", esES = "TURNOS" },
    STAT_TIME = { enUS = "TIME", esES = "TIEMPO" },
    EMPTY_CLEARS = { enUS = "No clears yet", esES = "Aún sin completar" },
    BTN_NEW_DEAL = { enUS = "New Deal", esES = "Nueva partida" },
    STATUS_FMT = { enUS = "%s · %s", esES = "%s · %s" },
    PICKER_BEST_FMT = { enUS = "Best (%s %s): %d turns (%s)", esES = "Récord (%s %s): %d turnos (%s)" },
    CLEARED_FMT = { enUS = "Cleared: %d", esES = "Completados: %d" },
    STREAK_FMT = { enUS = "Streak: %d   Best Streak: %d", esES = "Racha: %d   Mejor racha: %d" },
    BEST_MODE_FMT = { enUS = "BEST · %s · %s", esES = "MEJOR · %s · %s" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %d turns", esES = "#%d  %d turnos" },

    -- Result modal
    RESULT_BEST_TITLE = { enUS = "New Best Clear!", esES = "¡Nuevo récord!" },
    RESULT_CLEAR_TITLE = { enUS = "Board Cleared!", esES = "¡Tablero completado!" },
    RESULT_BEST_LINE_FMT = { enUS = "%d turns (%s)", esES = "%d turnos (%s)" },
    RESULT_DETAIL_FMT = {
        enUS = "Board: %s (%s)\nTurns: %d\nTime: %s\nBest Streak: %d\nBest Record: %s",
        esES = "Tablero: %s (%s)\nTurnos: %d\nTiempo: %s\nMejor racha: %d\nRécord: %s",
    },

    -- Board popups
    POPUP_MATCH = { enUS = "MATCH!", esES = "¡PAREJA!" },
    POPUP_MATCH_STREAK_FMT = { enUS = "MATCH! x%d", esES = "¡PAREJA! x%d" },
    POPUP_STEP_COMPLETE = { enUS = "STEP COMPLETE!", esES = "¡PASO COMPLETADO!" },
    POPUP_ALL_MATCHED = { enUS = "ALL PAIRS MATCHED!", esES = "¡TODAS EMPAREJADAS!" },

    -- Tutorials
    TUT_STEP_1_TITLE = { enUS = "Match the Creatures", esES = "Empareja las criaturas" },
    TUT_STEP_1_PROMPT = {
        enUS = "Click two face-down cards to flip them and reveal 3D Azeroth creatures. Match both pairs!",
        esES = "Haz clic en dos cartas boca abajo para revelar criaturas de Azeroth en 3D. ¡Encuentra ambas parejas!",
    },
    TUT_STEP_2_TITLE = { enUS = "Find All Three", esES = "Encuentra las 3 parejas" },
    TUT_STEP_2_PROMPT = {
        enUS = "Remember where each creature hides and match all 3 pairs to complete the board!",
        esES = "¡Recuerda dónde se esconde cada criatura y encuentra las 3 parejas para completar el tablero!",
    },

    -- Decks
    DECK_CLASSIC_LABEL = { enUS = "Classic Cast", esES = "Clásicos" },
    DECK_CLASSIC_SHORT = { enUS = "Classic", esES = "Clásico" },
    DECK_CLASSIC_DESC = {
        enUS = "Iconic Classic bosses, monsters, and critters.",
        esES = "Jefes, monstruos y alimañas míticos de Classic.",
    },
    DECK_MOUNTS_LABEL = { enUS = "Mounts", esES = "Monturas" },
    DECK_MOUNTS_SHORT = { enUS = "Mounts", esES = "Monturas" },
    DECK_MOUNTS_DESC = {
        enUS = "3D mounts from the Azeroth Mount Journal.",
        esES = "Monturas en 3D de la colección de monturas.",
    },
    DECK_BOSSES_LABEL = { enUS = "Bosses", esES = "Jefes" },
    DECK_BOSSES_SHORT = { enUS = "Bosses", esES = "Jefes" },
    DECK_BOSSES_DESC = {
        enUS = "3D dungeon and raid bosses across Azeroth.",
        esES = "Jefes de mazmorra y banda en 3D de Azeroth.",
    },

    -- Classic creatures
    CREATURE_11121 = { enUS = "Ragnaros", esES = "Ragnaros" },
    CREATURE_8570 = { enUS = "Onyxia", esES = "Onyxia" },
    CREATURE_384 = { enUS = "Hogger", esES = "Hogger" },
    CREATURE_441 = { enUS = "Murloc", esES = "Múrloc" },
    CREATURE_169 = { enUS = "Infernal", esES = "Infernal" },
    CREATURE_1132 = { enUS = "Voidwalker", esES = "Abisario" },
    CREATURE_4527 = { enUS = "Thrall", esES = "Thrall" },
    CREATURE_11657 = { enUS = "Sylvanas", esES = "Sylvanas" },
    CREATURE_15945 = { enUS = "Kel'Thuzad", esES = "Kel'Thuzad" },
    CREATURE_11380 = { enUS = "Nefarian", esES = "Nefarian" },
    CREATURE_2029 = { enUS = "VanCleef", esES = "VanCleef" },
    CREATURE_12818 = { enUS = "Abomination", esES = "Abominación" },
    CREATURE_10913 = { enUS = "Kobold", esES = "Kóbold" },
    CREATURE_525 = { enUS = "Water Elemental", esES = "Elemental de agua" },
    CREATURE_12168 = { enUS = "Core Hound", esES = "Can del Núcleo" },
    CREATURE_416 = { enUS = "Imp", esES = "Diablillo" },
    CREATURE_856 = { enUS = "Sheep", esES = "Oveja" },
    CREATURE_304 = { enUS = "Chicken", esES = "Pollo" },
    CREATURE_414 = { enUS = "Ghoul", esES = "Necrófago" },
}

ns.Matchcraft.L = ns.Locale.Register("Matchcraft", STRINGS)
