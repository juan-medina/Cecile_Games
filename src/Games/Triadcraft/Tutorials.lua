-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TriadcraftTutorials: 3-step Triple Triad tutorial inspired by Final Fantasy (replayable, skippable).

local _, ns = ...

ns.Triadcraft = ns.Triadcraft or {}
local L = ns.Triadcraft.L
local CARDS = ns.Triadcraft.CARDS

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = 134167, -- Stormwind Champion
        prompt = L.TUT_STEP_1_PROMPT,
        ruleKey = "standard",
        fallenAce = false,
        targetCell = { 2, 1 },
        goalType = "capture",
        board = {
            { r = 2, c = 2, card = CARDS[1], owner = "AI" },
        },
        playerHand = { CARDS[12] },
        aiHand = {},
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = 135862, -- Arcane Tactician icon
        prompt = L.TUT_STEP_2_PROMPT,
        ruleKey = "plus",
        fallenAce = false,
        targetCell = { 2, 2 },
        goalType = "plus_combo",
        board = {
            { r = 1, c = 2, card = { id = 101, name = L.TUT_CARD_101, stars = 3, ranks = { 5, 5, 7, 5 }, icon = 135819 }, owner = "AI" },
            { r = 2, c = 3, card = { id = 102, name = L.TUT_CARD_102, stars = 3, ranks = { 4, 4, 8, 6 }, icon = 135848 }, owner = "AI" },
            { r = 3, c = 3, card = { id = 103, name = L.CARD_2, stars = 1, ranks = { 4, 5, 5, 5 }, icon = 134170 }, owner = "AI" },
        },
        playerHand = {
            { id = 104, name = L.TUT_CARD_104, stars = 3, ranks = { 3, 4, 5, 5 }, icon = 135862 },
        },
        aiHand = {},
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = 134169, -- Kobold
        prompt = L.TUT_STEP_3_PROMPT,
        ruleKey = "reverse",
        fallenAce = false,
        targetCell = { 2, 2 },
        goalType = "reverse_double",
        board = {
            { r = 1, c = 2, card = CARDS[17], owner = "AI" },
            { r = 2, c = 1, card = CARDS[18], owner = "AI" },
        },
        playerHand = { CARDS[1] },
        aiHand = {},
    },
}

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
    STEPS[2].board[1].card.name = L.TUT_CARD_101
    STEPS[2].board[2].card.name = L.TUT_CARD_102
    STEPS[2].board[3].card.name = L.CARD_2
    STEPS[2].playerHand[1].name = L.TUT_CARD_104
end

if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

---@class TriadcraftTutorials
local Tutorials = {}
ns.Triadcraft.Tutorials = Tutorials

---@return integer
function Tutorials.Count()
    return #STEPS
end

---@param idx integer
---@return table|nil
function Tutorials.Get(idx)
    return STEPS[idx]
end
