-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Matchcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local huge = math.huge

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local Locale = ns.Locale
local MC = ns.Matchcraft
local L = MC.L
local Creatures = MC.Creatures
local Game = MC.Game
local Tutorials = MC.Tutorials
local Board = MC.Board

local MakeText = UI.MakeText

local CLEAR_BONUS_XP = {
    ["3x4"] = 30,
    ["4x4"] = 65,
    ["4x5"] = 120,
}

---@class MatchcraftModule : GamesGameDef
---@field game MatchcraftGame
---@field board MatchcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Matchcraft = {
    id = "matchcraft",
    name = L.NAME,
    shortDesc = L.SHORT_DESC,
    icon = Board.CARD_BACK_ICON,
    tutorialOfferBody = L.TUT_OFFER_BODY,
    tutorialCompleteBody = L.TUT_COMPLETE_BODY,
    tutorialGuideText = L.TUT_GUIDE_TEXT,
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

local function RecordKey(presetKey, deckKey)
    return ("%s:%s"):format(presetKey or Game.DEFAULT_PRESET, deckKey or Game.DEFAULT_DECK)
end

local function RecordAscCmp(a, b)
    if (a.turns or 0) ~= (b.turns or 0) then return (a.turns or 0) < (b.turns or 0) end
    return (a.time or 0) < (b.time or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        turns = Util.ClampInt(entry.turns, 0, 0),
        time = Util.ClampInt(entry.time, 0, 0),
    }
end

local function BuildDeckItems()
    local items = {}
    for _, info in ipairs(Creatures.GetDecks()) do
        items[#items + 1] = { key = info.key, label = info.shortLabel or info.label }
    end
    return items
end

---@param gameDB table
function Matchcraft:InitDB(gameDB)
    Creatures.EnsureLoaded()
    gameDB.presetKey = Game.GetPreset(gameDB.presetKey).key
    gameDB.deckKey = Creatures.ClampDeck(gameDB.deckKey)
    gameDB.clearedCount = Util.ClampInt(gameDB.clearedCount, 0, 0)
    if type(gameDB.bestByMode) ~= "table" then gameDB.bestByMode = {} end
    for k, v in pairs(gameDB.bestByMode) do
        gameDB.bestByMode[k] = SanitizeRecord(v)
    end
    if type(gameDB.recordsByMode) ~= "table" then gameDB.recordsByMode = {} end
    for k, list in pairs(gameDB.recordsByMode) do
        if type(list) ~= "table" then gameDB.recordsByMode[k] = nil end
    end
    self.db = gameDB
end

---@return string
function Matchcraft:GetActivePresetKey()
    local k = (self.game and not self.game.isTutorial and self.game.presetKey) or self.db.presetKey
    return Game.GetPreset(k).key
end

---@return string
function Matchcraft:GetActiveDeckKey()
    local k = (self.game and not self.game.isTutorial and self.game.deckKey) or self.db.deckKey
    return Creatures.ClampDeck(k)
end

---@param presetKey string
---@param deckKey string
---@return { turns: integer, time: integer }|nil
function Matchcraft:GetBestRecord(presetKey, deckKey)
    return self.db.bestByMode[RecordKey(presetKey, deckKey)]
end

---@param presetKey string
---@param deckKey string
---@return table[]
function Matchcraft:GetTopRecords(presetKey, deckKey)
    return self.db.recordsByMode[RecordKey(presetKey, deckKey)] or {}
end

---@param side any
function Matchcraft:CreateSidebar(side)
    self.lastShownSecond = -1
    self.knownDeckCount = 0

    self.boardSizeHeader = Sidebar.Header(side, L.HDR_BOARD_SIZE, -12)
    local presetItems = {}
    for _, p in ipairs(Game.PRESETS) do
        presetItems[#presetItems + 1] = { key = p.key, label = p.label }
    end
    self.presetRow = Sidebar.OptionRow(side, presetItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(k)
            self:ChangeOption("presetKey", Game.GetPreset(k).key)
        end,
    })

    self.deckHeader = Sidebar.Header(side, L.HDR_CREATURE_DECK, -66)
    local deckItems = BuildDeckItems()
    self.knownDeckCount = #deckItems
    self.deckRow = Sidebar.OptionRow(side, deckItems, -84, {
        btnH = 24,
        gap = 6,
        totalW = 216,
        onSelect = function(k)
            self:ChangeOption("deckKey", Creatures.ClampDeck(k))
        end,
    })

    self.deckDesc = MakeText(side, 10, 0.72, 0.78, 0.88)
    self.deckDesc:SetPoint("TOPLEFT", 14, -114)
    self.deckDesc:SetPoint("TOPRIGHT", -14, -114)
    self.deckDesc:SetJustifyH("CENTER")
    self.deckDesc:SetWordWrap(true)

    self.pairsStat = Sidebar.StatPair(side, L.STAT_PAIRS, {
        point = "TOPLEFT",
        x = 14,
        y = -142,
        valOffsetY = -14,
        valueSize = 18,
        labelColor = COLORS.labelTeal,
        valueColor = COLORS.green,
    })
    self.turnsStat = Sidebar.StatPair(side, L.STAT_TURNS, { point = "TOP", x = 0, y = -142, valOffsetY = -14, valueSize = 18 })
    self.timeStat = Sidebar.StatPair(side, L.STAT_TIME, { point = "TOPRIGHT", x = -14, y = -142, valOffsetY = -14, valueSize = 18 })

    self.streakText = MakeText(side, 11, COLORS.gold)
    self.streakText:SetPoint("TOP", 0, -184)

    self.topList = Sidebar.TopList(side, {
        top = -206,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_CLEARS,
    })

    self.newDealBtn = Sidebar.BottomButton(side, L.BTN_NEW_DEAL, function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
end

function Matchcraft:RefreshLocale()
    if self.boardSizeHeader then self.boardSizeHeader:SetText(L.HDR_BOARD_SIZE) end
    if self.deckHeader then self.deckHeader:SetText(L.HDR_CREATURE_DECK) end
    if self.deckRow then
        local deckItems = BuildDeckItems()
        self.knownDeckCount = #deckItems
        self.deckRow:Rebuild(deckItems)
        self.deckRow:SetActive(self:GetActiveDeckKey())
    end
    if self.pairsStat then self.pairsStat:SetLabel(L.STAT_PAIRS) end
    if self.turnsStat then self.turnsStat:SetLabel(L.STAT_TURNS) end
    if self.timeStat then self.timeStat:SetLabel(L.STAT_TIME) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_CLEARS) end
    if self.newDealBtn then self.newDealBtn:SetText(L.BTN_NEW_DEAL) end
    if self.game and self.game.cards then
        for idx, card in ipairs(self.game.cards) do
            if card.creature and card.creature.displayID then
                local locName = Creatures.GetLocalizedName(card.creature.displayID)
                if locName then
                    card.creature.name = locName
                    if card.state ~= "DOWN" and self.board and self.board.SyncSlot then self.board:SyncSlot(idx, false) end
                end
            end
        end
    end
    self:RefreshSidebar()
end

function Matchcraft:ChangeOption(dbField, value)
    self.db[dbField] = value
    if not self.game or self.game[dbField] ~= value or self.game.state ~= STATE.PLAYING then self.shell:StartGame(true) end
end

-- Game Contract ----------------------------------------------------------------------

function Matchcraft:NewRun()
    self.lastShownSecond = -1
    self.game:NewGame(Game.GetPreset(self.db.presetKey).key, Creatures.ClampDeck(self.db.deckKey))
end

function Matchcraft:OnRestored()
    self.db.presetKey = self.game.presetKey
    self.db.deckKey = self.game.deckKey
    self.lastShownSecond = floor(self.game.elapsed or 0)
end

---@param stepIdx integer
---@return GamesTutorialStep|nil
function Matchcraft:StartTutorialStep(stepIdx)
    Creatures.EnsureLoaded()
    return ns.GameBase.StartTutorialStep(self, stepIdx)
end

---@param forceNew? boolean
function Matchcraft:StartGame(forceNew)
    Creatures.EnsureLoaded()
    ns.GameBase.StartGame(self, forceNew)
end

---@return string
function Matchcraft:GetHeaderStatus()
    local p = self:GetActivePresetKey()
    local info = Creatures.GetDeckInfo(self:GetActiveDeckKey())
    return L.STATUS_FMT:format(p, (info and info.label) or L.DECK_CLASSIC_LABEL)
end

---@return string
function Matchcraft:GetPickerStats()
    local p = self:GetActivePresetKey()
    local d = self:GetActiveDeckKey()
    local info = Creatures.GetDeckInfo(d)
    local best = self:GetBestRecord(p, d)
    if best then
        return L.PICKER_BEST_FMT:format(p, (info and info.shortLabel) or L.DECK_CLASSIC_SHORT, best.turns or 0, Util.FormatTime(best.time or 0))
    end
    return L.CLEARED_FMT:format(self.db.clearedCount or 0)
end

function Matchcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game

    -- Rebuild deck buttons if Bosses loaded after initial Mount (e.g. Encounter Journal was open earlier).
    local deckItems = BuildDeckItems()
    if #deckItems ~= self.knownDeckCount then
        self.knownDeckCount = #deckItems
        self.deckRow:Rebuild(deckItems)
    end

    local presetKey = self:GetActivePresetKey()
    local deckKey = self:GetActiveDeckKey()
    local deckInfo = Creatures.GetDeckInfo(deckKey)

    self.presetRow:SetActive(presetKey)
    self.deckRow:SetActive(deckKey)
    self.deckDesc:SetText((deckInfo and deckInfo.desc) or "")

    self.pairsStat:SetValue(("%d/%d"):format(g.matches or 0, g.totalPairs or 0))
    self.turnsStat:SetValue(g.turns or 0)
    local sec = floor(g.elapsed or 0)
    self.lastShownSecond = sec
    self.timeStat:SetValue(Util.FormatTime(sec))
    self.streakText:SetText(L.STREAK_FMT:format(g.streak or 0, g.bestStreak or 0))

    local short = (deckInfo and deckInfo.shortLabel) or L.DECK_CLASSIC_SHORT
    self.topList:SetTitle(L.BEST_MODE_FMT:format(presetKey, Locale.Upper(short)))
    self.topList:SetRightHeader(L.CLEARED_FMT:format(self.db.clearedCount or 0))
    self.topList:Refresh(self:GetTopRecords(presetKey, deckKey), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.turns or 0), Util.FormatTime(entry.time or 0)
    end)
end

---@param dt number
function Matchcraft:OnUpdate(dt)
    self.board:OnUpdate(dt)
    local g = self.game
    if self:IsPlaying() and g.hasStartedMove and self.shell.frame:IsShown() and not self.shell:IsOverlayShown() then
        g:Tick(dt)
        local sec = floor(g.elapsed)
        if sec ~= self.lastShownSecond then
            self.lastShownSecond = sec
            self.timeStat:SetValue(Util.FormatTime(sec))
        end
    end
end

function Matchcraft:ResetProgress()
    self.lastShownSecond = -1
    self.board:ClearAllAnimations()
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Matchcraft:OnMatchFound(res)
    if self.game.isTutorial then return end
    local streakBonus = (res and res.streak and res.streak >= 2) and 3 or 0
    self.shell:AddPlayerXP(10 + streakBonus)
    self:SaveSession()
    self:RefreshSidebar()
end

function Matchcraft:OnTurnFinished()
    if self.game.isTutorial then return end
    self:SaveSession()
    self:RefreshSidebar()
end

function Matchcraft:RecordClear(presetKey, deckKey, turns, elapsed)
    local modeKey = RecordKey(presetKey, deckKey)
    local prevBest = self:GetBestRecord(presetKey, deckKey)
    -- Fewer turns wins; ties break on faster clear time.
    local isBest = (not prevBest) or (turns < (prevBest.turns or huge)) or (turns == prevBest.turns and elapsed < (prevBest.time or huge))

    self.db.clearedCount = (self.db.clearedCount or 0) + 1
    if isBest then self.db.bestByMode[modeKey] = { turns = turns, time = elapsed } end
    self.db.recordsByMode[modeKey] = Util.InsertTopN(self.db.recordsByMode[modeKey] or {}, { turns = turns, time = elapsed }, RecordAscCmp, 5)
    return isBest, self:GetBestRecord(presetKey, deckKey)
end

function Matchcraft:OnBoardCleared()
    self:ClearSession()
    local g = self.game
    local presetKey = Game.GetPreset(g.presetKey).key
    local deckKey = Creatures.ClampDeck(g.deckKey)
    local deckInfo = Creatures.GetDeckInfo(deckKey)
    local turns = g.turns or 0
    local elapsed = floor(g.elapsed or 0)
    local bestStreak = g.bestStreak or 0

    local isBest, best = self:RecordClear(presetKey, deckKey, turns, elapsed)
    local clearBonus = (CLEAR_BONUS_XP[presetKey] or 40) + (isBest and 25 or 0)
    self.shell:AddPlayerXP(clearBonus)

    local bestLine = best and L.RESULT_BEST_LINE_FMT:format(best.turns or 0, Util.FormatTime(best.time or 0)) or "-"

    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_CLEAR_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_DETAIL_FMT:format(
            presetKey,
            (deckInfo and deckInfo.label) or L.DECK_CLASSIC_LABEL,
            turns,
            Util.FormatTime(elapsed),
            bestStreak,
            bestLine
        ),
        showXP = true,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Matchcraft.name = L.NAME
        Matchcraft.shortDesc = L.SHORT_DESC
        Matchcraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Matchcraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Matchcraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Matchcraft)
Registry:RegisterGame(Matchcraft)
