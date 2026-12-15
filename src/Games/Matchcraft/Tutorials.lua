-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftTutorials: Interactive 2-step tutorial definitions.

local _, ns = ...

local STEPS = {
    {
        title = "Match the Creatures",
        prompt = "Click two face-down cards to flip them and reveal 3D Azeroth creatures. Match both pairs!",
        rows = 2,
        cols = 2,
        layout = { 1, 2, 2, 1 },
        pairs = {
            { displayID = 384, name = "Hogger" },
            { displayID = 441, name = "Murloc" },
        },
    },
    {
        title = "Find All Three",
        prompt = "Remember where each creature hides and match all 3 pairs to complete the board!",
        rows = 2,
        cols = 3,
        layout = { 1, 2, 3, 2, 3, 1 },
        pairs = {
            { displayID = 11121, name = "Ragnaros" },
            { displayID = 8570, name = "Onyxia" },
            { displayID = 856, name = "Sheep" },
        },
    },
}

ns.Matchcraft = ns.Matchcraft or {}

---@class MatchcraftTutorials
local Tutorials = {}
ns.Matchcraft.Tutorials = Tutorials

---@return integer
function Tutorials.Count()
    return #STEPS
end

---@param idx integer
---@return table|nil
function Tutorials.Get(idx)
    return STEPS[idx]
end
