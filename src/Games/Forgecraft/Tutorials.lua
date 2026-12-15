-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- ForgecraftTutorials: Interactive 3-step mechanics tutorial (replayable, skippable).

local _, ns = ...

ns.Forgecraft = ns.Forgecraft or {}
local L = ns.Forgecraft.L

-- tiles: row-major tier grid (0 = empty, 1+ = TIERS index)
local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = 136241, -- Trade_BlackSmithing
        prompt = L.TUT_STEP_1_PROMPT,
        size = 3,
        tiles = {
            0,
            0,
            0,
            1,
            0,
            1,
            0,
            0,
            0,
        },
        requireDir = "RIGHT",
        goalType = "reach_tier",
        targetTier = 2,
        spawnAfterMove = false,
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = 133217, -- Copper Bar
        prompt = L.TUT_STEP_2_PROMPT,
        size = 3,
        tiles = {
            2,
            0,
            2,
            0,
            0,
            0,
            3,
            0,
            3,
        },
        requireDir = "LEFT",
        goalType = "double_merge",
        targetTier = 4,
        spawnAfterMove = false,
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = 133221, -- Mithril Bar
        prompt = L.TUT_STEP_3_PROMPT,
        size = 3,
        tiles = {
            4,
            0,
            0,
            3,
            0,
            3,
            0,
            0,
            0,
        },
        goalType = "reach_tier",
        targetTier = 5,
        spawnAfterMove = false,
    },
}

---@class ForgecraftTutorials
local Tutorials = {}
ns.Forgecraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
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
