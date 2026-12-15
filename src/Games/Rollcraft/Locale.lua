-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RollcraftLocale: Localization strings for Rollcraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Rollcraft = ns.Rollcraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Rollcraft", esES = "Rollcraft" },
    SHORT_DESC = {
        enUS = "Roll runed tavern dice across 8 rounds, chain poker hands, and draft WoW Relics to stack multipliers.",
        esES = "Lanza dados rúnicos en 8 rondas, forma manos de póker y elige reliquias para multiplicar tus puntos.",
    },
    TUT_OFFER_BODY = {
        enUS = "Roll 5 runed dice, lock the ones you want to keep, and beat each round's target score!\n\n"
            .. "Draft powerful Relics between rounds. Would you like a quick tutorial?",
        esES = "¡Lanza 5 dados rúnicos, bloquea los que quieras conservar y supera el objetivo de cada ronda!\n\n"
            .. "Elige poderosas reliquias entre rondas. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Rollcraft!\n\nTip: hover the Hand Guide in the sidebar anytime to check base Chips and Multipliers.",
        esES = "¡Ya dominas Rollcraft!\n\nConsejo: pasa el ratón por la Guía de manos en la barra lateral para consultar fichas y multiplicadores.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Follow the glowing die, button, or Relic card to learn locking, scoring, and drafting!",
        esES = "¡Sigue el dado, el botón o la carta de reliquia brillante para aprender a bloquear, puntuar y elegir reliquias!",
    },

    -- Tutorial steps
    TUT_STEP_1_TITLE = { enUS = "Lock & Reroll", esES = "Bloquea y relanza" },
    TUT_STEP_1_PROMPT = {
        enUS = "Click the glowing 5 die to lock it, then click Reroll to hunt for a Four of a Kind!",
        esES = "¡Haz clic en el dado 5 brillante para bloquearlo y pulsa Relanzar para buscar un póker!",
    },
    TUT_STEP_2_TITLE = { enUS = "Score Your Hand", esES = "Puntúa tu mano" },
    TUT_STEP_2_PROMPT = {
        enUS = "Look at your live hand preview below the dice, then click Score Hand to clear the round!",
        esES = "Mira la vista previa de tu mano bajo los dados y pulsa Puntuar mano para superar la ronda.",
    },
    TUT_STEP_3_TITLE = { enUS = "Draft a Relic", esES = "Elige una reliquia" },
    TUT_STEP_3_PROMPT = {
        enUS = "Between rounds, choose 1 of 3 Relics to stack permanent passives and multipliers!",
        esES = "¡Entre rondas, elige 1 de 3 reliquias para acumular pasivas y multiplicadores permanentes!",
    },
    TUT_BANNER_LOCK = { enUS = "Click the glowing 5 die to lock it", esES = "Haz clic en el dado 5 brillante para bloquearlo" },
    TUT_BANNER_REROLL = { enUS = "Click the glowing Reroll button", esES = "Pulsa el botón Relanzar brillante" },
    TUT_BANNER_SCORE = { enUS = "Click the glowing Score Hand button", esES = "Pulsa el botón Puntuar mano brillante" },
    TUT_BANNER_RELIC = { enUS = "Pick any Relic card to equip it", esES = "Elige cualquier carta de reliquia" },

    -- Difficulties & sidebar
    HDR_DIFF = { enUS = "DIFFICULTY", esES = "DIFICULTAD" },
    DIFF_TAVERN = { enUS = "Tavern", esES = "Taberna" },
    DIFF_HEROIC = { enUS = "Heroic", esES = "Heroico" },
    DIFF_MYTHIC = { enUS = "Mythic", esES = "Mítico" },
    STAT_SCORE = { enUS = "SCORE", esES = "PUNTOS" },
    STAT_ROUND = { enUS = "ROUND", esES = "RONDA" },
    STAT_BEST_HAND = { enUS = "BEST HAND", esES = "MEJOR MANO" },
    BTN_HAND_GUIDE = { enUS = "Hand Guide", esES = "Guía de manos" },
    GUIDE_TT_TITLE = { enUS = "Rollcraft Scoring Hands", esES = "Manos de Rollcraft" },
    GUIDE_TT_HINT = { enUS = "Scored dice pips add to base Chips.", esES = "Los puntos de los dados puntuados se suman a las fichas." },
    GUIDE_LINE_FMT = { enUS = "%s: %d × %.1f", esES = "%s: %d × %.1f" },
    TOP_DIFF_FMT = { enUS = "TOP %s RUNS", esES = "MEJORES · %s" },
    WINS_FMT = { enUS = "Wins: %d", esES = "Victorias: %d" },
    EMPTY_RUNS = { enUS = "No finished runs yet", esES = "Aún no hay partidas terminadas" },
    TOP_ENTRY_LEFT_FMT = { enUS = "#%d  %d", esES = "#%d  %d" },
    TOP_ENTRY_RIGHT_FMT = { enUS = "R%d/%d", esES = "R%d/%d" },
    BTN_NEW_RUN = { enUS = "New Run", esES = "Nueva partida" },

    -- Hands
    HAND_FIVE_KIND = { enUS = "Five of a Kind", esES = "Repóker" },
    HAND_LARGE_STRAIGHT = { enUS = "Large Straight", esES = "Escalera mayor" },
    HAND_FOUR_KIND = { enUS = "Four of a Kind", esES = "Póker" },
    HAND_FULL_HOUSE = { enUS = "Full House", esES = "Full" },
    HAND_SMALL_STRAIGHT = { enUS = "Small Straight", esES = "Escalera menor" },
    HAND_THREE_KIND = { enUS = "Three of a Kind", esES = "Trío" },
    HAND_TWO_PAIR = { enUS = "Two Pair", esES = "Doble pareja" },
    HAND_ONE_PAIR = { enUS = "One Pair", esES = "Pareja" },
    HAND_HIGH_DIE = { enUS = "High Die", esES = "Dado alto" },

    -- Stage HUD & actions
    ROUND_BANNER_FMT = { enUS = "ROUND %d / %d", esES = "RONDA %d / %d" },
    ROUND_PROGRESS_FMT = { enUS = "%d / %d", esES = "%d / %d" },
    HANDS_LEFT_FMT = { enUS = "Hands: %d", esES = "Manos: %d" },
    RELICS_LABEL = { enUS = "RELICS", esES = "RELIQUIAS" },
    RELIC_SLOT_EMPTY = { enUS = "Empty Relic Socket", esES = "Ranura de reliquia vacía" },
    RELIC_SLOT_HINT = { enUS = "Clear rounds to draft tavern Relics.", esES = "Supera rondas para conseguir reliquias." },
    DIE_HELD = { enUS = "HELD", esES = "FIJO" },
    PREVIEW_CALC_FMT = { enUS = "%s  ·  %d × %.1f = %d", esES = "%s  ·  %d × %.1f = %d" },
    PREVIEW_RELICS_FMT = { enUS = "+%d Relics active", esES = "+%d reliquias activas" },
    BTN_REROLL_FMT = { enUS = "Reroll (%d)", esES = "Relanzar (%d)" },
    BTN_SCORE_HAND = { enUS = "Score Hand", esES = "Puntuar mano" },
    RELIC_PICK_TITLE = { enUS = "ROUND CLEARED — CHOOSE A RELIC", esES = "RONDA SUPERADA — ELIGE UNA RELIQUIA" },
    RELIC_PICK_SUB = { enUS = "Select 1 passive Relic for the rest of your run", esES = "Elige 1 reliquia pasiva para el resto de la partida" },

    -- Rarities
    RARITY_UNCOMMON = { enUS = "Uncommon", esES = "Poco común" },
    RARITY_RARE = { enUS = "Rare", esES = "Rara" },
    RARITY_EPIC = { enUS = "Epic", esES = "Épica" },
    RARITY_LEGENDARY = { enUS = "Legendary", esES = "Legendaria" },

    -- 18 Relics
    RELIC_SIXTH_DIE_NAME = { enUS = "Loaded Sixth Die", esES = "Sexto dado cargado" },
    RELIC_SIXTH_DIE_DESC = { enUS = "Roll 6 dice each hand instead of 5.", esES = "Lanza 6 dados por mano en lugar de 5." },
    RELIC_LUCKY_COIN_NAME = { enUS = "Lucky Tavern Coin", esES = "Moneda de la suerte" },
    RELIC_LUCKY_COIN_DESC = { enUS = "+1 Reroll on every hand.", esES = "+1 relanzamiento en cada mano." },
    RELIC_EXTRA_HAND_NAME = { enUS = "Chronomancer Watch", esES = "Reloj de cronomante" },
    RELIC_EXTRA_HAND_DESC = { enUS = "+1 Hand per round.", esES = "+1 mano por ronda." },
    RELIC_HEARTH_NAME = { enUS = "Hearthstone Charm", esES = "Amuleto de hogar" },
    RELIC_HEARTH_DESC = { enUS = "+35 Chips on every scored hand.", esES = "+35 fichas en cada mano puntuada." },
    RELIC_ELUNE_NAME = { enUS = "Blessing of Elune", esES = "Bendición de Elune" },
    RELIC_ELUNE_DESC = { enUS = "+1.0 Mult on every scored hand.", esES = "+1.0 mult. en cada mano puntuada." },
    RELIC_CRIMSON_NAME = { enUS = "Crimson War Banner", esES = "Estandarte carmesí" },
    RELIC_CRIMSON_DESC = { enUS = "Each scored 6 grants +20 Chips and +0.5 Mult.", esES = "Cada 6 puntuado da +20 fichas y +0.5 mult." },
    RELIC_MURLOC_NAME = { enUS = "Murloc Tide Pearl", esES = "Perla de múrloc" },
    RELIC_MURLOC_DESC = { enUS = "Each scored 1 grants +25 Chips and +0.5 Mult.", esES = "Cada 1 puntuado da +25 fichas y +0.5 mult." },
    RELIC_TIDESAGE_NAME = { enUS = "Tidesage Sapphire", esES = "Zafiro de sabio" },
    RELIC_TIDESAGE_DESC = { enUS = "+15 Chips for every even die (2, 4, 6).", esES = "+15 fichas por cada dado par (2, 4, 6)." },
    RELIC_BERSERKER_NAME = { enUS = "Berserker Cleaver", esES = "Hacha de rabioso" },
    RELIC_BERSERKER_DESC = { enUS = "+0.4 Mult for every odd die (1, 3, 5).", esES = "+0.4 mult. por cada dado impar (1, 3, 5)." },
    RELIC_ANVIL_NAME = { enUS = "Ironforge Anvil", esES = "Yunque de Forjaz" },
    RELIC_ANVIL_DESC = { enUS = "Pairs & Two Pairs gain +60 Chips and +1.5 Mult.", esES = "Parejas y dobles parejas ganan +60 fichas y +1.5 mult." },
    RELIC_DALARAN_NAME = { enUS = "Dalaran Frost Sigil", esES = "Sello de Dalaran" },
    RELIC_DALARAN_DESC = { enUS = "Three of a Kind & Full House gain ×1.5 Mult.", esES = "Tríos y fulls ganan ×1.5 mult." },
    RELIC_STORMWIND_NAME = { enUS = "Stormwind Compass", esES = "Brújula de Ventormenta" },
    RELIC_STORMWIND_DESC = { enUS = "Straights gain +80 Chips and ×1.6 Mult.", esES = "Las escaleras ganan +80 fichas y ×1.6 mult." },
    RELIC_DOOMHAMMER_NAME = { enUS = "Titan Forge Ember", esES = "Brasa de forja titánica" },
    RELIC_DOOMHAMMER_DESC = { enUS = "Four & Five of a Kind gain ×2.0 Mult.", esES = "Póker y repóker ganan ×2.0 mult." },
    RELIC_AMBUSH_NAME = { enUS = "Shadowfang Dagger", esES = "Daga Colmillo Oscuro" },
    RELIC_AMBUSH_DESC = { enUS = "×1.75 Mult if you score with 0 rerolls used.", esES = "×1.75 mult. si puntúas sin haber relanzado." },
    RELIC_AEGIS_NAME = { enUS = "Last Stand Aegis", esES = "Égida de último recurso" },
    RELIC_AEGIS_DESC = { enUS = "+50 Chips and +1.5 Mult when 0 rerolls remain.", esES = "+50 fichas y +1.5 mult. si quedan 0 relanzamientos." },
    RELIC_CROWN_NAME = { enUS = "Highlord's Crown", esES = "Corona de alto señor" },
    RELIC_CROWN_DESC = { enUS = "×1.5 Mult when total dice pips are 22 or higher.", esES = "×1.5 mult. cuando la suma de dados sea 22 o más." },
    RELIC_SHADOW_NAME = { enUS = "Twilight Cowl", esES = "Yelmo del Crepúsculo" },
    RELIC_SHADOW_DESC = {
        enUS = "+90 Chips and ×1.5 Mult when dice sum is 14 or less.",
        esES = "+90 fichas y ×1.5 mult. si la suma es 14 o menos.",
    },
    RELIC_SULFURAS_NAME = { enUS = "Sulfuras Core", esES = "Núcleo de Sulfuras" },
    RELIC_SULFURAS_DESC = { enUS = "+0.5 Mult for each locked die when scoring.", esES = "+0.5 mult. por cada dado bloqueado al puntuar." },

    -- Status, picker, popups & results
    STATUS_FMT = { enUS = "%s · Round %d/%d · %d pts", esES = "%s · Ronda %d/%d · %d pts" },
    PICKER_BEST_FMT = { enUS = "%s Best: %d", esES = "%s Récord: %d" },
    DIFF_POPUP_FMT = { enUS = "%s Mode", esES = "Modo %s" },
    POPUP_ROUND_CLEAR = { enUS = "ROUND CLEARED!", esES = "¡RONDA SUPERADA!" },
    POPUP_VICTORY = { enUS = "TAVERN CHAMPION!", esES = "¡CAMPEÓN DE LA TABERNA!" },
    POPUP_BUST = { enUS = "OUT OF HANDS!", esES = "¡SIN MANOS!" },
    RESULT_BEST_TITLE = { enUS = "New High Score!", esES = "¡Nuevo récord!" },
    RESULT_WIN_TITLE = { enUS = "Tavern Conquered!", esES = "¡Taberna conquistada!" },
    RESULT_LOSS_TITLE = { enUS = "Run Ended!", esES = "¡Fin de la partida!" },
    RESULT_WIN_DETAIL_FMT = {
        enUS = "%s Mode · All %d Rounds Cleared!\nTotal Score: %d · Best Hand: %d\nBest (%s): %d",
        esES = "Modo %s · ¡%d rondas superadas!\nPuntos totales: %d · Mejor mano: %d\nRécord (%s): %d",
    },
    RESULT_LOSS_DETAIL_FMT = {
        enUS = "%s Mode · Reached Round %d/%d\nRound Score: %d / %d\nTotal Score: %d · Best Hand: %d",
        esES = "Modo %s · Ronda alcanzada %d/%d\nPuntos ronda: %d / %d\nPuntos totales: %d · Mejor mano: %d",
    },
    BTN_TRY_AGAIN = { enUS = "Try Again", esES = "Reintentar" },
}

ns.Rollcraft.L = ns.Locale.Register("Rollcraft", STRINGS)
