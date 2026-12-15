-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- ForgecraftLocale: Localization strings for Forgecraft (enUS + esES for all Spanish clients).

local _, ns = ...

ns.Forgecraft = ns.Forgecraft or {}

---@type table<string, table<string, string>>
local STRINGS = {
    NAME = { enUS = "Forgecraft", esES = "Forgecraft" },
    SHORT_DESC = {
        enUS = "Slide and merge Azeroth relics from Rough Stone up to Legendary Sulfuras (2048).",
        esES = "Desliza y fusiona reliquias de Azeroth desde Piedra basta hasta la legendaria Sulfuras (2048).",
    },
    TUT_OFFER_BODY = {
        enUS = "Slide relics across the forge to merge matching pairs up the WoW rarity ladder — "
            .. "all the way to Legendary Sulfuras (2048)!\n\nChoose 3x3, 4x4, or 5x5 grids. Would you like a quick tutorial?",
        esES = "Desliza reliquias por la forja para fusionar parejas y subir por las rarezas de WoW "
            .. "hasta llegar a la legendaria Sulfuras (2048).\n\nElige tableros de 3x3, 4x4 o 5x5. ¿Quieres ver un tutorial?",
    },
    TUT_COMPLETE_BODY = {
        enUS = "You've mastered Forgecraft!\n\nDrag across the forge (or use the sidebar arrows) to begin.",
        esES = "¡Ya dominas Forgecraft!\n\nArrastra por la forja (o usa las flechas laterales) para empezar.",
    },
    TUT_GUIDE_TEXT = {
        enUS = "Click and drag across the forge to slide relics!",
        esES = "¡Haz clic y arrastra por la forja para deslizar las reliquias!",
    },

    -- Sidebar & status
    HDR_FORGE_SIZE = { enUS = "FORGE SIZE", esES = "TAMAÑO" },
    STAT_SCORE = { enUS = "SCORE", esES = "PUNTOS" },
    NEW_RECORD = { enUS = "NEW RECORD!", esES = "¡NUEVO RÉCORD!" },
    STAT_BEST = { enUS = "BEST", esES = "RÉCORD" },
    STAT_MOVES = { enUS = "MOVES", esES = "MOVS." },
    HDR_HIGHEST_FORGED = { enUS = "HIGHEST FORGED", esES = "MEJOR RELIQUIA" },
    DRAG_HINT = { enUS = "Drag board or click arrows", esES = "Arrastra o usa las flechas" },
    BTN_NEW_FORGE = { enUS = "New Forge", esES = "Nueva forja" },
    PICKER_BEST_FMT = { enUS = "Best (%dx%d): %d", esES = "Récord (%dx%d): %d" },
    BEST_SIZE_FMT = { enUS = "BEST (%dx%d)", esES = "RÉCORD (%dx%d)" },
    TOP_SCORES_FMT = { enUS = "TOP SCORES · %dx%d", esES = "MEJORES · %dx%d" },
    SIZE_POPUP_FMT = { enUS = "%dx%d Forge", esES = "Forja %dx%d" },

    -- Result modal
    RESULT_RECORD_TITLE = { enUS = "New High Score!", esES = "¡Nuevo récord!" },
    RESULT_OVER_TITLE = { enUS = "Forge Full!", esES = "¡Forja llena!" },
    RESULT_DETAIL_FMT = {
        enUS = "Grid: %dx%d\nFinal Score: %d\nMoves: %d\nHighest Relic: %s (%d)\nBest Score: %d",
        esES = "Tablero: %dx%d\nPuntuación final: %d\nMovimientos: %d\nMejor reliquia: %s (%d)\nMejor puntuación: %d",
    },

    -- Board cues, tooltips & popups
    CUE_RIGHT = { enUS = ">>>  DRAG RIGHT  >>>", esES = ">>>  ARRASTRA A LA DERECHA  >>>" },
    CUE_LEFT = { enUS = "<<<  DRAG LEFT  <<<", esES = "<<<  ARRASTRA A LA IZQUIERDA  <<<" },
    CUE_UP = { enUS = "^^^  DRAG UP  ^^^", esES = "^^^  ARRASTRA ARRIBA  ^^^" },
    CUE_DOWN = { enUS = "vvv  DRAG DOWN  vvv", esES = "vvv  ARRASTRA ABAJO  vvv" },
    POPUP_SULFURAS_2048 = { enUS = "SULFURAS FORGED! (2048)", esES = "¡SULFURAS FORJADA! (2048)" },
    POPUP_TIER_NAME_FMT = { enUS = "%s!", esES = "¡%s!" },
    POPUP_NEW_TIER_FMT = { enUS = "NEW: %s (%d)", esES = "NUEVA: %s (%d)" },
    POPUP_FORGED = { enUS = "FORGED!", esES = "¡FORJADA!" },
    POPUP_TUT_RETRY = { enUS = "No merges left — retrying!", esES = "¡Sin fusiones — reintentando!" },
    POPUP_FORGE_FULL = { enUS = "FORGE FULL!", esES = "¡FORJA LLENA!" },
    TOOLTIP_RELIC_FMT = { enUS = "%s Relic", esES = "Reliquia %s" },
    TOOLTIP_MERGE_FMT = { enUS = "Merge two -> %s (%d)", esES = "Fusiona dos -> %s (%d)" },

    -- Tutorials
    TUT_STEP_1_TITLE = { enUS = "Forge an Upgrade", esES = "Forja una mejora" },
    TUT_STEP_1_PROMPT = {
        enUS = "Drag right across the forge to merge two Rough Stones (2) into Copper Ore (4)!",
        esES = "¡Arrastra a la derecha para fusionar dos Piedras bastas (2) en Mena de cobre (4)!",
    },
    TUT_STEP_2_TITLE = { enUS = "Chain Forging", esES = "Forja en cadena" },
    TUT_STEP_2_PROMPT = {
        enUS = "Every relic slides at once! Drag left across the forge to forge a Copper Bar (8) and an Iron Bar (16) together!",
        esES = "¡Todas las reliquias se mueven a la vez! Arrastra a la izquierda "
            .. "para forjar una Barra de cobre (8) y una Barra de hierro (16) de golpe.",
    },
    TUT_STEP_3_TITLE = { enUS = "Forge an Uncommon", esES = "Forja una reliquia poco común" },
    TUT_STEP_3_PROMPT = {
        enUS = "Plan two moves ahead: merge Copper Bars (8) into an Iron Bar (16), "
            .. "then merge both Iron Bars into an Uncommon Mithril Bar (32)!",
        esES = "Planifica dos movimientos: fusiona Barras de cobre (8) en una Barra de hierro (16) "
            .. "y luego combínalas en una Barra de mitril poco común (32).",
    },

    -- Rarities & Relic Tiers
    RARITY_POOR = { enUS = "Poor", esES = "Pobre" },
    RARITY_COMMON = { enUS = "Common", esES = "Común" },
    RARITY_UNCOMMON = { enUS = "Uncommon", esES = "Poco común" },
    RARITY_RARE = { enUS = "Rare", esES = "Raro" },
    RARITY_EPIC = { enUS = "Epic", esES = "Épico" },
    RARITY_LEGENDARY = { enUS = "Legendary", esES = "Legendario" },
    RARITY_ARTIFACT = { enUS = "Artifact", esES = "Artefacto" },
    RARITY_MYTHIC = { enUS = "Mythic", esES = "Mítico" },

    TIER_1_NAME = { enUS = "Rough Stone", esES = "Piedra basta" },
    TIER_2_NAME = { enUS = "Copper Ore", esES = "Mena de cobre" },
    TIER_3_NAME = { enUS = "Copper Bar", esES = "Barra de cobre" },
    TIER_4_NAME = { enUS = "Iron Bar", esES = "Barra de hierro" },
    TIER_5_NAME = { enUS = "Mithril Bar", esES = "Barra de mitril" },
    TIER_6_NAME = { enUS = "Copper Shortsword", esES = "Espada corta de cobre" },
    TIER_7_NAME = { enUS = "Phantom Blade", esES = "Espada fantasma" },
    TIER_8_NAME = { enUS = "Elementium Bulwark", esES = "Baluarte de elementium" },
    TIER_9_NAME = { enUS = "Arcanite Reaper", esES = "Segadora de arcanita" },
    TIER_10_NAME = { enUS = "Crown of Destruction", esES = "Corona de destrucción" },
    TIER_11_NAME = { enUS = "Sulfuras", esES = "Sulfuras" },
    TIER_12_NAME = { enUS = "Thunderfury", esES = "Trueno Furioso" },
    TIER_13_NAME = { enUS = "Corrupted Ashbringer", esES = "Crematoria corrupta" },
}

ns.Forgecraft.L = ns.Locale.Register("Forgecraft", STRINGS)
