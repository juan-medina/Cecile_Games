-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- PeakcraftLocale: Localization strings for Peakcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Peakcraft = ns.Peakcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Peakcraft", esES = "Peakcraft" },
    SHORT_DESC = {
        enUS = "Clear three Azeroth card peaks by chaining ±1 ranks with streak multipliers and Hearthstone wilds.",
        esES = "Despeja tres cimas de cartas enlazando rangos ±1 con rachas y comodines de Piedra de hogar.",
    },
    TUT_OFFER_BODY = {
        enUS = "Clear all three card peaks by matching uncovered cards one rank higher or lower!\n\n"
            .. "Aces wrap to Kings and 2s. Would you like a quick tutorial?",
        esES = "¡Despeja las tres cimas enlazando cartas descubiertas un rango por encima o por debajo!\n\n"
            .. "El As enlaza con el Rey y el 2. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Peakcraft!\n\nTip: keep chains going before drawing from the stock—longer streaks multiply every card's score.",
        esES = "¡Ya dominas Peakcraft!\n\nConsejo: alarga tus rachas antes de robar del mazo para multiplicar la puntuación de cada carta.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Follow the glowing card or button to learn chaining, Ace-King wraps, and wilds!",
        esES = "¡Sigue la carta o el botón brillante para aprender a enlazar, envolver As-Rey y usar comodines!",
    },

    -- Tutorial steps
    TUT_STEP_1_TITLE = { enUS = "Chain ±1 Ranks", esES = "Enlaza rangos ±1" },
    TUT_STEP_1_PROMPT = {
        enUS = "Click the uncovered 8, then click the 9 it reveals to build a streak and clear the peak!",
        esES = "¡Haz clic en el 8 descubierto y luego en el 9 que libera para encadenar una racha y despejar la cima!",
    },
    TUT_STEP_2_TITLE = { enUS = "Wrap Ace & King", esES = "Enlace As y Rey" },
    TUT_STEP_2_PROMPT = {
        enUS = "Ranks wrap around! Click the glowing King (K) on the Ace (A) to clear the summit.",
        esES = "¡Los rangos dan la vuelta! Haz clic en el Rey (K) brillante sobre el As (A) para despejar la cima.",
    },
    TUT_STEP_3_TITLE = { enUS = "Hearthstone Wild", esES = "Comodín de Piedra de hogar" },
    TUT_STEP_3_PROMPT = {
        enUS = "No ±1 match? Click the glowing Wild button to match any uncovered card without breaking your streak!",
        esES = "¿Sin enlace ±1? ¡Pulsa el botón Comodín brillante para enlazar cualquier carta sin perder la racha!",
    },

    -- Modes & sidebar
    HDR_MODE = { enUS = "MODE", esES = "MODO" },
    MODE_RELAXED = { enUS = "Relaxed", esES = "Relajado" },
    MODE_CLASSIC = { enUS = "Classic", esES = "Clásico" },
    MODE_MASTER = { enUS = "Master", esES = "Maestro" },
    STAT_SCORE = { enUS = "SCORE", esES = "PUNTOS" },
    STAT_STREAK = { enUS = "STREAK", esES = "RACHA" },
    STAT_PEAKS = { enUS = "PEAKS", esES = "CIMAS" },
    BTN_UNDO_FMT = { enUS = "Undo (%d)", esES = "Deshacer (%d)" },
    BTN_HINT = { enUS = "Hint", esES = "Pista" },
    TOP_MODE_FMT = { enUS = "TOP %s SCORES", esES = "MEJORES · %s" },
    CLEARED_FMT = { enUS = "Cleared: %d", esES = "Despejadas: %d" },
    EMPTY_SCORES = { enUS = "No cleared deals yet", esES = "Aún no hay partidas ganadas" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %d", esES = "#%d  %d" },
    TOP_ENTRY_RIGHT_FMT = { enUS = "x%d · %dm", esES = "x%d · %dm" },
    BTN_NEW_DEAL = { enUS = "New Deal", esES = "Nueva partida" },

    -- Board tray & tooltips
    STOCK_LABEL = { enUS = "STOCK", esES = "MAZO" },
    WASTE_LABEL = { enUS = "ACTIVE", esES = "ACTIVA" },
    WILD_LABEL = { enUS = "WILD", esES = "COMODÍN" },
    WILD_BTN_FMT = { enUS = "Wild (%d)", esES = "Comodín (%d)" },
    WILD_ACTIVE = { enUS = "Wild Ready", esES = "Comodín listo" },
    WILD_EMPTY = { enUS = "No Wilds", esES = "Sin comodín" },
    WILD_TT_TITLE = { enUS = "Hearthstone Wild", esES = "Comodín de Piedra de hogar" },
    WILD_TT_LINE1 = {
        enUS = "Matches any uncovered card on the peaks.",
        esES = "Enlaza con cualquier carta descubierta de las cimas.",
    },
    WILD_TT_LINE2 = {
        enUS = "Keeps your current streak multiplier alive!",
        esES = "¡Mantiene intacto tu multiplicador de racha!",
    },
    STOCK_TT_TITLE = { enUS = "Draw Stock", esES = "Robar del mazo" },
    STOCK_TT_LINE = {
        enUS = "Draws a new active card and resets your streak.",
        esES = "Saca una nueva carta activa y reinicia la racha.",
    },
    STREAK_CHIP_FMT = { enUS = "Streak x%d", esES = "Racha x%d" },

    -- Status, picker, popups & results
    STATUS_FMT = { enUS = "%s · Peaks: %d/3 · Stock: %d", esES = "%s · Cimas: %d/3 · Mazo: %d" },
    PICKER_BEST_FMT = { enUS = "%s Best: %d", esES = "%s Récord: %d" },
    MODE_POPUP_FMT = { enUS = "%s Mode", esES = "Modo %s" },
    POPUP_PTS_FMT = { enUS = "+%d", esES = "+%d" },
    POPUP_STREAK_FMT = { enUS = "STREAK x%d!", esES = "¡RACHA x%d!" },
    POPUP_PEAK_FMT = { enUS = "PEAK CLEARED! +%d", esES = "¡CIMA DESPEJADA! +%d" },
    POPUP_ALL_PEAKS = { enUS = "ALL PEAKS CLEARED!", esES = "¡TODAS LAS CIMAS!" },
    POPUP_WILD_READY = { enUS = "WILD ACTIVE!", esES = "¡COMODÍN ACTIVO!" },
    POPUP_NO_MOVES = { enUS = "NO MOVES LEFT!", esES = "¡No quedan movimientos!" },
    TUT_BANNER_CHAIN = { enUS = "Click the glowing card", esES = "Haz clic en la carta brillante" },
    TUT_BANNER_WRAP = { enUS = "Click the glowing King (K)", esES = "Haz clic en el Rey (K) brillante" },
    TUT_BANNER_WILD = { enUS = "Click the glowing Wild button", esES = "Pulsa el botón Comodín brillante" },
    RESULT_BEST_TITLE = { enUS = "New Best Score!", esES = "¡Nuevo récord!" },
    RESULT_WIN_TITLE = { enUS = "Peaks Cleared!", esES = "¡Cimas despejadas!" },
    RESULT_LOSS_TITLE = { enUS = "Out of Moves!", esES = "¡No quedan movimientos!" },
    RESULT_WIN_DETAIL_FMT = {
        enUS = "%s Mode · Score: %d\nBest Streak: x%d · Stock Left: %d\nBest (%s): %d",
        esES = "Modo %s · Puntos: %d\nMejor racha: x%d · Mazo restante: %d\nRécord (%s): %d",
    },
    RESULT_LOSS_DETAIL_FMT = {
        enUS = "%s Mode · Score: %d\nPeaks: %d/3 · Cards Cleared: %d/28\nBest Streak: x%d",
        esES = "Modo %s · Puntos: %d\nCimas: %d/3 · Cartas despejadas: %d/28\nMejor racha: x%d",
    },
    BTN_TRY_AGAIN = { enUS = "Try Again", esES = "Reintentar" },
}

ns.Peakcraft.L = ns.Locale.Register("Peakcraft", STRINGS)
