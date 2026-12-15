-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RollcraftGame: Pure Lua 5.1 Tavern Dice Roguelike engine (0 WoW API calls).

local _, ns = ...

local floor = math.floor
local random = math.random

local STATE = ns.STATE
local Util = ns.Util

ns.Rollcraft = ns.Rollcraft or {}
local L = ns.Rollcraft.L or (ns.Locale and ns.Locale.IDENTITY) or {}
local Relics = ns.Rollcraft.Relics

---@class RollcraftHandDef
---@field id string
---@field nameKey string
---@field name? string
---@field baseChips integer
---@field baseMult number

---@class RollcraftEval
---@field handId string
---@field handName string
---@field baseChips integer
---@field baseMult number
---@field chips integer
---@field mult number
---@field total integer
---@field scoringIndices table<integer, boolean>
---@field triggeredRelics table<string, boolean>

---@class RollcraftGame
---@field randomFn fun(lo: integer, hi: integer): integer
---@field diff string
---@field state string
---@field phase string "ROLLING"|"RELIC_PICK"
---@field isTutorial boolean
---@field tutorialStep? table
---@field round integer
---@field roundScore integer
---@field roundTarget integer
---@field totalScore integer
---@field bestHandScore integer
---@field handsScored integer
---@field handsLeft integer
---@field rerollsLeft integer
---@field rerollsUsed integer
---@field dice integer[]
---@field locked boolean[]
---@field relics string[]
---@field relicSet table<string, boolean>
---@field pendingOffers string[]
local Game = {}
Game.__index = Game
ns.Rollcraft.Game = Game

Game.ICON_TEXTURE = Util.MediaPath("Rollcraft")("icon")
Game.TOTAL_ROUNDS = 8
Game.BASE_DICE = 5
Game.BASE_REROLLS = 2
Game.BASE_HANDS = 2
Game.MAX_RELIC_SLOTS = 7

Game.DIFFS = { "tavern", "heroic", "mythic" }
Game.DEFAULT_DIFF = "tavern"

local VALID_DIFFS = { tavern = true, heroic = true, mythic = true }
local DIFF_MULTS = { tavern = 1.0, heroic = 1.35, mythic = 1.75 }
local BASE_TARGETS = { 150, 300, 550, 900, 1400, 2100, 3100, 4500 }

Game.DIFF_LABELS = {}

---@type RollcraftHandDef[]
Game.HANDS = {
    { id = "five_kind", nameKey = "HAND_FIVE_KIND", baseChips = 160, baseMult = 6.0 },
    { id = "large_straight", nameKey = "HAND_LARGE_STRAIGHT", baseChips = 120, baseMult = 4.5 },
    { id = "four_kind", nameKey = "HAND_FOUR_KIND", baseChips = 100, baseMult = 4.0 },
    { id = "full_house", nameKey = "HAND_FULL_HOUSE", baseChips = 80, baseMult = 3.5 },
    { id = "small_straight", nameKey = "HAND_SMALL_STRAIGHT", baseChips = 70, baseMult = 3.0 },
    { id = "three_kind", nameKey = "HAND_THREE_KIND", baseChips = 50, baseMult = 2.5 },
    { id = "two_pair", nameKey = "HAND_TWO_PAIR", baseChips = 40, baseMult = 2.0 },
    { id = "one_pair", nameKey = "HAND_ONE_PAIR", baseChips = 25, baseMult = 1.5 },
    { id = "high_die", nameKey = "HAND_HIGH_DIE", baseChips = 10, baseMult = 1.0 },
}

local HAND_BY_ID = {}
for _, h in ipairs(Game.HANDS) do
    HAND_BY_ID[h.id] = h
end

local function RefreshLocale()
    Game.DIFF_LABELS.tavern = L.DIFF_TAVERN or "Tavern"
    Game.DIFF_LABELS.heroic = L.DIFF_HEROIC or "Heroic"
    Game.DIFF_LABELS.mythic = L.DIFF_MYTHIC or "Mythic"
    for _, h in ipairs(Game.HANDS) do
        h.name = L[h.nameKey] or h.id
    end
end
RefreshLocale()
if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(RefreshLocale) end

---@param diff any
---@return string
function Game.ClampDiff(diff)
    return Util.ClampEnum(diff, VALID_DIFFS, Game.DEFAULT_DIFF)
end

---@param round integer
---@param diff? string
---@return integer
function Game.GetRoundTarget(round, diff)
    local base = BASE_TARGETS[Util.ClampInt(round, 1, 1, Game.TOTAL_ROUNDS)] or 150
    local mult = DIFF_MULTS[Game.ClampDiff(diff)] or 1.0
    return floor((base * mult) / 10 + 0.5) * 10
end

local function CloneList(list)
    local out = {}
    for i = 1, #list do
        out[i] = list[i]
    end
    return out
end

local function HasRelic(self, relicId)
    return self.relicSet and self.relicSet[relicId] == true
end

---@return integer
function Game:GetDiceCount()
    if self.isTutorial and self.dice and #self.dice > 0 then return #self.dice end
    return Game.BASE_DICE + (HasRelic(self, "sixth_die") and 1 or 0)
end

---@return integer
function Game:GetMaxRerolls()
    return Game.BASE_REROLLS + (HasRelic(self, "lucky_coin") and 1 or 0)
end

---@return integer
function Game:GetMaxHands()
    return Game.BASE_HANDS + (HasRelic(self, "extra_hand") and 1 or 0)
end

local function MarkValueIndices(dice, val, limit, out)
    local marked = 0
    for i = 1, #dice do
        if dice[i] == val then
            out[i] = true
            marked = marked + 1
            if limit and marked >= limit then break end
        end
    end
end

local function FindStraight(byVal, length)
    local maxStart = 7 - length
    for startVal = maxStart, 1, -1 do
        local ok = true
        for v = startVal, startVal + length - 1 do
            if #byVal[v] == 0 then
                ok = false
                break
            end
        end
        if ok then
            local indices = {}
            for v = startVal, startVal + length - 1 do
                indices[byVal[v][1]] = true
            end
            return indices
        end
    end
    return nil
end

---@param dice integer[]
---@return string handId, table<integer, boolean> scoringIndices
function Game.DetectHand(dice)
    local byVal = { {}, {}, {}, {}, {}, {} }
    for i = 1, #dice do
        local v = dice[i]
        if v >= 1 and v <= 6 then
            local bucket = byVal[v]
            bucket[#bucket + 1] = i
        end
    end

    -- Collect highest-rank groups
    local groups = {}
    for v = 6, 1, -1 do
        local cnt = #byVal[v]
        if cnt > 0 then groups[#groups + 1] = { val = v, count = cnt } end
    end

    -- 1. Five of a kind (5+ of a single value)
    for _, g in ipairs(groups) do
        if g.count >= 5 then
            local idx = {}
            MarkValueIndices(dice, g.val, 6, idx)
            return "five_kind", idx
        end
    end

    -- 2. Large Straight (5 sequential)
    local largeStr = FindStraight(byVal, 5)
    if largeStr then return "large_straight", largeStr end

    -- 3. Four of a kind
    for _, g in ipairs(groups) do
        if g.count >= 4 then
            local idx = {}
            MarkValueIndices(dice, g.val, 4, idx)
            return "four_kind", idx
        end
    end

    -- 4. Full House (3 of a kind + distinct pair)
    local tripVal = nil
    for _, g in ipairs(groups) do
        if g.count >= 3 then
            tripVal = g.val
            break
        end
    end
    if tripVal then
        local pairVal = nil
        for _, g in ipairs(groups) do
            if g.val ~= tripVal and g.count >= 2 then
                pairVal = g.val
                break
            end
        end
        if pairVal then
            local idx = {}
            MarkValueIndices(dice, tripVal, 3, idx)
            MarkValueIndices(dice, pairVal, 2, idx)
            return "full_house", idx
        end
    end

    -- 5. Small Straight (4 sequential)
    local smallStr = FindStraight(byVal, 4)
    if smallStr then return "small_straight", smallStr end

    -- 6. Three of a kind
    if tripVal then
        local idx = {}
        MarkValueIndices(dice, tripVal, 3, idx)
        return "three_kind", idx
    end

    -- 7. Two Pair
    local pairsFound = {}
    for _, g in ipairs(groups) do
        if g.count >= 2 then pairsFound[#pairsFound + 1] = g.val end
    end
    if #pairsFound >= 2 then
        local idx = {}
        MarkValueIndices(dice, pairsFound[1], 2, idx)
        MarkValueIndices(dice, pairsFound[2], 2, idx)
        return "two_pair", idx
    end

    -- 8. One Pair
    if #pairsFound == 1 then
        local idx = {}
        MarkValueIndices(dice, pairsFound[1], 2, idx)
        return "one_pair", idx
    end

    -- 9. High Die (all dice pips contribute)
    local idx = {}
    for i = 1, #dice do
        idx[i] = true
    end
    return "high_die", idx
end

---@param randomFn? fun(lo: integer, hi: integer): integer
---@return RollcraftGame
function Game.New(randomFn)
    local self = setmetatable({}, Game)
    self.randomFn = randomFn or random
    self:ResetToIdle()
    return self
end

function Game:ResetToIdle()
    self.diff = self.diff or Game.DEFAULT_DIFF
    self.state = STATE.IDLE
    self.phase = "ROLLING"
    self.isTutorial = false
    self.tutorialStep = nil
    self.round = 1
    self.roundScore = 0
    self.roundTarget = Game.GetRoundTarget(1, self.diff)
    self.totalScore = 0
    self.bestHandScore = 0
    self.handsScored = 0
    self.handsLeft = Game.BASE_HANDS
    self.rerollsLeft = Game.BASE_REROLLS
    self.rerollsUsed = 0
    self.dice = {}
    self.locked = {}
    self.relics = {}
    self.relicSet = {}
    self.pendingOffers = {}
end

local function RollOpeningHand(self)
    local count = self:GetDiceCount()
    self.dice = {}
    self.locked = {}
    for i = 1, count do
        self.dice[i] = self.randomFn(1, 6)
        self.locked[i] = false
    end
    self.rerollsLeft = self:GetMaxRerolls()
    self.rerollsUsed = 0
end

---@param diff? string
function Game:NewGame(diff)
    self.diff = Game.ClampDiff(diff)
    self.state = STATE.PLAYING
    self.phase = "ROLLING"
    self.isTutorial = false
    self.tutorialStep = nil
    self.round = 1
    self.roundScore = 0
    self.roundTarget = Game.GetRoundTarget(1, self.diff)
    self.totalScore = 0
    self.bestHandScore = 0
    self.handsScored = 0
    self.relics = {}
    self.relicSet = {}
    self.pendingOffers = {}
    self.handsLeft = self:GetMaxHands()
    RollOpeningHand(self)
end

---@return RollcraftEval
function Game:EvaluateCurrentHand()
    local handId, scoringIndices = Game.DetectHand(self.dice)
    local def = HAND_BY_ID[handId] or HAND_BY_ID.high_die

    local pipSum = 0
    local diceSum = 0
    local scoredSixes = 0
    local scoredOnes = 0
    local evenCount = 0
    local oddCount = 0
    local lockedCount = 0

    for i = 1, #self.dice do
        local v = self.dice[i]
        diceSum = diceSum + v
        if v % 2 == 0 then
            evenCount = evenCount + 1
        else
            oddCount = oddCount + 1
        end
        if self.locked[i] then lockedCount = lockedCount + 1 end
        if scoringIndices[i] then
            pipSum = pipSum + v
            if v == 6 then scoredSixes = scoredSixes + 1 end
            if v == 1 then scoredOnes = scoredOnes + 1 end
        end
    end

    local chips = def.baseChips + pipSum
    local mult = def.baseMult
    local addChips = 0
    local addMult = 0
    local multFactor = 1.0
    local triggeredRelics = {}

    local ctx = {
        handId = handId,
        diceSum = diceSum,
        scoredSixes = scoredSixes,
        scoredOnes = scoredOnes,
        evenCount = evenCount,
        oddCount = oddCount,
        lockedCount = lockedCount,
        rerollsUsed = self.rerollsUsed,
        rerollsLeft = self.rerollsLeft,
    }

    for _, relicId in ipairs(self.relics) do
        local cAdd, mAdd, mMul, hit = Relics.EvaluateEffect(relicId, ctx)
        if hit then
            addChips = addChips + cAdd
            addMult = addMult + mAdd
            multFactor = multFactor * mMul
            triggeredRelics[relicId] = true
        end
    end

    local finalChips = chips + addChips
    local finalMult = (mult + addMult) * multFactor
    local total = floor(finalChips * finalMult + 0.5)

    return {
        handId = handId,
        handName = def.name or handId,
        baseChips = def.baseChips,
        baseMult = def.baseMult,
        chips = finalChips,
        mult = finalMult,
        total = total,
        scoringIndices = scoringIndices,
        triggeredRelics = triggeredRelics,
    }
end

---@param idx integer
---@return table
function Game:ToggleLock(idx)
    if self.state ~= STATE.PLAYING or self.phase ~= "ROLLING" then return { ok = false } end
    if idx < 1 or idx > #self.dice then return { ok = false } end

    local step = self.isTutorial and self.tutorialStep
    if step then
        if step.requireAction ~= "lock_then_reroll" then return { ok = false } end
        if step.requireIdx and idx ~= step.requireIdx then return { ok = false } end
    end

    self.locked[idx] = not self.locked[idx]

    if step and step.requireAction == "lock_then_reroll" and self.locked[idx] then step.stepPhase = "reroll" end

    return { ok = true, idx = idx, locked = self.locked[idx] }
end

---@return boolean
function Game:CanReroll()
    if self.state ~= STATE.PLAYING or self.phase ~= "ROLLING" or self.rerollsLeft <= 0 then return false end
    local step = self.isTutorial and self.tutorialStep
    if step then
        if step.requireAction ~= "lock_then_reroll" or step.stepPhase ~= "reroll" then return false end
    end
    for i = 1, #self.dice do
        if not self.locked[i] then return true end
    end
    return false
end

---@return table
function Game:Reroll()
    if not self:CanReroll() then return { ok = false } end

    local rolledIndices = {}
    if self.isTutorial and self.tutorialStep and self.tutorialStep.scriptedReroll then
        local scriptIdx = 1
        for i = 1, #self.dice do
            if not self.locked[i] then
                self.dice[i] = self.tutorialStep.scriptedReroll[scriptIdx] or self.randomFn(1, 6)
                scriptIdx = scriptIdx + 1
                rolledIndices[#rolledIndices + 1] = i
            end
        end
    else
        for i = 1, #self.dice do
            if not self.locked[i] then
                self.dice[i] = self.randomFn(1, 6)
                rolledIndices[#rolledIndices + 1] = i
            end
        end
    end

    self.rerollsLeft = self.rerollsLeft - 1
    self.rerollsUsed = self.rerollsUsed + 1

    local tutorialDone = false
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireAction == "lock_then_reroll" then
        self.state = STATE.TUTORIAL_DONE
        tutorialDone = true
    end

    return {
        ok = true,
        rolledIndices = rolledIndices,
        dice = CloneList(self.dice),
        rerollsLeft = self.rerollsLeft,
        eval = self:EvaluateCurrentHand(),
        tutorialDone = tutorialDone,
    }
end

---@return table
function Game:ScoreHand()
    if self.state ~= STATE.PLAYING or self.phase ~= "ROLLING" then return { ok = false } end
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireAction ~= "score" then return { ok = false } end

    local eval = self:EvaluateCurrentHand()
    self.roundScore = self.roundScore + eval.total
    self.totalScore = self.totalScore + eval.total
    if eval.total > self.bestHandScore then self.bestHandScore = eval.total end
    self.handsScored = self.handsScored + 1
    self.handsLeft = self.handsLeft - 1

    local roundCleared = self.roundScore >= self.roundTarget
    local won = false
    local lost = false
    local tutorialDone = false

    if self.isTutorial then
        self.state = STATE.TUTORIAL_DONE
        tutorialDone = true
    elseif roundCleared then
        if self.round >= Game.TOTAL_ROUNDS then
            won = true
            self.state = STATE.WON
        else
            self.phase = "RELIC_PICK"
            self.pendingOffers = Relics.RollOffers(self.relicSet, 3, self.randomFn)
        end
    elseif self.handsLeft <= 0 then
        lost = true
        self.state = STATE.LOST
    else
        RollOpeningHand(self)
    end

    return {
        ok = true,
        eval = eval,
        round = self.round,
        roundScore = self.roundScore,
        roundTarget = self.roundTarget,
        totalScore = self.totalScore,
        roundCleared = roundCleared,
        won = won,
        lost = lost,
        phase = self.phase,
        offers = CloneList(self.pendingOffers),
        tutorialDone = tutorialDone,
    }
end

---@param relicId string
---@return table
function Game:PickRelic(relicId)
    if self.state ~= STATE.PLAYING or self.phase ~= "RELIC_PICK" then return { ok = false } end
    if self.isTutorial and self.tutorialStep and self.tutorialStep.requireAction ~= "pick_relic" then return { ok = false } end

    local found = false
    for _, offerId in ipairs(self.pendingOffers) do
        if offerId == relicId then
            found = true
            break
        end
    end
    local relic = Relics.GetById(relicId)
    if not found or not relic then return { ok = false } end

    self.relics[#self.relics + 1] = relicId
    self.relicSet[relicId] = true
    self.pendingOffers = {}

    if self.isTutorial then
        self.state = STATE.TUTORIAL_DONE
        return { ok = true, relic = relic, tutorialDone = true }
    end

    self.round = self.round + 1
    self.roundScore = 0
    self.roundTarget = Game.GetRoundTarget(self.round, self.diff)
    self.handsLeft = self:GetMaxHands()
    self.phase = "ROLLING"
    RollOpeningHand(self)

    return {
        ok = true,
        relic = relic,
        round = self.round,
        roundTarget = self.roundTarget,
        dice = CloneList(self.dice),
    }
end

---@param step table
function Game:LoadTutorialStep(step)
    self.diff = Game.DEFAULT_DIFF
    self.state = STATE.PLAYING
    self.phase = step.phase or "ROLLING"
    self.isTutorial = true
    self.tutorialStep = {
        title = step.title,
        prompt = step.prompt,
        bannerText = step.bannerText,
        secondBannerText = step.secondBannerText,
        requireAction = step.requireAction,
        requireIdx = step.requireIdx,
        scriptedReroll = step.scriptedReroll and CloneList(step.scriptedReroll) or nil,
        stepPhase = step.stepPhase,
    }

    self.round = step.round or 1
    self.roundScore = step.roundScore or 0
    self.roundTarget = step.roundTarget or 150
    self.totalScore = self.roundScore
    self.bestHandScore = 0
    self.handsScored = 0
    self.handsLeft = step.handsLeft or 2
    self.rerollsLeft = step.rerollsLeft or 2
    self.rerollsUsed = step.rerollsUsed or 0
    self.dice = CloneList(step.dice or { 5, 5, 5, 2, 6 })
    self.locked = {}
    for i = 1, #self.dice do
        self.locked[i] = step.locked and step.locked[i] and true or false
    end
    self.relics = CloneList(step.relics or {})
    self.relicSet = {}
    for _, rid in ipairs(self.relics) do
        self.relicSet[rid] = true
    end
    self.pendingOffers = CloneList(step.pendingOffers or {})
end

---@return table|nil
function Game:Serialize()
    if self.isTutorial or self.state ~= STATE.PLAYING then return nil end
    return {
        diff = self.diff,
        phase = self.phase,
        round = self.round,
        roundScore = self.roundScore,
        roundTarget = self.roundTarget,
        totalScore = self.totalScore,
        bestHandScore = self.bestHandScore,
        handsScored = self.handsScored,
        handsLeft = self.handsLeft,
        rerollsLeft = self.rerollsLeft,
        rerollsUsed = self.rerollsUsed,
        dice = CloneList(self.dice),
        locked = CloneList(self.locked),
        relics = CloneList(self.relics),
        pendingOffers = CloneList(self.pendingOffers),
    }
end

---@param data table
---@return boolean
function Game:RestoreState(data)
    if type(data) ~= "table" then return false end
    if data.phase ~= "ROLLING" and data.phase ~= "RELIC_PICK" then return false end
    if type(data.dice) ~= "table" or type(data.locked) ~= "table" or type(data.relics) ~= "table" then return false end

    local diff = Game.ClampDiff(data.diff)
    local round = Util.ClampInt(data.round, 1, 1, Game.TOTAL_ROUNDS)

    local relics = {}
    local relicSet = {}
    for _, rid in ipairs(data.relics) do
        if type(rid) ~= "string" or not Relics.GetById(rid) or relicSet[rid] then return false end
        relics[#relics + 1] = rid
        relicSet[rid] = true
    end

    local expectedDice = Game.BASE_DICE + (relicSet.sixth_die and 1 or 0)
    if #data.dice ~= expectedDice then return false end

    local dice = {}
    local locked = {}
    for i = 1, expectedDice do
        local v = data.dice[i]
        if type(v) ~= "number" or v < 1 or v > 6 or floor(v) ~= v then return false end
        dice[i] = v
        locked[i] = data.locked[i] and true or false
    end

    local pendingOffers = {}
    if data.phase == "RELIC_PICK" then
        if type(data.pendingOffers) ~= "table" or #data.pendingOffers == 0 then return false end
        local seenOffer = {}
        for _, oid in ipairs(data.pendingOffers) do
            if type(oid) ~= "string" or not Relics.GetById(oid) or relicSet[oid] or seenOffer[oid] then return false end
            seenOffer[oid] = true
            pendingOffers[#pendingOffers + 1] = oid
        end
    end

    local maxHands = Game.BASE_HANDS + (relicSet.extra_hand and 1 or 0)
    local maxRerolls = Game.BASE_REROLLS + (relicSet.lucky_coin and 1 or 0)
    local handsLeft = Util.ClampInt(data.handsLeft, maxHands, 0, maxHands)
    if data.phase == "ROLLING" and handsLeft <= 0 then return false end

    self.diff = diff
    self.state = STATE.PLAYING
    self.phase = data.phase
    self.isTutorial = false
    self.tutorialStep = nil
    self.round = round
    self.roundTarget = Game.GetRoundTarget(round, diff)
    self.roundScore = Util.ClampInt(data.roundScore, 0, 0)
    self.totalScore = Util.ClampInt(data.totalScore, 0, 0)
    self.bestHandScore = Util.ClampInt(data.bestHandScore, 0, 0)
    self.handsScored = Util.ClampInt(data.handsScored, 0, 0)
    self.handsLeft = handsLeft
    self.rerollsLeft = Util.ClampInt(data.rerollsLeft, maxRerolls, 0, maxRerolls)
    self.rerollsUsed = Util.ClampInt(data.rerollsUsed, 0, 0, maxRerolls)
    self.dice = dice
    self.locked = locked
    self.relics = relics
    self.relicSet = relicSet
    self.pendingOffers = pendingOffers
    return true
end
