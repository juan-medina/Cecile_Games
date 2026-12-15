-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TriadcraftTutorials: Interactive 3-step FFXIV Triple Triad tutorial (replayable, skippable).

local _, ns = ...

ns.Triadcraft = ns.Triadcraft or {}
local CARDS = ns.Triadcraft.CARDS

local STEPS = {
    {
        title = "Basic Capture",
        icon = 134167, -- Stormwind Champion
        prompt = "Click your card at the bottom, then click the glowing slot left of Kobold so your East 7 beats its West 4!",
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
        title = "Plus & Combo Chain",
        icon = 135862, -- Arcane Tactician icon
        prompt = "PLUS rule: match the same edge-sum on 2+ sides (3+7=10 and 4+6=10) to flip both cards AND trigger a COMBO chain!",
        ruleKey = "plus",
        fallenAce = false,
        targetCell = { 2, 2 },
        goalType = "plus_combo",
        board = {
            { r = 1, c = 2, card = { id = 101, name = "Flameguard", stars = 3, ranks = { 5, 5, 7, 5 }, icon = 135819 }, owner = "AI" },
            { r = 2, c = 3, card = { id = 102, name = "Frostweaver", stars = 3, ranks = { 4, 4, 8, 6 }, icon = 135848 }, owner = "AI" },
            { r = 3, c = 3, card = { id = 103, name = "Murloc", stars = 1, ranks = { 4, 5, 5, 5 }, icon = 134170 }, owner = "AI" },
        },
        playerHand = {
            { id = 104, name = "Arcane Tactician", stars = 3, ranks = { 3, 4, 5, 5 }, icon = 135862 },
        },
        aiHand = {},
    },
    {
        title = "Reverse Rule",
        icon = 134169, -- Kobold
        prompt = "REVERSE rule: lower numbers beat higher numbers! Place your 1-star Kobold in the glowing slot to capture both 5-star bosses!",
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
