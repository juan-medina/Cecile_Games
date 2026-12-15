-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- SapcraftTutorials: 3-step mechanics tutorial covering digging, flagging, and chording.

local _, ns = ...

ns.Sapcraft = ns.Sapcraft or {}
local L = ns.Sapcraft.L
local Game = ns.Sapcraft.Game

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = Game.PICK_ICON,
        prompt = L.TUT_STEP_1_PROMPT,
        bannerText = L.TUT_BANNER_CLICK,
        size = 5,
        mines = {
            { 4, 4 },
            { 5, 5 },
        },
        revealed = {},
        flagged = {},
        requireAction = "reveal",
        requireR = 2,
        requireC = 2,
        goalType = "reveal",
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = Game.FLAG_ICON,
        prompt = L.TUT_STEP_2_PROMPT,
        bannerText = L.TUT_BANNER_FLAG,
        size = 5,
        mines = {
            { 3, 3 },
        },
        revealed = {
            { 1, 1 },
            { 1, 2 },
            { 1, 3 },
            { 1, 4 },
            { 2, 1 },
            { 2, 2 },
            { 2, 3 },
            { 2, 4 },
            { 3, 1 },
            { 3, 2 },
            { 3, 4 },
            { 4, 1 },
            { 4, 2 },
            { 4, 3 },
            { 4, 4 },
        },
        flagged = {},
        requireAction = "flag",
        requireR = 3,
        requireC = 3,
        goalType = "flag",
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = Game.ICON_TEXTURE,
        prompt = L.TUT_STEP_3_PROMPT,
        bannerText = L.TUT_BANNER_CHORD,
        size = 5,
        mines = {
            { 2, 2 },
        },
        flagged = {
            { 2, 2 },
        },
        revealAllExcept = {
            { 2, 2 },
            { 1, 4 },
            { 2, 4 },
            { 3, 4 },
        },
        requireAction = "chord",
        requireR = 2,
        requireC = 3,
        goalType = "chord",
    },
}

---@class SapcraftTutorials
local Tutorials = {}
ns.Sapcraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
    end
    STEPS[1].bannerText = L.TUT_BANNER_CLICK
    STEPS[2].bannerText = L.TUT_BANNER_FLAG
    STEPS[3].bannerText = L.TUT_BANNER_CHORD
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
