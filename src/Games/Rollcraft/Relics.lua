-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RollcraftRelics: Pure Lua 5.1 catalog of 18 WoW Relics and passive scoring hooks.

local _, ns = ...

local random = math.random

local Util = ns.Util

ns.Rollcraft = ns.Rollcraft or {}
local L = ns.Rollcraft.L or (ns.Locale and ns.Locale.IDENTITY) or {}

---@class RollcraftRelic
---@field id string
---@field rarity string "uncommon"|"rare"|"epic"|"legendary"
---@field icon any
---@field nameKey string
---@field descKey string
---@field name? string
---@field desc? string
---@field diceBonus? integer
---@field rerollBonus? integer
---@field handBonus? integer

---@class RollcraftRelics
local Relics = {}
ns.Rollcraft.Relics = Relics

Relics.RARITY_COLORS = {
    uncommon = { 0.18, 0.90, 0.42, 0.95 },
    rare = { 0.24, 0.62, 1.00, 0.95 },
    epic = { 0.72, 0.36, 1.00, 0.98 },
    legendary = { 1.00, 0.56, 0.16, 1.00 },
}

Relics.RARITY_LABELS = {}
local function RefreshRarityLabels()
    Relics.RARITY_LABELS.uncommon = L.RARITY_UNCOMMON or "Uncommon"
    Relics.RARITY_LABELS.rare = L.RARITY_RARE or "Rare"
    Relics.RARITY_LABELS.epic = L.RARITY_EPIC or "Epic"
    Relics.RARITY_LABELS.legendary = L.RARITY_LEGENDARY or "Legendary"
end

---@type RollcraftRelic[]
Relics.LIST = {
    {
        id = "sixth_die",
        rarity = "epic",
        icon = "Interface\\Icons\\INV_Box_01",
        nameKey = "RELIC_SIXTH_DIE_NAME",
        descKey = "RELIC_SIXTH_DIE_DESC",
        diceBonus = 1,
    },
    {
        id = "lucky_coin",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_Misc_Key_03",
        nameKey = "RELIC_LUCKY_COIN_NAME",
        descKey = "RELIC_LUCKY_COIN_DESC",
        rerollBonus = 1,
    },
    {
        id = "extra_hand",
        rarity = "epic",
        icon = "Interface\\Icons\\INV_Misc_Candle_02",
        nameKey = "RELIC_EXTRA_HAND_NAME",
        descKey = "RELIC_EXTRA_HAND_DESC",
        handBonus = 1,
    },
    {
        id = "hearthstone_charm",
        rarity = "uncommon",
        icon = "Interface\\Icons\\INV_Misc_Rune_01",
        nameKey = "RELIC_HEARTH_NAME",
        descKey = "RELIC_HEARTH_DESC",
    },
    {
        id = "elune_blessing",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_Potion_54",
        nameKey = "RELIC_ELUNE_NAME",
        descKey = "RELIC_ELUNE_DESC",
    },
    {
        id = "crimson_crest",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_BannerPVP_01",
        nameKey = "RELIC_CRIMSON_NAME",
        descKey = "RELIC_CRIMSON_DESC",
    },
    {
        id = "murloc_pearl",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_Drink_05",
        nameKey = "RELIC_MURLOC_NAME",
        descKey = "RELIC_MURLOC_DESC",
    },
    {
        id = "tidesage_totem",
        rarity = "uncommon",
        icon = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01",
        nameKey = "RELIC_TIDESAGE_NAME",
        descKey = "RELIC_TIDESAGE_DESC",
    },
    {
        id = "berserker_tusk",
        rarity = "uncommon",
        icon = "Interface\\Icons\\INV_Axe_04",
        nameKey = "RELIC_BERSERKER_NAME",
        descKey = "RELIC_BERSERKER_DESC",
    },
    {
        id = "ironforge_anvil",
        rarity = "uncommon",
        icon = 136241,
        nameKey = "RELIC_ANVIL_NAME",
        descKey = "RELIC_ANVIL_DESC",
    },
    {
        id = "dalaran_sigil",
        rarity = "rare",
        icon = 135862,
        nameKey = "RELIC_DALARAN_NAME",
        descKey = "RELIC_DALARAN_DESC",
    },
    {
        id = "stormwind_compass",
        rarity = "epic",
        icon = 134269,
        nameKey = "RELIC_STORMWIND_NAME",
        descKey = "RELIC_STORMWIND_DESC",
    },
    {
        id = "doomhammer_shard",
        rarity = "legendary",
        icon = 135275,
        nameKey = "RELIC_DOOMHAMMER_NAME",
        descKey = "RELIC_DOOMHAMMER_DESC",
    },
    {
        id = "ambush_dagger",
        rarity = "epic",
        icon = "Interface\\Icons\\INV_Sword_39",
        nameKey = "RELIC_AMBUSH_NAME",
        descKey = "RELIC_AMBUSH_DESC",
    },
    {
        id = "last_stand_aegis",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_Shield_04",
        nameKey = "RELIC_AEGIS_NAME",
        descKey = "RELIC_AEGIS_DESC",
    },
    {
        id = "darkmoon_crown",
        rarity = "epic",
        icon = "Interface\\Icons\\INV_Crown_01",
        nameKey = "RELIC_CROWN_NAME",
        descKey = "RELIC_CROWN_DESC",
    },
    {
        id = "shadow_helm",
        rarity = "rare",
        icon = "Interface\\Icons\\INV_Helmet_03",
        nameKey = "RELIC_SHADOW_NAME",
        descKey = "RELIC_SHADOW_DESC",
    },
    {
        id = "sulfuras_ember",
        rarity = "legendary",
        icon = 135350,
        nameKey = "RELIC_SULFURAS_NAME",
        descKey = "RELIC_SULFURAS_DESC",
    },
}

local BY_ID = {}
for _, r in ipairs(Relics.LIST) do
    BY_ID[r.id] = r
end

local function RefreshLocale()
    RefreshRarityLabels()
    for _, r in ipairs(Relics.LIST) do
        r.name = L[r.nameKey] or r.id
        r.desc = L[r.descKey] or ""
    end
end
RefreshLocale()
if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

---@param id? string
---@return RollcraftRelic|nil
function Relics.GetById(id)
    if type(id) ~= "string" then return nil end
    return BY_ID[id]
end

---@param ownedMap table<string, boolean>
---@param count? integer
---@param rng? fun(lo: integer, hi: integer): integer
---@return string[]
function Relics.RollOffers(ownedMap, count, rng)
    count = count or 3
    local pool = {}
    for _, r in ipairs(Relics.LIST) do
        if not ownedMap or not ownedMap[r.id] then pool[#pool + 1] = r.id end
    end
    Util.Shuffle(pool, rng or random)
    local offers = {}
    for i = 1, count do
        if pool[i] then offers[#offers + 1] = pool[i] end
    end
    return offers
end

---@param relicId string
---@param ctx table
---@return integer addChips, number addMult, number multFactor, boolean triggered
function Relics.EvaluateEffect(relicId, ctx)
    if relicId == "hearthstone_charm" then
        return 35, 0, 1.0, true
    elseif relicId == "elune_blessing" then
        return 0, 1.0, 1.0, true
    elseif relicId == "crimson_crest" then
        if ctx.scoredSixes > 0 then return 20 * ctx.scoredSixes, 0.5 * ctx.scoredSixes, 1.0, true end
    elseif relicId == "murloc_pearl" then
        if ctx.scoredOnes > 0 then return 25 * ctx.scoredOnes, 0.5 * ctx.scoredOnes, 1.0, true end
    elseif relicId == "tidesage_totem" then
        if ctx.evenCount > 0 then return 15 * ctx.evenCount, 0, 1.0, true end
    elseif relicId == "berserker_tusk" then
        if ctx.oddCount > 0 then return 0, 0.4 * ctx.oddCount, 1.0, true end
    elseif relicId == "ironforge_anvil" then
        if ctx.handId == "one_pair" or ctx.handId == "two_pair" then return 60, 1.5, 1.0, true end
    elseif relicId == "dalaran_sigil" then
        if ctx.handId == "three_kind" or ctx.handId == "full_house" then return 0, 0, 1.5, true end
    elseif relicId == "stormwind_compass" then
        if ctx.handId == "small_straight" or ctx.handId == "large_straight" then return 80, 0, 1.6, true end
    elseif relicId == "doomhammer_shard" then
        if ctx.handId == "four_kind" or ctx.handId == "five_kind" then return 0, 0, 2.0, true end
    elseif relicId == "ambush_dagger" then
        if ctx.rerollsUsed == 0 then return 0, 0, 1.75, true end
    elseif relicId == "last_stand_aegis" then
        if ctx.rerollsLeft == 0 then return 50, 1.5, 1.0, true end
    elseif relicId == "darkmoon_crown" then
        if ctx.diceSum >= 22 then return 0, 0, 1.5, true end
    elseif relicId == "shadow_helm" then
        if ctx.diceSum <= 14 then return 90, 0, 1.5, true end
    elseif relicId == "sulfuras_ember" then
        if ctx.lockedCount > 0 then return 0, 0.5 * ctx.lockedCount, 1.0, true end
    end
    return 0, 0, 1.0, false
end
