-- Forgecraft: Interactive 3-step mechanics tutorial (replayable, skippable).
-- Steps teach: 1) Merging identical relics, 2) Simultaneous chain forging, 3) 2-step rarity planning.

local _, ns = ...

ns.Forgecraft = ns.Forgecraft or {}
local Tutorials = {}
ns.Forgecraft.Tutorials = Tutorials

-- tiles: row-major tier grid (0 = empty, 1+ = TIERS index)
local STEPS = {
    {
        title = "Forge an Upgrade",
        icon = 136241, -- Trade_BlackSmithing
        prompt = "Drag right across the forge to merge two Rough Stones (2) into Copper Ore (4)!",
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
        title = "Chain Forging",
        icon = 133217, -- Copper Bar
        prompt = "Every relic slides at once! Drag left across the forge to forge a Copper Bar (8) and an Iron Bar (16) together!",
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
        title = "Forge an Uncommon",
        icon = 133221, -- Mithril Bar
        prompt = "Plan two moves ahead: merge the Copper Bars (8) into an Iron Bar (16), then merge both Iron Bars into an Uncommon Mithril Bar (32)!",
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

function Tutorials.Count()
    return #STEPS
end

function Tutorials.Get(idx)
    return STEPS[idx]
end
