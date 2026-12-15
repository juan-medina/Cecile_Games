-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- ForgecraftGame: Pure Lua 5.1 WoW-rarity relic-merging puzzle engine (no WoW API dependencies).

local _, ns = ...

local floor = math.floor
local random = math.random

local STATE = ns.STATE
local Util = ns.Util

ns.Forgecraft = ns.Forgecraft or {}
local L = ns.Forgecraft.L or (ns.Locale and ns.Locale.IDENTITY) or {}

local TIERS = {
    [1] = {
        value = 2,
        nameKey = "TIER_1_NAME",
        rarityKey = "RARITY_POOR",
        name = L.TIER_1_NAME or "Rough Stone",
        rarity = L.RARITY_POOR or "Poor",
        itemID = 2835,
        fallback = 135233,
        border = { 0.62, 0.62, 0.62 },
        bg = { 0.14, 0.15, 0.17 },
    },
    [2] = {
        value = 4,
        nameKey = "TIER_2_NAME",
        rarityKey = "RARITY_POOR",
        name = L.TIER_2_NAME or "Copper Ore",
        rarity = L.RARITY_POOR or "Poor",
        itemID = 2770,
        fallback = 134567,
        border = { 0.74, 0.60, 0.48 },
        bg = { 0.17, 0.15, 0.14 },
    },
    [3] = {
        value = 8,
        nameKey = "TIER_3_NAME",
        rarityKey = "RARITY_COMMON",
        name = L.TIER_3_NAME or "Copper Bar",
        rarity = L.RARITY_COMMON or "Common",
        itemID = 2840,
        fallback = 133217,
        border = { 0.92, 0.92, 0.94 },
        bg = { 0.18, 0.19, 0.22 },
    },
    [4] = {
        value = 16,
        nameKey = "TIER_4_NAME",
        rarityKey = "RARITY_COMMON",
        name = L.TIER_4_NAME or "Iron Bar",
        rarity = L.RARITY_COMMON or "Common",
        itemID = 3575,
        fallback = 133233,
        border = { 0.80, 0.88, 0.98 },
        bg = { 0.16, 0.19, 0.24 },
    },
    [5] = {
        value = 32,
        nameKey = "TIER_5_NAME",
        rarityKey = "RARITY_UNCOMMON",
        name = L.TIER_5_NAME or "Mithril Bar",
        rarity = L.RARITY_UNCOMMON or "Uncommon",
        itemID = 3860,
        fallback = 133221,
        border = { 0.12, 0.95, 0.12 },
        bg = { 0.10, 0.22, 0.12 },
    },
    [6] = {
        value = 64,
        nameKey = "TIER_6_NAME",
        rarityKey = "RARITY_UNCOMMON",
        name = L.TIER_6_NAME or "Copper Shortsword",
        rarity = L.RARITY_UNCOMMON or "Uncommon",
        itemID = 2847,
        fallback = 135275,
        border = { 0.18, 0.92, 0.52 },
        bg = { 0.09, 0.22, 0.17 },
    },
    [7] = {
        value = 128,
        nameKey = "TIER_7_NAME",
        rarityKey = "RARITY_RARE",
        name = L.TIER_7_NAME or "Phantom Blade",
        rarity = L.RARITY_RARE or "Rare",
        itemID = 7961,
        fallback = 135329,
        border = { 0.08, 0.52, 0.98 },
        bg = { 0.09, 0.16, 0.28 },
    },
    [8] = {
        value = 256,
        nameKey = "TIER_8_NAME",
        rarityKey = "RARITY_RARE",
        name = L.TIER_8_NAME or "Elementium Bulwark",
        rarity = L.RARITY_RARE or "Rare",
        itemID = 19349,
        fallback = 134953,
        border = { 0.24, 0.72, 1.00 },
        bg = { 0.09, 0.20, 0.30 },
    },
    [9] = {
        value = 512,
        nameKey = "TIER_9_NAME",
        rarityKey = "RARITY_EPIC",
        name = L.TIER_9_NAME or "Arcanite Reaper",
        rarity = L.RARITY_EPIC or "Epic",
        itemID = 12784,
        fallback = 132401,
        border = { 0.68, 0.24, 0.96 },
        bg = { 0.20, 0.10, 0.28 },
    },
    [10] = {
        value = 1024,
        nameKey = "TIER_10_NAME",
        rarityKey = "RARITY_EPIC",
        name = L.TIER_10_NAME or "Crown of Destruction",
        rarity = L.RARITY_EPIC or "Epic",
        itemID = 18817,
        fallback = 132769,
        border = { 0.84, 0.36, 1.00 },
        bg = { 0.24, 0.11, 0.30 },
    },
    [11] = {
        value = 2048,
        nameKey = "TIER_11_NAME",
        rarityKey = "RARITY_LEGENDARY",
        name = L.TIER_11_NAME or "Sulfuras",
        rarity = L.RARITY_LEGENDARY or "Legendary",
        itemID = 17182,
        fallback = 133067,
        border = { 1.00, 0.52, 0.04 },
        bg = { 0.30, 0.16, 0.05 },
    },
    [12] = {
        value = 4096,
        nameKey = "TIER_12_NAME",
        rarityKey = "RARITY_ARTIFACT",
        name = L.TIER_12_NAME or "Thunderfury",
        rarity = L.RARITY_ARTIFACT or "Artifact",
        itemID = 19019,
        fallback = 135350,
        border = { 0.92, 0.80, 0.48 },
        bg = { 0.26, 0.22, 0.12 },
    },
    [13] = {
        value = 8192,
        nameKey = "TIER_13_NAME",
        rarityKey = "RARITY_MYTHIC",
        name = L.TIER_13_NAME or "Corrupted Ashbringer",
        rarity = L.RARITY_MYTHIC or "Mythic",
        itemID = 22691,
        fallback = 135359,
        border = { 0.16, 0.92, 0.98 },
        bg = { 0.07, 0.24, 0.28 },
    },
}

local function RefreshLocale()
    for _, t in ipairs(TIERS) do
        if L[t.nameKey] and L[t.nameKey] ~= t.nameKey then t.name = L[t.nameKey] end
        if L[t.rarityKey] and L[t.rarityKey] ~= t.rarityKey then t.rarity = L[t.rarityKey] end
    end
end

if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

local SULFURAS_TIER = 11
local TIER2_SPAWN_CHANCE = 10 -- 1-in-10 (10%) chance to spawn Copper Ore (4) instead of Rough Stone (2)
local MAX_RESTORE_TIER = 20

---@class ForgecraftTierInfo
---@field value integer
---@field name string
---@field rarity string
---@field itemID integer
---@field fallback integer
---@field border number[]
---@field bg number[]

---@class ForgecraftTile
---@field id integer
---@field tier integer

---@class ForgecraftGame
---@field random fun(lo: integer, hi: integer): integer
---@field nextTileId integer
---@field size integer
---@field grid table<integer, table<integer, ForgecraftTile|nil>>
---@field score integer
---@field moves integer
---@field highestTier integer
---@field forgedSulfuras boolean
---@field milestoneAwarded table<integer, boolean>
---@field runStartBest integer
---@field isTutorial boolean
---@field tutorialStep? table
---@field state string
local Game = {}
Game.__index = Game
Game.SIZES = { 3, 4, 5 }
Game.DEFAULT_SIZE = 4
Game.MIN_SIZE = 3
Game.MAX_SIZE = 5
Game.MAX_TIER = MAX_RESTORE_TIER
Game.ICON_TEXTURE = 136241 -- Interface\ICONS\Trade_BlackSmithing.blp
ns.Forgecraft.Game = Game

-- Returns cell coordinates ordered from the destination edge backward along the slide direction.
local function LineCoords(size, dir, lineIdx)
    local coords = {}
    for k = 1, size do
        if dir == "LEFT" then
            coords[k] = { lineIdx, k }
        elseif dir == "RIGHT" then
            coords[k] = { lineIdx, size - k + 1 }
        elseif dir == "UP" then
            coords[k] = { k, lineIdx }
        else -- "DOWN"
            coords[k] = { size - k + 1, lineIdx }
        end
    end
    return coords
end

local function GridHasAnyMove(grid, size)
    for r = 1, size do
        for c = 1, size do
            local t = grid[r][c]
            if not t then return true end
            if r < size then
                local down = grid[r + 1][c]
                if down and down == t then return true end
            end
            if c < size then
                local right = grid[r][c + 1]
                if right and right == t then return true end
            end
        end
    end
    return false
end

---@param n any
---@return integer
function Game.ClampSize(n)
    return Util.ClampInt(n, Game.DEFAULT_SIZE, Game.MIN_SIZE, Game.MAX_SIZE)
end

---@param tier any
---@return integer
function Game.GetTierValue(tier)
    local t = Util.ClampInt(tier, 1, 1)
    if TIERS[t] then return TIERS[t].value end
    return floor(2 ^ t)
end

---@param tier any
---@return ForgecraftTierInfo
function Game.GetTierInfo(tier)
    local t = Util.ClampInt(tier, 1, 1)
    if TIERS[t] then return TIERS[t] end
    local top = TIERS[#TIERS]
    return setmetatable({ value = floor(2 ^ t) }, { __index = top })
end

---@param randomFn? fun(lo: integer, hi: integer): integer
---@return ForgecraftGame
function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.random = randomFn or random
    g.nextTileId = 0
    g:ResetRun(Game.DEFAULT_SIZE, false, nil)
    g.state = STATE.IDLE
    return g
end

---@param size? integer
---@param isTutorial? boolean
---@param tutorialStep? table
function Game:ResetRun(size, isTutorial, tutorialStep)
    self.isTutorial = isTutorial and true or false
    self.tutorialStep = tutorialStep
    self:ClearGrid(size or Game.DEFAULT_SIZE)
    self.score = 0
    self.moves = 0
    self.highestTier = 1
    self.forgedSulfuras = false
    self.milestoneAwarded = {}
    self.runStartBest = 0
    self.state = STATE.PLAYING
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

---@param tier integer
---@return ForgecraftTile
function Game:NewTile(tier)
    self.nextTileId = self.nextTileId + 1
    return {
        id = self.nextTileId,
        tier = Util.ClampInt(tier, 1, 1),
    }
end

---@param size? integer
function Game:ClearGrid(size)
    self.size = Game.ClampSize(size or self.size)
    self.grid = {}
    for r = 1, self.size do
        self.grid[r] = {}
    end
end

---@param r integer
---@param c integer
---@return ForgecraftTile|nil
function Game:GetTile(r, c)
    local row = self.grid[r]
    return row and row[c] or nil
end

---@param r integer
---@param c integer
---@param tile ForgecraftTile|nil
function Game:SetTile(r, c, tile)
    self.grid[r] = self.grid[r] or {}
    self.grid[r][c] = tile
end

function Game:SpawnRandomTile()
    local empty = {}
    for r = 1, self.size do
        for c = 1, self.size do
            if not self:GetTile(r, c) then empty[#empty + 1] = { r, c } end
        end
    end
    if #empty == 0 then return nil end
    local pick = empty[self.random(1, #empty)]
    local tier = (self.random(1, TIER2_SPAWN_CHANCE) == 1) and 2 or 1
    local tile = self:NewTile(tier)
    self:SetTile(pick[1], pick[2], tile)
    if tier > (self.highestTier or 1) then self.highestTier = tier end
    return {
        tile = tile,
        r = pick[1],
        c = pick[2],
    }
end

function Game:RecalcHighestTier()
    local best = 1
    for r = 1, self.size do
        for c = 1, self.size do
            local t = self:GetTile(r, c)
            if t and t.tier > best then best = t.tier end
        end
    end
    self.highestTier = best
    if best >= SULFURAS_TIER then self.forgedSulfuras = true end
end

---@param size? integer
function Game:NewGame(size)
    self:ResetRun(size, false, nil)
    self:SpawnRandomTile()
    self:SpawnRandomTile()
    self:RecalcHighestTier()
end

---@param step table
function Game:LoadTutorialStep(step)
    self:ResetRun(step.size or 3, true, step)
    local tiles = step.tiles or {}
    for r = 1, self.size do
        for c = 1, self.size do
            local tier = tonumber(tiles[(r - 1) * self.size + c]) or 0
            if tier >= 1 then self:SetTile(r, c, self:NewTile(tier)) end
        end
    end
    self:RecalcHighestTier()
end

---@return boolean
function Game:HasAnyMove()
    local n = self.size
    for r = 1, n do
        for c = 1, n do
            local t = self:GetTile(r, c)
            if not t then return true end
            if r < n then
                local down = self:GetTile(r + 1, c)
                if down and down.tier == t.tier then return true end
            end
            if c < n then
                local right = self:GetTile(r, c + 1)
                if right and right.tier == t.tier then return true end
            end
        end
    end
    return false
end

-- Compacts and merges one row/col toward index 1 of coords.
-- targetIdx is the current write slot; mergedAt ensures each destination merges at most once per move.
function Game:SlideLine(coords, newGrid, slideList, mergeList)
    local size = self.size
    local targetIdx = 0
    local resultTiles = {}
    local mergedAt = {}
    local anyMoved = false
    local scoreDelta = 0

    for i = 1, size do
        local srcR, srcC = coords[i][1], coords[i][2]
        local tile = self:GetTile(srcR, srcC)
        if tile then
            local top = (targetIdx >= 1) and resultTiles[targetIdx] or nil
            if top and not mergedAt[targetIdx] and top.tier == tile.tier then
                local dstR, dstC = coords[targetIdx][1], coords[targetIdx][2]
                local newTier = tile.tier + 1
                local mergedTile = self:NewTile(newTier)
                local val = Game.GetTierValue(newTier)

                mergedAt[targetIdx] = true
                resultTiles[targetIdx] = mergedTile
                anyMoved = true
                scoreDelta = scoreDelta + val

                slideList[#slideList + 1] = {
                    tile = tile,
                    fromR = srcR,
                    fromC = srcC,
                    toR = dstR,
                    toC = dstC,
                    consumed = true,
                }
                mergeList[#mergeList + 1] = {
                    survivorId = top.id,
                    absorbedId = tile.id,
                    newTile = mergedTile,
                    r = dstR,
                    c = dstC,
                    tier = newTier,
                    value = val,
                }
            else
                targetIdx = targetIdx + 1
                local dstR, dstC = coords[targetIdx][1], coords[targetIdx][2]
                resultTiles[targetIdx] = tile
                if srcR ~= dstR or srcC ~= dstC then anyMoved = true end
                slideList[#slideList + 1] = {
                    tile = tile,
                    fromR = srcR,
                    fromC = srcC,
                    toR = dstR,
                    toC = dstC,
                    consumed = false,
                }
            end
        end
    end

    for k = 1, size do
        if resultTiles[k] then
            local r, c = coords[k][1], coords[k][2]
            newGrid[r][c] = resultTiles[k]
        end
    end

    return anyMoved, scoreDelta
end

function Game:EvaluateOutcome(mergeCount)
    local tutorialComplete, tutorialRetry, gameOver = false, false, false
    local step = self.isTutorial and self.tutorialStep
    if step then
        if (step.goalType or "reach_tier") == "double_merge" then
            tutorialComplete = (mergeCount >= 2) and (self.highestTier >= (step.targetTier or 4))
        else
            tutorialComplete = (self.highestTier >= (step.targetTier or 2))
        end

        if tutorialComplete then
            self.state = STATE.TUTORIAL_DONE
        elseif not self:HasAnyMove() then
            self.state = STATE.TUTORIAL_RETRY
            tutorialRetry = true
        end
    elseif not self:HasAnyMove() then
        self.state = STATE.LOST
        gameOver = true
    end
    return tutorialComplete, tutorialRetry, gameOver
end

---@param dir "LEFT"|"RIGHT"|"UP"|"DOWN"
---@return table|nil
function Game:Move(dir)
    if self.state ~= STATE.PLAYING then return nil end
    if dir ~= "LEFT" and dir ~= "RIGHT" and dir ~= "UP" and dir ~= "DOWN" then return nil end
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireDir and dir ~= self.tutorialStep.requireDir then return nil end

    local size = self.size
    local anyMoved = false
    local slideList, mergeList = {}, {}
    local scoreDelta = 0
    local prevHighest = self.highestTier or 1
    local newGrid = {}
    for r = 1, size do
        newGrid[r] = {}
    end

    for lineIdx = 1, size do
        local moved, pts = self:SlideLine(LineCoords(size, dir, lineIdx), newGrid, slideList, mergeList)
        if moved then anyMoved = true end
        scoreDelta = scoreDelta + pts
    end

    if not anyMoved then return nil end

    -- Mark both merging tiles as consumed so the merged replacement visual replaces them cleanly.
    if #mergeList > 0 then
        local consumedIds = {}
        for _, m in ipairs(mergeList) do
            consumedIds[m.survivorId] = true
            consumedIds[m.absorbedId] = true
        end
        for _, s in ipairs(slideList) do
            if consumedIds[s.tile.id] then s.consumed = true end
        end
    end

    self.grid = newGrid
    self.moves = (self.moves or 0) + 1
    self.score = (self.score or 0) + scoreDelta

    local prevSulfuras = self.forgedSulfuras
    self:RecalcHighestTier()
    local newBestTier = (self.highestTier > prevHighest) and self.highestTier or nil
    local reachedSulfuras = (not prevSulfuras) and self.forgedSulfuras

    local spawned = nil
    if not (self.isTutorial and self.tutorialStep and self.tutorialStep.spawnAfterMove == false) then spawned = self:SpawnRandomTile() end

    local tutorialComplete, tutorialRetry, gameOver = self:EvaluateOutcome(#mergeList)

    return {
        dir = dir,
        moves = slideList,
        merges = mergeList,
        spawned = spawned,
        scoreDelta = scoreDelta,
        highestTier = self.highestTier,
        newBestTier = newBestTier,
        reachedSulfuras = reachedSulfuras,
        gameOver = gameOver,
        tutorialComplete = tutorialComplete,
        tutorialRetry = tutorialRetry,
    }
end

---@return table
function Game:Serialize()
    local cells = {}
    local idx = 0
    for r = 1, self.size do
        for c = 1, self.size do
            idx = idx + 1
            local t = self:GetTile(r, c)
            cells[idx] = t and t.tier or 0
        end
    end

    return {
        version = 1,
        size = self.size,
        score = self.score,
        moves = self.moves,
        forgedSulfuras = self.forgedSulfuras and true or false,
        milestoneAwarded = self.milestoneAwarded or {},
        runStartBest = self.runStartBest or 0,
        cells = cells,
    }
end

---@param data any
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" or data.version ~= 1 or type(data.cells) ~= "table" then return false end

    local size = Game.ClampSize(data.size)
    if #data.cells ~= size * size then return false end

    local parsedTiers = {}
    local count = 0
    for r = 1, size do
        parsedTiers[r] = {}
        for c = 1, size do
            local tier = Util.ClampInt(data.cells[(r - 1) * size + c], 0, 0, MAX_RESTORE_TIER)
            if tier >= 1 then
                parsedTiers[r][c] = tier
                count = count + 1
            end
        end
    end

    if count == 0 or not GridHasAnyMove(parsedTiers, size) then return false end

    self:ResetRun(size, false, nil)
    self.score = Util.ClampInt(data.score, 0, 0)
    self.moves = Util.ClampInt(data.moves, 0, 0)
    self.forgedSulfuras = (data.forgedSulfuras or data.forged2048) and true or false
    self.runStartBest = Util.ClampInt(data.runStartBest, 0, 0)
    if type(data.milestoneAwarded) == "table" then
        for k, v in pairs(data.milestoneAwarded) do
            if type(k) == "number" and k >= 1 and k <= MAX_RESTORE_TIER and k == floor(k) and v then self.milestoneAwarded[k] = true end
        end
    end

    for r = 1, size do
        for c = 1, size do
            local tier = parsedTiers[r][c]
            if tier then self:SetTile(r, c, self:NewTile(tier)) end
        end
    end

    self:RecalcHighestTier()
    return true
end
