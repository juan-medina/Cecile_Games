-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- BubblecraftTutorials: Interactive 3-step mechanics tutorial (replayable, skippable).

local _, ns = ...

local STEPS = {
    {
        title = "Aim & Match 3",
        icon = "bubble_1",
        prompt = "Move your mouse to aim and left-click to fire. Match 3+ Ruby Orbs in the glowing spot!",
        colors = 4,
        currentColor = 1,
        nextColor = 2,
        targetCell = { 2, 4 },
        goalType = "match",
        fullPreview = false,
        rowsData = {
            "0 0 2 1 1 4 0 0",
        },
    },
    {
        title = "Wall Bank Shot",
        icon = "bubble_4",
        prompt = "Shots bounce off the side walls! Aim at the right wall to bank your Sapphire Orb into the glowing spot.",
        colors = 4,
        currentColor = 4,
        nextColor = 1,
        targetCell = { 2, 6 },
        goalType = "bank_match",
        fullPreview = true,
        rowsData = {
            "1 2 2 2 4 4 2 1",
            "0 0 1 2 1 0 0",
            "0 0 0 0 2 1 0 0",
            "0 0 0 0 1 0 0",
        },
    },
    {
        title = "Drop an Avalanche",
        icon = "bubble_3",
        prompt = "Orbs cut off from the ceiling drop for huge bonus points! Pop the Emerald Orbs to drop the hanging cluster.",
        colors = 4,
        currentColor = 3,
        nextColor = 2,
        targetCell = { 2, 4 },
        goalType = "drop",
        minDrops = 3,
        fullPreview = false,
        rowsData = {
            "0 0 0 3 3 0 0 0",
            "0 0 0 0 1 2 0",
            "0 0 0 0 0 4 1 0",
            "0 0 0 0 0 2 0",
        },
    },
}

ns.Bubblecraft = ns.Bubblecraft or {}

---@class BubblecraftTutorials
local Tutorials = {}
ns.Bubblecraft.Tutorials = Tutorials

---@return integer
function Tutorials.Count()
    return #STEPS
end

---@param idx integer
---@return table|nil
function Tutorials.Get(idx)
    return STEPS[idx]
end
