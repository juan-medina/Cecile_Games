-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- BubblecraftLocale: Localization strings for Bubblecraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Bubblecraft = ns.Bubblecraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Bubblecraft", esES = "Bubblecraft" },
    SHORT_DESC = {
        enUS = "Aim and launch elemental orbs to pop clusters of 3+ and trigger huge avalanches.",
        esES = "Apunta y lanza orbes elementales para explotar grupos de 3 o más y provocar grandes avalanchas.",
    },
    TUT_OFFER_BODY = {
        enUS = "Aim and launch elemental orbs to match 3+ of the same color, bank shots off the side walls, "
            .. "and drop hanging clusters!\n\nWould you like a quick tutorial?",
        esES = "Apunta y lanza orbes elementales para combinar 3 o más del mismo color, haz rebotar tiros en las paredes "
            .. "y haz caer racimos sueltos.\n\n¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Bubblecraft!\n\nReady to play?",
        esES = "¡Ya dominas Bubblecraft!\n\n¿Listo para jugar?",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Aim with your mouse and left-click to fire at the glowing ring!",
        esES = "¡Apunta con el ratón y haz clic para disparar al anillo brillante!",
    },

    -- Difficulties & sidebar
    DIFF_EASY = { enUS = "Easy", esES = "Fácil" },
    DIFF_NORMAL = { enUS = "Normal", esES = "Normal" },
    DIFF_HARD = { enUS = "Hard", esES = "Difícil" },
    COLOR_OPT_FMT = { enUS = "%d %s", esES = "%d %s" },
    HDR_ORB_COLORS = { enUS = "ORB COLORS", esES = "COLORES DE ORBE" },
    STAT_SCORE = { enUS = "SCORE", esES = "PUNTOS" },
    NEW_RECORD = { enUS = "NEW RECORD!", esES = "¡NUEVO RÉCORD!" },
    STAT_BEST = { enUS = "BEST", esES = "RÉCORD" },
    STAT_WAVE = { enUS = "WAVE", esES = "OLEADA" },
    BTN_SWAP_ORB = { enUS = "Swap Orb", esES = "Cambiar orbe" },
    BTN_NEW_RUN = { enUS = "New Run", esES = "Reiniciar" },
    STATUS_FMT = { enUS = "Wave %d · %d Colors (%s)", esES = "Oleada %d · %d colores (%s)" },
    PICKER_BEST_FMT = { enUS = "Best (%d Colors): %d", esES = "Récord (%d colores): %d" },
    BEST_COLORS_FMT = { enUS = "BEST (%d COLORS)", esES = "RÉCORD (%d COLORES)" },
    CEILING_DROP_ONE_FMT = { enUS = "Ceiling drops in %d shot", esES = "El techo baja en %d disparo" },
    CEILING_DROP_MANY_FMT = { enUS = "Ceiling drops in %d shots", esES = "El techo baja en %d disparos" },
    COMBO_LINE_FMT = { enUS = "Combo: x%d   Best: x%d   Pops: %d", esES = "Combo: x%d   Mejor: x%d   Orbes: %d" },
    TOP_SCORES_FMT = { enUS = "TOP SCORES · %d COLORS", esES = "MEJORES · %d COLORES" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %d", esES = "#%d  %d" },
    TOP_ENTRY_RIGHT_FMT = { enUS = "Wave %d", esES = "Oleada %d" },
    COLORS_POPUP_FMT = { enUS = "%d Colors (%s)", esES = "%d colores (%s)" },

    -- Result modal
    RESULT_RECORD_TITLE = { enUS = "New High Score!", esES = "¡Nuevo récord!" },
    RESULT_OVER_TITLE = { enUS = "Ceiling Reached!", esES = "¡Sin espacio!" },
    RESULT_DETAIL_FMT = {
        enUS = "Colors: %d (%s)\nFinal Score: %d\nWave Reached: %d\nOrbs Popped: %d (Dropped: %d)\nBest Score: %d",
        esES = "Colores: %d (%s)\nPuntuación final: %d\nOleada alcanzada: %d\nOrbes explotados: %d (Derribados: %d)\nMejor puntuación: %d",
    },

    -- Board labels, tooltips & popups
    DANGER_LINE = { enUS = "DANGER LINE", esES = "LÍNEA DE PELIGRO" },
    NEXT_ORB_TITLE = { enUS = "Next Orb", esES = "Siguiente orbe" },
    NEXT_ORB_TOOLTIP = {
        enUS = "Click or Right-click board to swap with loaded orb.",
        esES = "Haz clic aquí o clic derecho en el tablero para cambiar el orbe.",
    },
    NEXT_LABEL = { enUS = "NEXT", esES = "SIGUIENTE" },
    SWAP_HINT = { enUS = "RMB: Swap Orb", esES = "Clic der.: Cambiar" },
    POPUP_BANK_SHOT_FMT = { enUS = "BANK SHOT! +%d", esES = "¡REBOTE! +%d" },
    POPUP_COMBO_FMT = { enUS = "COMBO x%d! +%d", esES = "¡COMBO x%d! +%d" },
    POPUP_AVALANCHE_FMT = { enUS = "AVALANCHE x%d!", esES = "¡AVALANCHA x%d!" },
    POPUP_WAVE_CLEARED_FMT = { enUS = "WAVE %d CLEARED! +%d", esES = "¡OLEADA %d COMPLETADA! +%d" },
    POPUP_WAVE_FMT = { enUS = "WAVE %d", esES = "OLEADA %d" },
    POPUP_DANGER_CROSSED = { enUS = "DANGER LINE CROSSED!", esES = "¡HAS CRUZADO EL LÍMITE!" },
    POPUP_NICE_SHOT = { enUS = "NICE SHOT!", esES = "¡BUEN DISPARO!" },
    POPUP_AIM_GLOWING = { enUS = "Aim at the glowing ring!", esES = "¡Apunta al anillo brillante!" },

    -- Tutorials
    TUT_STEP_1_TITLE = { enUS = "Aim & Match 3", esES = "Apunta y combina 3" },
    TUT_STEP_1_PROMPT = {
        enUS = "Move your mouse to aim and left-click to fire. Match 3+ Ruby Orbs in the glowing spot!",
        esES = "Mueve el ratón para apuntar y haz clic para disparar. ¡Combina 3 o más orbes rubí en el punto brillante!",
    },
    TUT_STEP_2_TITLE = { enUS = "Wall Bank Shot", esES = "Rebote en la pared" },
    TUT_STEP_2_PROMPT = {
        enUS = "Shots bounce off the side walls! Aim at the right wall to bank your Sapphire Orb into the glowing spot.",
        esES = "¡Los disparos rebotan en las paredes! Apunta a la pared derecha " .. "para rebotar el orbe zafiro hacia el punto brillante.",
    },
    TUT_STEP_3_TITLE = { enUS = "Drop an Avalanche", esES = "Provoca una avalancha" },
    TUT_STEP_3_PROMPT = {
        enUS = "Orbs cut off from the ceiling drop for huge bonus points! Pop the Emerald Orbs to drop the hanging cluster.",
        esES = "¡Los orbes que quedan sueltos caen y dan puntos extra! " .. "Explota los orbes esmeralda para hacer caer todo el racimo.",
    },
}

ns.Bubblecraft.L = ns.Locale.Register("Bubblecraft", STRINGS)
