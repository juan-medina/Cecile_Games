-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TilecraftTutorials: Interactive 3-step tutorial definitions.

local _, ns = ...

ns.Tilecraft = ns.Tilecraft or {}
local L = ns.Tilecraft.L

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        prompt = L.TUT_STEP_1_PROMPT,
        size = 3,
        tiles = { 1, 2, 3, 4, 5, 6, 7, 0, 8 },
        requireIdx = 9,
        targetR = 3,
        targetC = 2,
        showNumbers = false,
    },
    {
        title = L.TUT_STEP_2_TITLE,
        prompt = L.TUT_STEP_2_PROMPT,
        size = 3,
        tiles = { 1, 2, 3, 4, 5, 6, 0, 7, 8 },
        requireIdx = 9,
        targetR = 3,
        targetC = 1,
        showNumbers = false,
    },
    {
        title = L.TUT_STEP_3_TITLE,
        prompt = L.TUT_STEP_3_PROMPT,
        size = 3,
        tiles = { 1, 2, 3, 4, 8, 5, 7, 0, 6 },
        showNumbers = true,
    },
}

---@class TilecraftTutorials
local Tutorials = {}
ns.Tilecraft.Tutorials = Tutorials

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
