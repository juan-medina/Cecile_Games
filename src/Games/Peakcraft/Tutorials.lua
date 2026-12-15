-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- PeakcraftTutorials: 3-step mechanics tutorial covering ±1 chaining, Ace-King wraps, and Hearthstone Wilds.

local _, ns = ...

ns.Peakcraft = ns.Peakcraft or {}
local L = ns.Peakcraft.L

local Media = ns.Util.MediaPath("Peakcraft")

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = Media("suit_flame"),
        prompt = L.TUT_STEP_1_PROMPT,
        bannerText = L.TUT_BANNER_CHAIN,
        cards = {
            { idx = 2, rank = 9, suit = 1, faceUp = false },
            { idx = 6, rank = 8, suit = 3, faceUp = true },
        },
        waste = { rank = 7, suit = 2 },
        stock = {},
        wildCharges = 0,
        requireAction = "any_card",
        goalType = "clear",
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = Media("suit_sun"),
        prompt = L.TUT_STEP_2_PROMPT,
        bannerText = L.TUT_BANNER_WRAP,
        cards = {
            { idx = 2, rank = 13, suit = 3, faceUp = true },
        },
        waste = { rank = 1, suit = 4 },
        stock = {},
        wildCharges = 0,
        requireAction = "card",
        requireIdx = 2,
        goalType = "clear",
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = Media("wild_hearth"),
        prompt = L.TUT_STEP_3_PROMPT,
        bannerText = L.TUT_BANNER_WILD,
        afterWildBanner = L.TUT_BANNER_CHAIN,
        cards = {
            { idx = 2, rank = 9, suit = 2, faceUp = true },
        },
        waste = { rank = 4, suit = 1 },
        stock = {},
        wildCharges = 1,
        streak = 3,
        requireAction = "wild",
        afterWildIdx = 2,
        goalType = "clear",
    },
}

---@class PeakcraftTutorials
local Tutorials = {}
ns.Peakcraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
    STEPS[1].bannerText = L.TUT_BANNER_CHAIN
    STEPS[2].bannerText = L.TUT_BANNER_WRAP
    STEPS[3].bannerText = L.TUT_BANNER_WILD
    STEPS[3].afterWildBanner = L.TUT_BANNER_CHAIN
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
