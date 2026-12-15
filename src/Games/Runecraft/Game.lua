-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RunecraftGame: Pure Lua 5.1 match-3 rune puzzle engine (no WoW API dependencies).

local _, ns = ...

local abs = math.abs
local ceil = math.ceil
local max = math.max
local random = math.random
local sort = table.sort

local STATE = ns.STATE
local Util = ns.Util

ns.Runecraft = ns.Runecraft or {}

local RIGHT_DOWN_DIRS = { { 0, 1 }, { 1, 0 } }
local SPECIAL_SUFFIXES = { H = "stripe_h", V = "stripe_v", W = "wrapped" }
local VALID_SPECIALS = { stripe_h = true, stripe_v = true, wrapped = true }

---@class RunecraftPiece
---@field id integer
---@field kind "sweet"|"rainbow"
---@field color? integer
---@field special? "stripe_h"|"stripe_v"|"wrapped"
---@field primed boolean

---@class RunecraftCell
---@field piece RunecraftPiece|nil

---@class RunecraftGame
---@field random fun(a?: integer, b?: integer): integer
---@field nextPieceId integer
---@field state string
---@field grid RunecraftCell[][]
---@field score integer
---@field movesMade integer
---@field runStartBest? integer
---@field rows? integer
---@field cols? integer
---@field numColors? integer
---@field mechanics? table<string, boolean>
---@field isTutorial? boolean
---@field tutorial? table
---@field tutorialStepIndex? integer
---@field tutorialStep? table
local Game = {}
Game.__index = Game
Game.MIN_COLORS = 4
Game.MAX_COLORS = 6
Game.DEFAULT_COLORS = 5
Game.GRID_SIZE = 8
ns.Runecraft.Game = Game

local function Key(r, c)
    return r * 32 + c
end

local function NewCell(piece)
    return { piece = piece }
end

local function RowCoord(r, c)
    return r, c
end

local function ColCoord(c, r)
    return r, c
end

local function CompareFormationCell(a, b)
    return (a.r == b.r) and (a.c < b.c) or (a.r < b.r)
end

local function CollectFormationCells(clearSet, createdKeys)
    local cells = {}
    for key, entry in pairs(clearSet) do
        cells[#cells + 1] = {
            r = entry.r,
            c = entry.c,
            id = entry.piece and entry.piece.id,
            color = entry.piece and entry.piece.color,
            isForge = (createdKeys[key] == true),
        }
    end
    sort(cells, CompareFormationCell)
    return cells
end

local function BuildCluster(startRi, runs, cellRuns, visitedRun)
    local clusterRuns = {}
    local clusterKeys = {}
    local rq = { startRi }
    visitedRun[startRi] = true
    local head = 1
    while head <= #rq do
        local ri = rq[head]
        head = head + 1
        local run = runs[ri]
        clusterRuns[#clusterRuns + 1] = run
        for _, pos in ipairs(run.cells) do
            local key = Key(pos[1], pos[2])
            if not clusterKeys[key] then
                clusterKeys[key] = { r = pos[1], c = pos[2] }
                for _, otherRi in ipairs(cellRuns[key]) do
                    if not visitedRun[otherRi] then
                        visitedRun[otherRi] = true
                        rq[#rq + 1] = otherRi
                    end
                end
            end
        end
    end
    return clusterRuns, clusterKeys
end

local function ResolveSpecialSpec(clusterRuns, mechanics, swapDir)
    local maxH, maxV = 0, 0
    local hasH, hasV = false, false
    for _, run in ipairs(clusterRuns) do
        if run.dir == "h" then
            hasH = true
            if #run.cells > maxH then maxH = #run.cells end
        else
            hasV = true
            if #run.cells > maxV then maxV = #run.cells end
        end
    end

    if (maxH >= 5 or maxV >= 5) and mechanics.rainbow then
        return "rainbow", nil
    elseif hasH and hasV and mechanics.wrapped then
        return "sweet", "wrapped"
    elseif (maxH == 4 or maxV == 4) and mechanics.striped then
        local special
        if swapDir then
            special = (swapDir.dr ~= 0) and "stripe_v" or "stripe_h"
        else
            special = (maxH == 4) and "stripe_v" or "stripe_h"
        end
        return "sweet", special
    end
    return nil, nil
end

local function PickForgeSpot(clusterRuns, clusterKeys, cellRuns, focus, reserved)
    if focus then
        for key, pos in pairs(clusterKeys) do
            if focus[key] and not reserved[key] then return pos.r, pos.c end
        end
    end
    for key, pos in pairs(clusterKeys) do
        if #cellRuns[key] > 1 and not reserved[key] then return pos.r, pos.c end
    end
    local mid = clusterRuns[1].cells[ceil(#clusterRuns[1].cells / 2)]
    if not reserved[Key(mid[1], mid[2])] then return mid[1], mid[2] end
    for key, pos in pairs(clusterKeys) do
        if not reserved[key] then return pos.r, pos.c end
    end
    return nil, nil
end

local function MarkCellForBlast(self, clearSet, r, c)
    if not self:InBounds(r, c) then return end
    local cell = self.grid[r][c]
    if not cell then return end
    clearSet[Key(r, c)] = {
        r = r,
        c = c,
        piece = cell.piece,
        viaBlast = true,
        consumeWrappedNow = true,
    }
end

---@param n any
---@return integer
function Game.ClampColors(n)
    return Util.ClampInt(n, Game.DEFAULT_COLORS, Game.MIN_COLORS, Game.MAX_COLORS)
end

---@param randomFn? fun(a?: integer, b?: integer): integer
---@return RunecraftGame
function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.random = randomFn or random
    g.nextPieceId = 0
    g.state = STATE.IDLE
    g.grid = {}
    g.score = 0
    g.movesMade = 0
    g.runStartBest = 0
    return g
end

---@param kind "sweet"|"rainbow"
---@param color? integer
---@param special? "stripe_h"|"stripe_v"|"wrapped"
---@return RunecraftPiece
function Game:NewPiece(kind, color, special)
    self.nextPieceId = self.nextPieceId + 1
    return {
        id = self.nextPieceId,
        kind = kind, -- "sweet" (elemental rune), "rainbow" (Prismatic Core)
        color = color, -- 1..6 for elemental runes, nil for Prismatic Core
        special = special, -- nil, "stripe_h", "stripe_v", "wrapped"
        primed = false, -- true after Nova Rune first explosion while awaiting gravity + 2nd blast
    }
end

---@param r integer
---@param c integer
---@return boolean
function Game:InBounds(r, c)
    return r >= 1 and r <= self.rows and c >= 1 and c <= self.cols
end

---@param r integer
---@param c integer
---@return RunecraftCell|nil
function Game:Cell(r, c)
    local row = self.grid[r]
    return row and row[c]
end

---@param cell RunecraftCell|nil
---@return boolean
function Game:IsMatchableSweet(cell)
    return cell and cell.piece and cell.piece.kind == "sweet" and not cell.piece.primed and true or false
end

---@param r integer
---@param c integer
---@return boolean
function Game:CanSwapCell(r, c)
    local cell = self:Cell(r, c)
    return cell ~= nil and cell.piece ~= nil
end

---@param color integer
---@param fn fun(r: integer, c: integer, cell: RunecraftCell, piece: RunecraftPiece)
function Game:ForEachColor(color, fn)
    for r = 1, self.rows do
        for c = 1, self.cols do
            local cell = self.grid[r][c]
            local p = cell and cell.piece
            if p and p.kind == "sweet" and p.color == color then fn(r, c, cell, p) end
        end
    end
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

---@param rows integer
---@param cols integer
---@param numColors integer
---@param mechanics? table<string, boolean>
---@param isTutorial? boolean
function Game:ResetRun(rows, cols, numColors, mechanics, isTutorial)
    self.isTutorial = isTutorial and true or false
    self.rows = rows
    self.cols = cols
    self.numColors = numColors
    self.mechanics = mechanics or { striped = true, wrapped = true, rainbow = true }
    self.movesMade = 0
    self.score = 0
    self.grid = {}
    for r = 1, rows do
        self.grid[r] = {}
        for c = 1, cols do
            self.grid[r][c] = NewCell(nil)
        end
    end
end

---@param numColors? integer
---@param runStartBest? integer
function Game:LoadBoard(numColors, runStartBest)
    self.tutorial = nil
    self.tutorialStepIndex = nil
    self.tutorialStep = nil
    self.runStartBest = runStartBest or 0
    self:ResetRun(Game.GRID_SIZE, Game.GRID_SIZE, Game.ClampColors(numColors), nil, false)
    self:PopulateInitialBoard()
    self.state = STATE.PLAYING
end

---@param tok string
---@return RunecraftPiece|nil
function Game:ParseTutorialToken(tok)
    if tok == "." or tok == "" then return nil end
    if tok == "R" then return self:NewPiece("rainbow", nil, nil) end
    local col = tonumber(tok:sub(1, 1))
    if not col then return nil end
    return self:NewPiece("sweet", col, SPECIAL_SUFFIXES[tok:sub(2, 2)])
end

---@param tutDef table
---@param stepIdx integer
function Game:LoadTutorialStep(tutDef, stepIdx)
    local step = tutDef.steps[stepIdx]
    self.tutorial = tutDef
    self.tutorialStepIndex = stepIdx
    self.tutorialStep = step
    self.runStartBest = 0
    self:ResetRun(step.rows, step.cols, step.colors or 4, step.mechanics or {}, true)

    for r = 1, self.rows do
        local tokens = {}
        local rowStr = (step.pieces and step.pieces[r]) or ""
        for tok in rowStr:gmatch("%S+") do
            tokens[#tokens + 1] = tok
        end
        for c = 1, self.cols do
            if tokens[c] then self.grid[r][c].piece = self:ParseTutorialToken(tokens[c]) end
        end
    end
    self.state = STATE.PLAYING
end

---@param r integer
---@param c integer
---@return boolean
function Game:IsTutorialTargetCell(r, c)
    if not self.isTutorial or not self.tutorialStep then return false end
    local f, t = self.tutorialStep.from, self.tutorialStep.to
    return (r == f[1] and c == f[2]) or (r == t[1] and c == t[2])
end

function Game:PopulateInitialBoard()
    for _ = 1, 40 do
        for r = 1, self.rows do
            for c = 1, self.cols do
                local forbidden1 = (
                    c > 2
                    and self:IsMatchableSweet(self.grid[r][c - 1])
                    and self:IsMatchableSweet(self.grid[r][c - 2])
                    and self.grid[r][c - 1].piece.color == self.grid[r][c - 2].piece.color
                )
                        and self.grid[r][c - 1].piece.color
                    or nil
                local forbidden2 = (
                    r > 2
                    and self:IsMatchableSweet(self.grid[r - 1][c])
                    and self:IsMatchableSweet(self.grid[r - 2][c])
                    and self.grid[r - 1][c].piece.color == self.grid[r - 2][c].piece.color
                )
                        and self.grid[r - 1][c].piece.color
                    or nil
                local choices = {}
                for col = 1, self.numColors do
                    if col ~= forbidden1 and col ~= forbidden2 then choices[#choices + 1] = col end
                end
                self.grid[r][c].piece = self:NewPiece("sweet", choices[self.random(#choices)], nil)
            end
        end
        if self:FindValidMove() then return end
    end
end

---@param runs table[]
---@param dir "h"|"v"
---@param outerCount integer
---@param innerCount integer
---@param coordFn fun(o: integer, i: integer): integer, integer
function Game:ScanRunsInDirection(runs, dir, outerCount, innerCount, coordFn)
    for o = 1, outerCount do
        local i = 1
        while i <= innerCount do
            local r, c = coordFn(o, i)
            if self:IsMatchableSweet(self.grid[r][c]) then
                local color = self.grid[r][c].piece.color
                local len = 1
                while i + len <= innerCount do
                    local nr, nc = coordFn(o, i + len)
                    if self:IsMatchableSweet(self.grid[nr][nc]) and self.grid[nr][nc].piece.color == color then
                        len = len + 1
                    else
                        break
                    end
                end
                if len >= 3 then
                    local cells = {}
                    for k = 0, len - 1 do
                        local cr, cc = coordFn(o, i + k)
                        cells[#cells + 1] = { cr, cc }
                    end
                    runs[#runs + 1] = { dir = dir, color = color, cells = cells }
                end
                i = i + len
            else
                i = i + 1
            end
        end
    end
end

---@return table[]
function Game:FindRuns()
    local runs = {}
    self:ScanRunsInDirection(runs, "h", self.rows, self.cols, RowCoord)
    self:ScanRunsInDirection(runs, "v", self.cols, self.rows, ColCoord)
    return runs
end

---@param r integer
---@param c integer
---@return boolean
function Game:HasMatchAt(r, c)
    local cell = self:Cell(r, c)
    if not cell or not cell.piece or not self:IsMatchableSweet(cell) then return false end
    local color = cell.piece.color

    for _, axis in ipairs(RIGHT_DOWN_DIRS) do
        local dr, dc = axis[1], axis[2]
        local count = 1
        for sign = -1, 1, 2 do
            local step = 1
            while true do
                local nr, nc = r + dr * step * sign, c + dc * step * sign
                local neighbor = self:Cell(nr, nc)
                if neighbor and neighbor.piece and self:IsMatchableSweet(neighbor) and neighbor.piece.color == color then
                    count = count + 1
                    step = step + 1
                else
                    break
                end
            end
        end
        if count >= 3 then return true end
    end
    return false
end

---@param r1 integer
---@param c1 integer
---@param r2 integer
---@param c2 integer
---@return boolean
function Game:CanSwap(r1, c1, r2, c2)
    if not (self:InBounds(r1, c1) and self:InBounds(r2, c2)) then return false end
    if abs(r1 - r2) + abs(c1 - c2) ~= 1 then return false end
    if not (self:CanSwapCell(r1, c1) and self:CanSwapCell(r2, c2)) then return false end
    if self.isTutorial and self.tutorialStep then
        local f, t = self.tutorialStep.from, self.tutorialStep.to
        local matchesForward = (r1 == f[1] and c1 == f[2] and r2 == t[1] and c2 == t[2])
        local matchesReverse = (r1 == t[1] and c1 == t[2] and r2 == f[1] and c2 == f[2])
        if not (matchesForward or matchesReverse) then return false end
    end
    return true
end

---@param p1 RunecraftPiece
---@param p2 RunecraftPiece
---@return boolean
function Game:IsSpecialSwap(p1, p2)
    return p1.kind == "rainbow" or p2.kind == "rainbow" or (p1.special ~= nil and p2.special ~= nil)
end

---@return integer[]|nil
function Game:FindValidMove()
    for r = 1, self.rows do
        for c = 1, self.cols do
            if self:CanSwapCell(r, c) then
                for _, d in ipairs(RIGHT_DOWN_DIRS) do
                    local r2, c2 = r + d[1], c + d[2]
                    if self:CanSwap(r, c, r2, c2) then
                        local cA, cB = self.grid[r][c], self.grid[r2][c2]
                        if self:IsSpecialSwap(cA.piece, cB.piece) then return { r, c, r2, c2 } end
                        cA.piece, cB.piece = cB.piece, cA.piece
                        local hasMatch = self:HasMatchAt(r, c) or self:HasMatchAt(r2, c2)
                        cA.piece, cB.piece = cB.piece, cA.piece
                        if hasMatch then return { r, c, r2, c2 } end
                    end
                end
            end
        end
    end
    return nil
end

---@return integer
function Game:MostCommonSweetColor()
    local counts = {}
    for color = 1, self.numColors do
        local n = 0
        self:ForEachColor(color, function()
            n = n + 1
        end)
        counts[color] = n
    end
    local bestCol, bestN = 1, -1
    for col = 1, self.numColors do
        if counts[col] > bestN then
            bestN = counts[col]
            bestCol = col
        end
    end
    return bestCol
end

-- Clear wave pipeline ----------------------------------------------------------------

function Game:DetonateChain(clearSet, createdKeys, blastOrigins, explosions)
    local queue = {}
    local visitedDet = {}

    local function Enqueue(r, c, piece)
        local key = Key(r, c)
        if visitedDet[key] then return end
        visitedDet[key] = true
        queue[#queue + 1] = { r = r, c = c, piece = piece }
    end

    for key, entry in pairs(clearSet) do
        if not createdKeys[key] and entry.piece and (entry.piece.special or entry.piece.kind == "rainbow") then
            Enqueue(entry.r, entry.c, entry.piece)
        end
    end

    if blastOrigins then
        for _, origin in ipairs(blastOrigins) do
            visitedDet[Key(origin.r, origin.c)] = true
        end
    end

    local function HitCell(r, c)
        if not self:InBounds(r, c) then return end
        local cell = self.grid[r][c]
        if not cell then return end
        local key = Key(r, c)
        if not clearSet[key] then clearSet[key] = { r = r, c = c, piece = cell.piece } end
        if cell.piece and not createdKeys[key] and (cell.piece.special or cell.piece.kind == "rainbow") then Enqueue(r, c, cell.piece) end
    end

    local qi = 1
    while qi <= #queue do
        local item = queue[qi]
        qi = qi + 1
        local p = item.piece
        if p.special == "stripe_h" then
            explosions[#explosions + 1] = { r = item.r, c = item.c, kind = "stripe_h" }
            for cc = 1, self.cols do
                HitCell(item.r, cc)
            end
        elseif p.special == "stripe_v" then
            explosions[#explosions + 1] = { r = item.r, c = item.c, kind = "stripe_v" }
            for rr = 1, self.rows do
                HitCell(rr, item.c)
            end
        elseif p.special == "wrapped" then
            explosions[#explosions + 1] = { r = item.r, c = item.c, kind = "wrapped" }
            for dr = -1, 1 do
                for dc = -1, 1 do
                    HitCell(item.r + dr, item.c + dc)
                end
            end
        elseif p.kind == "rainbow" then
            local targetColor = self:MostCommonSweetColor()
            explosions[#explosions + 1] = { r = item.r, c = item.c, kind = "rainbow", color = targetColor }
            self:ForEachColor(targetColor, function(rr, cc)
                HitCell(rr, cc)
            end)
        end
    end
end

function Game:ApplyClears(clearSet, createdKeys)
    local clearedVisuals = {}
    local primedWrapped = {}
    local clearedCount = 0

    for key, entry in pairs(clearSet) do
        local r, c = entry.r, entry.c
        local cell = self.grid[r][c]
        local p = cell and cell.piece
        if createdKeys[key] then
            if p and p.kind == "sweet" then clearedCount = clearedCount + 1 end
        elseif p then
            if p.special == "wrapped" and not p.primed and not entry.consumeWrappedNow then
                p.primed = true
                primedWrapped[#primedWrapped + 1] = { r = r, c = c, id = p.id }
                clearedCount = clearedCount + 1
            else
                clearedVisuals[#clearedVisuals + 1] = {
                    r = r,
                    c = c,
                    id = p.id,
                    kind = p.kind,
                    color = p.color,
                    special = p.special,
                }
                cell.piece = nil
                clearedCount = clearedCount + 1
            end
        end
    end

    return clearedVisuals, primedWrapped, clearedCount
end

function Game:SpawnCreatedSpecials(createdList)
    local createdEvents = {}
    for _, spec in ipairs(createdList) do
        local cell = self.grid[spec.r][spec.c]
        local replacedId = cell.piece and cell.piece.id
        local newPiece
        if spec.kind == "rainbow" then
            newPiece = self:NewPiece("rainbow", nil, nil)
        else
            newPiece = self:NewPiece("sweet", spec.color, spec.special)
        end
        cell.piece = newPiece
        createdEvents[#createdEvents + 1] = {
            r = spec.r,
            c = spec.c,
            piece = newPiece,
            replacedId = replacedId,
            color = spec.color,
        }
    end
    return createdEvents
end

function Game:ExecuteClearWave(params)
    local clearSet = params.clearSet
    local createdList = params.createdList or {}
    local explosions = params.explosions or {}
    local cascade = params.cascade or 1

    local createdKeys = {}
    for _, spec in ipairs(createdList) do
        createdKeys[Key(spec.r, spec.c)] = true
    end

    local formationCells = CollectFormationCells(clearSet, createdKeys)
    self:DetonateChain(clearSet, createdKeys, params.blastOrigins, explosions)
    local clearedVisuals, primedWrapped, clearedCount = self:ApplyClears(clearSet, createdKeys)
    local createdEvents = self:SpawnCreatedSpecials(createdList)

    local mult = max(1, cascade)
    local points = ((params.basePoints or 0) + clearedCount * 30 + #explosions * 120) * mult
    self.score = self.score + points

    local highlightStep = {
        type = "highlight",
        kind = params.waveKind,
        cascade = cascade,
        cells = formationCells,
        hasForge = (#createdList > 0),
    }

    local clearStep = {
        type = "clear",
        kind = params.waveKind,
        cascade = cascade,
        points = points,
        cleared = clearedVisuals,
        created = createdEvents,
        explosions = explosions,
        primed = primedWrapped,
    }

    return highlightStep, clearStep
end

-- Gravity & cascade resolution -------------------------------------------------------

function Game:SnapshotPiecePositions()
    local startPos = {}
    for r = 1, self.rows do
        for c = 1, self.cols do
            local p = self.grid[r][c].piece
            if p then startPos[p.id] = { r = r, c = c } end
        end
    end
    return startPos
end

function Game:ApplyGravity()
    local startPos = self:SnapshotPiecePositions()
    local spawns = {}
    local moves = {}

    for c = 1, self.cols do
        local writeR = self.rows
        for readR = self.rows, 1, -1 do
            local p = self.grid[readR][c].piece
            if p then
                if writeR ~= readR then
                    self.grid[writeR][c].piece = p
                    self.grid[readR][c].piece = nil
                end
                local st = startPos[p.id]
                if st and st.r ~= writeR then
                    moves[#moves + 1] = {
                        id = p.id,
                        fromR = st.r,
                        fromC = st.c,
                        toR = writeR,
                        toC = c,
                    }
                end
                writeR = writeR - 1
            end
        end

        local emptyCount = writeR
        for r = 1, emptyCount do
            local piece = self:NewPiece("sweet", self.random(self.numColors), nil)
            self.grid[r][c].piece = piece
            spawns[#spawns + 1] = {
                piece = piece,
                toR = r,
                toC = c,
                fromR = r - emptyCount,
            }
        end
    end

    return {
        type = "fall",
        moves = moves,
        spawns = spawns,
    }
end

function Game:DetonatePrimedWrapped(steps, cascade)
    local clearSet = {}
    local found = false
    for r = 1, self.rows do
        for c = 1, self.cols do
            local cell = self.grid[r][c]
            if cell and cell.piece and cell.piece.special == "wrapped" and cell.piece.primed then
                found = true
                clearSet[Key(r, c)] = { r = r, c = c, piece = cell.piece, consumeWrappedNow = true }
            end
        end
    end
    if not found then return false end

    local hl, clr = self:ExecuteClearWave({
        clearSet = clearSet,
        explosions = {},
        cascade = cascade,
        waveKind = "wrapped_pulse",
        basePoints = 150,
    })
    if hl and #hl.cells > 0 then steps[#steps + 1] = hl end
    steps[#steps + 1] = clr
    steps[#steps + 1] = self:ApplyGravity()
    return true
end

function Game:CollectMatchWave(runs, focus, swapDir)
    local clearSet = {}
    local cellRuns = {}
    local basePoints = 0

    for ri, run in ipairs(runs) do
        basePoints = basePoints + (#run.cells >= 5 and 200 or (#run.cells == 4 and 100 or 50))
        for _, pos in ipairs(run.cells) do
            local key = Key(pos[1], pos[2])
            clearSet[key] = { r = pos[1], c = pos[2], piece = self.grid[pos[1]][pos[2]].piece }
            cellRuns[key] = cellRuns[key] or {}
            cellRuns[key][#cellRuns[key] + 1] = ri
        end
    end

    local visitedRun = {}
    local created = {}
    local reserved = {}

    for startRi = 1, #runs do
        if not visitedRun[startRi] then
            local clusterRuns, clusterKeys = BuildCluster(startRi, runs, cellRuns, visitedRun)
            local specKind, specSpecial = ResolveSpecialSpec(clusterRuns, self.mechanics, swapDir)
            if specKind then
                local spotR, spotC = PickForgeSpot(clusterRuns, clusterKeys, cellRuns, focus, reserved)
                if spotR then
                    reserved[Key(spotR, spotC)] = true
                    created[#created + 1] = {
                        r = spotR,
                        c = spotC,
                        kind = specKind,
                        color = clusterRuns[1].color,
                        special = specSpecial,
                    }
                end
            end
        end
    end

    return clearSet, created, basePoints
end

function Game:ResolveCascade(steps, focus, cascade, swapDir)
    while true do
        if self:DetonatePrimedWrapped(steps, max(1, cascade)) then
            cascade = cascade + 1
        else
            local runs = self:FindRuns()
            if #runs == 0 then break end
            cascade = cascade + 1
            local clearSet, created, basePoints = self:CollectMatchWave(runs, focus, swapDir)
            local hl, clr = self:ExecuteClearWave({
                clearSet = clearSet,
                createdList = created,
                explosions = {},
                cascade = cascade,
                waveKind = "match",
                basePoints = basePoints,
            })
            if hl and #hl.cells > 0 then steps[#steps + 1] = hl end
            steps[#steps + 1] = clr
            steps[#steps + 1] = self:ApplyGravity()
            focus = nil
            swapDir = nil
        end
    end
    return cascade
end

-- Special swap execution -------------------------------------------------------------

function Game:ExecuteRainbowCombo(p1, r1, c1, r2, c2, clearSet, explosions)
    local p2 = self.grid[r2][c2].piece
    if p1.kind == "rainbow" and p2 and p2.kind == "rainbow" then
        explosions[#explosions + 1] = { r = r2, c = c2, kind = "supernova" }
        for r = 1, self.rows do
            for c = 1, self.cols do
                MarkCellForBlast(self, clearSet, r, c)
            end
        end
        return "supernova", 1000
    end

    local rbR, rbC = (p1.kind == "rainbow") and r1 or r2, (p1.kind == "rainbow") and c1 or c2
    local otR, otC = (p1.kind == "rainbow") and r2 or r1, (p1.kind == "rainbow") and c2 or c1
    local other = self.grid[otR][otC].piece
    local otherSpec = other and other.special
    local targetColor = (other and other.color) or self:MostCommonSweetColor()

    MarkCellForBlast(self, clearSet, rbR, rbC)
    MarkCellForBlast(self, clearSet, otR, otC)
    explosions[#explosions + 1] = { r = rbR, c = rbC, kind = "rainbow", color = targetColor }

    local flip = 0
    self:ForEachColor(targetColor, function(r, c, _, piece)
        if otherSpec == "stripe_h" or otherSpec == "stripe_v" then
            flip = flip + 1
            piece.special = (flip % 2 == 1) and "stripe_h" or "stripe_v"
        elseif otherSpec == "wrapped" then
            piece.special = "wrapped"
        end
        MarkCellForBlast(self, clearSet, r, c)
    end)

    if otherSpec == "stripe_h" or otherSpec == "stripe_v" then
        return "rainbow_stripe", 600
    elseif otherSpec == "wrapped" then
        return "rainbow_wrapped", 700
    end
    return "rainbow", 400
end

function Game:ExecuteSpecialSwap(steps, r1, c1, r2, c2)
    local p1, p2 = self.grid[r1][c1].piece, self.grid[r2][c2].piece
    local clearSet = {}
    local origins = { { r = r1, c = c1 }, { r = r2, c = c2 } }
    local explosions = {}
    local waveKind, basePoints

    if p1.kind == "rainbow" or p2.kind == "rainbow" then
        waveKind, basePoints = self:ExecuteRainbowCombo(p1, r1, c1, r2, c2, clearSet, explosions)
    elseif p1.special == "wrapped" and p2.special == "wrapped" then
        waveKind, basePoints = "mega_wrapped", 650
        explosions[#explosions + 1] = { r = r2, c = c2, kind = "mega_wrapped" }
        for dr = -2, 2 do
            for dc = -2, 2 do
                MarkCellForBlast(self, clearSet, r2 + dr, c2 + dc)
            end
        end
    elseif p1.special == "wrapped" or p2.special == "wrapped" then
        waveKind, basePoints = "mega_cross", 550
        explosions[#explosions + 1] = { r = r2, c = c2, kind = "mega_cross" }
        for d = -1, 1 do
            if self:InBounds(r2 + d, c2) then
                for c = 1, self.cols do
                    MarkCellForBlast(self, clearSet, r2 + d, c)
                end
            end
            if self:InBounds(r2, c2 + d) then
                for r = 1, self.rows do
                    MarkCellForBlast(self, clearSet, r, c2 + d)
                end
            end
        end
    else
        waveKind, basePoints = "cross", 350
        explosions[#explosions + 1] = { r = r2, c = c2, kind = "stripe_h" }
        explosions[#explosions + 1] = { r = r2, c = c2, kind = "stripe_v" }
        for c = 1, self.cols do
            MarkCellForBlast(self, clearSet, r2, c)
        end
        for r = 1, self.rows do
            MarkCellForBlast(self, clearSet, r, c2)
        end
    end

    local hl, clr = self:ExecuteClearWave({
        clearSet = clearSet,
        blastOrigins = origins,
        explosions = explosions,
        cascade = 1,
        waveKind = waveKind,
        basePoints = basePoints,
    })
    if hl and #hl.cells > 0 then steps[#steps + 1] = hl end
    steps[#steps + 1] = clr
    steps[#steps + 1] = self:ApplyGravity()
end

---@param r1 integer
---@param c1 integer
---@param r2 integer
---@param c2 integer
---@return table[]|nil
function Game:Swap(r1, c1, r2, c2)
    if self.state ~= STATE.PLAYING or not self:CanSwap(r1, c1, r2, c2) then return nil end

    local cA, cB = self.grid[r1][c1], self.grid[r2][c2]
    local idA = cA.piece and cA.piece.id
    local idB = cB.piece and cB.piece.id
    local steps = {}
    cA.piece, cB.piece = cB.piece, cA.piece

    local isSpec = self:IsSpecialSwap(cA.piece, cB.piece)
    if not isSpec and not (self:HasMatchAt(r1, c1) or self:HasMatchAt(r2, c2)) then
        cA.piece, cB.piece = cB.piece, cA.piece
        return { { type = "invalid", a = { r1, c1 }, b = { r2, c2 }, idA = idA, idB = idB } }
    end

    if not self.isTutorial then self.movesMade = (self.movesMade or 0) + 1 end
    steps[#steps + 1] = { type = "swap", a = { r1, c1 }, b = { r2, c2 }, idA = idA, idB = idB }

    if isSpec then
        self:ExecuteSpecialSwap(steps, r1, c1, r2, c2)
        self:ResolveCascade(steps, nil, 1, nil)
    else
        local focus = { [Key(r1, c1)] = true, [Key(r2, c2)] = true }
        local swapDir = { dr = r2 - r1, dc = c2 - c1 }
        self:ResolveCascade(steps, focus, 0, swapDir)
    end

    if self.isTutorial then
        self.state = STATE.TUTORIAL_DONE
        steps[#steps + 1] = { type = "tutorial_step_done" }
        return steps
    end

    if not self:FindValidMove() then
        self.state = STATE.LOST
        steps[#steps + 1] = {
            type = "game_over",
            score = self.score,
            movesMade = self.movesMade,
            numColors = self.numColors,
        }
    end

    return steps
end

---@return table|nil
function Game:Serialize()
    if self.isTutorial or self.state ~= STATE.PLAYING then return nil end
    local gridCopy = {}
    for r = 1, self.rows do
        gridCopy[r] = {}
        for c = 1, self.cols do
            local p = self.grid[r][c].piece
            gridCopy[r][c] = {
                p = p and { k = p.kind, col = p.color, s = p.special, pr = p.primed or false } or nil,
            }
        end
    end
    return {
        numColors = self.numColors,
        movesMade = self.movesMade or 0,
        score = self.score,
        runStartBest = self.runStartBest or 0,
        grid = gridCopy,
    }
end

---@param saved any
---@return boolean
function Game:RestoreState(saved)
    if type(saved) ~= "table" or type(saved.grid) ~= "table" then return false end
    if saved.levelId and saved.levelId > 0 and not saved.isEndless then return false end

    local rows = #saved.grid
    local cols = type(saved.grid[1]) == "table" and #saved.grid[1] or 0
    if rows < 4 or cols < 4 then return false end
    for r = 1, rows do
        if type(saved.grid[r]) ~= "table" or #saved.grid[r] ~= cols then return false end
    end

    local numColors = Game.ClampColors(saved.numColors or 6)
    local restoredGrid = {}
    for r = 1, rows do
        restoredGrid[r] = {}
        for c = 1, cols do
            local sc = saved.grid[r][c]
            if type(sc) ~= "table" then return false end
            local piece = nil
            if type(sc.p) == "table" then
                if sc.p.k == "rainbow" then
                    piece = self:NewPiece("rainbow", nil, nil)
                elseif sc.p.k == "sweet" and sc.p.col ~= nil then
                    local special = Util.ClampEnum(sc.p.s, VALID_SPECIALS, nil)
                    piece = self:NewPiece("sweet", Util.ClampInt(sc.p.col, 1, 1, numColors), special)
                    piece.primed = sc.p.pr and true or false
                else
                    return false
                end
            end
            restoredGrid[r][c] = NewCell(piece)
        end
    end

    local prevRows, prevCols, prevGrid, prevColors = self.rows, self.cols, self.grid, self.numColors
    local prevTutorial = self.isTutorial
    self.rows, self.cols, self.grid, self.numColors, self.isTutorial = rows, cols, restoredGrid, numColors, false
    if not self:FindValidMove() then
        self.rows, self.cols, self.grid, self.numColors, self.isTutorial = prevRows, prevCols, prevGrid, prevColors, prevTutorial
        return false
    end

    self.tutorial = nil
    self.tutorialStepIndex = nil
    self.tutorialStep = nil
    self.mechanics = { striped = true, wrapped = true, rainbow = true }
    self.movesMade = Util.ClampInt(saved.movesMade, 0, 0)
    self.score = Util.ClampInt(saved.score, 0, 0)
    self.runStartBest = saved.runStartBest ~= nil and Util.ClampInt(saved.runStartBest, 0, 0) or nil
    self.state = STATE.PLAYING
    return true
end
