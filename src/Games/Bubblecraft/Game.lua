-- Bubblecraft: Pure Lua 5.1 hex-grid bubble shooter engine (no WoW API dependencies).
-- Handles hex math, raycast bouncing, snapping, flood-fill pop, ceiling-anchor avalanche,
-- waves, ceiling drops, combo scoring, tutorial goals, and state serialization.

local _, ns = ...

local STATE = ns.STATE
local Util = ns.Util

ns.Bubblecraft = ns.Bubblecraft or {}

local Game = {}
Game.__index = Game
ns.Bubblecraft.Game = Game

Game.MIN_COLORS = 4
Game.MAX_COLORS = 6
Game.DEFAULT_COLORS = 5

-- Hex grid: odd rows have 8 cells (centers at 0.5..7.5), even rows have 7 (centers at 1.0..7.0).
-- Vertical row pitch for packed circles of diameter 1 is sqrt(3)/2.
Game.MAX_ROWS = 14
Game.BOARD_W = 8.0
Game.ROW_STEP = math.sqrt(3) / 2
Game.BOARD_H = 11.4
Game.DEADLINE_ROW = 11
-- Halfway between row 10 and row 11 centers: 0.5 + 9.5 * ROW_STEP
Game.DANGER_Y = 0.5 + 9.5 * Game.ROW_STEP
Game.LAUNCH_X = 4.0
Game.LAUNCH_Y = 10.25
Game.MAX_ANGLE = math.rad(76)
Game.COLLIDE_DIST = 0.88
Game.SHOT_SPEED = 24.0

local RAY_STEP = 0.08
local MAX_RAY_STEPS = 400 -- ~32 board units, enough for multiple wall banks
local KEY_STRIDE = 32     -- Supports up to 31 columns per row

Game.CEILING_INTERVALS = {
    [4] = 8,
    [5] = 7,
    [6] = 6,
}

local MIN_CEILING_INTERVALS = {
    [4] = 5,
    [5] = 4,
    [6] = 4,
}

local function Key(r, c)
    return r * KEY_STRIDE + c
end

function Game.ClampColors(n)
    return Util.ClampInt(n, Game.DEFAULT_COLORS, Game.MIN_COLORS, Game.MAX_COLORS)
end

function Game.RowCols(r)
    return (r % 2 == 1) and 8 or 7
end

function Game.InBounds(r, c)
    return r >= 1 and r <= Game.MAX_ROWS and c >= 1 and c <= Game.RowCols(r)
end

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
        if nr >= 1 and nr <= Game.MAX_ROWS then
            local nCols = Game.RowCols(nr)
            if c1 >= 1 and c1 <= nCols then out[#out + 1] = { nr, c1 } end
            if c2 >= 1 and c2 <= nCols then out[#out + 1] = { nr, c2 } end
        end
    end
    return out
end

function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.random = randomFn or math.random
    g.nextBubbleId = 0
    g.boardVersion = 0
    g:ResetRun(Game.DEFAULT_COLORS, false, nil)
    g.state = STATE.IDLE
    return g
end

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

function Game:NewBubble(color)
    self.nextBubbleId = self.nextBubbleId + 1
    return {
        id = self.nextBubbleId,
        color = color,
    }
end

-- Shrinks ceiling interval by 1 every two waves down to the per-difficulty minimum.
function Game:GetCeilingInterval()
    local c = Game.ClampColors(self.numColors)
    local base = Game.CEILING_INTERVALS[c]
    local minInt = MIN_CEILING_INTERVALS[c]
    local reduction = math.floor(math.max(0, (self.wave or 1) - 1) / 2)
    return math.max(minInt, base - reduction)
end

function Game:CellCenter(r, c, ceilingRowsOverride)
    local x = (r % 2 == 1) and (c - 0.5) or c
    local ceilRows = ceilingRowsOverride ~= nil and ceilingRowsOverride or (self.ceilingRows or 0)
    local y = ceilRows * Game.ROW_STEP + 0.5 + (r - 1) * Game.ROW_STEP
    return x, y
end

function Game:GetBubble(r, c)
    local row = self.grid[r]
    return row and row[c] or nil
end

function Game:SetBubble(r, c, bubble)
    self.grid[r] = self.grid[r] or {}
    self.grid[r][c] = bubble
end

function Game:ClearGrid()
    self.grid = {}
    for r = 1, Game.MAX_ROWS do
        self.grid[r] = {}
    end
end

function Game:ForEachBubble(fn)
    for r = 1, Game.MAX_ROWS do
        local row = self.grid[r]
        if row then
            for c = 1, Game.RowCols(r) do
                local b = row[c]
                if b then
                    fn(r, c, b, row)
                end
            end
        end
    end
end

function Game:CountBubbles()
    local n = 0
    self:ForEachBubble(function() n = n + 1 end)
    return n
end

function Game:GetMaxEffectiveRow()
    local maxEff = 0
    local ceilRows = self.ceilingRows or 0
    self:ForEachBubble(function(r)
        local eff = r + ceilRows
        if eff > maxEff then maxEff = eff end
    end)
    return maxEff
end

function Game:HasCrossedDeadline()
    return self:GetMaxEffectiveRow() >= Game.DEADLINE_ROW
end

function Game:GetPresentColors()
    local seen = {}
    local list = {}
    self:ForEachBubble(function(_, _, b)
        if b.color and not seen[b.color] then
            seen[b.color] = true
            list[#list + 1] = b.color
        end
    end)
    table.sort(list)
    return list, seen
end

function Game:PickColor()
    local present = self:GetPresentColors()
    if #present > 0 then
        return present[self.random(1, #present)]
    end
    return self.random(1, Game.ClampColors(self.numColors))
end

function Game:EnsurePlayableQueue()
    local present, seen = self:GetPresentColors()
    if #present == 0 then return end
    if not seen[self.currentColor] then
        self.currentColor = present[self.random(1, #present)]
    end
    if not seen[self.nextColor] then
        self.nextColor = present[self.random(1, #present)]
    end
end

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
        if self:GetBubble(1, c) then
            seeds[#seeds + 1] = { 1, c }
        end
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

function Game:GenerateWave(wave)
    self:ClearGrid()
    local numColors = Game.ClampColors(self.numColors)
    local rows = math.min(7, 5 + math.floor(math.max(0, wave - 1) / 2))
    local useShape = (wave >= 2) and (self.random(1, 100) <= 45)
    local shapeKind = useShape and self.random(1, 2) or 0

    for r = 1, rows do
        local cols = Game.RowCols(r)
        for c = 1, cols do
            local place = true
            if shapeKind == 1 and r >= 4 and (c == math.ceil(cols / 2)) then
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
                    if #nbs > 0 then
                        color = nbs[self.random(1, #nbs)]
                    end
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

function Game:StartRun(numColors)
    self:ResetRun(numColors, false, nil)
    self:GenerateWave(1)
    self.currentColor = self:PickColor()
    self.nextColor = self:PickColor()
    self:EnsurePlayableQueue()
end

function Game:LoadTutorialStep(step)
    self:ResetRun(step.colors or 4, true, step)
    if step.rowsData then
        for r, rowStr in ipairs(step.rowsData) do
            local c = 0
            for ch in rowStr:gmatch("%S+") do
                c = c + 1
                local colNum = tonumber(ch)
                if colNum and colNum >= 1 and Game.InBounds(r, c) then
                    self:SetBubble(r, c, self:NewBubble(colNum))
                end
            end
        end
    end
    self.currentColor = step.currentColor or 1
    self.nextColor = step.nextColor or 2
end

-- Finds the closest valid empty cell in rows 1..13 (touching the ceiling or an existing orb).
function Game:FindSnapCell(hitX, hitY)
    local bestR, bestC, bestD2 = nil, nil, math.huge
    local fallbackR, fallbackC, fallbackD2 = 1, 1, math.huge

    for r = 1, Game.MAX_ROWS - 1 do
        for c = 1, Game.RowCols(r) do
            if not self:GetBubble(r, c) then
                local cx, cy = self:CellCenter(r, c)
                local dx, dy = cx - hitX, cy - hitY
                local d2 = dx * dx + dy * dy
                if d2 < fallbackD2 then
                    fallbackD2, fallbackR, fallbackC = d2, r, c
                end
                local eligible = (r == 1)
                if not eligible then
                    for _, nb in ipairs(Game.Neighbors(r, c)) do
                        if self:GetBubble(nb[1], nb[2]) then
                            eligible = true
                            break
                        end
                    end
                end
                if eligible and d2 < bestD2 then
                    bestD2, bestR, bestC = d2, r, c
                end
            end
        end
    end

    if bestR then return bestR, bestC end
    return fallbackR, fallbackC
end

function Game:SimulateShot(aimAngle, maxDist)
    local angle = Util.Clamp(aimAngle or 0, -Game.MAX_ANGLE, Game.MAX_ANGLE)
    local x, y = Game.LAUNCH_X, Game.LAUNCH_Y
    local vx, vy = math.sin(angle), -math.cos(angle)
    local minX, maxX = 0.5, Game.BOARD_W - 0.5
    local ceilingY = (self.ceilingRows or 0) * Game.ROW_STEP + 0.5
    local collideD2 = Game.COLLIDE_DIST * Game.COLLIDE_DIST

    local waypoints = { { x = x, y = y } }
    local bounced, hit = false, false
    local totalDist = 0

    for _ = 1, MAX_RAY_STEPS do
        local nx = x + vx * RAY_STEP
        local ny = y + vy * RAY_STEP

        -- Reflect horizontally across side walls (minX/maxX) at exact wall intersection time t
        if nx < minX and vx < 0 then
            local t = (minX - x) / (nx - x)
            waypoints[#waypoints + 1] = { x = minX, y = y + (ny - y) * t }
            nx = 2 * minX - nx
            vx = -vx
            bounced = true
        elseif nx > maxX and vx > 0 then
            local t = (maxX - x) / (nx - x)
            waypoints[#waypoints + 1] = { x = maxX, y = y + (ny - y) * t }
            nx = 2 * maxX - nx
            vx = -vx
            bounced = true
        end

        totalDist = totalDist + RAY_STEP

        if ny <= ceilingY then
            local denom = ny - y
            local t = (math.abs(denom) > 1e-6) and Util.Clamp((ceilingY - y) / denom, 0, 1) or 1
            x = x + (nx - x) * t
            y = ceilingY
            hit = true
            break
        end

        local hitBubble = false
        for r = 1, Game.MAX_ROWS do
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
        if maxDist and totalDist >= maxDist then
            break
        end
    end

    if hit or not maxDist then
        local snapR, snapC = self:FindSnapCell(x, y)
        local snapX, snapY = self:CellCenter(snapR, snapC)
        waypoints[#waypoints + 1] = { x = snapX, y = snapY }
        return { waypoints = waypoints, snapR = snapR, snapC = snapC, snapX = snapX, snapY = snapY, bounced = bounced }
    end

    waypoints[#waypoints + 1] = { x = x, y = y }
    return { waypoints = waypoints, bounced = bounced }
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
    if self.combo > (self.bestCombo or 0) then
        self.bestCombo = self.combo
    end
    self.popsTotal = (self.popsTotal or 0) + popCount
    self.dropsTotal = (self.dropsTotal or 0) + dropCount

    local popPts = 10 * popCount + 5 * math.max(0, popCount - 3)
    local dropPts = 30 * dropCount + ((dropCount >= 3) and (25 * dropCount) or 0)
    local comboMult = (self.combo >= 2) and (1 + 0.5 * math.min(self.combo - 1, 4)) or 1
    local bankMult = bounced and 1.25 or 1
    local scoreDelta = math.floor((popPts + dropPts) * comboMult * bankMult + 0.5)
    self.score = (self.score or 0) + scoreDelta
    return scoreDelta
end

function Game:EvaluateTutorialGoal(popCount, dropCount, bounced)
    local step = self.tutorialStep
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

function Game:Fire(aimAngle)
    if self.state ~= STATE.PLAYING then return nil end

    local sim = self:SimulateShot(aimAngle)
    local firedColor = self.currentColor
    local bubble = self:NewBubble(firedColor)
    local snapR, snapC = sim.snapR, sim.snapC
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

function Game:Serialize()
    local maxUsedRow = 0
    self:ForEachBubble(function(r)
        if r > maxUsedRow then maxUsedRow = r end
    end)

    local rowStrings = {}
    for r = 1, maxUsedRow do
        local chars = {}
        for c = 1, Game.RowCols(r) do
            local b = self:GetBubble(r, c)
            chars[c] = b and tostring(b.color) or "0"
        end
        rowStrings[r] = table.concat(chars)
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

function Game:RestoreState(data)
    if type(data) ~= "table" or data.version ~= 1 or type(data.rows) ~= "table" then
        return false
    end

    self:ResetRun(data.numColors, false, nil)
    self.wave = Util.ClampInt(data.wave, 1, 1)
    self.score = Util.ClampInt(data.score, 0, 0)
    self.shots = Util.ClampInt(data.shots, 0, 0)
    self.combo = Util.ClampInt(data.combo, 0, 0)
    self.bestCombo = Util.ClampInt(data.bestCombo, 0, 0)
    self.popsTotal = Util.ClampInt(data.popsTotal, 0, 0)
    self.dropsTotal = Util.ClampInt(data.dropsTotal, 0, 0)
    self.ceilingRows = Util.ClampInt(data.ceilingRows, 0, 0)
    self.shotsUntilDrop = Util.ClampInt(data.shotsUntilDrop, self:GetCeilingInterval(), 1)
    self.runStartBest = Util.ClampInt(data.runStartBest, 0, 0)

    for r, str in ipairs(data.rows) do
        if r <= Game.MAX_ROWS and type(str) == "string" then
            local cols = Game.RowCols(r)
            for c = 1, math.min(cols, #str) do
                local colVal = tonumber(str:sub(c, c))
                if colVal and colVal >= 1 and colVal <= Game.MAX_COLORS then
                    self:SetBubble(r, c, self:NewBubble(colVal))
                end
            end
        end
    end

    if self:CountBubbles() == 0 or self:HasCrossedDeadline() then
        return false
    end

    self.currentColor = Util.ClampInt(data.currentColor, 1, 1, self.numColors)
    self.nextColor = Util.ClampInt(data.nextColor, 1, 1, self.numColors)
    self:EnsurePlayableQueue()
    self.boardVersion = (self.boardVersion or 0) + 1
    return true
end
