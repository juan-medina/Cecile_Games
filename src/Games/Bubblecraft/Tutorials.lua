-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- BubblecraftTutorials: Interactive 3-step mechanics tutorial (replayable, skippable).

local _, ns = ...

ns.Bubblecraft = ns.Bubblecraft or {}
local L = ns.Bubblecraft.L

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = "bubble_1",
        prompt = L.TUT_STEP_1_PROMPT,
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
        title = L.TUT_STEP_2_TITLE,
        icon = "bubble_4",
        prompt = L.TUT_STEP_2_PROMPT,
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
        title = L.TUT_STEP_3_TITLE,
        icon = "bubble_3",
        prompt = L.TUT_STEP_3_PROMPT,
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

---@class BubblecraftTutorials
local Tutorials = {}
ns.Bubblecraft.Tutorials = Tutorials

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
