-- Triadcraft: FFXIV Triple Triad engine.
-- Supports 20 Azeroth cards (1*-5*), Standard/Plus/Same/Reverse + Fallen Ace + Combo cascades,
-- 3 AI difficulties (Novice, Adept, Master minimax), FFXIV scoring (board+hand=10), and serialization.

local _, ns = ...

local STATE = ns.STATE
local Util = ns.Util

ns.Triadcraft = ns.Triadcraft or {}

-- ranks order: { North, East, South, West } matching DIRS indices 1..4
local CARDS = {
    { id = 1,  name = "Kobold",              stars = 1, ranks = { 1, 6, 5, 4 }, icon = 134169 },
    { id = 2,  name = "Murloc",              stars = 1, ranks = { 5, 1, 6, 5 }, icon = 134170 },
    { id = 3,  name = "Timber Wolf",         stars = 1, ranks = { 6, 5, 1, 5 }, icon = 132203 },
    { id = 4,  name = "Webwood Spider",      stars = 1, ranks = { 4, 6, 6, 1 }, icon = 132196 },
    { id = 5,  name = "Grizzled Bear",       stars = 2, ranks = { 6, 5, 5, 4 }, icon = 132183 },
    { id = 6,  name = "Imp",                 stars = 2, ranks = { 7, 3, 4, 6 }, icon = 136219 },
    { id = 7,  name = "Raptor",              stars = 2, ranks = { 5, 7, 4, 5 }, icon = 132194 },
    { id = 8,  name = "Hogger",              stars = 2, ranks = { 6, 6, 6, 3 }, icon = 134164 },
    { id = 9,  name = "Voidwalker",          stars = 3, ranks = { 7, 6, 7, 4 }, icon = 136222 },
    { id = 10, name = "Water Elemental",     stars = 3, ranks = { 5, 8, 6, 5 }, icon = 135862 },
    { id = 11, name = "Troll Shadow Hunter", stars = 3, ranks = { 8, 5, 4, 7 }, icon = 134178 },
    { id = 12, name = "Stormwind Champion",  stars = 3, ranks = { 6, 7, 5, 7 }, icon = 134167 },
    { id = 13, name = "Infernal",            stars = 4, ranks = { 8, 8, 5, 6 }, icon = 135819 },
    { id = 14, name = "Thrall",              stars = 4, ranks = { 9, 6, 7, 5 }, icon = 134171 },
    { id = 15, name = "Sylvanas",            stars = 4, ranks = { 5, 9, 6, 8 }, icon = 134180 },
    { id = 16, name = "Azure Drake",         stars = 4, ranks = { 7, 5, 9, 7 }, icon = 134156 },
    { id = 17, name = "Ragnaros",            stars = 5, ranks = { 10, 8, 4, 8 }, icon = 135819, itemID = 17182 },
    { id = 18, name = "Onyxia",              stars = 5, ranks = { 8, 10, 7, 5 }, icon = 134155 },
    { id = 19, name = "Alexstrasza",         stars = 5, ranks = { 6, 8, 10, 6 }, icon = 134159 },
    { id = 20, name = "Kel'Thuzad",          stars = 5, ranks = { 7, 5, 9, 10 }, icon = 136188 },
}

ns.Triadcraft.CARDS = CARDS

local CARDS_BY_ID = {}
local CARDS_BY_STARS = { [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {} }
for _, c in ipairs(CARDS) do
    CARDS_BY_ID[c.id] = c
    CARDS_BY_STARS[c.stars][#CARDS_BY_STARS[c.stars] + 1] = c
end

local Game = {}
Game.__index = Game
ns.Triadcraft.Game = Game

Game.BOARD_SIZE = 3
Game.DIFFICULTIES = { "novice", "adept", "master" }
Game.DIFF_LABELS = {
    novice = "Novice",
    adept  = "Adept",
    master = "Master",
}
Game.DEFAULT_DIFF = "adept"

Game.RULES = { "standard", "plus", "same", "reverse" }
Game.RULE_LABELS = {
    standard = "Standard",
    plus     = "Plus",
    same     = "Same",
    reverse  = "Reverse",
}
Game.RULE_DESCS = {
    standard = "Higher adjacent edge value captures enemy cards.",
    plus     = "2+ sides with equal edge-sums flip enemies & trigger Combo.",
    same     = "2+ sides with matching edge values flip enemies & trigger Combo.",
    reverse  = "Lower edge values capture higher values (1 beats A unless Fallen Ace).",
}
Game.DEFAULT_RULE = "standard"

local DECK_RECIPES = {
    novice = { 3, 2, 2, 1, 1 },
    adept  = { 4, 3, 3, 2, 1 },
    master = { 5, 4, 3, 2, 1 },
}

local DIRS = {
    { dr = -1, dc =  0, myDir = 1, theirDir = 3 }, -- North vs South
    { dr =  0, dc =  1, myDir = 2, theirDir = 4 }, -- East vs West
    { dr =  1, dc =  0, myDir = 3, theirDir = 1 }, -- South vs North
    { dr =  0, dc = -1, myDir = 4, theirDir = 2 }, -- West vs East
}

local function PosKey(r, c)
    return r * 10 + c
end

local function ForEachNeighbor(board, r, c, fn)
    for _, d in ipairs(DIRS) do
        local nr, nc = r + d.dr, c + d.dc
        local nb = board[nr] and board[nr][nc]
        if nb then
            fn(nr, nc, nb, d)
        end
    end
end

function Game.ClampDifficulty(d)
    return Util.ClampEnum(type(d) == "string" and d:lower() or nil, Game.DIFF_LABELS, Game.DEFAULT_DIFF)
end

function Game.ClampRule(r)
    return Util.ClampEnum(type(r) == "string" and r:lower() or nil, Game.RULE_LABELS, Game.DEFAULT_RULE)
end

function Game.MakeRules(ruleKey, fallenAce)
    local k = Game.ClampRule(ruleKey)
    return {
        key = k,
        same = (k == "same"),
        plus = (k == "plus"),
        reverse = (k == "reverse"),
        fallenAce = fallenAce and true or false,
    }
end

function Game.FormatRank(v)
    return (v == 10) and "A" or tostring(v)
end

function Game.GetCardById(id)
    return CARDS_BY_ID[id]
end

function Game.ResolveCardIcon(card)
    if not card then return 134169 end
    return Util.GetItemIconSafe(card.itemID, card.icon or 134169)
end

function Game.Beats(atk, def, rules)
    if rules and rules.fallenAce then
        if not rules.reverse then
            if atk == 1 and def == 10 then return true end
            if atk == 10 and def == 1 then return false end
        else
            if atk == 10 and def == 1 then return true end
            if atk == 1 and def == 10 then return false end
        end
    end
    if rules and rules.reverse then
        return atk < def
    end
    return atk > def
end

function Game.New(randomFn)
    local g = setmetatable({}, Game)
    g.random = randomFn or math.random
    g.difficulty = Game.DEFAULT_DIFF
    g.ruleKey = Game.DEFAULT_RULE
    g.fallenAce = false
    g.rules = Game.MakeRules(g.ruleKey, g.fallenAce)
    g.board = {}
    g.playerHand = {}
    g.aiHand = {}
    g.turn = "PLAYER"
    g.state = STATE.IDLE
    g.isTutorial = false
    g.tutorialStep = nil
    return g
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

function Game:ClearBoard()
    self.board = {}
    for r = 1, Game.BOARD_SIZE do
        self.board[r] = {}
    end
end

function Game:PickRandomCardByStars(stars, usedIds)
    local pool = CARDS_BY_STARS[stars] or CARDS_BY_STARS[1]
    local candidates = {}
    for _, c in ipairs(pool) do
        if not usedIds[c.id] then
            candidates[#candidates + 1] = c
        end
    end
    if #candidates == 0 then
        candidates = pool
    end
    local pick = candidates[self.random(1, #candidates)]
    usedIds[pick.id] = true
    return pick
end

function Game:DealHand(difficulty)
    local recipe = DECK_RECIPES[Game.ClampDifficulty(difficulty)]
    local hand, used = {}, {}
    for i, stars in ipairs(recipe) do
        hand[i] = self:PickRandomCardByStars(stars, used)
    end
    return hand
end

function Game:StartMatch(difficulty, ruleKey, fallenAce)
    self.isTutorial = false
    self.tutorialStep = nil
    self.difficulty = Game.ClampDifficulty(difficulty or self.difficulty)
    self.ruleKey = Game.ClampRule(ruleKey or self.ruleKey)
    self.fallenAce = fallenAce and true or false
    self.rules = Game.MakeRules(self.ruleKey, self.fallenAce)

    self:ClearBoard()
    self.playerHand = self:DealHand(self.difficulty)
    self.aiHand = self:DealHand(self.difficulty)
    self.turn = (self.random(1, 2) == 1) and "PLAYER" or "AI"
    self.state = STATE.PLAYING
end

function Game:LoadTutorialStep(step)
    self.isTutorial = true
    self.tutorialStep = step
    self.ruleKey = Game.ClampRule(step.ruleKey or "standard")
    self.fallenAce = step.fallenAce and true or false
    self.rules = Game.MakeRules(self.ruleKey, self.fallenAce)

    self:ClearBoard()
    for _, slot in ipairs(step.board or {}) do
        self.board[slot.r][slot.c] = { card = slot.card, owner = slot.owner }
    end

    self.playerHand = {}
    for i, c in ipairs(step.playerHand or {}) do self.playerHand[i] = c end
    self.aiHand = {}
    for i, c in ipairs(step.aiHand or {}) do self.aiHand[i] = c end

    self.turn = "PLAYER"
    self.state = STATE.PLAYING
end

function Game:GetScores(boardOverride, playerHandCount, aiHandCount)
    local b = boardOverride or self.board
    local pScore = (playerHandCount ~= nil) and playerHandCount or #self.playerHand
    local aScore = (aiHandCount ~= nil) and aiHandCount or #self.aiHand
    for r = 1, Game.BOARD_SIZE do
        local row = b[r]
        if row then
            for c = 1, Game.BOARD_SIZE do
                local cell = row[c]
                if cell then
                    if cell.owner == "PLAYER" then
                        pScore = pScore + 1
                    else
                        aScore = aScore + 1
                    end
                end
            end
        end
    end
    return pScore, aScore
end

function Game:CountBoardCards()
    local n = 0
    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            if self.board[r] and self.board[r][c] then n = n + 1 end
        end
    end
    return n
end

local function FlipCell(b, flipped, owner, rules, nr, nc, list, comboQueue, fromR, fromC, atkRank, defRank, reason)
    local k = PosKey(nr, nc)
    local cell = b[nr] and b[nr][nc]
    if not cell or cell.owner == owner or flipped[k] then
        return false
    end
    cell.owner = owner
    flipped[k] = true
    list[#list + 1] = {
        r = nr, c = nc, toOwner = owner, fromR = fromR, fromC = fromC,
        atkRank = atkRank, defRank = defRank, reason = reason, reverse = rules.reverse,
    }
    if comboQueue then
        comboQueue[#comboQueue + 1] = { r = nr, c = nc }
    end
    return true
end

local function ResolveSame(b, r, c, card, owner, rules, flipped, comboQueue)
    local matches, flips = {}, {}
    ForEachNeighbor(b, r, c, function(nr, nc, nb, d)
        if card.ranks[d.myDir] == nb.card.ranks[d.theirDir] then
            matches[#matches + 1] = {
                r = nr, c = nc, atkRank = card.ranks[d.myDir], defRank = nb.card.ranks[d.theirDir],
            }
        end
    end)
    if #matches >= 2 then
        for _, m in ipairs(matches) do
            FlipCell(b, flipped, owner, rules, m.r, m.c, flips, comboQueue, r, c, m.atkRank, m.defRank, "SAME")
        end
    end
    return flips
end

local function ResolvePlus(b, r, c, card, owner, rules, flipped, comboQueue)
    local buckets, flips = {}, {}
    ForEachNeighbor(b, r, c, function(nr, nc, nb, d)
        local s = card.ranks[d.myDir] + nb.card.ranks[d.theirDir]
        buckets[s] = buckets[s] or {}
        buckets[s][#buckets[s] + 1] = {
            r = nr, c = nc, atkRank = card.ranks[d.myDir], defRank = nb.card.ranks[d.theirDir],
        }
    end)
    for _, group in pairs(buckets) do
        if #group >= 2 then
            for _, m in ipairs(group) do
                FlipCell(b, flipped, owner, rules, m.r, m.c, flips, comboQueue, r, c, m.atkRank, m.defRank, "PLUS")
            end
        end
    end
    return flips
end

local function ResolveBasic(b, r, c, card, owner, rules, flipped)
    local flips = {}
    ForEachNeighbor(b, r, c, function(nr, nc, nb, d)
        if nb.owner ~= owner and not flipped[PosKey(nr, nc)] then
            local atk, def = card.ranks[d.myDir], nb.card.ranks[d.theirDir]
            if Game.Beats(atk, def, rules) then
                local isAce = rules.fallenAce and ((atk == 1 and def == 10) or (atk == 10 and def == 1))
                local reason = isAce and "ACE" or (rules.reverse and "REV" or "BASIC")
                FlipCell(b, flipped, owner, rules, nr, nc, flips, nil, r, c, atk, def, reason)
            end
        end
    end)
    return flips
end

local function ResolveCombo(b, owner, rules, flipped, comboQueue)
    local comboWaves, comboTotal = {}, 0
    while #comboQueue > 0 do
        local nextQueue, wave = {}, {}
        for _, q in ipairs(comboQueue) do
            local qCell = b[q.r] and b[q.r][q.c]
            if qCell then
                ForEachNeighbor(b, q.r, q.c, function(nr, nc, nb, d)
                    if nb.owner ~= owner then
                        local atk, def = qCell.card.ranks[d.myDir], nb.card.ranks[d.theirDir]
                        if Game.Beats(atk, def, rules) then
                            FlipCell(b, flipped, owner, rules, nr, nc, wave, nextQueue, q.r, q.c, atk, def, "COMBO")
                        end
                    end
                end)
            end
        end
        if #wave > 0 then
            comboWaves[#comboWaves + 1] = wave
            comboTotal = comboTotal + #wave
        end
        comboQueue = nextQueue
    end
    return comboWaves, comboTotal
end

function Game:ResolveMove(r, c, card, owner, rules, boardOverride)
    local b = boardOverride or self.board
    rules = rules or self.rules
    b[r][c] = { card = card, owner = owner }

    local flipped, comboQueue = {}, {}
    local sameFlips = rules.same and ResolveSame(b, r, c, card, owner, rules, flipped, comboQueue) or {}
    local plusFlips = rules.plus and ResolvePlus(b, r, c, card, owner, rules, flipped, comboQueue) or {}
    local basicFlips = ResolveBasic(b, r, c, card, owner, rules, flipped)
    local comboWaves, comboTotal = ResolveCombo(b, owner, rules, flipped, comboQueue)

    return {
        sameFlips = sameFlips,
        plusFlips = plusFlips,
        basicFlips = basicFlips,
        comboWaves = comboWaves,
        comboTotal = comboTotal,
        totalFlips = #sameFlips + #plusFlips + #basicFlips + comboTotal,
    }
end

function Game:EvaluateTutorialGoal(res)
    local goalType = self.tutorialStep.goalType or "capture"
    local met = false
    if goalType == "capture" then
        met = (res.totalFlips >= 1)
    elseif goalType == "plus_combo" then
        met = (#res.plusFlips >= 2 and res.comboTotal >= 1)
    elseif goalType == "reverse_double" then
        met = (res.totalFlips >= 2)
    end
    self.state = met and STATE.TUTORIAL_DONE or STATE.TUTORIAL_RETRY
    return met, not met
end

function Game:PlaceCard(owner, handIdx, r, c)
    if self.state ~= STATE.PLAYING or owner ~= self.turn then return nil end
    if r < 1 or r > Game.BOARD_SIZE or c < 1 or c > Game.BOARD_SIZE then return nil end
    if self.board[r][c] ~= nil then return nil end

    if self.isTutorial and self.tutorialStep and self.tutorialStep.targetCell then
        local tc = self.tutorialStep.targetCell
        if r ~= tc[1] or c ~= tc[2] then return nil end
    end

    local hand = (owner == "PLAYER") and self.playerHand or self.aiHand
    local card = hand[handIdx]
    if not card then return nil end
    table.remove(hand, handIdx)

    local res = self:ResolveMove(r, c, card, owner, self.rules, self.board)
    local pScore, aScore = self:GetScores()

    local result = {
        owner = owner,
        card = card,
        r = r,
        c = c,
        sameFlips = res.sameFlips,
        plusFlips = res.plusFlips,
        basicFlips = res.basicFlips,
        comboWaves = res.comboWaves,
        comboTotal = res.comboTotal,
        totalFlips = res.totalFlips,
        playerScore = pScore,
        aiScore = aScore,
        finished = false,
        outcome = nil,
        tutorialComplete = false,
        tutorialRetry = false,
    }

    if self.isTutorial and self.tutorialStep then
        result.tutorialComplete, result.tutorialRetry = self:EvaluateTutorialGoal(res)
        return result
    end

    if self:CountBoardCards() >= Game.BOARD_SIZE * Game.BOARD_SIZE then
        self.state = STATE.FINISHED
        result.finished = true
        result.outcome = (pScore > aScore and "WIN") or (pScore < aScore and "LOSS") or "DRAW"
        return result
    end

    self.turn = (owner == "PLAYER") and "AI" or "PLAYER"
    return result
end

local function CloneBoard(board)
    local copy = { {}, {}, {} }
    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            local cell = board[r] and board[r][c]
            if cell then
                copy[r][c] = { card = cell.card, owner = cell.owner }
            end
        end
    end
    return copy
end

-- Heuristic penalty for leaving weak card edges facing empty adjacent cells.
local function ExposedEdgePenalty(board, r, c, rules)
    local cell = board[r] and board[r][c]
    if not cell then return 0 end
    local pen = 0
    for _, d in ipairs(DIRS) do
        local nr, nc = r + d.dr, c + d.dc
        if nr >= 1 and nr <= Game.BOARD_SIZE and nc >= 1 and nc <= Game.BOARD_SIZE and not board[nr][nc] then
            local rank = cell.card.ranks[d.myDir]
            local vuln = rules.reverse and (rank - 1) or (10 - rank)
            pen = pen + vuln * 0.08
        end
    end
    return pen
end

function Game:ChooseMasterMove(candidates)
    for _, cand in ipairs(candidates) do
        cand.preScore = cand.immediate + cand.safety
    end
    table.sort(candidates, function(a, b) return a.preScore > b.preScore end)

    local evalLimit = math.min(#candidates, 16)
    local bestMove, bestValue = candidates[1], -math.huge
    local aiRem, plRem = #self.aiHand - 1, #self.playerHand

    for i = 1, evalLimit do
        local cand = candidates[i]
        local b1 = cand.simBoard
        local minDiffAfterReply = math.huge
        local foundReply = false

        for _, pCard in ipairs(self.playerHand) do
            for pr = 1, Game.BOARD_SIZE do
                for pc = 1, Game.BOARD_SIZE do
                    if not b1[pr][pc] then
                        foundReply = true
                        local b2 = CloneBoard(b1)
                        self:ResolveMove(pr, pc, pCard, "PLAYER", self.rules, b2)
                        local pScore2, aScore2 = self:GetScores(b2, plRem - 1, aiRem)
                        local val = (aScore2 - pScore2) * 100 + cand.safety * 4
                        if val < minDiffAfterReply then minDiffAfterReply = val end
                    end
                end
            end
        end

        if not foundReply then
            local pScore1, aScore1 = self:GetScores(b1, plRem, aiRem)
            minDiffAfterReply = (aScore1 - pScore1) * 100
        end

        local totalVal = minDiffAfterReply + cand.immediate * 0.15 + self.random() * 0.05
        if totalVal > bestValue then
            bestValue, bestMove = totalVal, cand
        end
    end
    return bestMove.handIdx, bestMove.r, bestMove.c
end

function Game:ChooseAIMove()
    if self.state ~= STATE.PLAYING or self.turn ~= "AI" then return nil end

    local candidates = {}
    for hIdx, card in ipairs(self.aiHand) do
        for r = 1, Game.BOARD_SIZE do
            for c = 1, Game.BOARD_SIZE do
                if not self.board[r][c] then
                    local simBoard = CloneBoard(self.board)
                    local res = self:ResolveMove(r, c, card, "AI", self.rules, simBoard)
                    local immediate = res.totalFlips * 10 + ((#res.sameFlips >= 2 or #res.plusFlips >= 2) and 6 or 0)
                    candidates[#candidates + 1] = {
                        handIdx = hIdx, r = r, c = c, simBoard = simBoard,
                        immediate = immediate,
                        safety = -ExposedEdgePenalty(simBoard, r, c, self.rules),
                    }
                end
            end
        end
    end
    if #candidates == 0 then return nil end

    if self.difficulty == "novice" then
        for _, cand in ipairs(candidates) do cand.score = cand.immediate + self.random() * 6.0 end
        table.sort(candidates, function(a, b) return a.score > b.score end)
        local pick = candidates[self.random(1, math.min(3, #candidates))]
        return pick.handIdx, pick.r, pick.c
    elseif self.difficulty == "adept" then
        for _, cand in ipairs(candidates) do cand.score = cand.immediate + cand.safety * 2.5 + self.random() * 0.4 end
        table.sort(candidates, function(a, b) return a.score > b.score end)
        return candidates[1].handIdx, candidates[1].r, candidates[1].c
    end
    return self:ChooseMasterMove(candidates)
end

function Game:Serialize()
    local cells = {}
    local idx = 0
    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            idx = idx + 1
            local cell = self.board[r] and self.board[r][c]
            cells[idx] = cell and { id = cell.card.id, owner = cell.owner } or 0
        end
    end

    local pIds, aIds = {}, {}
    for i, c in ipairs(self.playerHand) do pIds[i] = c.id end
    for i, c in ipairs(self.aiHand) do aIds[i] = c.id end

    return {
        version = 1,
        difficulty = self.difficulty,
        ruleKey = self.ruleKey,
        fallenAce = self.fallenAce and true or false,
        turn = self.turn,
        cells = cells,
        playerHand = pIds,
        aiHand = aIds,
    }
end

function Game:RestoreState(data)
    if type(data) ~= "table" or data.version ~= 1 or type(data.cells) ~= "table" or #data.cells ~= 9 then
        return false
    end

    -- Validate all cells & hands into locals first so failed restores never half-mutate self.
    local newBoard = { {}, {}, {} }
    local boardCount = 0
    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            local entry = data.cells[(r - 1) * Game.BOARD_SIZE + c]
            if type(entry) == "table" and entry.id and (entry.owner == "PLAYER" or entry.owner == "AI") then
                local card = Game.GetCardById(entry.id)
                if not card then return false end
                newBoard[r][c] = { card = card, owner = entry.owner }
                boardCount = boardCount + 1
            end
        end
    end

    local newPlayerHand, newAiHand = {}, {}
    for _, id in ipairs(data.playerHand or {}) do
        local card = Game.GetCardById(id)
        if not card then return false end
        newPlayerHand[#newPlayerHand + 1] = card
    end
    for _, id in ipairs(data.aiHand or {}) do
        local card = Game.GetCardById(id)
        if not card then return false end
        newAiHand[#newAiHand + 1] = card
    end

    if boardCount >= Game.BOARD_SIZE * Game.BOARD_SIZE or (#newPlayerHand == 0 and #newAiHand == 0) then
        return false
    end

    self.isTutorial = false
    self.tutorialStep = nil
    self.difficulty = Game.ClampDifficulty(data.difficulty)
    self.ruleKey = Game.ClampRule(data.ruleKey)
    self.fallenAce = data.fallenAce and true or false
    self.rules = Game.MakeRules(self.ruleKey, self.fallenAce)
    self.board = newBoard
    self.playerHand = newPlayerHand
    self.aiHand = newAiHand
    self.turn = (data.turn == "AI") and "AI" or "PLAYER"
    self.state = STATE.PLAYING
    return true
end
