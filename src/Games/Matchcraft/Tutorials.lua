-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftTutorials: Interactive 2-step tutorial definitions.

local _, ns = ...

ns.Matchcraft = ns.Matchcraft or {}
local L = ns.Matchcraft.L

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        prompt = L.TUT_STEP_1_PROMPT,
        rows = 2,
        cols = 2,
        layout = { 1, 2, 2, 1 },
        pairs = {
            { displayID = 384, name = L.CREATURE_384 },
            { displayID = 441, name = L.CREATURE_441 },
        },
    },
    {
        title = L.TUT_STEP_2_TITLE,
        prompt = L.TUT_STEP_2_PROMPT,
        rows = 2,
        cols = 3,
        layout = { 1, 2, 3, 2, 3, 1 },
        pairs = {
            { displayID = 11121, name = L.CREATURE_11121 },
            { displayID = 8570, name = L.CREATURE_8570 },
            { displayID = 856, name = L.CREATURE_856 },
        },
    },
}

---@class MatchcraftTutorials
local Tutorials = {}
ns.Matchcraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
        for _, p in ipairs(step.pairs or {}) do
            local key = "CREATURE_" .. tostring(p.displayID)
            if L[key] ~= key then p.name = L[key] end
        end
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
