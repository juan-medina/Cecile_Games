-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TilecraftTutorials: Interactive 3-step tutorial definitions.

local _, ns = ...

local STEPS = {
    {
        title = "Slide a Tile",
        prompt = "Click or drag the highlighted tile to slide it into the empty space.",
        size = 3,
        tiles = { 1, 2, 3, 4, 5, 6, 7, 0, 8 },
        requireIdx = 9,
        targetR = 3,
        targetC = 2,
        showNumbers = false,
    },
    {
        title = "Slide a Full Row",
        prompt = "Click any tile in the same row or column as the gap to slide the whole line at once!",
        size = 3,
        tiles = { 1, 2, 3, 4, 5, 6, 0, 7, 8 },
        requireIdx = 9,
        targetR = 3,
        targetC = 1,
        showNumbers = false,
    },
    {
        title = "Complete the Picture",
        prompt = "Slide the last 3 tiles into place to restore the image. Numbers show each piece's target spot.",
        size = 3,
        tiles = { 1, 2, 3, 4, 8, 5, 7, 0, 6 },
        showNumbers = true,
    },
}

ns.Tilecraft = ns.Tilecraft or {}

---@class TilecraftTutorials
local Tutorials = {}
ns.Tilecraft.Tutorials = Tutorials

---@return integer
function Tutorials.Count()
    return #STEPS
end

---@param idx integer
---@return table|nil
function Tutorials.Get(idx)
    return STEPS[idx]
end
