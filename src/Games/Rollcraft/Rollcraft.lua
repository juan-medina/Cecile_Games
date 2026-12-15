-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Rollcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local RC = ns.Rollcraft
local L = RC.L
local Game = RC.Game
local Tutorials = RC.Tutorials
local Board = RC.Board

local MakeButton = UI.MakeButton

local ROUND_CLEAR_XP = {
    tavern = 15,
    heroic = 20,
    mythic = 25,
}

local WIN_BONUS_XP = {
    tavern = 75,
    heroic = 110,
    mythic = 160,
}

local LOSS_RED = { 1.00, 0.38, 0.32 }

---@class RollcraftModule : GamesGameDef
---@field game RollcraftGame
---@field board RollcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Rollcraft = {
    id = "rollcraft",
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
    return (a.round or 0) > (b.round or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        score = Util.ClampInt(entry.score, 0, 0),
        round = Util.ClampInt(entry.round, 1, 1, Game.TOTAL_ROUNDS),
    }
end

---@param gameDB table
function Rollcraft:InitDB(gameDB)
    gameDB.diff = Game.ClampDiff(gameDB.diff)
    gameDB.winsCount = Util.ClampInt(gameDB.winsCount, 0, 0)
    if type(gameDB.bestByDiff) ~= "table" then gameDB.bestByDiff = {} end
    if type(gameDB.recordsByDiff) ~= "table" then gameDB.recordsByDiff = {} end
    for _, d in ipairs(Game.DIFFS) do
        gameDB.bestByDiff[d] = Util.ClampInt(gameDB.bestByDiff[d], 0, 0)
        if type(gameDB.recordsByDiff[d]) ~= "table" then gameDB.recordsByDiff[d] = {} end
        local clean = {}
        for _, entry in ipairs(gameDB.recordsByDiff[d]) do
            local rec = SanitizeRecord(entry)
            if rec then clean[#clean + 1] = rec end
        end
        gameDB.recordsByDiff[d] = clean
    end
    self.db = gameDB
end

---@return string
function Rollcraft:GetActiveDiff()
    local d = (self.game and not self.game.isTutorial and self.game.diff) or self.db.diff or Game.DEFAULT_DIFF
    return Game.ClampDiff(d)
end

---@param diff string
---@return integer
function Rollcraft:GetBestScore(diff)
    return self.db.bestByDiff[Game.ClampDiff(diff)] or 0
end

---@param diff string
---@return table[]
function Rollcraft:GetTopRecords(diff)
    return self.db.recordsByDiff[Game.ClampDiff(diff)] or {}
end

---@param side any
function Rollcraft:CreateSidebar(side)
    self.diffHeader = Sidebar.Header(side, L.HDR_DIFF, -12)
    local diffItems = {}
    for _, d in ipairs(Game.DIFFS) do
        diffItems[#diffItems + 1] = { key = d, label = Game.DIFF_LABELS[d] }
    end
    self.diffRow = Sidebar.OptionRow(side, diffItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(d)
            self:ChangeDiff(d)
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
    self.roundStat = Sidebar.StatPair(side, L.STAT_ROUND, { point = "TOP", x = 0, y = -68, valOffsetY = -14, valueSize = 18 })
    self.bestHandStat = Sidebar.StatPair(side, L.STAT_BEST_HAND, { point = "TOPRIGHT", x = -14, y = -68, valOffsetY = -14, valueSize = 18 })

    self.guideBtn = MakeButton(side, 212, 24, L.BTN_HAND_GUIDE, nil, "default", 11)
    self.guideBtn:SetPoint("TOP", 0, -118)
    self.guideBtn:SetScript("OnEnter", function(btn)
        local lines = {}
        for _, h in ipairs(Game.HANDS) do
            lines[#lines + 1] = L.GUIDE_LINE_FMT:format(h.name, h.baseChips, h.baseMult)
        end
        lines[#lines + 1] = { L.GUIDE_TT_HINT, COLORS.muted[1], COLORS.muted[2], COLORS.muted[3] }
        UI.ShowTooltip(btn, "ANCHOR_LEFT", L.GUIDE_TT_TITLE, lines, COLORS.tealBright)
    end)
    self.guideBtn:SetScript("OnLeave", UI.HideTooltip)

    self.topList = Sidebar.TopList(side, {
        top = -156,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_RUNS,
    })

    self.newRunBtn = Sidebar.BottomButton(side, L.BTN_NEW_RUN, function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
end

function Rollcraft:RefreshLocale()
    if self.diffHeader then self.diffHeader:SetText(L.HDR_DIFF) end
    if self.diffRow then
        local diffItems = {}
        for _, d in ipairs(Game.DIFFS) do
            diffItems[#diffItems + 1] = { key = d, label = Game.DIFF_LABELS[d] }
        end
        self.diffRow:Rebuild(diffItems)
    end
    if self.scoreStat then self.scoreStat:SetLabel(L.STAT_SCORE) end
    if self.roundStat then self.roundStat:SetLabel(L.STAT_ROUND) end
    if self.bestHandStat then self.bestHandStat:SetLabel(L.STAT_BEST_HAND) end
    if self.guideBtn then self.guideBtn:SetText(L.BTN_HAND_GUIDE) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_RUNS) end
    if self.newRunBtn then self.newRunBtn:SetText(L.BTN_NEW_RUN) end
    if self.board then
        self.board:RefreshAll()
        self.board:UpdateTutorialBanner()
    end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

function Rollcraft:NewRun()
    self.game:NewGame(Game.ClampDiff(self.db.diff))
end

function Rollcraft:OnRestored()
    self.db.diff = self.game.diff
end

---@return string
function Rollcraft:GetHeaderStatus()
    local d = self:GetActiveDiff()
    local dLabel = Game.DIFF_LABELS[d] or d
    local g = self.game
    local round = (g and not g.isTutorial and g.round) or 1
    local score = (g and not g.isTutorial and g.totalScore) or 0
    return L.STATUS_FMT:format(dLabel, round, Game.TOTAL_ROUNDS, score)
end

---@return string
function Rollcraft:GetPickerStats()
    local d = self:GetActiveDiff()
    local best = self:GetBestScore(d)
    if best > 0 then return L.PICKER_BEST_FMT:format(Game.DIFF_LABELS[d] or d, best) end
    return L.WINS_FMT:format(self.db.winsCount or 0)
end

function Rollcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local diff = self:GetActiveDiff()

    self.diffRow:SetActive(diff)
    self.scoreStat:SetValue(g.totalScore or 0)
    self.roundStat:SetValue(("%d/%d"):format(g.round or 1, Game.TOTAL_ROUNDS))
    self.bestHandStat:SetValue(g.bestHandScore or 0)

    self.topList:SetTitle(L.TOP_DIFF_FMT:format(ns.Locale.Upper(Game.DIFF_LABELS[diff] or diff)))
    self.topList:SetRightHeader(L.WINS_FMT:format(self.db.winsCount or 0))
    self.topList:Refresh(self:GetTopRecords(diff), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.score or 0), L.TOP_ENTRY_RIGHT_FMT:format(entry.round or 1, Game.TOTAL_ROUNDS)
    end)
end

function Rollcraft:ChangeDiff(diff)
    diff = Game.ClampDiff(diff)
    self.db.diff = diff
    if not self.game or self.game.diff ~= diff or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(L.DIFF_POPUP_FMT:format(Game.DIFF_LABELS[diff] or diff), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

function Rollcraft:ResetProgress()
    if self.board then self.board:ClearAllAnimations() end
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Rollcraft:OnActionDone(res)
    if self.game.isTutorial then return end
    if res and res.roundCleared then
        local diff = Game.ClampDiff(self.game.diff)
        self.shell:AddPlayerXP(ROUND_CLEAR_XP[diff] or 15)
    end
    if not res or (not res.won and not res.lost) then self:SaveSession() end
    self.shell:RefreshChrome()
end

function Rollcraft:RecordRun(diff, score, round, won)
    local prevBest = self:GetBestScore(diff)
    local isBest = score > prevBest
    if won then self.db.winsCount = (self.db.winsCount or 0) + 1 end
    if isBest then self.db.bestByDiff[diff] = score end
    self.db.recordsByDiff[diff] = Util.InsertTopN(self.db.recordsByDiff[diff] or {}, { score = score, round = round }, ScoreDescCmp, 5)
    return isBest, self:GetBestScore(diff)
end

function Rollcraft:OnRunWon()
    self:ClearSession()
    local g = self.game
    local diff = Game.ClampDiff(g.diff)
    local score = floor(g.totalScore or 0)
    local bestHand = floor(g.bestHandScore or 0)

    local isBest, best = self:RecordRun(diff, score, Game.TOTAL_ROUNDS, true)
    local bonus = (WIN_BONUS_XP[diff] or 75) + (isBest and 25 or 0)
    self.shell:AddPlayerXP(bonus)

    local dLabel = Game.DIFF_LABELS[diff] or diff
    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_WIN_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_WIN_DETAIL_FMT:format(dLabel, Game.TOTAL_ROUNDS, score, bestHand, dLabel, best),
        showXP = true,
    })
end

function Rollcraft:OnRunLost()
    self:ClearSession()
    local g = self.game
    local diff = Game.ClampDiff(g.diff)
    local dLabel = Game.DIFF_LABELS[diff] or diff
    local score = floor(g.totalScore or 0)

    self:RecordRun(diff, score, g.round or 1, false)

    self.shell:ShowResult({
        title = L.RESULT_LOSS_TITLE,
        titleColor = LOSS_RED,
        detail = L.RESULT_LOSS_DETAIL_FMT:format(
            dLabel,
            g.round or 1,
            Game.TOTAL_ROUNDS,
            g.roundScore or 0,
            g.roundTarget or 150,
            score,
            g.bestHandScore or 0
        ),
        showXP = true,
        playAgainLabel = L.BTN_TRY_AGAIN,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Rollcraft.name = L.NAME
        Rollcraft.shortDesc = L.SHORT_DESC
        Rollcraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Rollcraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Rollcraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Rollcraft)
Registry:RegisterGame(Rollcraft)
