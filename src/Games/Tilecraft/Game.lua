-- Tilecraft: Pure sliding puzzle state, solvable shuffling, and move validation.

local _, ns = ...

local STATE = ns.STATE
local Util = ns.Util

ns.Tilecraft = ns.Tilecraft or {}
local Game = {}
Game.__index = Game
ns.Tilecraft.Game = Game

Game.SIZES = { 3, 4, 5, 6 }
Game.MIN_SIZE = 3
Game.MAX_SIZE = 6
Game.DEFAULT_SIZE = 3

local SHUFFLE_MULT = 18       -- Blank-walk steps per cell for thorough mixing
local EXTRA_SHUFFLE_MULT = 12 -- Extra steps if too many tiles remain solved
local MAX_SOLVED_FRAC = 0.40  -- Ensure at least 60% of tiles start out of place

local DIRS = {
    { -1, 0 },
    { 1, 0 },
    { 0, -1 },
    { 0, 1 },
}

function Game.ClampSize(n)
    return Util.ClampInt(n, Game.DEFAULT_SIZE, Game.MIN_SIZE, Game.MAX_SIZE)
end

function Game.New()
    local g = setmetatable({}, Game)
    g:ResetRun(Game.DEFAULT_SIZE, nil, false, nil)
    g.state = STATE.IDLE
    return g
end

function Game:ResetRun(size, art, isTutorial, tutorialStep)
    size = Game.ClampSize(size)
    self.size = size
    self.art = art
    self.tiles = {}
    self.emptyIdx = size * size
    self.moves = 0
    self.elapsed = 0
    self.hasStartedMove = false
    self.isTutorial = isTutorial and true or false
    self.tutorialStep = tutorialStep
    self.state = STATE.PLAYING
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

function Game:Tick(dt)
    self.elapsed = (self.elapsed or 0) + dt
end

function Game:IndexToRC(idx)
    local s = self.size
    return math.floor((idx - 1) / s) + 1, ((idx - 1) % s) + 1
end

function Game:RCToIndex(r, c)
    return (r - 1) * self.size + c
end

function Game:CountCorrectTiles()
    local total = self.size * self.size
    local correct = 0
    for i = 1, total - 1 do
        if self.tiles[i] == i then
            correct = correct + 1
        end
    end
    return correct
end

function Game:IsSolved()
    local total = self.size * self.size
    if self.tiles[total] ~= 0 then
        return false
    end
    for i = 1, total - 1 do
        if self.tiles[i] ~= i then
            return false
        end
    end
    return true
end

-- Moves the blank to a random adjacent cell excluding (prevEr, prevEc) to prevent immediate undo.
-- Returns the blank's previous position so callers can pass it as (prevEr, prevEc) next step.
function Game:PerformRandomBlankStep(prevEr, prevEc)
    local s = self.size
    local er, ec = self:IndexToRC(self.emptyIdx)
    local candidates = {}
    for _, d in ipairs(DIRS) do
        local nr, nc = er + d[1], ec + d[2]
        if nr >= 1 and nr <= s and nc >= 1 and nc <= s then
            if not (prevEr and nr == prevEr and nc == prevEc) then
                candidates[#candidates + 1] = { nr, nc }
            end
        end
    end
    if #candidates == 0 then
        return er, ec
    end
    local pick = candidates[math.random(1, #candidates)]
    local nextIdx = self:RCToIndex(pick[1], pick[2])
    self.tiles[self.emptyIdx] = self.tiles[nextIdx]
    self.tiles[nextIdx] = 0
    self.emptyIdx = nextIdx
    return er, ec
end

function Game:NewPuzzle(size, art)
    size = Game.ClampSize(size)
    self:ResetRun(size, art, false, nil)

    local total = size * size
    for i = 1, total - 1 do
        self.tiles[i] = i
    end
    self.tiles[total] = 0
    self.emptyIdx = total

    -- Shuffle via valid empty-slot walks so every generated board is 100% solvable.
    local prevEr, prevEc = nil, nil
    for _ = 1, total * SHUFFLE_MULT do
        prevEr, prevEc = self:PerformRandomBlankStep(prevEr, prevEc)
    end

    local maxCorrectAllowed = math.floor(total * MAX_SOLVED_FRAC)
    local extra = 0
    while (self:IsSolved() or self:CountCorrectTiles() > maxCorrectAllowed) and extra < total * EXTRA_SHUFFLE_MULT do
        prevEr, prevEc = self:PerformRandomBlankStep(prevEr, prevEc)
        extra = extra + 1
    end
    if self:IsSolved() then
        self:PerformRandomBlankStep(prevEr, prevEc)
    end
end

function Game:LoadTutorialStep(step, art)
    local size = Game.ClampSize(step and step.size or 3)
    local total = size * size
    self:ResetRun(size, art, true, step)

    local emptyIdx = total
    for i = 1, total do
        local v = step and step.tiles and step.tiles[i] or 0
        self.tiles[i] = v
        if v == 0 then
            emptyIdx = i
        end
    end
    self.emptyIdx = emptyIdx
end

-- Returns (ok, dr, dc, count) where (dr, dc) is the unit direction from (r, c) toward the blank.
function Game:CanSlide(r, c)
    if self.state ~= STATE.PLAYING then
        return false
    end
    local s = self.size
    if not r or not c or r < 1 or r > s or c < 1 or c > s then
        return false
    end
    local er, ec = self:IndexToRC(self.emptyIdx)
    if (r == er and c == ec) or (r ~= er and c ~= ec) then
        return false
    end
    local dr = (er > r) and 1 or ((er < r) and -1 or 0)
    local dc = (ec > c) and 1 or ((ec < c) and -1 or 0)
    local count = math.abs(er - r) + math.abs(ec - c)
    return true, dr, dc, count
end

-- Returns a set { [tileId] = true } of tiles that would move if (r, c) is clicked/hovered.
function Game:GetSlidableTiles(r, c)
    local set = {}
    local ok, dr, dc, count = self:CanSlide(r, c)
    if not ok then return set end
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireIdx then
        if self:RCToIndex(r, c) ~= self.tutorialStep.requireIdx then
            return set
        end
    end
    local er, ec = self:IndexToRC(self.emptyIdx)
    for step = 1, count do
        local tid = self.tiles[self:RCToIndex(er - dr * step, ec - dc * step)]
        if tid and tid > 0 then
            set[tid] = true
        end
    end
    return set
end

function Game:SlideAt(r, c)
    local ok, dr, dc, count = self:CanSlide(r, c)
    if not ok then
        return nil
    end

    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireIdx then
        if self:RCToIndex(r, c) ~= self.tutorialStep.requireIdx then
            return nil
        end
    end

    -- Walk backwards from the empty cell toward the clicked cell so tiles shift without overwriting.
    local er, ec = self:IndexToRC(self.emptyIdx)
    local moved = {}
    for step = 0, count - 1 do
        local toR = er - dr * step
        local toC = ec - dc * step
        local fromR = er - dr * (step + 1)
        local fromC = ec - dc * (step + 1)
        local fromIdx = self:RCToIndex(fromR, fromC)
        local toIdx = self:RCToIndex(toR, toC)
        local tileId = self.tiles[fromIdx]
        self.tiles[toIdx] = tileId
        moved[#moved + 1] = {
            tileId = tileId,
            fromR = fromR,
            fromC = fromC,
            toR = toR,
            toC = toC,
        }
    end

    local clickIdx = self:RCToIndex(r, c)
    self.tiles[clickIdx] = 0
    self.emptyIdx = clickIdx
    self.moves = self.moves + count
    self.hasStartedMove = true

    local won = self:IsSolved()
    if won then
        self.state = STATE.WON
    end

    return {
        moved = moved,
        won = won,
    }
end

local function CopyArray(src, count)
    local out = {}
    for i = 1, count do
        out[i] = src[i]
    end
    return out
end

function Game:Serialize()
    if not self.art then return nil end
    local total = self.size * self.size
    if #self.tiles ~= total then return nil end
    return {
        size = self.size,
        tiles = CopyArray(self.tiles, total),
        moves = self.moves or 0,
        elapsed = self.elapsed or 0,
        hasStartedMove = self.hasStartedMove and true or false,
        artKey = self.art.key,
    }
end

function Game:RestoreState(data, artCatalog)
    if type(data) ~= "table" or type(data.tiles) ~= "table" then
        return false
    end
    local size = Game.ClampSize(data.size)
    if size ~= data.size then
        return false
    end
    local total = size * size
    if #data.tiles ~= total then
        return false
    end

    local seen = {}
    local emptyIdx = nil
    local tilesCopy = {}
    for i = 1, total do
        local v = tonumber(data.tiles[i])
        if not v or v ~= math.floor(v) or v < 0 or v >= total or seen[v] then
            return false
        end
        seen[v] = true
        tilesCopy[i] = v
        if v == 0 then
            emptyIdx = i
        end
    end
    if not emptyIdx then
        return false
    end

    local art = nil
    if artCatalog then
        art = data.artKey and artCatalog.GetByKey(data.artKey) or nil
    elseif type(data.art) == "table" and data.art.file then
        art = data.art
    end
    if not art then
        return false
    end

    self:ResetRun(size, art, false, nil)
    self.tiles = tilesCopy
    self.emptyIdx = emptyIdx
    self.moves = Util.ClampInt(data.moves, 0, 0)
    self.elapsed = math.max(0, tonumber(data.elapsed) or 0)
    self.hasStartedMove = data.hasStartedMove and true or false

    if self:IsSolved() then
        return false
    end
    return true
end
