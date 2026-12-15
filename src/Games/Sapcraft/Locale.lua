-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- SapcraftLocale: Localization strings for Sapcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Sapcraft = ns.Sapcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Sapcraft", esES = "Sapcraft" },
    SHORT_DESC = {
        enUS = "Sweep goblin minefields with safe first digs, number chording, flags, and a 1-use Goblin Scanner.",
        esES = "Despeja campos de minas goblin con primer clic seguro, despeje rápido, banderas y un escáner goblin.",
    },
    TUT_OFFER_BODY = {
        enUS = "Uncover every safe tile without detonating a goblin mine!\n\nChoose 9x9, 12x12, or 16x16 fields. Would you like a quick tutorial?",
        esES = "Destapa todas las casillas seguras sin detonar ninguna mina goblin.\n\nElige campos de 9x9, 12x12 o 16x16. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Sapcraft!\n\nTip: use your 1-charge Goblin Scanner in the sidebar to safely scan or defuse a tricky tile.",
        esES = "¡Ya dominas Sapcraft!\n\nConsejo: usa el escáner goblin de la barra lateral para comprobar o desactivar una casilla difícil.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Follow the glowing tile to learn digging, flagging, and chording!",
        esES = "¡Sigue la casilla brillante para aprender a cavar, marcar y despejar!",
    },

    -- Tutorial steps
    TUT_STEP_1_TITLE = { enUS = "Dig & Read Numbers", esES = "Cava y lee los números" },
    TUT_STEP_1_PROMPT = {
        enUS = "Left-click the glowing tile to dig! Numbers show how many mines touch that tile.",
        esES = "¡Haz clic izquierdo en la casilla brillante para cavar! Los números indican cuántas minas la rodean.",
    },
    TUT_STEP_2_TITLE = { enUS = "Flag a Mine", esES = "Marca una mina" },
    TUT_STEP_2_PROMPT = {
        enUS = "All surrounding 1s point to the glowing tile. Right-click it to plant a warning flag!",
        esES = "Todos los 1 señalan la casilla brillante. ¡Haz clic derecho para plantar una bandera!",
    },
    TUT_STEP_3_TITLE = { enUS = "Quick Chord", esES = "Despeje rápido" },
    TUT_STEP_3_PROMPT = {
        enUS = "When a number has all its mines flagged, left-click the glowing number to open its safe neighbors at once!",
        esES = "Cuando un número ya tiene sus minas marcadas, haz clic izquierdo en él para abrir sus casillas seguras de golpe.",
    },

    -- Sidebar & gadget
    HDR_FIELD_SIZE = { enUS = "FIELD SIZE", esES = "TAMAÑO" },
    STAT_MINES = { enUS = "MINES", esES = "MINAS" },
    STAT_CLICKS = { enUS = "CLICKS", esES = "CLICS" },
    STAT_TIME = { enUS = "TIME", esES = "TIEMPO" },
    GADGET_NAME = { enUS = "Goblin Scanner", esES = "Escáner goblin" },
    GADGET_DESC = { enUS = "Safely scan or defuse 1 tile", esES = "Escanea o desactiva 1 casilla" },
    GADGET_TT_LINE1 = { enUS = "Arm and click any hidden tile:", esES = "Actívalo y haz clic en una casilla oculta:" },
    GADGET_TT_LINE2 = {
        enUS = "Reveals safe tiles or defuses a mine without exploding.",
        esES = "Destapa si es segura o desactiva la mina sin explotar.",
    },
    GADGET_TT_USED = { enUS = "Already used on this field.", esES = "Ya utilizado en este campo." },
    BTN_SCAN_READY = { enUS = "Scan (1)", esES = "Escanear (1)" },
    BTN_SCAN_ARMED = { enUS = "Cancel Scan", esES = "Cancelar" },
    BTN_SCAN_USED = { enUS = "Spent", esES = "Agotado" },
    CONTROLS_HINT = { enUS = "L-Click: Dig/Chord · R-Click: Flag", esES = "Clic izq.: Cavar/Despejar · Der.: Bandera" },
    BEST_SIZE_FMT = { enUS = "BEST %dx%d TIMES", esES = "MEJORES %dx%d" },
    CLEARED_FMT = { enUS = "Cleared: %d", esES = "Superados: %d" },
    EMPTY_CLEARS = { enUS = "No fields cleared yet", esES = "Aún no hay campos superados" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %s", esES = "#%d  %s" },
    TOP_ENTRY_RIGHT_FMT = { enUS = "%d clicks", esES = "%d clics" },
    BTN_NEW_FIELD = { enUS = "New Field", esES = "Nuevo campo" },

    -- Status, picker, popups & results
    STATUS_FMT = { enUS = "%dx%d · %d left", esES = "%dx%d · Faltan %d" },
    PICKER_BEST_FMT = { enUS = "%dx%d Best: %s", esES = "%dx%d Récord: %s" },
    SIZE_POPUP_FMT = { enUS = "%dx%d Field", esES = "Campo %dx%d" },
    POPUP_DEFUSED = { enUS = "MINE DEFUSED!", esES = "¡MINA DESACTIVADA!" },
    POPUP_ALL_CLEAR = { enUS = "ALL CLEAR!", esES = "¡DESPEJADO!" },
    POPUP_BOOM = { enUS = "KABOOM!", esES = "¡BUM!" },
    POPUP_CLEARED = { enUS = "FIELD CLEARED!", esES = "¡CAMPO DESPEJADO!" },
    TUT_BANNER_CLICK = { enUS = "Left-click the glowing tile", esES = "Clic izquierdo en la casilla brillante" },
    TUT_BANNER_FLAG = { enUS = "Right-click the glowing tile", esES = "Clic derecho en la casilla brillante" },
    TUT_BANNER_CHORD = { enUS = "Left-click the glowing number", esES = "Clic izquierdo en el número brillante" },
    RESULT_BEST_TITLE = { enUS = "New Best Time!", esES = "¡Nuevo récord!" },
    RESULT_WIN_TITLE = { enUS = "Field Cleared!", esES = "¡Campo despejado!" },
    RESULT_LOSS_TITLE = { enUS = "Sapper Down!", esES = "¡Mina detonada!" },
    RESULT_WIN_DETAIL_FMT = {
        enUS = "%dx%d Field (%d mines)\nTime: %s · Clicks: %d\nBest (%dx%d): %s",
        esES = "Campo %dx%d (%d minas)\nTiempo: %s · Clics: %d\nRécord (%dx%d): %s",
    },
    RESULT_LOSS_DETAIL_FMT = {
        enUS = "%dx%d Field (%d mines)\nCleared: %d / %d safe tiles\nTime: %s · Clicks: %d",
        esES = "Campo %dx%d (%d minas)\nDespejadas: %d / %d casillas seguras\nTiempo: %s · Clics: %d",
    },
    BTN_TRY_AGAIN = { enUS = "Try Again", esES = "Reintentar" },
}

ns.Sapcraft.L = ns.Locale.Register("Sapcraft", STRINGS)
