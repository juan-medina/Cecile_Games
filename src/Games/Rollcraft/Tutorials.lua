-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RollcraftTutorials: 3-step mechanics tutorial covering locking/rerolling, scoring, and relic drafting.

local _, ns = ...

ns.Rollcraft = ns.Rollcraft or {}
local L = ns.Rollcraft.L
local Game = ns.Rollcraft.Game

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = Game.ICON_TEXTURE,
        prompt = L.TUT_STEP_1_PROMPT,
        bannerText = L.TUT_BANNER_LOCK,
        secondBannerText = L.TUT_BANNER_REROLL,
        phase = "ROLLING",
        dice = { 5, 5, 5, 2, 6 },
        locked = { true, true, false, false, false },
        rerollsLeft = 2,
        handsLeft = 2,
        roundTarget = 150,
        requireAction = "lock_then_reroll",
        requireIdx = 3,
        stepPhase = "lock",
        scriptedReroll = { 5, 3 },
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = "Interface\\Icons\\INV_Misc_Rune_01",
        prompt = L.TUT_STEP_2_PROMPT,
        bannerText = L.TUT_BANNER_SCORE,
        phase = "ROLLING",
        dice = { 5, 5, 5, 5, 3 },
        locked = { true, true, true, true, false },
        rerollsLeft = 1,
        handsLeft = 2,
        roundTarget = 150,
        requireAction = "score",
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = "Interface\\Icons\\INV_Crown_01",
        prompt = L.TUT_STEP_3_PROMPT,
        bannerText = L.TUT_BANNER_RELIC,
        phase = "RELIC_PICK",
        dice = { 4, 4, 2, 6, 1 },
        round = 1,
        roundScore = 200,
        roundTarget = 150,
        pendingOffers = { "sixth_die", "ironforge_anvil", "elune_blessing" },
        requireAction = "pick_relic",
    },
}

---@class RollcraftTutorials
local Tutorials = {}
ns.Rollcraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
    STEPS[1].bannerText = L.TUT_BANNER_LOCK
    STEPS[1].secondBannerText = L.TUT_BANNER_REROLL
    STEPS[2].bannerText = L.TUT_BANNER_SCORE
    STEPS[3].bannerText = L.TUT_BANNER_RELIC
end

if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

---@return integer
function Tutorials.Count()
    return #STEPS
end

---@param idx integer
---@return table|nil
function Tutorials.Get(idx)
    return STEPS[idx]
end
