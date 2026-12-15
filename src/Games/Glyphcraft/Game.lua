-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GlyphcraftGame: Pure-Lua 5.1 Nonogram / Picross logic engine (zero WoW API dependencies).

local _, ns = ...

local max = math.max
local min = math.min

local STATE = ns.STATE
local Util = ns.Util

ns.Glyphcraft = ns.Glyphcraft or {}
local Puzzles = ns.Glyphcraft.Puzzles

---@class GlyphcraftGame
---@field size integer
---@field puzzleId string|nil
---@field puzzle GlyphcraftPuzzle|nil
---@field solution boolean[]
---@field cells integer[]
---@field totalTargetFilled integer
---@field filledCount integer
---@field rowClues integer[][]
---@field colClues integer[][]
---@field rowSatisfied boolean[]
---@field colSatisfied boolean[]
---@field maxRowClues integer
---@field maxColClues integer
---@field elapsed number
---@field moves integer
---@field hintsUsed integer
---@field hasStartedMove boolean
---@field milestoneAwarded table<integer, boolean>
---@field isTutorial boolean
---@field tutorialStep? table
---@field state string
local Game = {}
Game.__index = Game
ns.Glyphcraft.Game = Game

Game.SIZES = Puzzles.SIZES
Game.DEFAULT_SIZE = Puzzles.DEFAULT_SIZE
Game.CELL = {
    EMPTY = 0,
    FILLED = 1,
    MARKED = 2,
}
Game.BRUSH = {
    FILL = "fill",
    ERASE_FILL = "erase_fill",
    MARK = "mark",
    ERASE_MARK = "erase_mark",
}

Game.ICON_TEXTURE = "Interface\\Icons\\INV_Misc_Rune_01"
Game.SCROLL_ICON = "Interface\\Icons\\INV_Scroll_02"
Game.RUNE_ICON = "Interface\\Icons\\INV_Misc_Rune_06"

local MILESTONE_KEYS = { 25, 50, 75 }

---@param values boolean[]
---@return integer[]
function Game.ComputeLineClues(values)
    local clues = {}
    local run = 0
    for i = 1, #values do
        if values[i] then
            run = run + 1
        elseif run > 0 then
            clues[#clues + 1] = run
            run = 0
        end
    end
    if run > 0 then clues[#clues + 1] = run end
    if #clues == 0 then clues[1] = 0 end
    return clues
end

---@param a integer[]
---@param b integer[]
---@return boolean
function Game.CluesEqual(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

local function BuildLineCluesForGrid(size, boolGrid)
    local rowClues, colClues = {}, {}
    local maxRowClues, maxColClues = 1, 1
    local line = {}

    for r = 1, size do
        for c = 1, size do
            line[c] = boolGrid[(r - 1) * size + c] and true or false
        end
        local clues = Game.ComputeLineClues(line)
        rowClues[r] = clues
        if #clues > maxRowClues then maxRowClues = #clues end
    end

    for c = 1, size do
        for r = 1, size do
            line[r] = boolGrid[(r - 1) * size + c] and true or false
        end
        local clues = Game.ComputeLineClues(line)
        colClues[c] = clues
        if #clues > maxColClues then maxColClues = #clues end
    end

    return rowClues, colClues, maxRowClues, maxColClues
end

local function ParsePuzzleSolution(puzzle)
    local s = puzzle.size
    local sol = {}
    local total = 0
    for r = 1, s do
        local rowStr = puzzle.rows[r] or ""
        for c = 1, s do
            local filled = rowStr:sub(c, c) == "#"
            sol[(r - 1) * s + c] = filled
            if filled then total = total + 1 end
        end
    end
    return sol, total
end

---@return GlyphcraftGame
function Game.New()
    local g = setmetatable({}, Game)
    g:ResetToIdle()
    return g
end

function Game:ResetToIdle()
    local puzzle = Puzzles.GetDefault(Puzzles.DEFAULT_SIZE)
    self.size = puzzle.size
    self.puzzleId = puzzle.id
    self.puzzle = puzzle
    self.solution = {}
    self.cells = {}
    self.totalTargetFilled = 0
    self.filledCount = 0
    self.rowClues = {}
    self.colClues = {}
    self.rowSatisfied = {}
    self.colSatisfied = {}
    self.maxRowClues = 1
    self.maxColClues = 1
    self.elapsed = 0
    self.moves = 0
    self.hintsUsed = 0
    self.hasStartedMove = false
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
---@return integer|nil
function Game:GetCell(r, c)
    if not self:InBounds(r, c) then return nil end
    return self.cells[(r - 1) * self.size + c]
end

---@param r integer
---@param c integer
---@return boolean
function Game:GetSolution(r, c)
    if not self:InBounds(r, c) then return false end
    return self.solution[(r - 1) * self.size + c] and true or false
end

function Game:UpdateLineSatisfaction(r, c)
    local s = self.size
    local rowVals = {}
    for col = 1, s do
        rowVals[col] = self.cells[(r - 1) * s + col] == Game.CELL.FILLED
    end
    self.rowSatisfied[r] = Game.CluesEqual(Game.ComputeLineClues(rowVals), self.rowClues[r])

    local colVals = {}
    for row = 1, s do
        colVals[row] = self.cells[(row - 1) * s + c] == Game.CELL.FILLED
    end
    self.colSatisfied[c] = Game.CluesEqual(Game.ComputeLineClues(colVals), self.colClues[c])
end

function Game:RecomputeAllSatisfaction()
    local s = self.size
    local line = {}
    for r = 1, s do
        for c = 1, s do
            line[c] = self.cells[(r - 1) * s + c] == Game.CELL.FILLED
        end
        self.rowSatisfied[r] = Game.CluesEqual(Game.ComputeLineClues(line), self.rowClues[r])
    end
    for c = 1, s do
        for r = 1, s do
            line[r] = self.cells[(r - 1) * s + c] == Game.CELL.FILLED
        end
        self.colSatisfied[c] = Game.CluesEqual(Game.ComputeLineClues(line), self.colClues[c])
    end
end

---@return boolean
function Game:AllCluesSatisfied()
    for r = 1, self.size do
        if not self.rowSatisfied[r] then return false end
    end
    for c = 1, self.size do
        if not self.colSatisfied[c] then return false end
    end
    return true
end

---@return number
function Game:GetCorrectFillRatio()
    if self.totalTargetFilled <= 0 then return 0 end
    local correct = 0
    for i = 1, self.size * self.size do
        if self.solution[i] and self.cells[i] == Game.CELL.FILLED then correct = correct + 1 end
    end
    return min(1, correct / self.totalTargetFilled)
end

---@param sizeOrPuzzleId? integer|string
---@param puzzleId? string
function Game:NewGame(sizeOrPuzzleId, puzzleId)
    local puzzle
    if type(sizeOrPuzzleId) == "string" then
        puzzle = Puzzles.GetById(sizeOrPuzzleId)
    elseif type(puzzleId) == "string" then
        puzzle = Puzzles.GetById(puzzleId)
    end
    if not puzzle then
        local s = type(sizeOrPuzzleId) == "number" and Puzzles.ClampSize(sizeOrPuzzleId) or Puzzles.DEFAULT_SIZE
        puzzle = Puzzles.GetDefault(s)
    end

    local s = puzzle.size
    local sol, totalFilled = ParsePuzzleSolution(puzzle)
    local cells = {}
    for i = 1, s * s do
        cells[i] = Game.CELL.EMPTY
    end

    self.size = s
    self.puzzleId = puzzle.id
    self.puzzle = puzzle
    self.solution = sol
    self.cells = cells
    self.totalTargetFilled = totalFilled
    self.filledCount = 0
    self.rowClues, self.colClues, self.maxRowClues, self.maxColClues = BuildLineCluesForGrid(s, sol)
    self.rowSatisfied = {}
    self.colSatisfied = {}
    self:RecomputeAllSatisfaction()
    self.elapsed = 0
    self.moves = 0
    self.hintsUsed = 0
    self.hasStartedMove = false
    self.milestoneAwarded = {}
    self.isTutorial = false
    self.tutorialStep = nil
    self.state = STATE.PLAYING
end

function Game:CheckTutorialAllowed(r, c, mode)
    local step = self.tutorialStep
    if not self.isTutorial or not step then return true end
    if step.requireMode and step.requireMode ~= mode then return false end
    if step.requireRow and step.requireRow ~= r then return false end
    if step.requireCells then
        local found = false
        for _, pos in ipairs(step.requireCells) do
            if pos[1] == r and pos[2] == c then
                found = true
                break
            end
        end
        if not found then return false end
    end
    return true
end

function Game:CheckTutorialGoal()
    local step = self.tutorialStep
    if not self.isTutorial or not step then return false end
    if step.goalType == "row_filled" and step.requireRow then
        local s = self.size
        local r = step.requireRow
        for c = 1, s do
            local idx = (r - 1) * s + c
            local wantFill = self.solution[idx]
            local isFill = self.cells[idx] == Game.CELL.FILLED
            if wantFill ~= isFill then return false end
        end
        return true
    elseif step.goalType == "cells_marked" and step.requireCells then
        for _, pos in ipairs(step.requireCells) do
            if self:GetCell(pos[1], pos[2]) ~= Game.CELL.MARKED then return false end
        end
        return true
    elseif step.goalType == "solve" then
        return self:AllCluesSatisfied()
    end
    return false
end

---@param r integer
---@param c integer
---@param button string
---@return table|nil, string|nil
function Game:StartBrush(r, c, button)
    if self.state ~= STATE.PLAYING or not self:InBounds(r, c) then return nil, nil end
    local cur = self:GetCell(r, c)
    local mode = nil
    if button == "LeftButton" then
        if cur == Game.CELL.EMPTY then
            mode = Game.BRUSH.FILL
        elseif cur == Game.CELL.FILLED then
            mode = Game.BRUSH.ERASE_FILL
        end
    elseif button == "RightButton" then
        if cur == Game.CELL.EMPTY then
            mode = Game.BRUSH.MARK
        elseif cur == Game.CELL.MARKED then
            mode = Game.BRUSH.ERASE_MARK
        end
    end
    if not mode then return nil, nil end
    local res = self:ApplyBrush(r, c, mode)
    if not res then return nil, nil end
    return res, mode
end

---@param r integer
---@param c integer
---@param mode string
---@return table|nil
function Game:ApplyBrush(r, c, mode)
    if self.state ~= STATE.PLAYING or not self:InBounds(r, c) then return nil end
    if not self:CheckTutorialAllowed(r, c, mode) then return nil end

    local idx = self:CellIndex(r, c)
    local cur = self.cells[idx]
    local nextVal = cur

    if mode == Game.BRUSH.FILL then
        if cur == Game.CELL.EMPTY then nextVal = Game.CELL.FILLED end
    elseif mode == Game.BRUSH.ERASE_FILL then
        if cur == Game.CELL.FILLED then nextVal = Game.CELL.EMPTY end
    elseif mode == Game.BRUSH.MARK then
        if cur == Game.CELL.EMPTY then nextVal = Game.CELL.MARKED end
    elseif mode == Game.BRUSH.ERASE_MARK then
        if cur == Game.CELL.MARKED then nextVal = Game.CELL.EMPTY end
    end

    if nextVal == cur then return nil end

    local prevRowSat = self.rowSatisfied[r]
    local prevColSat = self.colSatisfied[c]

    self.cells[idx] = nextVal
    if cur == Game.CELL.FILLED and nextVal ~= Game.CELL.FILLED then
        self.filledCount = max(0, self.filledCount - 1)
    elseif cur ~= Game.CELL.FILLED and nextVal == Game.CELL.FILLED then
        self.filledCount = self.filledCount + 1
    end

    self.hasStartedMove = true
    self.moves = self.moves + 1
    self:UpdateLineSatisfaction(r, c)

    local won = false
    local tutorialDone = false
    if self.isTutorial then
        if self:CheckTutorialGoal() then
            self.state = STATE.TUTORIAL_DONE
            tutorialDone = true
        end
    else
        if self:AllCluesSatisfied() then
            self.state = STATE.WON
            won = true
        end
    end

    return {
        action = "brush",
        r = r,
        c = c,
        value = nextVal,
        mode = mode,
        rowSatisfied = self.rowSatisfied[r],
        colSatisfied = self.colSatisfied[c],
        rowNewlySatisfied = (not prevRowSat) and self.rowSatisfied[r],
        colNewlySatisfied = (not prevColSat) and self.colSatisfied[c],
        won = won,
        tutorialDone = tutorialDone,
    }
end

---@param len integer
---@param clues integer[]
---@param known integer[]  -- -1 unknown, 0 empty, 1 filled (updated in place)
---@return boolean ok, integer deducedCount
function Game.DeduceLine(len, clues, known)
    local isZero = (#clues == 1 and clues[1] == 0)
    local mustFill = {}
    local mustEmpty = {}
    for i = 1, len do
        mustFill[i] = true
        mustEmpty[i] = true
    end

    local validCount = 0
    local work = {}
    for i = 1, len do
        work[i] = 0
    end

    if isZero then
        for i = 1, len do
            if known[i] == 1 then return false, 0 end
            mustFill[i] = false
        end
        validCount = 1
    else
        local suffixMin = {}
        local running = 0
        for k = #clues, 1, -1 do
            running = running + clues[k]
            suffixMin[k] = running
            running = running + 1
        end

        local function Place(clueIdx, pos)
            if clueIdx > #clues then
                for i = pos, len do
                    if known[i] == 1 then return end
                    work[i] = 0
                end
                validCount = validCount + 1
                for i = 1, len do
                    if work[i] == 1 then
                        mustEmpty[i] = false
                    else
                        mustFill[i] = false
                    end
                end
                return
            end

            local runLen = clues[clueIdx]
            local maxStart = len - suffixMin[clueIdx] + 1
            for startPos = pos, maxStart do
                local ok = true
                for i = pos, startPos - 1 do
                    if known[i] == 1 then
                        ok = false
                        break
                    end
                    work[i] = 0
                end
                if ok then
                    for i = startPos, startPos + runLen - 1 do
                        if known[i] == 0 then
                            ok = false
                            break
                        end
                        work[i] = 1
                    end
                end
                if ok and clueIdx < #clues then
                    local gapPos = startPos + runLen
                    if gapPos > len or known[gapPos] == 1 then
                        ok = false
                    else
                        work[gapPos] = 0
                    end
                    if ok then Place(clueIdx + 1, gapPos + 1) end
                elseif ok then
                    Place(clueIdx + 1, startPos + runLen)
                end
            end
        end

        Place(1, 1)
    end

    if validCount == 0 then return false, 0 end

    local deducedCount = 0
    for i = 1, len do
        if known[i] == -1 then
            if mustFill[i] then
                known[i] = 1
                deducedCount = deducedCount + 1
            elseif mustEmpty[i] then
                known[i] = 0
                deducedCount = deducedCount + 1
            end
        end
    end
    return true, deducedCount
end

local function CellToKnown(v)
    if v == Game.CELL.FILLED then return 1 end
    if v == Game.CELL.MARKED then return 0 end
    return -1
end

---@return table|nil
function Game:FindHint()
    if self.state ~= STATE.PLAYING or self.isTutorial then return nil end

    local s = self.size
    local line = {}
    local bestScore = 0
    local bestAxis = nil
    local bestIndex = nil
    local bestDeduced = 0

    -- Pass 1 & 2: inspect every row and column independently against current player marks.
    for r = 1, s do
        local emptyCount = 0
        for c = 1, s do
            local kv = CellToKnown(self.cells[(r - 1) * s + c])
            line[c] = kv
            if kv == -1 then emptyCount = emptyCount + 1 end
        end
        local ok, deduced = Game.DeduceLine(s, self.rowClues[r], line)
        if not ok then
            self.hintsUsed = self.hintsUsed + 1
            return { action = "hint", kind = "conflict", axis = "row", index = r }
        end
        if deduced > 0 then
            local fillDeduced = 0
            for c = 1, s do
                if self.cells[(r - 1) * s + c] == Game.CELL.EMPTY and line[c] == 1 then fillDeduced = fillDeduced + 1 end
            end
            local score = (deduced == emptyCount and 1000 or 0) + deduced * 10 + fillDeduced
            if score > bestScore then
                bestScore = score
                bestAxis = "row"
                bestIndex = r
                bestDeduced = deduced
            end
        end
    end

    for c = 1, s do
        local emptyCount = 0
        for r = 1, s do
            local kv = CellToKnown(self.cells[(r - 1) * s + c])
            line[r] = kv
            if kv == -1 then emptyCount = emptyCount + 1 end
        end
        local ok, deduced = Game.DeduceLine(s, self.colClues[c], line)
        if not ok then
            self.hintsUsed = self.hintsUsed + 1
            return { action = "hint", kind = "conflict", axis = "col", index = c }
        end
        if deduced > 0 then
            local fillDeduced = 0
            for r = 1, s do
                if self.cells[(r - 1) * s + c] == Game.CELL.EMPTY and line[r] == 1 then fillDeduced = fillDeduced + 1 end
            end
            local score = (deduced == emptyCount and 1000 or 0) + deduced * 10 + fillDeduced
            if score > bestScore then
                bestScore = score
                bestAxis = "col"
                bestIndex = c
                bestDeduced = deduced
            end
        end
    end

    if bestAxis and bestIndex then
        self.hintsUsed = self.hintsUsed + 1
        return {
            action = "hint",
            kind = "deduce",
            axis = bestAxis,
            index = bestIndex,
            deduced = bestDeduced,
        }
    end

    -- Pass 3: subtle mistake that doesn't contradict a single line yet.
    for r = 1, s do
        for c = 1, s do
            local idx = (r - 1) * s + c
            local cur = self.cells[idx]
            local sol = self.solution[idx]
            if (cur == Game.CELL.FILLED and not sol) or (cur == Game.CELL.MARKED and sol) then
                self.hintsUsed = self.hintsUsed + 1
                return { action = "hint", kind = "conflict", axis = "row", index = r }
            end
        end
    end

    return nil
end

---@param dt number
function Game:Tick(dt)
    if self.state ~= STATE.PLAYING or self.isTutorial or not self.hasStartedMove then return end
    if type(dt) == "number" and dt > 0 then self.elapsed = self.elapsed + dt end
end

---@param step table
function Game:LoadTutorialStep(step)
    local s = Util.ClampInt(step and step.size, 5, 5, 15)
    local rows = (step and step.rows) or {}
    local sol = {}
    local totalFilled = 0
    for r = 1, s do
        local rowStr = rows[r] or ""
        for c = 1, s do
            local filled = rowStr:sub(c, c) == "#"
            sol[(r - 1) * s + c] = filled
            if filled then totalFilled = totalFilled + 1 end
        end
    end

    local cells = {}
    for i = 1, s * s do
        cells[i] = Game.CELL.EMPTY
    end

    local filledCount = 0
    if step and step.prefilled then
        for _, pos in ipairs(step.prefilled) do
            local r, c = pos[1], pos[2]
            if r >= 1 and r <= s and c >= 1 and c <= s then
                local idx = (r - 1) * s + c
                if cells[idx] ~= Game.CELL.FILLED then
                    cells[idx] = Game.CELL.FILLED
                    filledCount = filledCount + 1
                end
            end
        end
    end
    if step and step.premarked then
        for _, pos in ipairs(step.premarked) do
            local r, c = pos[1], pos[2]
            if r >= 1 and r <= s and c >= 1 and c <= s then
                local idx = (r - 1) * s + c
                if cells[idx] == Game.CELL.EMPTY then cells[idx] = Game.CELL.MARKED end
            end
        end
    end

    self.size = s
    self.puzzleId = nil
    self.puzzle = {
        id = "tutorial",
        size = s,
        nameKey = "NAME",
        icon = step and step.revealIcon,
        color = { 0.24, 0.92, 0.88 },
        rows = rows,
    }
    self.solution = sol
    self.cells = cells
    self.totalTargetFilled = totalFilled
    self.filledCount = filledCount
    self.rowClues, self.colClues, self.maxRowClues, self.maxColClues = BuildLineCluesForGrid(s, sol)
    self.rowSatisfied = {}
    self.colSatisfied = {}
    self:RecomputeAllSatisfaction()
    self.elapsed = 0
    self.moves = 0
    self.hintsUsed = 0
    self.hasStartedMove = false
    self.milestoneAwarded = {}
    self.isTutorial = true
    self.tutorialStep = step
    self.state = STATE.PLAYING
end

---@return table|nil
function Game:Serialize()
    if self.state ~= STATE.PLAYING or self.isTutorial or not self.puzzleId then return nil end

    local n = self.size * self.size
    local cellsCopy = {}
    for i = 1, n do
        cellsCopy[i] = self.cells[i]
    end

    local milestones = {}
    for _, key in ipairs(MILESTONE_KEYS) do
        if self.milestoneAwarded[key] then milestones[key] = true end
    end

    return {
        version = 1,
        puzzleId = self.puzzleId,
        size = self.size,
        elapsed = self.elapsed,
        moves = self.moves,
        hintsUsed = self.hintsUsed,
        hasStartedMove = self.hasStartedMove,
        milestoneAwarded = milestones,
        cells = cellsCopy,
    }
end

---@param data table
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" then return false end
    local puzzle = Puzzles.GetById(data.puzzleId)
    if not puzzle or data.size ~= puzzle.size then return false end

    local s = puzzle.size
    local n = s * s
    if type(data.cells) ~= "table" or #data.cells ~= n then return false end

    local cells = {}
    local filledCount = 0
    for i = 1, n do
        local v = data.cells[i]
        if v ~= Game.CELL.EMPTY and v ~= Game.CELL.FILLED and v ~= Game.CELL.MARKED then return false end
        cells[i] = v
        if v == Game.CELL.FILLED then filledCount = filledCount + 1 end
    end

    local sol, totalFilled = ParsePuzzleSolution(puzzle)
    local rowClues, colClues, maxRowClues, maxColClues = BuildLineCluesForGrid(s, sol)

    local rowSat, colSat = {}, {}
    local line = {}
    local allSat = true
    for r = 1, s do
        for c = 1, s do
            line[c] = cells[(r - 1) * s + c] == Game.CELL.FILLED
        end
        local sat = Game.CluesEqual(Game.ComputeLineClues(line), rowClues[r])
        rowSat[r] = sat
        if not sat then allSat = false end
    end
    for c = 1, s do
        for r = 1, s do
            line[r] = cells[(r - 1) * s + c] == Game.CELL.FILLED
        end
        local sat = Game.CluesEqual(Game.ComputeLineClues(line), colClues[c])
        colSat[c] = sat
        if not sat then allSat = false end
    end

    -- Reject already-solved boards cleanly without mutating self.
    if allSat then return false end

    local milestones = {}
    if type(data.milestoneAwarded) == "table" then
        for _, key in ipairs(MILESTONE_KEYS) do
            if data.milestoneAwarded[key] == true then milestones[key] = true end
        end
    end

    self.size = s
    self.puzzleId = puzzle.id
    self.puzzle = puzzle
    self.solution = sol
    self.cells = cells
    self.totalTargetFilled = totalFilled
    self.filledCount = filledCount
    self.rowClues = rowClues
    self.colClues = colClues
    self.rowSatisfied = rowSat
    self.colSatisfied = colSat
    self.maxRowClues = maxRowClues
    self.maxColClues = maxColClues
    self.elapsed = max(0, tonumber(data.elapsed) or 0)
    self.moves = Util.ClampInt(data.moves, 0, 0)
    self.hintsUsed = Util.ClampInt(data.hintsUsed, 0, 0)
    self.hasStartedMove = data.hasStartedMove and true or false
    self.milestoneAwarded = milestones
    self.isTutorial = false
    self.tutorialStep = nil
    self.state = STATE.PLAYING
    return true
end
