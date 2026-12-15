-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GlyphcraftTutorials: 5-step Nonogram tutorial covering clues, gaps, X-marks, cross-checking, and reveal.

local _, ns = ...

ns.Glyphcraft = ns.Glyphcraft or {}
local L = ns.Glyphcraft.L
local Game = ns.Glyphcraft.Game

local STEPS = {
    {
        title = L.TUT_STEP_1_TITLE,
        icon = Game.ICON_TEXTURE,
        prompt = L.TUT_STEP_1_PROMPT,
        guideText = L.TUT_STEP_1_GUIDE,
        highlightRowClues = { 3 },
        size = 5,
        rows = {
            "..#..",
            "..#..",
            "#####",
            "..#..",
            "..#..",
        },
        prefilled = {
            { 1, 3 },
            { 2, 3 },
            { 4, 3 },
            { 5, 3 },
        },
        premarked = {
            { 1, 1 },
            { 1, 2 },
            { 1, 4 },
            { 1, 5 },
            { 2, 1 },
            { 2, 2 },
            { 2, 4 },
            { 2, 5 },
            { 4, 1 },
            { 4, 2 },
            { 4, 4 },
            { 4, 5 },
            { 5, 1 },
            { 5, 2 },
            { 5, 4 },
            { 5, 5 },
        },
        requireRow = 3,
        requireMode = Game.BRUSH.FILL,
        highlightCells = {
            { 3, 1 },
            { 3, 2 },
            { 3, 3 },
            { 3, 4 },
            { 3, 5 },
        },
        goalType = "row_filled",
    },
    {
        title = L.TUT_STEP_2_TITLE,
        icon = Game.SCROLL_ICON,
        prompt = L.TUT_STEP_2_PROMPT,
        guideText = L.TUT_STEP_2_GUIDE,
        highlightRowClues = { 2 },
        size = 5,
        rows = {
            "..#..",
            "##.##",
            "..#..",
            "..#..",
            "..#..",
        },
        prefilled = {
            { 1, 3 },
            { 3, 3 },
            { 4, 3 },
            { 5, 3 },
        },
        premarked = {
            { 1, 1 },
            { 1, 2 },
            { 1, 4 },
            { 1, 5 },
            { 3, 1 },
            { 3, 2 },
            { 3, 4 },
            { 3, 5 },
            { 4, 1 },
            { 4, 2 },
            { 4, 4 },
            { 4, 5 },
            { 5, 1 },
            { 5, 2 },
            { 5, 4 },
            { 5, 5 },
        },
        requireRow = 2,
        requireCells = {
            { 2, 1 },
            { 2, 2 },
            { 2, 4 },
            { 2, 5 },
        },
        requireMode = Game.BRUSH.FILL,
        highlightCells = {
            { 2, 1 },
            { 2, 2 },
            { 2, 4 },
            { 2, 5 },
        },
        goalType = "row_filled",
    },
    {
        title = L.TUT_STEP_3_TITLE,
        icon = Game.RUNE_ICON,
        prompt = L.TUT_STEP_3_PROMPT,
        guideText = L.TUT_STEP_3_GUIDE,
        highlightRowClues = { 1 },
        size = 5,
        rows = {
            ".###.",
            "#####",
            "#####",
            ".###.",
            "..#..",
        },
        prefilled = {
            { 1, 2 },
            { 1, 3 },
            { 1, 4 },
            { 2, 1 },
            { 2, 2 },
            { 2, 3 },
            { 2, 4 },
            { 2, 5 },
            { 3, 1 },
            { 3, 2 },
            { 3, 3 },
            { 3, 4 },
            { 3, 5 },
            { 4, 2 },
            { 4, 3 },
            { 4, 4 },
            { 5, 3 },
        },
        premarked = {
            { 4, 1 },
            { 4, 5 },
            { 5, 1 },
            { 5, 2 },
            { 5, 4 },
            { 5, 5 },
        },
        requireCells = {
            { 1, 1 },
            { 1, 5 },
        },
        requireMode = Game.BRUSH.MARK,
        highlightCells = {
            { 1, 1 },
            { 1, 5 },
        },
        goalType = "cells_marked",
    },
    {
        title = L.TUT_STEP_4_TITLE,
        icon = Game.SCROLL_ICON,
        prompt = L.TUT_STEP_4_PROMPT,
        guideText = L.TUT_STEP_4_GUIDE,
        highlightRowClues = { 4 },
        highlightColClues = { 1, 5 },
        size = 5,
        rows = {
            "..#..",
            ".###.",
            ".###.",
            ".###.",
            "..#..",
        },
        prefilled = {
            { 1, 3 },
            { 2, 2 },
            { 2, 3 },
            { 2, 4 },
            { 3, 2 },
            { 3, 3 },
            { 3, 4 },
            { 5, 3 },
        },
        premarked = {
            { 1, 1 },
            { 1, 2 },
            { 1, 4 },
            { 1, 5 },
            { 2, 1 },
            { 2, 5 },
            { 3, 1 },
            { 3, 5 },
            { 4, 1 },
            { 4, 5 },
            { 5, 1 },
            { 5, 2 },
            { 5, 4 },
            { 5, 5 },
        },
        requireRow = 4,
        requireCells = {
            { 4, 2 },
            { 4, 3 },
            { 4, 4 },
        },
        requireMode = Game.BRUSH.FILL,
        highlightCells = {
            { 4, 2 },
            { 4, 3 },
            { 4, 4 },
        },
        goalType = "row_filled",
    },
    {
        title = L.TUT_STEP_5_TITLE,
        icon = Game.ICON_TEXTURE,
        revealIcon = "Interface\\Icons\\INV_Misc_Rune_01",
        prompt = L.TUT_STEP_5_PROMPT,
        guideText = L.TUT_STEP_5_GUIDE,
        highlightRowClues = { 1, 3, 5 },
        highlightColClues = { 3 },
        size = 5,
        rows = {
            "..#..",
            ".###.",
            "##.##",
            ".###.",
            "..#..",
        },
        prefilled = {
            { 2, 2 },
            { 2, 3 },
            { 2, 4 },
            { 3, 2 },
            { 3, 4 },
            { 4, 2 },
            { 4, 3 },
            { 4, 4 },
        },
        premarked = {
            { 1, 1 },
            { 1, 2 },
            { 1, 4 },
            { 1, 5 },
            { 2, 1 },
            { 2, 5 },
            { 4, 1 },
            { 4, 5 },
            { 5, 1 },
            { 5, 2 },
            { 5, 4 },
            { 5, 5 },
        },
        highlightCells = {
            { 1, 3 },
            { 3, 1 },
            { 3, 5 },
            { 5, 3 },
        },
        goalType = "solve",
    },
}

---@class GlyphcraftTutorials
local Tutorials = {}
ns.Glyphcraft.Tutorials = Tutorials

local function RefreshLocale()
    for i, step in ipairs(STEPS) do
        step.title = L["TUT_STEP_" .. i .. "_TITLE"]
        step.prompt = L["TUT_STEP_" .. i .. "_PROMPT"]
        step.guideText = L["TUT_STEP_" .. i .. "_GUIDE"]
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
