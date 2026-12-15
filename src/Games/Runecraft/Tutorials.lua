-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RunecraftTutorials: Interactive 7-step mechanics tutorial (replayable, skippable).

local _, ns = ...

local M_ALL = { striped = true, wrapped = true, rainbow = true }

ns.Runecraft = ns.Runecraft or {}
local L = ns.Runecraft.L

---@class RunecraftTutorials
local Tutorials = {}
ns.Runecraft.Tutorials = Tutorials

Tutorials.TUTORIAL = {
    title = L.TUT_TITLE,
    icon = "rune_1",
    steps = {
        {
            title = L.TUT_STEP_1_TITLE,
            icon = "rune_1",
            prompt = L.TUT_STEP_1_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 1 3 4",
                "4 1 2 1 2",
                "2 3 4 2 3",
                "3 4 2 3 4",
            },
            from = { 2, 3 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_2_TITLE,
            icon = "stripe_h",
            prompt = L.TUT_STEP_2_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 1 3 4",
                "1 1 2 1 2",
                "2 3 4 2 3",
                "3 4 2 3 4",
            },
            from = { 2, 3 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_3_TITLE,
            icon = "stripe_h",
            prompt = L.TUT_STEP_3_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 1H 3 4",
                "4 1 2 1 2",
                "2 3 4 2 3",
                "3 4 2 3 4",
            },
            from = { 2, 3 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_4_TITLE,
            icon = "wrapped",
            prompt = L.TUT_STEP_4_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 1 3 4",
                "1 1 2 1 3",
                "2 4 1 2 4",
                "3 2 4 3 2",
            },
            from = { 3, 4 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_5_TITLE,
            icon = "wrapped",
            prompt = L.TUT_STEP_5_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 2 3 4",
                "4 1W 4H 2 3",
                "2 3 4 3 4",
                "3 4 2 4 2",
            },
            from = { 3, 2 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_6_TITLE,
            icon = "prismatic",
            prompt = L.TUT_STEP_6_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "2 3 4 2 3",
                "3 4 1 3 4",
                "1 1 2 1 1",
                "2 3 4 2 3",
                "3 4 2 3 4",
            },
            from = { 2, 3 },
            to = { 3, 3 },
        },
        {
            title = L.TUT_STEP_7_TITLE,
            icon = "prismatic",
            prompt = L.TUT_STEP_7_PROMPT,
            rows = 5,
            cols = 5,
            colors = 4,
            mechanics = M_ALL,
            pieces = {
                "1 3 4 1 2",
                "2 4 1 3 4",
                "3 2 R 1 3",
                "1 4 2 3 1",
                "2 1 3 4 2",
            },
            from = { 3, 3 },
            to = { 3, 4 },
        },
    },
}

local function RefreshLocale()
    local tut = Tutorials.TUTORIAL
    tut.title = L.TUT_TITLE
    for i, step in ipairs(tut.steps) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
end

if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

---@return table
function Tutorials.Get()
    return Tutorials.TUTORIAL
end

---@return integer
function Tutorials.Count()
    return #Tutorials.TUTORIAL.steps
end
