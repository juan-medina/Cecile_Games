-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RunecraftLocale: Localization strings for Runecraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Runecraft = ns.Runecraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Runecraft", esES = "Runecraft" },
    SHORT_DESC = {
        enUS = "Match 3+ elemental runes to forge Surge Runes, Blast Runes, and Prismatic Cores.",
        esES = "Combina 3 o más runas elementales para forjar runas de descarga, runas explosivas y núcleos prismáticos.",
    },
    TUT_OFFER_BODY = {
        enUS = "Match 3+ elemental runes to earn XP and high scores. Forge Surge Runes, Blast Runes, and Prismatic Cores "
            .. "for huge combos!\n\nWould you like a quick tutorial?",
        esES = "Combina 3 o más runas elementales para ganar EXP y batir récords. ¡Forja runas de descarga, "
            .. "runas explosivas y núcleos prismáticos para hacer grandes combos!\n\n¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Runecraft!\n\nReady to play?",
        esES = "¡Ya dominas Runecraft!\n\n¿Listo para jugar?",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Follow the pointing hand and slide the highlighted runes!",
        esES = "¡Sigue la mano y desliza las runas resaltadas!",
    },

    -- Difficulties & options
    DIFF_EASY = { enUS = "Easy", esES = "Fácil" },
    DIFF_NORMAL = { enUS = "Normal", esES = "Normal" },
    DIFF_HARD = { enUS = "Hard", esES = "Difícil" },
    OPT_4_EASY = { enUS = "4 Easy", esES = "4 Fácil" },
    OPT_5_NORMAL = { enUS = "5 Normal", esES = "5 Normal" },
    OPT_6_HARD = { enUS = "6 Hard", esES = "6 Difícil" },

    -- Sidebar & status
    HDR_RUNE_COLORS = { enUS = "RUNE COLORS", esES = "COLORES DE RUNA" },
    STAT_SCORE = { enUS = "SCORE", esES = "PUNTOS" },
    STAT_BEST = { enUS = "BEST", esES = "RÉCORD" },
    STAT_MOVES = { enUS = "MOVES", esES = "MOVS." },
    NEW_RECORD = { enUS = "NEW RECORD!", esES = "¡NUEVO RÉCORD!" },
    BTN_HINT = { enUS = "Hint", esES = "Pista" },
    BTN_NEW_RUN = { enUS = "New Run", esES = "Reiniciar" },
    STATUS_FMT = { enUS = "%d Colors (%s)", esES = "%d colores (%s)" },
    PICKER_BEST_FMT = { enUS = "Best (%d Colors): %d", esES = "Récord (%d colores): %d" },
    BEST_COLORS_FMT = { enUS = "BEST (%d COLORS)", esES = "RÉCORD (%d COLORES)" },
    TOP_SCORES_FMT = { enUS = "TOP SCORES · %d COLORS", esES = "MEJORES · %d COLORES" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %d", esES = "#%d  %d" },
    TOP_ENTRY_RIGHT_FMT = { enUS = "%d moves", esES = "%d movs." },

    -- Result modal
    RESULT_RECORD_TITLE = { enUS = "New High Score!", esES = "¡Nuevo récord!" },
    RESULT_OVER_TITLE = { enUS = "No Moves Left!", esES = "¡No quedan movimientos!" },
    RESULT_DETAIL_FMT = {
        enUS = "Colors: %d (%s)\nFinal Score: %d\nMoves Made: %d\nBest Score: %d",
        esES = "Colores: %d (%s)\nPuntuación final: %d\nMovimientos: %d\nMejor puntuación: %d",
    },

    -- Board popups & praises
    PRAISE_ASCENDANT = { enUS = "Ascendant!", esES = "¡Imparable!" },
    PRAISE_LEYLINE_CROSS = { enUS = "Leyline Cross!", esES = "¡Cruz arcana!" },
    PRAISE_NOVA_BLAST = { enUS = "Rune Blast!", esES = "¡Explosión!" },
    PRAISE_PRISMATIC_STORM = { enUS = "Prismatic Storm!", esES = "¡Tormenta prismática!" },
    PRAISE_TITAN_NOVA = { enUS = "Titan Blast!", esES = "¡Explosión titánica!" },
    PRAISE_RESONANT = { enUS = "Resonant!", esES = "¡Brutal!" },
    PRAISE_EMPOWERED = { enUS = "Empowered!", esES = "¡Sobrecarga!" },
    PRAISE_ARCANE_SURGE = { enUS = "Arcane Surge!", esES = "¡Descarga arcana!" },
    POPUP_WELL_DONE = { enUS = "Well Done! Next Step...", esES = "¡Bien hecho! Siguiente paso..." },
    POPUP_TUT_COMPLETE = { enUS = "Tutorial Complete!", esES = "¡Tutorial completado!" },
    POPUP_NO_MOVES = { enUS = "No Moves Left!", esES = "¡Sin movimientos!" },

    -- Tutorials
    TUT_TITLE = { enUS = "Runecraft Mechanics", esES = "Mecánicas de Runecraft" },
    TUT_STEP_1_TITLE = { enUS = "Rune Alignment", esES = "Alineación de runas" },
    TUT_STEP_1_PROMPT = {
        enUS = "Swap the two highlighted runes to align 3 Fire Runes!",
        esES = "¡Intercambia las dos runas resaltadas para alinear 3 runas de fuego!",
    },
    TUT_STEP_2_TITLE = { enUS = "Surge Runes", esES = "Runas de descarga" },
    TUT_STEP_2_PROMPT = {
        enUS = "Align 4 Fire Runes in a line to forge a Surge Rune!",
        esES = "¡Alinea 4 runas de fuego en línea para forjar una runa de descarga!",
    },
    TUT_STEP_3_TITLE = { enUS = "Surge Runes", esES = "Runas de descarga" },
    TUT_STEP_3_PROMPT = {
        enUS = "Match a Surge Rune with 2 same-element runes to blast the entire row or column!",
        esES = "¡Combina una runa de descarga con 2 runas del mismo elemento para arrasar toda la fila o columna!",
    },
    TUT_STEP_4_TITLE = { enUS = "Blast Runes", esES = "Runas explosivas" },
    TUT_STEP_4_PROMPT = {
        enUS = "Match an L or T shape of 5 runes to forge a Blast Rune (explodes 3x3 twice)!",
        esES = "¡Forma una L o T de 5 runas para forjar una runa explosiva (estalla en 3x3 dos veces)!",
    },
    TUT_STEP_5_TITLE = { enUS = "Special Combos", esES = "Combos especiales" },
    TUT_STEP_5_PROMPT = {
        enUS = "Swap any two special runes directly — try Blast + Surge for a huge Leyline Cross!",
        esES = "Intercambia dos runas especiales directamente: ¡prueba Explosiva + Descarga para desatar una gran Cruz arcana!",
    },
    TUT_STEP_6_TITLE = { enUS = "Prismatic Core", esES = "Núcleo prismático" },
    TUT_STEP_6_PROMPT = {
        enUS = "Align 5 runes in a straight line to forge a Prismatic Core!",
        esES = "¡Alinea 5 runas en línea recta para forjar un núcleo prismático!",
    },
    TUT_STEP_7_TITLE = { enUS = "Prismatic Core", esES = "Núcleo prismático" },
    TUT_STEP_7_PROMPT = {
        enUS = "Swap a Prismatic Core with any rune to clear every rune of that element on the board!",
        esES = "¡Intercambia un núcleo prismático con cualquier runa para eliminar todas las de ese elemento!",
    },
}

ns.Runecraft.L = ns.Locale.Register("Runecraft", STRINGS)
