-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- PeakcraftGame: Pure Lua 5.1 TriPeaks Solitaire engine (0 WoW API calls).

local _, ns = ...

local abs = math.abs
local floor = math.floor
local random = math.random

local STATE = ns.STATE
local Util = ns.Util

ns.Peakcraft = ns.Peakcraft or {}
local L = ns.Peakcraft.L or (ns.Locale and ns.Locale.IDENTITY) or {}

---@class PeakcraftCard
---@field rank integer 1..13 (0 when isWild)
---@field suit integer 1..4 (0 when isWild)
---@field faceUp? boolean
---@field removed? boolean
---@field isWild? boolean

---@class PeakcraftLayoutSlot
---@field idx integer
---@field row integer
---@field xSlot number
---@field coveredBy integer[]
---@field isPeak? boolean
---@field peakId? integer

---@class PeakcraftGame
---@field randomFn fun(lo: integer, hi: integer): integer
---@field mode string
---@field state string
---@field isTutorial boolean
---@field tutorialStep? table
---@field tableau table<integer, PeakcraftCard|nil>
---@field totalActiveCards integer
---@field stock PeakcraftCard[]
---@field waste? PeakcraftCard
---@field score integer
---@field streak integer
---@field bestStreak integer
---@field peaksCleared integer
---@field cardsCleared integer
---@field moves integer
---@field wildCharges integer
---@field undosLeft integer
---@field undoStack table[]
local Game = {}
Game.__index = Game
ns.Peakcraft.Game = Game

Game.ICON_TEXTURE = Util.MediaPath("Peakcraft")("icon")
Game.SUITS = { "flame", "frost", "sun", "moon" }
Game.RANKS_COUNT = 13
Game.TABLEAU_COUNT = 28
Game.TOTAL_PEAKS = 3

Game.MODES = { "relaxed", "classic", "master" }
Game.DEFAULT_MODE = "classic"

local VALID_MODES = { relaxed = true, classic = true, master = true }
local MODE_CONFIGS = {
    relaxed = { wilds = 2, undos = 3, scoreMult = 1.0 },
    classic = { wilds = 1, undos = 2, scoreMult = 1.0 },
    master = { wilds = 0, undos = 1, scoreMult = 1.5 },
}

local PEAK_BONUSES = { 500, 750, 1000 }
local RANK_LABELS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }

Game.MODE_LABELS = {}
local function RefreshModeLabels()
    Game.MODE_LABELS.relaxed = L.MODE_RELAXED or "Relaxed"
    Game.MODE_LABELS.classic = L.MODE_CLASSIC or "Classic"
    Game.MODE_LABELS.master = L.MODE_MASTER or "Master"
end
RefreshModeLabels()
if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshModeLabels) end

-- 28-card TriPeaks geometry: Row 1 (3 peaks), Row 2 (6), Row 3 (9), Row 4 (10 base).
---@type PeakcraftLayoutSlot[]
Game.LAYOUT = {
    -- Row 1: 3 Peak summits
    { idx = 1, row = 1, xSlot = 1.5, coveredBy = { 4, 5 }, isPeak = true, peakId = 1 },
    { idx = 2, row = 1, xSlot = 4.5, coveredBy = { 6, 7 }, isPeak = true, peakId = 2 },
    { idx = 3, row = 1, xSlot = 7.5, coveredBy = { 8, 9 }, isPeak = true, peakId = 3 },

    -- Row 2: 6 cards
    { idx = 4, row = 2, xSlot = 1.0, coveredBy = { 10, 11 } },
    { idx = 5, row = 2, xSlot = 2.0, coveredBy = { 11, 12 } },
    { idx = 6, row = 2, xSlot = 4.0, coveredBy = { 13, 14 } },
    { idx = 7, row = 2, xSlot = 5.0, coveredBy = { 14, 15 } },
    { idx = 8, row = 2, xSlot = 7.0, coveredBy = { 16, 17 } },
    { idx = 9, row = 2, xSlot = 8.0, coveredBy = { 17, 18 } },

    -- Row 3: 9 cards
    { idx = 10, row = 3, xSlot = 0.5, coveredBy = { 19, 20 } },
    { idx = 11, row = 3, xSlot = 1.5, coveredBy = { 20, 21 } },
    { idx = 12, row = 3, xSlot = 2.5, coveredBy = { 21, 22 } },
    { idx = 13, row = 3, xSlot = 3.5, coveredBy = { 22, 23 } },
    { idx = 14, row = 3, xSlot = 4.5, coveredBy = { 23, 24 } },
    { idx = 15, row = 3, xSlot = 5.5, coveredBy = { 24, 25 } },
    { idx = 16, row = 3, xSlot = 6.5, coveredBy = { 25, 26 } },
    { idx = 17, row = 3, xSlot = 7.5, coveredBy = { 26, 27 } },
    { idx = 18, row = 3, xSlot = 8.5, coveredBy = { 27, 28 } },

    -- Row 4: 10 base cards (uncovered at deal)
    { idx = 19, row = 4, xSlot = 0.0, coveredBy = {} },
    { idx = 20, row = 4, xSlot = 1.0, coveredBy = {} },
    { idx = 21, row = 4, xSlot = 2.0, coveredBy = {} },
    { idx = 22, row = 4, xSlot = 3.0, coveredBy = {} },
    { idx = 23, row = 4, xSlot = 4.0, coveredBy = {} },
    { idx = 24, row = 4, xSlot = 5.0, coveredBy = {} },
    { idx = 25, row = 4, xSlot = 6.0, coveredBy = {} },
    { idx = 26, row = 4, xSlot = 7.0, coveredBy = {} },
    { idx = 27, row = 4, xSlot = 8.0, coveredBy = {} },
    { idx = 28, row = 4, xSlot = 9.0, coveredBy = {} },
}

local function CloneCard(c)
    if not c then return nil end
    return {
        rank = c.rank,
        suit = c.suit,
        faceUp = c.faceUp and true or false,
        removed = c.removed and true or false,
        isWild = c.isWild and true or false,
    }
end

local function CloneDeckList(list)
    local out = {}
    for i = 1, #list do
        out[i] = CloneCard(list[i])
    end
    return out
end

local function IsValidCard(c, allowWild)
    if type(c) ~= "table" then return false end
    if allowWild and c.isWild then return true end
    local r = c.rank
    local s = c.suit
    if type(r) ~= "number" or r < 1 or r > Game.RANKS_COUNT or floor(r) ~= r then return false end
    if type(s) ~= "number" or s < 1 or s > #Game.SUITS or floor(s) ~= s then return false end
    return true
end

---@param mode any
---@return string
function Game.ClampMode(mode)
    return Util.ClampEnum(mode, VALID_MODES, Game.DEFAULT_MODE)
end

---@param mode? string
---@return { wilds: integer, undos: integer, scoreMult: number }
function Game.GetModeConfig(mode)
    return MODE_CONFIGS[Game.ClampMode(mode)]
end

---@param rank integer
---@return string
function Game.FormatRank(rank)
    if rank == 0 then return "W" end
    return RANK_LABELS[rank] or tostring(rank or "?")
end

---@param r1 integer
---@param r2 integer
---@return boolean
function Game.RanksAdjacent(r1, r2)
    if not r1 or not r2 or r1 < 1 or r2 < 1 then return false end
    local diff = abs(r1 - r2)
    return diff == 1 or diff == (Game.RANKS_COUNT - 1)
end

---@param randomFn? fun(lo: integer, hi: integer): integer
---@return PeakcraftGame
function Game.New(randomFn)
    local self = setmetatable({}, Game)
    self.randomFn = randomFn or random
    self:ResetToIdle()
    return self
end

function Game:ResetToIdle()
    self.mode = self.mode or Game.DEFAULT_MODE
    self.state = STATE.IDLE
    self.isTutorial = false
    self.tutorialStep = nil
    self.tableau = {}
    self.totalActiveCards = Game.TABLEAU_COUNT
    self.stock = {}
    self.waste = nil
    self.score = 0
    self.streak = 0
    self.bestStreak = 0
    self.peaksCleared = 0
    self.cardsCleared = 0
    self.moves = 0
    self.wildCharges = 0
    self.undosLeft = 0
    self.undoStack = {}
end

local function CaptureSnapshot(self)
    local tab = {}
    for i = 1, Game.TABLEAU_COUNT do
        if self.tableau[i] then tab[i] = CloneCard(self.tableau[i]) end
    end
    return {
        tableau = tab,
        stock = CloneDeckList(self.stock),
        waste = CloneCard(self.waste),
        score = self.score,
        streak = self.streak,
        bestStreak = self.bestStreak,
        peaksCleared = self.peaksCleared,
        cardsCleared = self.cardsCleared,
        moves = self.moves,
        wildCharges = self.wildCharges,
    }
end

local function RestoreSnapshot(self, snap)
    self.tableau = {}
    for i = 1, Game.TABLEAU_COUNT do
        if snap.tableau[i] then self.tableau[i] = CloneCard(snap.tableau[i]) end
    end
    self.stock = CloneDeckList(snap.stock)
    self.waste = CloneCard(snap.waste)
    self.score = snap.score
    self.streak = snap.streak
    self.bestStreak = snap.bestStreak
    self.peaksCleared = snap.peaksCleared
    self.cardsCleared = snap.cardsCleared
    self.moves = snap.moves
    self.wildCharges = snap.wildCharges
end

---@param mode? string
function Game:NewGame(mode)
    self.mode = Game.ClampMode(mode)
    local cfg = Game.GetModeConfig(self.mode)

    self.state = STATE.PLAYING
    self.isTutorial = false
    self.tutorialStep = nil

    local deck = {}
    for s = 1, #Game.SUITS do
        for r = 1, Game.RANKS_COUNT do
            deck[#deck + 1] = { rank = r, suit = s, faceUp = false, removed = false }
        end
    end
    Util.Shuffle(deck, self.randomFn)

    self.tableau = {}
    local idx = 1
    for i = 1, Game.TABLEAU_COUNT do
        local c = deck[idx]
        idx = idx + 1
        c.faceUp = Game.LAYOUT[i].row == 4
        c.removed = false
        self.tableau[i] = c
    end
    self.totalActiveCards = Game.TABLEAU_COUNT

    self.waste = deck[idx]
    self.waste.faceUp = true
    idx = idx + 1

    self.stock = {}
    for i = idx, #deck do
        deck[i].faceUp = false
        self.stock[#self.stock + 1] = deck[i]
    end

    -- Guarantee at least one playable opening card from Row 4 by swapping waste with stock if needed
    local hasOpenMove = false
    for i = 19, 28 do
        if Game.RanksAdjacent(self.tableau[i].rank, self.waste.rank) then
            hasOpenMove = true
            break
        end
    end
    if not hasOpenMove then
        for sIdx = #self.stock, 1, -1 do
            local candidate = self.stock[sIdx]
            for i = 19, 28 do
                if Game.RanksAdjacent(self.tableau[i].rank, candidate.rank) then
                    self.stock[sIdx] = self.waste
                    self.stock[sIdx].faceUp = false
                    self.waste = candidate
                    self.waste.faceUp = true
                    hasOpenMove = true
                    break
                end
            end
            if hasOpenMove then break end
        end
    end

    self.score = 0
    self.streak = 0
    self.bestStreak = 0
    self.peaksCleared = 0
    self.cardsCleared = 0
    self.moves = 0
    self.wildCharges = cfg.wilds
    self.undosLeft = cfg.undos
    self.undoStack = {}
end

---@param idx integer
---@return boolean
function Game:IsUncovered(idx)
    local card = self.tableau[idx]
    if not card or card.removed then return false end
    local slot = Game.LAYOUT[idx]
    if not slot then return false end
    for _, childIdx in ipairs(slot.coveredBy) do
        local child = self.tableau[childIdx]
        if child and not child.removed then return false end
    end
    return true
end

---@param idx integer
---@return boolean
function Game:CanPlayCard(idx)
    if self.state ~= STATE.PLAYING then return false end
    local card = self.tableau[idx]
    if not card or card.removed or not card.faceUp then return false end
    if not self:IsUncovered(idx) then return false end
    if not self.waste then return false end

    local step = self.isTutorial and self.tutorialStep
    if step then
        if step.requireAction == "wild" then return false end
        if step.requireAction == "card" and step.requireIdx and idx ~= step.requireIdx then return false end
    end

    if self.waste.isWild then return true end
    return Game.RanksAdjacent(card.rank, self.waste.rank)
end

---@return boolean
function Game:HasPlayableCard()
    for i = 1, Game.TABLEAU_COUNT do
        if self:CanPlayCard(i) then return true end
    end
    return false
end

---@return boolean
function Game:CheckLoss()
    if self.cardsCleared >= self.totalActiveCards then return false end
    if self.waste and self.waste.isWild then return false end
    if self.wildCharges > 0 or #self.stock > 0 then return false end
    return not self:HasPlayableCard()
end

---@return boolean
function Game:CanUndo()
    return self.state == STATE.PLAYING and not self.isTutorial and self.undosLeft > 0 and #self.undoStack > 0
end

---@param idx integer
---@return table
function Game:PlayCard(idx)
    if not self:CanPlayCard(idx) then return { ok = false } end

    if not self.isTutorial and self.undosLeft > 0 then self.undoStack[#self.undoStack + 1] = CaptureSnapshot(self) end

    local card = self.tableau[idx]
    if not card then return { ok = false } end
    card.removed = true

    self.waste = {
        rank = card.rank,
        suit = card.suit,
        faceUp = true,
        removed = false,
        isWild = false,
    }

    self.streak = self.streak + 1
    if self.streak > self.bestStreak then self.bestStreak = self.streak end
    self.cardsCleared = self.cardsCleared + 1
    self.moves = self.moves + 1

    local cfg = Game.GetModeConfig(self.mode)
    local points = floor(100 * self.streak * cfg.scoreMult)
    self.score = self.score + points

    local slot = Game.LAYOUT[idx]
    local peakCleared = false
    local peakBonus = 0
    if slot and slot.isPeak then
        peakCleared = true
        self.peaksCleared = self.peaksCleared + 1
        peakBonus = PEAK_BONUSES[self.peaksCleared] or 500
        self.score = self.score + peakBonus
    end

    local flippedIndices = {}
    for i = 1, Game.TABLEAU_COUNT do
        local c = self.tableau[i]
        if c and not c.removed and not c.faceUp and self:IsUncovered(i) then
            c.faceUp = true
            flippedIndices[#flippedIndices + 1] = i
        end
    end

    local won = false
    local lost = false
    local winBonus = 0
    local tutorialDone = false

    if self.isTutorial then
        if self.cardsCleared >= self.totalActiveCards then
            self.state = STATE.TUTORIAL_DONE
            tutorialDone = true
        end
    else
        if self.cardsCleared >= self.totalActiveCards then
            won = true
            self.state = STATE.WON
            winBonus = (#self.stock * 250) + (self.wildCharges * 300)
            self.score = self.score + winBonus
        elseif self:CheckLoss() then
            lost = true
            self.state = STATE.LOST
        end
    end

    return {
        ok = true,
        idx = idx,
        card = CloneCard(card),
        points = points,
        peakCleared = peakCleared,
        peakBonus = peakBonus,
        streak = self.streak,
        flippedIndices = flippedIndices,
        won = won,
        lost = lost,
        winBonus = winBonus,
        tutorialDone = tutorialDone,
    }
end

---@return table
function Game:DrawStock()
    if self.state ~= STATE.PLAYING or #self.stock == 0 then return { ok = false } end
    if self.isTutorial then return { ok = false } end

    if self.undosLeft > 0 then self.undoStack[#self.undoStack + 1] = CaptureSnapshot(self) end

    local card = self.stock[#self.stock]
    self.stock[#self.stock] = nil
    card.faceUp = true
    self.waste = card
    self.streak = 0
    self.moves = self.moves + 1

    local lost = false
    if self:CheckLoss() then
        lost = true
        self.state = STATE.LOST
    end

    return {
        ok = true,
        card = CloneCard(card),
        stockLeft = #self.stock,
        lost = lost,
    }
end

---@return table
function Game:UseWild()
    if self.state ~= STATE.PLAYING or self.wildCharges <= 0 then return { ok = false } end
    if self.waste and self.waste.isWild then return { ok = false } end
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireAction ~= "wild" then return { ok = false } end

    if not self.isTutorial and self.undosLeft > 0 then self.undoStack[#self.undoStack + 1] = CaptureSnapshot(self) end

    self.wildCharges = self.wildCharges - 1
    self.waste = { rank = 0, suit = 0, faceUp = true, removed = false, isWild = true }
    self.moves = self.moves + 1

    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireAction == "wild" then
        self.tutorialStep = {
            title = self.tutorialStep.title,
            prompt = self.tutorialStep.prompt,
            bannerText = self.tutorialStep.afterWildBanner or self.tutorialStep.bannerText,
            requireAction = "any_card",
            requireIdx = self.tutorialStep.afterWildIdx,
        }
    end

    return {
        ok = true,
        wildCharges = self.wildCharges,
    }
end

---@return table
function Game:Undo()
    if not self:CanUndo() then return { ok = false } end
    local snap = self.undoStack[#self.undoStack]
    self.undoStack[#self.undoStack] = nil
    self.undosLeft = self.undosLeft - 1
    RestoreSnapshot(self, snap)
    return { ok = true, undosLeft = self.undosLeft }
end

---@return { kind: string, idx?: integer }|nil
function Game:FindHint()
    if self.state ~= STATE.PLAYING then return nil end

    local bestIdx = nil
    local bestPriority = -1
    for i = 1, Game.TABLEAU_COUNT do
        if self:CanPlayCard(i) then
            local slot = Game.LAYOUT[i]
            local prio = 1
            if slot and slot.isPeak then
                prio = 100
            elseif slot and slot.row then
                prio = (5 - slot.row) * 10
            end
            if prio > bestPriority then
                bestPriority = prio
                bestIdx = i
            end
        end
    end
    if bestIdx then return { kind = "card", idx = bestIdx } end
    if #self.stock > 0 then return { kind = "draw" } end
    if self.wildCharges > 0 and not (self.waste and self.waste.isWild) then return { kind = "wild" } end
    return nil
end

---@param step table
function Game:LoadTutorialStep(step)
    self.mode = Game.DEFAULT_MODE
    self.state = STATE.PLAYING
    self.isTutorial = true
    self.tutorialStep = {
        title = step.title,
        prompt = step.prompt,
        bannerText = step.bannerText,
        requireAction = step.requireAction,
        requireIdx = step.requireIdx,
        afterWildIdx = step.afterWildIdx,
        afterWildBanner = step.afterWildBanner,
    }

    self.tableau = {}
    local activeCount = 0
    for _, entry in ipairs(step.cards or {}) do
        self.tableau[entry.idx] = {
            rank = entry.rank,
            suit = entry.suit or 1,
            faceUp = entry.faceUp ~= false,
            removed = false,
            isWild = false,
        }
        activeCount = activeCount + 1
    end
    -- Re-evaluate faceUp based on uncovered status if not explicitly forced
    for i = 1, Game.TABLEAU_COUNT do
        local c = self.tableau[i]
        if c and not c.removed and self:IsUncovered(i) then c.faceUp = true end
    end

    self.totalActiveCards = activeCount
    self.waste = CloneCard(step.waste)
    self.waste.faceUp = true
    self.stock = CloneDeckList(step.stock or {})
    self.score = 0
    self.streak = step.streak or 0
    self.bestStreak = self.streak
    self.peaksCleared = 0
    self.cardsCleared = 0
    self.moves = 0
    self.wildCharges = step.wildCharges or 0
    self.undosLeft = 0
    self.undoStack = {}
end

---@return table|nil
function Game:Serialize()
    if self.isTutorial or self.state ~= STATE.PLAYING then return nil end
    local tab = {}
    for i = 1, Game.TABLEAU_COUNT do
        local c = self.tableau[i]
        if c then tab[i] = CloneCard(c) end
    end
    return {
        mode = self.mode,
        tableau = tab,
        stock = CloneDeckList(self.stock),
        waste = CloneCard(self.waste),
        score = self.score,
        streak = self.streak,
        bestStreak = self.bestStreak,
        peaksCleared = self.peaksCleared,
        cardsCleared = self.cardsCleared,
        moves = self.moves,
        wildCharges = self.wildCharges,
        undosLeft = self.undosLeft,
    }
end

---@param data table
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" then return false end
    if type(data.tableau) ~= "table" or type(data.stock) ~= "table" or not IsValidCard(data.waste, true) then return false end

    local mode = Game.ClampMode(data.mode)
    local cfg = Game.GetModeConfig(mode)

    local tab = {}
    local cleared = 0
    local peaks = 0
    for i = 1, Game.TABLEAU_COUNT do
        local c = data.tableau[i]
        if not IsValidCard(c, false) then return false end
        local removed = c.removed and true or false
        tab[i] = {
            rank = c.rank,
            suit = c.suit,
            faceUp = c.faceUp and true or false,
            removed = removed,
            isWild = false,
        }
        if removed then
            cleared = cleared + 1
            if Game.LAYOUT[i].isPeak then peaks = peaks + 1 end
        end
    end

    if cleared >= Game.TABLEAU_COUNT then return false end

    local stock = {}
    for i = 1, #data.stock do
        local sc = data.stock[i]
        if not IsValidCard(sc, false) then return false end
        stock[i] = {
            rank = sc.rank,
            suit = sc.suit,
            faceUp = false,
            removed = false,
            isWild = false,
        }
    end

    local waste = CloneCard(data.waste)
    if not waste then return false end
    waste.faceUp = true
    waste.removed = false

    local wildCharges = Util.ClampInt(data.wildCharges, cfg.wilds, 0, 5)
    local undosLeft = Util.ClampInt(data.undosLeft, cfg.undos, 0, 5)

    -- Check if already lost before mutating self
    local hasMove = false
    if waste.isWild then
        hasMove = true
    else
        for i = 1, Game.TABLEAU_COUNT do
            local c = tab[i]
            if not c.removed then
                local uncovered = true
                for _, childIdx in ipairs(Game.LAYOUT[i].coveredBy) do
                    if not tab[childIdx].removed then
                        uncovered = false
                        break
                    end
                end
                if uncovered then
                    c.faceUp = true
                    if Game.RanksAdjacent(c.rank, waste.rank) then hasMove = true end
                end
            end
        end
    end
    if not hasMove and #stock == 0 and wildCharges == 0 then return false end

    self.mode = mode
    self.state = STATE.PLAYING
    self.isTutorial = false
    self.tutorialStep = nil
    self.tableau = tab
    self.totalActiveCards = Game.TABLEAU_COUNT
    self.stock = stock
    self.waste = waste
    self.score = Util.ClampInt(data.score, 0, 0)
    self.streak = Util.ClampInt(data.streak, 0, 0, Game.TABLEAU_COUNT)
    self.bestStreak = Util.ClampInt(data.bestStreak, self.streak, self.streak, Game.TABLEAU_COUNT)
    self.peaksCleared = peaks
    self.cardsCleared = cleared
    self.moves = Util.ClampInt(data.moves, 0, 0)
    self.wildCharges = wildCharges
    self.undosLeft = undosLeft
    self.undoStack = {}
    return true
end
