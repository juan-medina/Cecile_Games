-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- SapcraftGame: Pure-Lua 5.1 Goblin Sapper Minesweeper engine (zero WoW API dependencies).

local _, ns = ...

local abs = math.abs
local max = math.max
local random = math.random

local STATE = ns.STATE
local Util = ns.Util

ns.Sapcraft = ns.Sapcraft or {}

---@class SapcraftCell
---@field mine boolean
---@field adj integer
---@field revealed boolean
---@field flagged boolean
---@field exploded boolean

---@class SapcraftCoord
---@field r integer
---@field c integer
---@field dist? integer

---@class SapcraftGame
---@field rng fun(lo: integer, hi: integer): integer
---@field size integer
---@field mineCount integer
---@field cells SapcraftCell[]
---@field minesPlaced boolean
---@field hasStartedMove boolean
---@field elapsed number
---@field clicks integer
---@field revealedCount integer
---@field flaggedCount integer
---@field gadgetCharges integer
---@field gadgetUsed boolean
---@field milestoneAwarded table<integer, boolean>
---@field isTutorial boolean
---@field tutorialStep? table
---@field state string
local Game = {}
Game.__index = Game
ns.Sapcraft.Game = Game

Game.SIZES = { 9, 12, 16 }
Game.DEFAULT_SIZE = 9
Game.PRESETS = {
    [9] = { size = 9, mines = 10 },
    [12] = { size = 12, mines = 24 },
    [16] = { size = 16, mines = 44 },
}

Game.ICON_TEXTURE = "Interface\\Icons\\Spell_Fire_SelfDestruct"
Game.MINE_ICON = "Interface\\Icons\\INV_Misc_Bomb_05"
Game.FLAG_ICON = "Interface\\Icons\\INV_BannerPVP_01"
Game.SCANNER_ICON = "Interface\\Icons\\INV_Misc_Spyglass_02"
Game.PICK_ICON = "Interface\\Icons\\INV_Pick_02"

local NEIGHBOR_OFFSETS = {
    { -1, -1 },
    { -1, 0 },
    { -1, 1 },
    { 0, -1 },
    { 0, 1 },
    { 1, -1 },
    { 1, 0 },
    { 1, 1 },
}

local MILESTONE_KEYS = { 25, 50, 75 }

---@param size any
---@return integer
function Game.ClampSize(size)
    if type(size) == "number" and Game.PRESETS[size] then return size end
    return Game.DEFAULT_SIZE
end

---@param size any
---@return { size: integer, mines: integer }
function Game.GetPreset(size)
    return Game.PRESETS[Game.ClampSize(size)]
end

local function CreateEmptyCells(n)
    local cells = {}
    for i = 1, n do
        cells[i] = {
            mine = false,
            adj = 0,
            revealed = false,
            flagged = false,
            exploded = false,
        }
    end
    return cells
end

local function ComputeAdjacency(size, cells)
    for r = 1, size do
        for c = 1, size do
            local idx = (r - 1) * size + c
            local cell = cells[idx]
            if cell.mine then
                cell.adj = 0
            else
                local count = 0
                for i = 1, 8 do
                    local off = NEIGHBOR_OFFSETS[i]
                    local nr, nc = r + off[1], c + off[2]
                    if nr >= 1 and nr <= size and nc >= 1 and nc <= size then
                        if cells[(nr - 1) * size + nc].mine then count = count + 1 end
                    end
                end
                cell.adj = count
            end
        end
    end
end

local function BuildCoordLookup(list)
    local map = {}
    if type(list) ~= "table" then return map end
    for _, pos in ipairs(list) do
        if type(pos) == "table" and pos[1] and pos[2] then map[pos[1] .. "," .. pos[2]] = true end
    end
    return map
end

---@param randomFn? fun(lo: integer, hi: integer): integer
---@return SapcraftGame
function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.rng = randomFn or random
    g:ResetToIdle()
    return g
end

function Game:ResetToIdle()
    local preset = Game.GetPreset(Game.DEFAULT_SIZE)
    self.size = preset.size
    self.mineCount = preset.mines
    self.cells = CreateEmptyCells(self.size * self.size)
    self.minesPlaced = false
    self.hasStartedMove = false
    self.elapsed = 0
    self.clicks = 0
    self.revealedCount = 0
    self.flaggedCount = 0
    self.gadgetCharges = 1
    self.gadgetUsed = false
    self.milestoneAwarded = {}
    self.isTutorial = false
    self.tutorialStep = nil
    self.state = STATE.IDLE
end

---@param r integer
---@param c integer
---@return boolean
function Game:InBounds(r, c)
    return r >= 1 and r <= self.size and c >= 1 and c <= self.size
end

---@param r integer
---@param c integer
---@return integer
function Game:CellIndex(r, c)
    return (r - 1) * self.size + c
end

---@param r integer
---@param c integer
---@return SapcraftCell|nil
function Game:GetCell(r, c)
    if not self:InBounds(r, c) then return nil end
    return self.cells[(r - 1) * self.size + c]
end

---@return integer
function Game:RemainingMines()
    return self.mineCount - self.flaggedCount
end

---@return integer
function Game:SafeTileCount()
    return self.size * self.size - self.mineCount
end

---@param safeR integer
---@param safeC integer
function Game:PlaceMines(safeR, safeC)
    local s = self.size
    local candidates = {}
    for r = 1, s do
        for c = 1, s do
            if abs(r - safeR) > 1 or abs(c - safeC) > 1 then candidates[#candidates + 1] = (r - 1) * s + c end
        end
    end

    if #candidates < self.mineCount then
        candidates = {}
        for r = 1, s do
            for c = 1, s do
                if r ~= safeR or c ~= safeC then candidates[#candidates + 1] = (r - 1) * s + c end
            end
        end
    end

    Util.Shuffle(candidates, self.rng)
    for i = 1, self.mineCount do
        local idx = candidates[i]
        if idx then self.cells[idx].mine = true end
    end

    ComputeAdjacency(s, self.cells)
    self.minesPlaced = true
end

---@param startR integer
---@param startC integer
---@param outList SapcraftCoord[]
function Game:FloodReveal(startR, startC, outList)
    local s = self.size
    local startIdx = (startR - 1) * s + startC
    local startCell = self.cells[startIdx]
    if not startCell or startCell.revealed or startCell.flagged or startCell.mine then return end

    startCell.revealed = true
    self.revealedCount = self.revealedCount + 1

    local queueR = { startR }
    local queueC = { startC }
    local queueDist = { 0 }
    local head = 1
    local tail = 1

    while head <= tail do
        local r = queueR[head]
        local c = queueC[head]
        local dist = queueDist[head]
        head = head + 1

        outList[#outList + 1] = { r = r, c = c, dist = dist }

        local cell = self.cells[(r - 1) * s + c]
        if cell.adj == 0 then
            for i = 1, 8 do
                local off = NEIGHBOR_OFFSETS[i]
                local nr, nc = r + off[1], c + off[2]
                if nr >= 1 and nr <= s and nc >= 1 and nc <= s then
                    local nCell = self.cells[(nr - 1) * s + nc]
                    if not nCell.revealed and not nCell.flagged and not nCell.mine then
                        nCell.revealed = true
                        self.revealedCount = self.revealedCount + 1
                        tail = tail + 1
                        queueR[tail] = nr
                        queueC[tail] = nc
                        queueDist[tail] = dist + 1
                    end
                end
            end
        end
    end
end

---@return boolean
function Game:CheckWin()
    if self.revealedCount < self:SafeTileCount() then return false end
    for i = 1, self.size * self.size do
        local cell = self.cells[i]
        if cell.mine then cell.flagged = true end
    end
    self.flaggedCount = self.mineCount
    self.state = self.isTutorial and STATE.TUTORIAL_DONE or STATE.WON
    return true
end

function Game:CheckTutorialAction(action, r, c)
    local step = self.tutorialStep
    if not self.isTutorial or not step then return true end
    if step.requireAction and step.requireAction ~= action then return false end
    if step.requireR and step.requireR ~= r then return false end
    if step.requireC and step.requireC ~= c then return false end
    return true
end

---@param size? integer
function Game:NewGame(size)
    local preset = Game.GetPreset(size)
    self.size = preset.size
    self.mineCount = preset.mines
    self.cells = CreateEmptyCells(self.size * self.size)
    self.minesPlaced = false
    self.hasStartedMove = false
    self.elapsed = 0
    self.clicks = 0
    self.revealedCount = 0
    self.flaggedCount = 0
    self.gadgetCharges = 1
    self.gadgetUsed = false
    self.milestoneAwarded = {}
    self.isTutorial = false
    self.tutorialStep = nil
    self.state = STATE.PLAYING
end

---@param r integer
---@param c integer
---@return table|nil
function Game:Reveal(r, c)
    if self.state ~= STATE.PLAYING or not self:InBounds(r, c) then return nil end
    if not self:CheckTutorialAction("reveal", r, c) then return nil end

    local cell = self:GetCell(r, c)
    if not cell or cell.revealed or cell.flagged then return nil end

    if not self.minesPlaced then self:PlaceMines(r, c) end
    self.hasStartedMove = true
    self.clicks = self.clicks + 1

    if cell.mine then
        cell.revealed = true
        cell.exploded = true
        self.state = STATE.LOST
        return {
            action = "reveal",
            exploded = true,
            explodedCells = { { r = r, c = c } },
            revealed = { { r = r, c = c, dist = 0 } },
            count = 1,
            won = false,
            lost = true,
            tutorialDone = false,
        }
    end

    local revealed = {}
    self:FloodReveal(r, c, revealed)

    if self.isTutorial and self.tutorialStep and self.tutorialStep.goalType == "reveal" then
        self.state = STATE.TUTORIAL_DONE
    else
        self:CheckWin()
    end

    return {
        action = "reveal",
        exploded = false,
        revealed = revealed,
        count = #revealed,
        won = (self.state == STATE.WON),
        lost = false,
        tutorialDone = (self.state == STATE.TUTORIAL_DONE),
    }
end

---@param r integer
---@param c integer
---@return table|nil
function Game:ToggleFlag(r, c)
    if self.state ~= STATE.PLAYING or not self:InBounds(r, c) then return nil end
    if not self:CheckTutorialAction("flag", r, c) then return nil end

    local cell = self:GetCell(r, c)
    if not cell or cell.revealed then return nil end

    cell.flagged = not cell.flagged
    self.flaggedCount = self.flaggedCount + (cell.flagged and 1 or -1)

    if self.isTutorial and self.tutorialStep and self.tutorialStep.goalType == "flag" and cell.flagged then self.state = STATE.TUTORIAL_DONE end

    return {
        action = "flag",
        r = r,
        c = c,
        flagged = cell.flagged,
        remainingMines = self:RemainingMines(),
        tutorialDone = (self.state == STATE.TUTORIAL_DONE),
    }
end

---@param r integer
---@param c integer
---@return table|nil
function Game:Chord(r, c)
    if self.state ~= STATE.PLAYING or not self:InBounds(r, c) then return nil end
    if not self:CheckTutorialAction("chord", r, c) then return nil end

    local cell = self:GetCell(r, c)
    if not cell or not cell.revealed or cell.adj <= 0 then return nil end

    local flaggedNeighbors = 0
    local toOpen = {}
    for i = 1, 8 do
        local off = NEIGHBOR_OFFSETS[i]
        local nr, nc = r + off[1], c + off[2]
        if self:InBounds(nr, nc) then
            local nCell = self:GetCell(nr, nc)
            if nCell then
                if nCell.flagged then
                    flaggedNeighbors = flaggedNeighbors + 1
                elseif not nCell.revealed then
                    toOpen[#toOpen + 1] = { r = nr, c = nc, cell = nCell }
                end
            end
        end
    end

    if flaggedNeighbors ~= cell.adj or #toOpen == 0 then return nil end
    self.clicks = self.clicks + 1

    local explodedCells = {}
    for i = 1, #toOpen do
        local item = toOpen[i]
        if item.cell.mine then
            item.cell.revealed = true
            item.cell.exploded = true
            explodedCells[#explodedCells + 1] = { r = item.r, c = item.c }
        end
    end

    if #explodedCells > 0 then
        self.state = STATE.LOST
        return {
            action = "chord",
            exploded = true,
            explodedCells = explodedCells,
            revealed = explodedCells,
            count = #explodedCells,
            won = false,
            lost = true,
            tutorialDone = false,
        }
    end

    local revealed = {}
    for i = 1, #toOpen do
        local item = toOpen[i]
        if not item.cell.revealed then self:FloodReveal(item.r, item.c, revealed) end
    end

    if self.isTutorial and self.tutorialStep and self.tutorialStep.goalType == "chord" then
        self.state = STATE.TUTORIAL_DONE
    else
        self:CheckWin()
    end

    return {
        action = "chord",
        exploded = false,
        revealed = revealed,
        count = #revealed,
        won = (self.state == STATE.WON),
        lost = false,
        tutorialDone = (self.state == STATE.TUTORIAL_DONE),
    }
end

---@param r integer
---@param c integer
---@return table|nil
function Game:ScanCell(r, c)
    if self.state ~= STATE.PLAYING or self.isTutorial or self.gadgetCharges <= 0 or not self:InBounds(r, c) then return nil end

    local cell = self:GetCell(r, c)
    if not cell or cell.revealed or cell.flagged then return nil end

    if not self.minesPlaced then self:PlaceMines(r, c) end
    self.hasStartedMove = true
    self.gadgetCharges = self.gadgetCharges - 1
    self.gadgetUsed = true
    self.clicks = self.clicks + 1

    if cell.mine then
        cell.flagged = true
        self.flaggedCount = self.flaggedCount + 1
        return {
            action = "scan",
            defused = true,
            r = r,
            c = c,
            revealed = {},
            count = 0,
            won = false,
            lost = false,
            remainingMines = self:RemainingMines(),
        }
    end

    local revealed = {}
    self:FloodReveal(r, c, revealed)
    self:CheckWin()

    return {
        action = "scan",
        defused = false,
        r = r,
        c = c,
        revealed = revealed,
        count = #revealed,
        won = (self.state == STATE.WON),
        lost = false,
        remainingMines = self:RemainingMines(),
    }
end

---@param dt number
function Game:Tick(dt)
    if self.state ~= STATE.PLAYING or self.isTutorial or not self.hasStartedMove then return end
    if type(dt) == "number" and dt > 0 then self.elapsed = self.elapsed + dt end
end

---@param step table
function Game:LoadTutorialStep(step)
    local s = Util.ClampInt(step and step.size, 5, 3, 16)
    local cells = CreateEmptyCells(s * s)
    local mineList = (step and step.mines) or {}

    local mineCount = 0
    for _, pos in ipairs(mineList) do
        local r, c = pos[1], pos[2]
        if r >= 1 and r <= s and c >= 1 and c <= s then
            local cell = cells[(r - 1) * s + c]
            if not cell.mine then
                cell.mine = true
                mineCount = mineCount + 1
            end
        end
    end

    ComputeAdjacency(s, cells)

    local revealedCount = 0
    if step and step.revealAllExcept then
        local exceptMap = BuildCoordLookup(step.revealAllExcept)
        for r = 1, s do
            for c = 1, s do
                local cell = cells[(r - 1) * s + c]
                if not exceptMap[r .. "," .. c] and not cell.mine then
                    cell.revealed = true
                    revealedCount = revealedCount + 1
                end
            end
        end
    elseif step and step.revealed then
        for _, pos in ipairs(step.revealed) do
            local r, c = pos[1], pos[2]
            if r >= 1 and r <= s and c >= 1 and c <= s then
                local cell = cells[(r - 1) * s + c]
                if not cell.mine and not cell.revealed then
                    cell.revealed = true
                    revealedCount = revealedCount + 1
                end
            end
        end
    end

    local flaggedCount = 0
    if step and step.flagged then
        for _, pos in ipairs(step.flagged) do
            local r, c = pos[1], pos[2]
            if r >= 1 and r <= s and c >= 1 and c <= s then
                local cell = cells[(r - 1) * s + c]
                if not cell.revealed and not cell.flagged then
                    cell.flagged = true
                    flaggedCount = flaggedCount + 1
                end
            end
        end
    end

    self.size = s
    self.mineCount = mineCount
    self.cells = cells
    self.minesPlaced = true
    self.hasStartedMove = false
    self.elapsed = 0
    self.clicks = 0
    self.revealedCount = revealedCount
    self.flaggedCount = flaggedCount
    self.gadgetCharges = 0
    self.gadgetUsed = false
    self.milestoneAwarded = {}
    self.isTutorial = true
    self.tutorialStep = step
    self.state = STATE.PLAYING
end

---@return table|nil
function Game:Serialize()
    if self.state ~= STATE.PLAYING or self.isTutorial then return nil end

    local n = self.size * self.size
    local mines, revealed, flagged = {}, {}, {}
    for i = 1, n do
        local cell = self.cells[i]
        mines[i] = cell.mine and 1 or 0
        revealed[i] = cell.revealed and 1 or 0
        flagged[i] = cell.flagged and 1 or 0
    end

    local milestones = {}
    for _, key in ipairs(MILESTONE_KEYS) do
        if self.milestoneAwarded[key] then milestones[key] = true end
    end

    return {
        version = 1,
        size = self.size,
        minesPlaced = self.minesPlaced,
        hasStartedMove = self.hasStartedMove,
        elapsed = self.elapsed,
        clicks = self.clicks,
        gadgetCharges = self.gadgetCharges,
        gadgetUsed = self.gadgetUsed,
        milestoneAwarded = milestones,
        mines = mines,
        revealed = revealed,
        flagged = flagged,
    }
end

---@param data table
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" or not Game.PRESETS[data.size] then return false end

    local preset = Game.PRESETS[data.size]
    local s = preset.size
    local n = s * s
    if type(data.mines) ~= "table" or type(data.revealed) ~= "table" or type(data.flagged) ~= "table" then return false end
    if #data.mines ~= n or #data.revealed ~= n or #data.flagged ~= n then return false end

    local minesPlaced = data.minesPlaced and true or false
    local cells = CreateEmptyCells(n)
    local mineCount = 0
    local revealedCount = 0
    local flaggedCount = 0

    for i = 1, n do
        local isMine = minesPlaced and (data.mines[i] == 1 or data.mines[i] == true)
        local isRev = minesPlaced and (data.revealed[i] == 1 or data.revealed[i] == true)
        local isFlag = (data.flagged[i] == 1 or data.flagged[i] == true) and not isRev

        if isMine and isRev then return false end

        cells[i].mine = isMine
        cells[i].revealed = isRev
        cells[i].flagged = isFlag

        if isMine then mineCount = mineCount + 1 end
        if isRev then revealedCount = revealedCount + 1 end
        if isFlag then flaggedCount = flaggedCount + 1 end
    end

    if minesPlaced then
        if mineCount ~= preset.mines then return false end
        if revealedCount >= (n - preset.mines) then return false end
        ComputeAdjacency(s, cells)
    elseif (data.revealed[1] == 1 or data.revealed[1] == true) or revealedCount > 0 then
        return false
    else
        -- Ensure unplaced board has zero mines/reveals even if malformed flags were present.
        for i = 1, n do
            if data.revealed[i] == 1 or data.revealed[i] == true then return false end
        end
    end

    local milestones = {}
    if type(data.milestoneAwarded) == "table" then
        for _, key in ipairs(MILESTONE_KEYS) do
            if data.milestoneAwarded[key] == true then milestones[key] = true end
        end
    end

    local gadgetUsed = data.gadgetUsed and true or false
    local gadgetCharges = Util.ClampInt(data.gadgetCharges, gadgetUsed and 0 or 1, 0, 1)
    if gadgetUsed then gadgetCharges = 0 end

    self.size = s
    self.mineCount = preset.mines
    self.cells = cells
    self.minesPlaced = minesPlaced
    self.hasStartedMove = minesPlaced and (data.hasStartedMove and true or false)
    self.elapsed = max(0, tonumber(data.elapsed) or 0)
    self.clicks = Util.ClampInt(data.clicks, 0, 0)
    self.revealedCount = revealedCount
    self.flaggedCount = flaggedCount
    self.gadgetCharges = gadgetCharges
    self.gadgetUsed = gadgetUsed
    self.milestoneAwarded = milestones
    self.isTutorial = false
    self.tutorialStep = nil
    self.state = STATE.PLAYING
    return true
end
