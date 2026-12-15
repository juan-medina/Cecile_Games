-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- BubblecraftGame: Pure Lua 5.1 hex-grid bubble shooter engine (no WoW API dependencies).

local _, ns = ...

local abs = math.abs
local ceil = math.ceil
local cos = math.cos
local floor = math.floor
local huge = math.huge
local max = math.max
local min = math.min
local rad = math.rad
local random = math.random
local sin = math.sin
local sqrt = math.sqrt
local concat = table.concat
local sort = table.sort

local STATE = ns.STATE
local Util = ns.Util

local MAX_ROWS = 14
local BOARD_W = 8.0
local ROW_STEP = sqrt(3) / 2
local BOARD_H = 11.4
local DEADLINE_ROW = 11
-- Halfway between row 10 and row 11 centers: 0.5 + 9.5 * ROW_STEP
local DANGER_Y = 0.5 + 9.5 * ROW_STEP
local LAUNCH_X = 4.0
local LAUNCH_Y = 10.25
local MAX_ANGLE = rad(76)
local COLLIDE_DIST = 0.88
local SHOT_SPEED = 24.0

local RAY_STEP = 0.08
local MAX_RAY_STEPS = 400 -- ~32 board units, enough for multiple wall banks
local KEY_STRIDE = 32 -- Supports up to 31 columns per row

local CEILING_INTERVALS = {
    [4] = 8,
    [5] = 7,
    [6] = 6,
}

local MIN_CEILING_INTERVALS = {
    [4] = 5,
    [5] = 4,
    [6] = 4,
}

ns.Bubblecraft = ns.Bubblecraft or {}

---@class BubblecraftBubble
---@field id integer
---@field color integer

---@class BubblecraftWaypoint
---@field x number
---@field y number

---@class BubblecraftSimResult
---@field waypoints BubblecraftWaypoint[]
---@field waypointCount? integer
---@field snapR? integer
---@field snapC? integer
---@field snapX? number
---@field snapY? number
---@field bounced boolean

---@class BubblecraftGame
---@field random fun(lo: integer, hi: integer): integer
---@field nextBubbleId integer
---@field boardVersion integer
---@field numColors integer
---@field isTutorial boolean
---@field tutorialStep? table
---@field wave integer
---@field score integer
---@field shots integer
---@field combo integer
---@field bestCombo integer
---@field popsTotal integer
---@field dropsTotal integer
---@field ceilingRows integer
---@field shotsUntilDrop integer
---@field currentColor integer
---@field nextColor integer
---@field runStartBest integer
---@field state string
---@field grid table<integer, table<integer, BubblecraftBubble|nil>>
local Game = {}
Game.__index = Game
Game.MIN_COLORS = 4
Game.MAX_COLORS = 6
Game.DEFAULT_COLORS = 5
Game.MAX_ROWS = MAX_ROWS
Game.BOARD_W = BOARD_W
Game.ROW_STEP = ROW_STEP
Game.BOARD_H = BOARD_H
Game.DEADLINE_ROW = DEADLINE_ROW
Game.DANGER_Y = DANGER_Y
Game.LAUNCH_X = LAUNCH_X
Game.LAUNCH_Y = LAUNCH_Y
Game.MAX_ANGLE = MAX_ANGLE
Game.COLLIDE_DIST = COLLIDE_DIST
Game.SHOT_SPEED = SHOT_SPEED
Game.CEILING_INTERVALS = CEILING_INTERVALS
ns.Bubblecraft.Game = Game

local function Key(r, c)
    return r * KEY_STRIDE + c
end

local function SetWaypoint(waypoints, idx, x, y)
    local wp = waypoints[idx]
    if wp then
        wp.x = x
        wp.y = y
    else
        waypoints[idx] = { x = x, y = y }
    end
end

---@param n any
---@return integer
function Game.ClampColors(n)
    return Util.ClampInt(n, Game.DEFAULT_COLORS, Game.MIN_COLORS, Game.MAX_COLORS)
end

---@param r integer
---@return integer
function Game.RowCols(r)
    return (r % 2 == 1) and 8 or 7
end

---@param r integer
---@param c integer
---@return boolean
function Game.InBounds(r, c)
    return r >= 1 and r <= MAX_ROWS and c >= 1 and c <= Game.RowCols(r)
end

---@param r integer
---@param c integer
---@return integer[][]
function Game.Neighbors(r, c)
    local out = {}
    local cols = Game.RowCols(r)
    if c - 1 >= 1 then out[#out + 1] = { r, c - 1 } end
    if c + 1 <= cols then out[#out + 1] = { r, c + 1 } end

    local odd = (r % 2 == 1)
    local c1 = odd and (c - 1) or c
    local c2 = odd and c or (c + 1)

    for dr = -1, 1, 2 do
        local nr = r + dr
        if nr >= 1 and nr <= MAX_ROWS then
            local nCols = Game.RowCols(nr)
            if c1 >= 1 and c1 <= nCols then out[#out + 1] = { nr, c1 } end
            if c2 >= 1 and c2 <= nCols then out[#out + 1] = { nr, c2 } end
        end
    end
    return out
end

---@param randomFn? fun(lo: integer, hi: integer): integer
---@return BubblecraftGame
function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.random = randomFn or random
    g.nextBubbleId = 0
    g.boardVersion = 0
    g:ResetRun(Game.DEFAULT_COLORS, false, nil)
    g.state = STATE.IDLE
    return g
end

---@param numColors? integer
---@param isTutorial? boolean
---@param tutorialStep? table
function Game:ResetRun(numColors, isTutorial, tutorialStep)
    self.numColors = Game.ClampColors(numColors or self.numColors)
    self.isTutorial = isTutorial and true or false
    self.tutorialStep = tutorialStep
    self.wave = 1
    self.score = 0
    self.shots = 0
    self.combo = 0
    self.bestCombo = 0
    self.popsTotal = 0
    self.dropsTotal = 0
    self.ceilingRows = 0
    self.shotsUntilDrop = isTutorial and 99 or self:GetCeilingInterval()
    self.currentColor = 1
    self.nextColor = 2
    self.runStartBest = 0
    self.state = STATE.PLAYING
    self.boardVersion = (self.boardVersion or 0) + 1
    self:ClearGrid()
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

---@param color integer
---@return BubblecraftBubble
function Game:NewBubble(color)
    self.nextBubbleId = self.nextBubbleId + 1
    return {
        id = self.nextBubbleId,
        color = color,
    }
end

-- Shrinks ceiling interval by 1 every two waves down to the per-difficulty minimum.
---@return integer
function Game:GetCeilingInterval()
    local c = Game.ClampColors(self.numColors)
    local base = CEILING_INTERVALS[c]
    local minInt = MIN_CEILING_INTERVALS[c]
    local reduction = floor(max(0, (self.wave or 1) - 1) / 2)
    return max(minInt, base - reduction)
end

---@param r integer
---@param c integer
---@param ceilingRowsOverride? number
---@return number, number
function Game:CellCenter(r, c, ceilingRowsOverride)
    local x = (r % 2 == 1) and (c - 0.5) or c
    local ceilRows = ceilingRowsOverride ~= nil and ceilingRowsOverride or (self.ceilingRows or 0)
    local y = ceilRows * ROW_STEP + 0.5 + (r - 1) * ROW_STEP
    return x, y
end

---@param r integer
---@param c integer
---@return BubblecraftBubble|nil
function Game:GetBubble(r, c)
    local row = self.grid[r]
    return row and row[c] or nil
end

---@param r integer
---@param c integer
---@param bubble BubblecraftBubble|nil
function Game:SetBubble(r, c, bubble)
    self.grid[r] = self.grid[r] or {}
    self.grid[r][c] = bubble
end

function Game:ClearGrid()
    self.grid = {}
    for r = 1, MAX_ROWS do
        self.grid[r] = {}
    end
end

---@param fn fun(r: integer, c: integer, bubble: BubblecraftBubble, row: table)
function Game:ForEachBubble(fn)
    for r = 1, MAX_ROWS do
        local row = self.grid[r]
        if row then
            for c = 1, Game.RowCols(r) do
                local b = row[c]
                if b then fn(r, c, b, row) end
            end
        end
    end
end

---@return integer
function Game:CountBubbles()
    local n = 0
    for r = 1, MAX_ROWS do
        local row = self.grid[r]
        if row then
            for c = 1, Game.RowCols(r) do
                if row[c] then n = n + 1 end
            end
        end
    end
    return n
end

---@return integer
function Game:GetMaxEffectiveRow()
    local maxEff = 0
    local ceilRows = self.ceilingRows or 0
    for r = 1, MAX_ROWS do
        local row = self.grid[r]
        if row then
            local cols = Game.RowCols(r)
            for c = 1, cols do
                if row[c] then
                    local eff = r + ceilRows
                    if eff > maxEff then maxEff = eff end
                    break
                end
            end
        end
    end
    return maxEff
end

---@return boolean
function Game:HasCrossedDeadline()
    return self:GetMaxEffectiveRow() >= DEADLINE_ROW
end

---@return integer[], table<integer, boolean>
function Game:GetPresentColors()
    local seen = {}
    local list = {}
    for r = 1, MAX_ROWS do
        local row = self.grid[r]
        if row then
            for c = 1, Game.RowCols(r) do
                local b = row[c]
                if b and b.color and not seen[b.color] then
                    seen[b.color] = true
                    list[#list + 1] = b.color
                end
            end
        end
    end
    sort(list)
    return list, seen
end

---@param r integer
---@param c integer
---@return boolean
function Game:HasAdjacentBubble(r, c)
    local row = self.grid[r]
    if row then
        local cols = Game.RowCols(r)
        if (c > 1 and row[c - 1] ~= nil) or (c < cols and row[c + 1] ~= nil) then return true end
    end
    local odd = (r % 2 == 1)
    local c1 = odd and (c - 1) or c
    local c2 = odd and c or (c + 1)
    for dr = -1, 1, 2 do
        local nr = r + dr
        if nr >= 1 and nr <= MAX_ROWS then
            local nRow = self.grid[nr]
            if nRow then
                local nCols = Game.RowCols(nr)
                if (c1 >= 1 and c1 <= nCols and nRow[c1] ~= nil) or (c2 >= 1 and c2 <= nCols and nRow[c2] ~= nil) then return true end
            end
        end
    end
    return false
end

---@return integer
function Game:PickColor()
    local present = self:GetPresentColors()
    if #present > 0 then return present[self.random(1, #present)] end
    return self.random(1, Game.ClampColors(self.numColors))
end

function Game:EnsurePlayableQueue()
    local present, seen = self:GetPresentColors()
    if #present == 0 then return end
    if not seen[self.currentColor] then self.currentColor = present[self.random(1, #present)] end
    if not seen[self.nextColor] then self.nextColor = present[self.random(1, #present)] end
end

---@return boolean
function Game:SwapQueue()
    if self.state ~= STATE.PLAYING or self.isTutorial then return false end
    self.currentColor, self.nextColor = self.nextColor, self.currentColor
    return true
end

function Game:FloodFill(seeds, acceptFn)
    local visited = {}
    local queue = {}
    for _, pos in ipairs(seeds) do
        local r, c = pos[1], pos[2]
        local k = Key(r, c)
        if not visited[k] and acceptFn(r, c) then
            visited[k] = true
            queue[#queue + 1] = { r, c }
        end
    end
    local head = 1
    while head <= #queue do
        local cur = queue[head]
        head = head + 1
        for _, nb in ipairs(Game.Neighbors(cur[1], cur[2])) do
            local nr, nc = nb[1], nb[2]
            local k = Key(nr, nc)
            if not visited[k] and acceptFn(nr, nc) then
                visited[k] = true
                queue[#queue + 1] = { nr, nc }
            end
        end
    end
    return queue, visited
end

function Game:PruneOrphans()
    local seeds = {}
    for c = 1, Game.RowCols(1) do
        if self:GetBubble(1, c) then seeds[#seeds + 1] = { 1, c } end
    end
    local _, anchored = self:FloodFill(seeds, function(r, c)
        return self:GetBubble(r, c) ~= nil
    end)

    local dropped = {}
    self:ForEachBubble(function(r, c, b, row)
        if not anchored[Key(r, c)] then
            local x, y = self:CellCenter(r, c)
            dropped[#dropped + 1] = { id = b.id, r = r, c = c, color = b.color, x = x, y = y }
            row[c] = nil
        end
    end)
    return dropped
end

---@param wave integer
function Game:GenerateWave(wave)
    self:ClearGrid()
    local numColors = Game.ClampColors(self.numColors)
    local rows = min(7, 5 + floor(max(0, wave - 1) / 2))
    local useShape = (wave >= 2) and (self.random(1, 100) <= 45)
    local shapeKind = useShape and self.random(1, 2) or 0

    for r = 1, rows do
        local cols = Game.RowCols(r)
        for c = 1, cols do
            local place = true
            if shapeKind == 1 and r >= 4 and (c == ceil(cols / 2)) then
                place = false
            elseif shapeKind == 2 and r >= 5 and (c == 1 or c == cols) then
                place = false
            end

            if place then
                local color = nil
                if self.random(1, 100) <= 60 then
                    local nbs = {}
                    for _, nb in ipairs(Game.Neighbors(r, c)) do
                        local b = self:GetBubble(nb[1], nb[2])
                        if b then nbs[#nbs + 1] = b.color end
                    end
                    if #nbs > 0 then color = nbs[self.random(1, #nbs)] end
                end
                self:SetBubble(r, c, self:NewBubble(color or self.random(1, numColors)))
            end
        end
    end

    self:PruneOrphans()

    local present = self:GetPresentColors()
    if #present < 2 then
        self:SetBubble(1, 1, self:NewBubble(1))
        self:SetBubble(1, 2, self:NewBubble(2))
    end
end

---@param numColors? integer
function Game:StartRun(numColors)
    self:ResetRun(numColors, false, nil)
    self:GenerateWave(1)
    self.currentColor = self:PickColor()
    self.nextColor = self:PickColor()
    self:EnsurePlayableQueue()
end

---@param step table
function Game:LoadTutorialStep(step)
    self:ResetRun(step.colors or 4, true, step)
    if step.rowsData then
        for r, rowStr in ipairs(step.rowsData) do
            local c = 0
            for ch in rowStr:gmatch("%S+") do
                c = c + 1
                local colNum = tonumber(ch)
                if colNum and colNum >= 1 and Game.InBounds(r, c) then self:SetBubble(r, c, self:NewBubble(colNum)) end
            end
        end
    end
    self.currentColor = step.currentColor or 1
    self.nextColor = step.nextColor or 2
end

-- Finds the closest valid empty cell in rows 1..13 (touching the ceiling or an existing orb).
---@param hitX number
---@param hitY number
---@return integer, integer
function Game:FindSnapCell(hitX, hitY)
    local bestR, bestC, bestD2 = nil, nil, huge
    local fallbackR, fallbackC, fallbackD2 = 1, 1, huge

    for r = 1, MAX_ROWS - 1 do
        for c = 1, Game.RowCols(r) do
            if not self:GetBubble(r, c) then
                local cx, cy = self:CellCenter(r, c)
                local dx, dy = cx - hitX, cy - hitY
                local d2 = dx * dx + dy * dy
                if d2 < fallbackD2 then
                    fallbackD2, fallbackR, fallbackC = d2, r, c
                end
                local eligible = (r == 1) or self:HasAdjacentBubble(r, c)
                if eligible and d2 < bestD2 then
                    bestD2, bestR, bestC = d2, r, c
                end
            end
        end
    end

    if bestR and bestC then return bestR, bestC end
    return fallbackR, fallbackC
end

---@param aimAngle number
---@param maxDist? number
---@param out? BubblecraftSimResult
---@return BubblecraftSimResult
function Game:SimulateShot(aimAngle, maxDist, out)
    local angle = Util.Clamp(aimAngle or 0, -MAX_ANGLE, MAX_ANGLE)
    local x, y = LAUNCH_X, LAUNCH_Y
    local vx, vy = sin(angle), -cos(angle)
    local minX, maxX = 0.5, BOARD_W - 0.5
    local ceilingY = (self.ceilingRows or 0) * ROW_STEP + 0.5
    local collideD2 = COLLIDE_DIST * COLLIDE_DIST

    local result = out or {}
    local waypoints = result.waypoints
    if not waypoints then
        waypoints = {}
        result.waypoints = waypoints
    end
    local wpCount = 1
    SetWaypoint(waypoints, 1, x, y)

    local bounced, hit = false, false
    local totalDist = 0

    for _ = 1, MAX_RAY_STEPS do
        local nx = x + vx * RAY_STEP
        local ny = y + vy * RAY_STEP

        -- Reflect horizontally across side walls (minX/maxX) at exact wall intersection time t
        if nx < minX and vx < 0 then
            local t = (minX - x) / (nx - x)
            wpCount = wpCount + 1
            SetWaypoint(waypoints, wpCount, minX, y + (ny - y) * t)
            nx = 2 * minX - nx
            vx = -vx
            bounced = true
        elseif nx > maxX and vx > 0 then
            local t = (maxX - x) / (nx - x)
            wpCount = wpCount + 1
            SetWaypoint(waypoints, wpCount, maxX, y + (ny - y) * t)
            nx = 2 * maxX - nx
            vx = -vx
            bounced = true
        end

        totalDist = totalDist + RAY_STEP

        if ny <= ceilingY then
            local denom = ny - y
            local t = (abs(denom) > 1e-6) and Util.Clamp((ceilingY - y) / denom, 0, 1) or 1
            x = x + (nx - x) * t
            y = ceilingY
            hit = true
            break
        end

        local hitBubble = false
        for r = 1, MAX_ROWS do
            local row = self.grid[r]
            if row then
                for c = 1, Game.RowCols(r) do
                    if row[c] then
                        local bx, by = self:CellCenter(r, c)
                        local dx, dy = nx - bx, ny - by
                        if (dx * dx + dy * dy) <= collideD2 then
                            hitBubble = true
                            break
                        end
                    end
                end
            end
            if hitBubble then break end
        end

        x, y = nx, ny
        if hitBubble then
            hit = true
            break
        end
        if maxDist and totalDist >= maxDist then break end
    end

    if hit or not maxDist then
        local snapR, snapC = self:FindSnapCell(x, y)
        local snapX, snapY = self:CellCenter(snapR, snapC)
        wpCount = wpCount + 1
        SetWaypoint(waypoints, wpCount, snapX, snapY)
        result.waypointCount = wpCount
        result.snapR = snapR
        result.snapC = snapC
        result.snapX = snapX
        result.snapY = snapY
        result.bounced = bounced
        if not out then
            for i = #waypoints, wpCount + 1, -1 do
                waypoints[i] = nil
            end
        end
        return result
    end

    wpCount = wpCount + 1
    SetWaypoint(waypoints, wpCount, x, y)
    result.waypointCount = wpCount
    result.snapR = nil
    result.snapC = nil
    result.snapX = nil
    result.snapY = nil
    result.bounced = bounced
    if not out then
        for i = #waypoints, wpCount + 1, -1 do
            waypoints[i] = nil
        end
    end
    return result
end

function Game:ResolveMatches(snapR, snapC, firedColor)
    local matched, dropped = {}, {}
    local cluster = self:FloodFill({ { snapR, snapC } }, function(r, c)
        local b = self:GetBubble(r, c)
        return b ~= nil and b.color == firedColor
    end)
    if #cluster >= 3 then
        for _, pos in ipairs(cluster) do
            local r, c = pos[1], pos[2]
            local b = self:GetBubble(r, c)
            if b then
                local x, y = self:CellCenter(r, c)
                matched[#matched + 1] = { id = b.id, r = r, c = c, color = b.color, x = x, y = y }
                self:SetBubble(r, c, nil)
            end
        end
        dropped = self:PruneOrphans()
    end
    return matched, dropped
end

-- Pop = 10 + 5 per extra beyond 3; Drop = 30 (+25 bonus each if >=3); multiplied by combo (up to 3x) & bank (1.25x).
function Game:ScoreShot(popCount, dropCount, bounced)
    if popCount < 3 then
        self.combo = 0
        return 0
    end
    self.combo = (self.combo or 0) + 1
    if self.combo > (self.bestCombo or 0) then self.bestCombo = self.combo end
    self.popsTotal = (self.popsTotal or 0) + popCount
    self.dropsTotal = (self.dropsTotal or 0) + dropCount

    local popPts = 10 * popCount + 5 * max(0, popCount - 3)
    local dropPts = 30 * dropCount + ((dropCount >= 3) and (25 * dropCount) or 0)
    local comboMult = (self.combo >= 2) and (1 + 0.5 * min(self.combo - 1, 4)) or 1
    local bankMult = bounced and 1.25 or 1
    local scoreDelta = floor((popPts + dropPts) * comboMult * bankMult + 0.5)
    self.score = (self.score or 0) + scoreDelta
    return scoreDelta
end

function Game:EvaluateTutorialGoal(popCount, dropCount, bounced)
    local step = self.tutorialStep
    if not step then return false, false end
    local goalType = step.goalType or "match"
    local met = false
    if goalType == "match" then
        met = (popCount >= 3)
    elseif goalType == "bank_match" then
        met = (popCount >= 3 and bounced)
    elseif goalType == "drop" then
        met = (popCount >= 3 and dropCount >= (step.minDrops or 3))
    end
    self.state = met and STATE.TUTORIAL_DONE or STATE.TUTORIAL_RETRY
    return met, not met
end

---@param aimAngle number
---@return table|nil
function Game:Fire(aimAngle)
    if self.state ~= STATE.PLAYING then return nil end

    local sim = self:SimulateShot(aimAngle)
    local firedColor = self.currentColor
    local bubble = self:NewBubble(firedColor)
    local snapR, snapC = sim.snapR or 1, sim.snapC or 1
    self:SetBubble(snapR, snapC, bubble)
    self.shots = (self.shots or 0) + 1

    local matched, dropped = self:ResolveMatches(snapR, snapC, firedColor)
    local scoreDelta = self:ScoreShot(#matched, #dropped, sim.bounced)
    self.boardVersion = (self.boardVersion or 0) + 1

    local result = {
        bubble = bubble,
        color = firedColor,
        waypoints = sim.waypoints,
        snapX = sim.snapX,
        snapY = sim.snapY,
        bounced = sim.bounced,
        matched = matched,
        dropped = dropped,
        combo = self.combo,
        scoreDelta = scoreDelta,
        waveCleared = false,
        waveBonus = 0,
        ceilingDropped = false,
        newCeilingRows = self.ceilingRows,
        gameOver = false,
        tutorialComplete = false,
        tutorialRetry = false,
    }

    if self.isTutorial and self.tutorialStep then
        result.tutorialComplete, result.tutorialRetry = self:EvaluateTutorialGoal(#matched, #dropped, sim.bounced)
        return result
    end

    if self:CountBubbles() == 0 then
        local waveBonus = 500 * self.wave
        self.score = (self.score or 0) + waveBonus
        result.waveCleared = true
        result.waveBonus = waveBonus
        result.scoreDelta = result.scoreDelta + waveBonus
        result.clearedWave = self.wave

        self.wave = self.wave + 1
        self.ceilingRows = 0
        self.shotsUntilDrop = self:GetCeilingInterval()
        result.newCeilingRows = 0

        self:GenerateWave(self.wave)
        self.currentColor = self:PickColor()
        self.nextColor = self:PickColor()
        self:EnsurePlayableQueue()
        return result
    end

    self.shotsUntilDrop = (self.shotsUntilDrop or self:GetCeilingInterval()) - 1
    if self.shotsUntilDrop <= 0 then
        self.ceilingRows = (self.ceilingRows or 0) + 1
        self.shotsUntilDrop = self:GetCeilingInterval()
        result.ceilingDropped = true
        result.newCeilingRows = self.ceilingRows
    end

    if self:HasCrossedDeadline() then
        self.state = STATE.LOST
        result.gameOver = true
        return result
    end

    self.currentColor = self.nextColor
    self.nextColor = self:PickColor()
    self:EnsurePlayableQueue()
    return result
end

---@return table
function Game:Serialize()
    local maxUsedRow = 0
    for r = 1, MAX_ROWS do
        local row = self.grid[r]
        if row then
            for c = 1, Game.RowCols(r) do
                if row[c] then
                    maxUsedRow = r
                    break
                end
            end
        end
    end

    local rowStrings = {}
    for r = 1, maxUsedRow do
        local chars = {}
        for c = 1, Game.RowCols(r) do
            local b = self:GetBubble(r, c)
            chars[c] = b and tostring(b.color) or "0"
        end
        rowStrings[r] = concat(chars)
    end

    return {
        version = 1,
        numColors = self.numColors,
        wave = self.wave,
        score = self.score,
        shots = self.shots,
        combo = self.combo,
        bestCombo = self.bestCombo,
        popsTotal = self.popsTotal,
        dropsTotal = self.dropsTotal,
        ceilingRows = self.ceilingRows,
        shotsUntilDrop = self.shotsUntilDrop,
        currentColor = self.currentColor,
        nextColor = self.nextColor,
        runStartBest = self.runStartBest or 0,
        rows = rowStrings,
    }
end

---@param data any
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" or data.version ~= 1 or type(data.rows) ~= "table" then return false end

    local numColors = Game.ClampColors(data.numColors)
    local wave = Util.ClampInt(data.wave, 1, 1)
    local ceilingRows = Util.ClampInt(data.ceilingRows, 0, 0)

    local parsedColors = {}
    local count = 0
    local maxRow = 0
    for r, str in ipairs(data.rows) do
        if r <= MAX_ROWS and type(str) == "string" then
            local cols = Game.RowCols(r)
            for c = 1, min(cols, #str) do
                local colVal = tonumber(str:sub(c, c))
                if colVal and colVal >= 1 and colVal <= numColors and colVal == floor(colVal) then
                    parsedColors[r] = parsedColors[r] or {}
                    parsedColors[r][c] = colVal
                    count = count + 1
                    if r > maxRow then maxRow = r end
                end
            end
        end
    end

    if count == 0 or (maxRow + ceilingRows) >= DEADLINE_ROW then return false end

    self:ResetRun(numColors, false, nil)
    self.wave = wave
    self.score = Util.ClampInt(data.score, 0, 0)
    self.shots = Util.ClampInt(data.shots, 0, 0)
    self.combo = Util.ClampInt(data.combo, 0, 0)
    self.bestCombo = Util.ClampInt(data.bestCombo, 0, 0)
    self.popsTotal = Util.ClampInt(data.popsTotal, 0, 0)
    self.dropsTotal = Util.ClampInt(data.dropsTotal, 0, 0)
    self.ceilingRows = ceilingRows
    local interval = self:GetCeilingInterval()
    self.shotsUntilDrop = Util.ClampInt(data.shotsUntilDrop, interval, 1, interval)
    self.runStartBest = Util.ClampInt(data.runStartBest, 0, 0)

    for r, rowCols in pairs(parsedColors) do
        for c, colVal in pairs(rowCols) do
            self:SetBubble(r, c, self:NewBubble(colVal))
        end
    end

    self.currentColor = Util.ClampInt(data.currentColor, 1, 1, self.numColors)
    self.nextColor = Util.ClampInt(data.nextColor, 1, 1, self.numColors)
    self:EnsurePlayableQueue()
    self.boardVersion = (self.boardVersion or 0) + 1
    return true
end
