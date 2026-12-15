-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TriadcraftLocale: Localization strings for Triadcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Triadcraft = ns.Triadcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Triadcraft", esES = "Triadcraft" },
    SHORT_DESC = {
        enUS = "Triple Triad inspired by Final Fantasy with Azeroth cards, Plus/Same combos, Reverse, and Fallen Ace.",
        esES = "Triple Triad inspirado en Final Fantasy con cartas de Azeroth, combos Suma/Igual, Inverso y As caído.",
    },
    TUT_OFFER_BODY = {
        enUS = "Outscore your opponent on a 3x3 board using Azeroth hero & creature cards! "
            .. "Inspired by Final Fantasy's Triple Triad with Plus, Same, Combo, Reverse, and Fallen Ace rules.\n\n"
            .. "Would you like a quick tutorial?",
        esES = "Supera a tu rival en un tablero de 3x3 con cartas de héroes y criaturas de Azeroth. "
            .. "Inspirado en Triple Triad de Final Fantasy, con las reglas Suma, Igual, Combo, Inverso y As caído.\n\n"
            .. "¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Triple Triad rules!\n\nChoose an opponent difficulty and match rule to begin.",
        esES = "¡Ya dominas las reglas de Triple Triad!\n\nElige dificultad y regla para empezar.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Select a card from your hand, then click the glowing slot on the board!",
        esES = "¡Selecciona una carta de tu mano y haz clic en la casilla brillante del tablero!",
    },

    -- Difficulties & rules
    DIFF_NOVICE = { enUS = "Novice", esES = "Novato" },
    DIFF_ADEPT = { enUS = "Adept", esES = "Adepto" },
    DIFF_MASTER = { enUS = "Master", esES = "Maestro" },
    RULE_STANDARD = { enUS = "Standard", esES = "Estándar" },
    RULE_PLUS = { enUS = "Plus", esES = "Suma" },
    RULE_SAME = { enUS = "Same", esES = "Igual" },
    RULE_REVERSE = { enUS = "Reverse", esES = "Inverso" },
    RULE_DESC_STANDARD = {
        enUS = "Higher adjacent edge value captures enemy cards.",
        esES = "El valor adyacente más alto captura las cartas rivales.",
    },
    RULE_DESC_PLUS = {
        enUS = "2+ sides with equal edge-sums flip enemies & trigger Combo.",
        esES = "2 o más lados con la misma suma capturan sus cartas y activan Combo.",
    },
    RULE_DESC_SAME = {
        enUS = "2+ sides with matching edge values flip enemies & trigger Combo.",
        esES = "2 o más lados con valores iguales capturan sus cartas y activan Combo.",
    },
    RULE_DESC_REVERSE = {
        enUS = "Lower edge values capture higher values (1 beats A unless Fallen Ace).",
        esES = "Los valores bajos capturan a los altos (el 1 gana al As salvo con As caído).",
    },

    -- Sidebar & status
    HDR_OPPONENT = { enUS = "OPPONENT", esES = "RIVAL" },
    HDR_MATCH_RULE = { enUS = "MATCH RULE", esES = "REGLA DE PARTIDA" },
    FALLEN_ACE_ON = { enUS = "Fallen Ace: ON", esES = "As caído: SÍ" },
    FALLEN_ACE_OFF = { enUS = "Fallen Ace: OFF", esES = "As caído: NO" },
    FALLEN_ACE_HEADER_SUFFIX = { enUS = " + Fallen Ace", esES = " + As caído" },
    FALLEN_ACE_DESC_SUFFIX = { enUS = " Fallen Ace: 1 captures A!", esES = " As caído: ¡el 1 captura al As!" },
    SIDE_PLAYER_SCORE_FMT = { enUS = "YOU  %d", esES = "TÚ  %d" },
    SIDE_AI_SCORE_FMT = { enUS = "%d  AI", esES = "%d  IA" },
    SIDE_MATCH_COMPLETE = { enUS = "Match Complete", esES = "Partida terminada" },
    SIDE_YOUR_TURN = { enUS = "Your Turn — Pick a card & slot", esES = "Tu turno — Elige carta y casilla" },
    SIDE_AI_TURN = { enUS = "Opponent's Turn...", esES = "Turno del rival..." },
    RECORD_TITLE_FMT = { enUS = "RECORD · %s", esES = "HISTORIAL · %s" },
    RECORD_WDL_FMT = { enUS = "Wins: %d   Draws: %d   Losses: %d", esES = "Victorias: %d   Empates: %d   Derrotas: %d" },
    RECORD_STREAK_FMT = { enUS = "Win Streak: %d   Best: %d", esES = "Racha: %d   Mejor: %d" },
    BTN_NEW_MATCH = { enUS = "New Match", esES = "Nueva partida" },
    PICKER_STATS_FMT = { enUS = "%s: %dW-%dD-%dL", esES = "%s: %dV-%dE-%dD" },

    -- Result modal
    RESULT_DOMINANT_WIN = { enUS = "Dominant Victory!", esES = "¡Victoria aplastante!" },
    RESULT_VICTORY = { enUS = "Victory!", esES = "¡Victoria!" },
    RESULT_DRAW = { enUS = "Draw!", esES = "¡Empate!" },
    RESULT_DEFEAT = { enUS = "Defeat", esES = "Derrota" },
    RESULT_DETAIL_FMT = {
        enUS = "Mode: %s\nFinal Score: YOU %d — %d AI\nStreak: %d (Best: %d)",
        esES = "Modo: %s\nMarcador final: TÚ %d — %d IA\nRacha: %d (Mejor: %d)",
    },

    -- Board HUD, tooltips & popups
    OWNER_YOU = { enUS = "YOU", esES = "TÚ" },
    OWNER_AI = { enUS = "AI", esES = "IA" },
    CARD_RANKS_FMT = { enUS = "N:%s   E:%s   S:%s   W:%s", esES = "N:%s   E:%s   S:%s   O:%s" },
    HUD_PLAYER_SCORE_FMT = { enUS = "YOU (BLUE): %d", esES = "TÚ (AZUL): %d" },
    HUD_AI_SCORE_FMT = { enUS = "AI (RED): %d", esES = "IA (ROJO): %d" },
    TURN_YOURS = { enUS = "YOUR TURN", esES = "TU TURNO" },
    TURN_AI = { enUS = "AI THINKING...", esES = "IA PENSANDO..." },
    POPUP_PLAYED = { enUS = "PLAYED", esES = "JUGADA" },
    POPUP_AI_PLAYED = { enUS = "AI PLAYED", esES = "LA IA JUEGA" },
    POPUP_SAME = { enUS = "SAME!", esES = "¡IGUAL!" },
    POPUP_PLUS = { enUS = "PLUS!", esES = "¡SUMA!" },
    POPUP_COMBO = { enUS = "COMBO!", esES = "¡COMBO!" },
    POPUP_CAPTURED = { enUS = "CAPTURED!", esES = "¡CAPTURADA!" },
    POPUP_TRY_GLOWING = { enUS = "Try the glowing slot!", esES = "¡Prueba en la casilla brillante!" },

    -- Tutorials
    TUT_STEP_1_TITLE = { enUS = "Basic Capture", esES = "Captura básica" },
    TUT_STEP_1_PROMPT = {
        enUS = "Click your card at the bottom, then click the glowing slot left of Kobold so your East 7 beats its West 4!",
        esES = "Haz clic en tu carta de abajo y luego en la casilla brillante a la izquierda de Kóbold "
            .. "para que tu 7 de la derecha venza a su 4 de la izquierda.",
    },
    TUT_STEP_2_TITLE = { enUS = "Plus & Combo Chain", esES = "Suma y cadena de combo" },
    TUT_STEP_2_PROMPT = {
        enUS = "PLUS rule: match the same edge-sum on 2+ sides (3+7=10 and 4+6=10) to flip both cards AND trigger a COMBO chain!",
        esES = "Regla SUMA: iguala la suma en 2 o más lados (3+7=10 y 4+6=10) " .. "para capturar ambas cartas y activar una cadena de COMBO.",
    },
    TUT_STEP_3_TITLE = { enUS = "Reverse Rule", esES = "Regla Inverso" },
    TUT_STEP_3_PROMPT = {
        enUS = "REVERSE rule: lower numbers beat higher numbers! Place your 1-star Kobold in the glowing slot " .. "to capture both 5-star bosses!",
        esES = "Regla INVERSO: ¡los números bajos vencen a los altos! Coloca a tu Kóbold de 1 estrella "
            .. "en la casilla brillante para capturar a ambos jefes de 5 estrellas.",
    },
    TUT_CARD_101 = { enUS = "Flameguard", esES = "Guardia de llamas" },
    TUT_CARD_102 = { enUS = "Frostweaver", esES = "Tejeescarcha" },
    TUT_CARD_104 = { enUS = "Arcane Tactician", esES = "Táctico arcano" },

    -- Cards
    CARD_1 = { enUS = "Kobold", esES = "Kóbold" },
    CARD_2 = { enUS = "Murloc", esES = "Múrloc" },
    CARD_3 = { enUS = "Timber Wolf", esES = "Lobo gris" },
    CARD_4 = { enUS = "Webwood Spider", esES = "Araña Tejemadera" },
    CARD_5 = { enUS = "Grizzled Bear", esES = "Oso canoso" },
    CARD_6 = { enUS = "Imp", esES = "Diablillo" },
    CARD_7 = { enUS = "Raptor", esES = "Raptor" },
    CARD_8 = { enUS = "Hogger", esES = "Hogger" },
    CARD_9 = { enUS = "Voidwalker", esES = "Abisario" },
    CARD_10 = { enUS = "Water Elemental", esES = "Elemental de agua" },
    CARD_11 = { enUS = "Troll Shadow Hunter", esES = "Cazador de las Sombras trol" },
    CARD_12 = { enUS = "Stormwind Champion", esES = "Campeón de Ventormenta" },
    CARD_13 = { enUS = "Infernal", esES = "Infernal" },
    CARD_14 = { enUS = "Thrall", esES = "Thrall" },
    CARD_15 = { enUS = "Sylvanas", esES = "Sylvanas" },
    CARD_16 = { enUS = "Azure Drake", esES = "Draco azur" },
    CARD_17 = { enUS = "Ragnaros", esES = "Ragnaros" },
    CARD_18 = { enUS = "Onyxia", esES = "Onyxia" },
    CARD_19 = { enUS = "Alexstrasza", esES = "Alexstrasza" },
    CARD_20 = { enUS = "Kel'Thuzad", esES = "Kel'Thuzad" },
}

ns.Triadcraft.L = ns.Locale.Register("Triadcraft", STRINGS)
