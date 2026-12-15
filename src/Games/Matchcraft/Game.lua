-- Matchcraft: Pure match-pairs state, board presets, shuffle, flip resolution, and serialization.

local _, ns = ...

local STATE = ns.STATE
local Util = ns.Util

ns.Matchcraft = ns.Matchcraft or {}
local Creatures = ns.Matchcraft.Creatures
local Game = {}
Game.__index = Game
ns.Matchcraft.Game = Game

Game.PRESETS = {
    { key = "3x4", label = "3x4", rows = 3, cols = 4, pairs = 6  },
    { key = "4x4", label = "4x4", rows = 4, cols = 4, pairs = 8  },
    { key = "4x5", label = "4x5", rows = 4, cols = 5, pairs = 10 },
}
Game.DEFAULT_PRESET = "4x4"
Game.DEFAULT_DECK = "classic"

local PRESETS_BY_KEY = {}
for _, p in ipairs(Game.PRESETS) do
    PRESETS_BY_KEY[p.key] = p
end

function Game.GetPreset(key)
    return PRESETS_BY_KEY[key] or PRESETS_BY_KEY[Game.DEFAULT_PRESET]
end

function Game.New()
    local g = setmetatable({}, Game)
    local def = Game.GetPreset(Game.DEFAULT_PRESET)
    g:ResetRun(def.key, Game.DEFAULT_DECK, def.rows, def.cols, def.pairs, false)
    g.state = STATE.IDLE
    return g
end

function Game:ResetRun(presetKey, deckKey, rows, cols, totalPairs, isTutorial)
    self.presetKey = presetKey
    self.deckKey = deckKey
    self.rows = rows
    self.cols = cols
    self.totalPairs = totalPairs
    self.cards = {}
    self.flipped = {}
    self.mismatchPending = false
    self.turns = 0
    self.matches = 0
    self.streak = 0
    self.bestStreak = 0
    self.elapsed = 0
    self.hasStartedMove = false
    self.isTutorial = isTutorial and true or false
    self.state = STATE.PLAYING
end

function Game:ResetToIdle()
    self.state = STATE.IDLE
end

function Game:Tick(dt)
    self.elapsed = (self.elapsed or 0) + dt
end

function Game:NewGame(presetKey, deckKey)
    local preset = Game.GetPreset(presetKey)
    deckKey = Creatures.ClampDeck(deckKey)
    self:ResetRun(preset.key, deckKey, preset.rows, preset.cols, preset.pairs, false)

    local pairsList = Creatures.BuildDeck(deckKey, preset.pairs)
    local pool = {}
    for pairId, creature in ipairs(pairsList) do
        pool[#pool + 1] = { pairId = pairId, creature = creature }
        pool[#pool + 1] = { pairId = pairId, creature = creature }
    end
    Util.Shuffle(pool)

    for idx, entry in ipairs(pool) do
        self.cards[idx] = {
            idx = idx,
            pairId = entry.pairId,
            creature = entry.creature,
            state = "DOWN",
        }
    end
end

function Game:LoadTutorialStep(step)
    local rows = step.rows or 2
    local cols = step.cols or 2
    local pairsList = step.pairs or {}
    self:ResetRun(("%dx%d"):format(rows, cols), Game.DEFAULT_DECK, rows, cols, #pairsList, true)

    local layout = step.layout or {}
    for idx = 1, rows * cols do
        local pairId = layout[idx]
        self.cards[idx] = {
            idx = idx,
            pairId = pairId,
            creature = pairsList[pairId],
            state = "DOWN",
        }
    end
end

function Game:ResolveMismatch()
    if not self.mismatchPending then
        return nil
    end
    local a = self.flipped[1]
    local b = self.flipped[2]
    if a and self.cards[a] and self.cards[a].state == "UP" then
        self.cards[a].state = "DOWN"
    end
    if b and self.cards[b] and self.cards[b].state == "UP" then
        self.cards[b].state = "DOWN"
    end
    self.flipped = {}
    self.mismatchPending = false
    return { a, b }
end

function Game:FlipCard(idx)
    if self.state ~= STATE.PLAYING then
        return nil
    end
    local card = self.cards[idx]
    if not card or card.state ~= "DOWN" then
        return nil
    end

    -- Clicking a 3rd card while a mismatch is still shown flips the mismatched pair back early.
    local clearedMismatch = self.mismatchPending and self:ResolveMismatch() or nil

    card.state = "UP"
    self.hasStartedMove = true
    self.flipped[#self.flipped + 1] = idx

    if #self.flipped < 2 then
        return {
            clearedMismatch = clearedMismatch,
            secondFlip = false,
        }
    end

    local a, b = self.flipped[1], self.flipped[2]
    local cardA, cardB = self.cards[a], self.cards[b]
    self.turns = self.turns + 1

    local matched = cardA and cardB and cardA.pairId == cardB.pairId
    local won = false
    if matched then
        cardA.state = "MATCHED"
        cardB.state = "MATCHED"
        self.flipped = {}
        self.matches = self.matches + 1
        self.streak = self.streak + 1
        if self.streak > self.bestStreak then
            self.bestStreak = self.streak
        end
        won = (self.matches >= self.totalPairs)
        if won then
            self.state = STATE.WON
        end
    else
        self.streak = 0
        self.mismatchPending = true
    end

    return {
        clearedMismatch = clearedMismatch,
        secondFlip = true,
        matched = matched and true or false,
        a = a,
        b = b,
        streak = matched and self.streak or 0,
        won = won,
    }
end

function Game:Serialize()
    if #self.cards == 0 then
        return nil
    end
    local cardsOut = {}
    for idx, c in ipairs(self.cards) do
        cardsOut[idx] = {
            pairId = c.pairId,
            matched = (c.state == "MATCHED"),
            displayID = c.creature and c.creature.displayID,
            name = c.creature and c.creature.name,
        }
    end
    return {
        presetKey = self.presetKey,
        deckKey = self.deckKey,
        turns = self.turns or 0,
        matches = self.matches or 0,
        streak = self.streak or 0,
        bestStreak = self.bestStreak or 0,
        elapsed = self.elapsed or 0,
        hasStartedMove = self.hasStartedMove and true or false,
        cards = cardsOut,
    }
end

local function ValidateSavedCards(data, preset)
    local totalCards = preset.rows * preset.cols
    if #data.cards ~= totalCards then return nil end

    local pairCounts = {}
    local matchedCount = 0
    local cardsOut = {}

    for idx = 1, totalCards do
        local entry = data.cards[idx]
        if type(entry) ~= "table" then return nil end
        local pairId = tonumber(entry.pairId)
        local displayID = tonumber(entry.displayID)
        if not pairId or pairId < 1 or pairId > preset.pairs or pairId ~= math.floor(pairId) then
            return nil
        end
        if not displayID or displayID <= 0 or displayID ~= math.floor(displayID) then
            return nil
        end
        if type(entry.name) ~= "string" or entry.name == "" then
            return nil
        end

        pairCounts[pairId] = (pairCounts[pairId] or 0) + 1
        local isMatched = entry.matched and true or false
        if isMatched then matchedCount = matchedCount + 1 end
        cardsOut[idx] = {
            idx = idx,
            pairId = pairId,
            creature = { displayID = Creatures.NormalizeDisplayID(displayID), name = entry.name },
            state = isMatched and "MATCHED" or "DOWN",
        }
    end

    for p = 1, preset.pairs do
        if pairCounts[p] ~= 2 then return nil end
    end

    -- Reject already-completed boards so restoring never lands on a finished board.
    local matches = math.floor(matchedCount / 2)
    if matches >= preset.pairs then return nil end
    return cardsOut, matches
end

function Game:RestoreState(data)
    if type(data) ~= "table" or type(data.cards) ~= "table" then
        return false
    end
    local preset = PRESETS_BY_KEY[data.presetKey]
    if not preset then
        return false
    end

    local cardsOut, matches = ValidateSavedCards(data, preset)
    if not cardsOut then
        return false
    end

    self:ResetRun(preset.key, Creatures.ClampDeck(data.deckKey), preset.rows, preset.cols, preset.pairs, false)
    self.cards = cardsOut
    self.turns = Util.ClampInt(data.turns, 0, 0)
    self.matches = matches
    self.streak = Util.ClampInt(data.streak, 0, 0)
    self.bestStreak = math.max(self.streak, Util.ClampInt(data.bestStreak, 0, 0))
    self.elapsed = math.max(0, tonumber(data.elapsed) or 0)
    self.hasStartedMove = data.hasStartedMove and true or false
    return true
end
