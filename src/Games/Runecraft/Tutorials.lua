-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RunecraftTutorials: Interactive 7-step mechanics tutorial (replayable, skippable).

local _, ns = ...

local M_ALL = { striped = true, wrapped = true, rainbow = true }

ns.Runecraft = ns.Runecraft or {}

---@class RunecraftTutorials
local Tutorials = {}
ns.Runecraft.Tutorials = Tutorials

Tutorials.TUTORIAL = {
    title = "Runecraft Mechanics",
    icon = "rune_1",
    steps = {
        {
            title = "Rune Alignment",
            icon = "rune_1",
            prompt = "Swap the two highlighted runes to align 3 Fire Runes!",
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
            title = "Surge Runes",
            icon = "stripe_h",
            prompt = "Align 4 Fire Runes in a line to forge a Surge Rune!",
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
            title = "Surge Runes",
            icon = "stripe_h",
            prompt = "Match a Surge Rune with 2 same-element runes to blast the entire row or column!",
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
            title = "Nova Runes",
            icon = "wrapped",
            prompt = "Match an L or T shape of 5 runes to forge a Nova Rune (blasts 3x3 twice)!",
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
            title = "Special Combos",
            icon = "wrapped",
            prompt = "Swap any two special runes directly — try Nova + Surge for a huge Leyline Cross blast!",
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
            title = "Prismatic Core",
            icon = "prismatic",
            prompt = "Align 5 runes in a straight line to forge a Prismatic Core!",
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
            title = "Prismatic Core",
            icon = "prismatic",
            prompt = "Swap a Prismatic Core with any rune to clear every rune of that element on the board!",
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

---@return table
function Tutorials.Get()
    return Tutorials.TUTORIAL
end

---@return integer
function Tutorials.Count()
    return #Tutorials.TUTORIAL.steps
end
