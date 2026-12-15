-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Peakcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local PC = ns.Peakcraft
local L = PC.L
local Game = PC.Game
local Tutorials = PC.Tutorials
local Board = PC.Board

local MakeButton = UI.MakeButton

local CLEAR_BONUS_XP = {
    relaxed = 45,
    classic = 75,
    master = 120,
}

local STREAK_MILESTONE_XP = {
    [5] = 5,
    [10] = 5,
    [15] = 5,
}

local LOSS_RED = { 1.00, 0.38, 0.32 }

---@class PeakcraftModule : GamesGameDef
---@field game PeakcraftGame
---@field board PeakcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Peakcraft = {
    id = "peakcraft",
    name = L.NAME,
    shortDesc = L.SHORT_DESC,
    icon = Game.ICON_TEXTURE,
    tutorialOfferBody = L.TUT_OFFER_BODY,
    tutorialCompleteBody = L.TUT_COMPLETE_BODY,
    tutorialGuideText = L.TUT_GUIDE_TEXT,
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

local function ScoreDescCmp(a, b)
    if (a.score or 0) ~= (b.score or 0) then return (a.score or 0) > (b.score or 0) end
    return (a.bestStreak or 0) > (b.bestStreak or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        score = Util.ClampInt(entry.score, 0, 0),
        bestStreak = Util.ClampInt(entry.bestStreak, 0, 0),
        moves = Util.ClampInt(entry.moves, 0, 0),
    }
end

---@param gameDB table
function Peakcraft:InitDB(gameDB)
    gameDB.mode = Game.ClampMode(gameDB.mode)
    gameDB.clearedCount = Util.ClampInt(gameDB.clearedCount, 0, 0)
    if type(gameDB.bestByMode) ~= "table" then gameDB.bestByMode = {} end
    if type(gameDB.recordsByMode) ~= "table" then gameDB.recordsByMode = {} end
    for _, m in ipairs(Game.MODES) do
        gameDB.bestByMode[m] = Util.ClampInt(gameDB.bestByMode[m], 0, 0)
        if type(gameDB.recordsByMode[m]) ~= "table" then gameDB.recordsByMode[m] = {} end
        local clean = {}
        for _, entry in ipairs(gameDB.recordsByMode[m]) do
            local rec = SanitizeRecord(entry)
            if rec then clean[#clean + 1] = rec end
        end
        gameDB.recordsByMode[m] = clean
    end
    self.db = gameDB
end

---@return string
function Peakcraft:GetActiveMode()
    local m = (self.game and not self.game.isTutorial and self.game.mode) or self.db.mode or Game.DEFAULT_MODE
    return Game.ClampMode(m)
end

---@param mode string
---@return integer
function Peakcraft:GetBestScore(mode)
    return self.db.bestByMode[Game.ClampMode(mode)] or 0
end

---@param mode string
---@return table[]
function Peakcraft:GetTopRecords(mode)
    return self.db.recordsByMode[Game.ClampMode(mode)] or {}
end

---@param side any
function Peakcraft:CreateSidebar(side)
    self.modeHeader = Sidebar.Header(side, L.HDR_MODE, -12)
    local modeItems = {}
    for _, m in ipairs(Game.MODES) do
        modeItems[#modeItems + 1] = { key = m, label = Game.MODE_LABELS[m] }
    end
    self.modeRow = Sidebar.OptionRow(side, modeItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(m)
            self:ChangeMode(m)
        end,
    })

    self.scoreStat = Sidebar.StatPair(side, L.STAT_SCORE, {
        point = "TOPLEFT",
        x = 14,
        y = -68,
        valOffsetY = -14,
        valueSize = 18,
        labelColor = COLORS.labelTeal,
        valueColor = COLORS.gold,
    })
    self.streakStat = Sidebar.StatPair(side, L.STAT_STREAK, { point = "TOP", x = 0, y = -68, valOffsetY = -14, valueSize = 18 })
    self.peaksStat = Sidebar.StatPair(side, L.STAT_PEAKS, { point = "TOPRIGHT", x = -14, y = -68, valOffsetY = -14, valueSize = 18 })

    self.undoBtn = MakeButton(side, 102, 24, L.BTN_UNDO_FMT:format(0), function()
        self:DoUndo()
    end, "default", 11)
    self.undoBtn:SetPoint("TOPLEFT", 14, -118)

    self.hintBtn = MakeButton(side, 102, 24, L.BTN_HINT, function()
        self:DoHint()
    end, "primary", 11)
    self.hintBtn:SetPoint("TOPRIGHT", -14, -118)

    self.topList = Sidebar.TopList(side, {
        top = -156,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_SCORES,
    })

    self.newDealBtn = Sidebar.BottomButton(side, L.BTN_NEW_DEAL, function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
end

function Peakcraft:RefreshLocale()
    if self.modeHeader then self.modeHeader:SetText(L.HDR_MODE) end
    if self.modeRow then
        local modeItems = {}
        for _, m in ipairs(Game.MODES) do
            modeItems[#modeItems + 1] = { key = m, label = Game.MODE_LABELS[m] }
        end
        self.modeRow:Rebuild(modeItems)
    end
    if self.scoreStat then self.scoreStat:SetLabel(L.STAT_SCORE) end
    if self.streakStat then self.streakStat:SetLabel(L.STAT_STREAK) end
    if self.peaksStat then self.peaksStat:SetLabel(L.STAT_PEAKS) end
    if self.hintBtn then self.hintBtn:SetText(L.BTN_HINT) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_SCORES) end
    if self.newDealBtn then self.newDealBtn:SetText(L.BTN_NEW_DEAL) end
    if self.board then
        self.board:RefreshAll()
        self.board:UpdateTutorialBanner()
    end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

function Peakcraft:NewRun()
    self.streakAwarded = {}
    self.game:NewGame(Game.ClampMode(self.db.mode))
end

function Peakcraft:OnRestored()
    self.db.mode = self.game.mode
    self.streakAwarded = {}
end

---@return string
function Peakcraft:GetHeaderStatus()
    local m = self:GetActiveMode()
    local mLabel = Game.MODE_LABELS[m] or m
    local g = self.game
    local peaks = (g and not g.isTutorial and g.peaksCleared) or 0
    local stock = (g and not g.isTutorial and g.stock and #g.stock) or 0
    return L.STATUS_FMT:format(mLabel, peaks, stock)
end

---@return string
function Peakcraft:GetPickerStats()
    local m = self:GetActiveMode()
    local best = self:GetBestScore(m)
    if best > 0 then return L.PICKER_BEST_FMT:format(Game.MODE_LABELS[m] or m, best) end
    return L.CLEARED_FMT:format(self.db.clearedCount or 0)
end

function Peakcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local mode = self:GetActiveMode()

    self.modeRow:SetActive(mode)
    self.scoreStat:SetValue(g.score or 0)
    self.streakStat:SetValue("x" .. tostring(g.streak or 0))
    self.peaksStat:SetValue(("%d/%d"):format(g.peaksCleared or 0, Game.TOTAL_PEAKS))

    if self.undoBtn then
        self.undoBtn:SetText(L.BTN_UNDO_FMT:format(g.undosLeft or 0))
        if g:CanUndo() then
            self.undoBtn:Enable()
            self.undoBtn:SetStyle("default")
        else
            self.undoBtn:Disable()
            self.undoBtn:SetStyle("toggle_off")
        end
    end

    self.topList:SetTitle(L.TOP_MODE_FMT:format(ns.Locale.Upper(Game.MODE_LABELS[mode] or mode)))
    self.topList:SetRightHeader(L.CLEARED_FMT:format(self.db.clearedCount or 0))
    self.topList:Refresh(self:GetTopRecords(mode), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.score or 0), L.TOP_ENTRY_RIGHT_FMT:format(entry.bestStreak or 0, entry.moves or 0)
    end)
end

function Peakcraft:ChangeMode(mode)
    mode = Game.ClampMode(mode)
    self.db.mode = mode
    if not self.game or self.game.mode ~= mode or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(L.MODE_POPUP_FMT:format(Game.MODE_LABELS[mode] or mode), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

function Peakcraft:DoUndo()
    local g = self.game
    if not g or g.isTutorial or not g:CanUndo() then return end
    local res = g:Undo()
    if res.ok then
        self.shell:PlaySound("U_CHAT_SCROLL_BUTTON")
        self.board:ShowHint(nil)
        self.board:RefreshAll()
        self:SaveSession()
        self.shell:RefreshChrome()
    end
end

function Peakcraft:DoHint()
    local g = self.game
    if not g or g.isTutorial or g.state ~= STATE.PLAYING then return end
    local hint = g:FindHint()
    if hint then
        self.shell:PlaySound("U_CHAT_SCROLL_BUTTON")
        self.board:ShowHint(hint)
    end
end

function Peakcraft:ResetProgress()
    self.streakAwarded = {}
    if self.board then self.board:ClearAllAnimations() end
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Peakcraft:AwardProgressXP(res)
    local xp = 0
    if res and res.peakCleared then xp = xp + 10 end
    local s = self.game.streak or 0
    self.streakAwarded = self.streakAwarded or {}
    for mark, bonus in pairs(STREAK_MILESTONE_XP) do
        if s >= mark and not self.streakAwarded[mark] then
            self.streakAwarded[mark] = true
            xp = xp + bonus
        end
    end
    if xp > 0 then self.shell:AddPlayerXP(xp) end
end

function Peakcraft:OnActionDone(res)
    if self.game.isTutorial then return end
    self:AwardProgressXP(res)
    if not res or (not res.won and not res.lost) then self:SaveSession() end
    self.shell:RefreshChrome()
end

function Peakcraft:RecordWin(mode, score, bestStreak, moves)
    local prevBest = self:GetBestScore(mode)
    local isBest = score > prevBest
    self.db.clearedCount = (self.db.clearedCount or 0) + 1
    if isBest then self.db.bestByMode[mode] = score end
    self.db.recordsByMode[mode] =
        Util.InsertTopN(self.db.recordsByMode[mode] or {}, { score = score, bestStreak = bestStreak, moves = moves }, ScoreDescCmp, 5)
    return isBest, self:GetBestScore(mode)
end

function Peakcraft:OnBoardCleared()
    self:ClearSession()
    local g = self.game
    local mode = Game.ClampMode(g.mode)
    local score = floor(g.score or 0)
    local bestStreak = g.bestStreak or 0
    local moves = g.moves or 0

    local isBest, best = self:RecordWin(mode, score, bestStreak, moves)
    local bonus = (CLEAR_BONUS_XP[mode] or 75) + (isBest and 25 or 0)
    self.shell:AddPlayerXP(bonus)

    local mLabel = Game.MODE_LABELS[mode] or mode
    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_WIN_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_WIN_DETAIL_FMT:format(mLabel, score, bestStreak, #g.stock, mLabel, best),
        showXP = true,
    })
end

function Peakcraft:OnOutOfMoves()
    self:ClearSession()
    local g = self.game
    local mode = Game.ClampMode(g.mode)
    local mLabel = Game.MODE_LABELS[mode] or mode

    self.shell:ShowResult({
        title = L.RESULT_LOSS_TITLE,
        titleColor = LOSS_RED,
        detail = L.RESULT_LOSS_DETAIL_FMT:format(mLabel, g.score or 0, g.peaksCleared or 0, g.cardsCleared or 0, g.bestStreak or 0),
        showXP = true,
        playAgainLabel = L.BTN_TRY_AGAIN,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Peakcraft.name = L.NAME
        Peakcraft.shortDesc = L.SHORT_DESC
        Peakcraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Peakcraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Peakcraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Peakcraft)
Registry:RegisterGame(Peakcraft)
