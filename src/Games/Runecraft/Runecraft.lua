-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Runecraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local max = math.max

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local RC = ns.Runecraft
local L = RC.L
local Game = RC.Game
local Tutorials = RC.Tutorials
local Board = RC.Board
local Tex = Util.MediaPath("Runecraft")

local COLOR_LABELS = {
    [4] = L.DIFF_EASY,
    [5] = L.DIFF_NORMAL,
    [6] = L.DIFF_HARD,
}

local COLOR_OPTIONS = {
    { key = 4, label = L.OPT_4_EASY },
    { key = 5, label = L.OPT_5_NORMAL },
    { key = 6, label = L.OPT_6_HARD },
}

---@class RunecraftModule : GamesGameDef
---@field game RunecraftGame
---@field board RunecraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Runecraft = {
    id = "runecraft",
    name = L.NAME,
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
    shortDesc = L.SHORT_DESC,
    icon = Tex("icon"),
    tutorialCompleteIcon = Tex("prismatic"),
    tutorialOfferBody = L.TUT_OFFER_BODY,
    tutorialCompleteBody = L.TUT_COMPLETE_BODY,
    tutorialGuideText = L.TUT_GUIDE_TEXT,
}

local function RefreshLocaleTables()
    COLOR_LABELS[4] = L.DIFF_EASY
    COLOR_LABELS[5] = L.DIFF_NORMAL
    COLOR_LABELS[6] = L.DIFF_HARD
    COLOR_OPTIONS[1].label = L.OPT_4_EASY
    COLOR_OPTIONS[2].label = L.OPT_5_NORMAL
    COLOR_OPTIONS[3].label = L.OPT_6_HARD
end

local function CompareScoreDesc(a, b)
    return (a.score or 0) > (b.score or 0)
end

---@param gameDB table
function Runecraft:InitDB(gameDB)
    if gameDB.numColors == nil then
        local hasLegacySave = (gameDB.savedGame ~= nil)
        gameDB.numColors = hasLegacySave and 6 or Game.DEFAULT_COLORS
    end
    gameDB.numColors = Game.ClampColors(gameDB.numColors)

    if type(gameDB.bestByColors) ~= "table" then gameDB.bestByColors = {} end
    if type(gameDB.scoresByColors) ~= "table" then gameDB.scoresByColors = {} end
    for c = Game.MIN_COLORS, Game.MAX_COLORS do
        gameDB.bestByColors[c] = Util.ClampInt(gameDB.bestByColors[c], 0, 0)
        if type(gameDB.scoresByColors[c]) ~= "table" then gameDB.scoresByColors[c] = {} end
    end

    self.db = gameDB
end

---@return integer
function Runecraft:GetActiveColors()
    local c = (self.game and not self.game.isTutorial and self.game.numColors) or (self.db and self.db.numColors) or Game.DEFAULT_COLORS
    return Game.ClampColors(c)
end

---@param colors integer
---@return integer
function Runecraft:GetBestScore(colors)
    local c = Game.ClampColors(colors)
    return (self.db and self.db.bestByColors and self.db.bestByColors[c]) or 0
end

---@param colors integer
---@return table[]
function Runecraft:GetTopScores(colors)
    local c = Game.ClampColors(colors)
    return (self.db and self.db.scoresByColors and self.db.scoresByColors[c]) or {}
end

---@param gameSide any
function Runecraft:CreateSidebar(gameSide)
    self.colorHeader = Sidebar.Header(gameSide, L.HDR_RUNE_COLORS, -14)
    self.colorRow = Sidebar.OptionRow(gameSide, COLOR_OPTIONS, -34, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(cCount)
            self:ChangeColorCount(cCount)
        end,
    })

    self.scoreStat = Sidebar.StatPair(gameSide, L.STAT_SCORE, {
        point = "TOPLEFT",
        x = 16,
        y = -72,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 26,
        labelColor = COLORS.labelTeal,
    })

    self.newRecordBadge = UI.MakeText(gameSide, 10, COLORS.green)
    self.newRecordBadge:SetPoint("LEFT", self.scoreStat.value, "RIGHT", 8, 0)
    self.newRecordBadge:SetText(L.NEW_RECORD)
    self.newRecordBadge:Hide()

    self.bestStat = Sidebar.StatPair(gameSide, L.STAT_BEST, {
        point = "TOPLEFT",
        x = 16,
        y = -128,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = COLORS.gold,
        valueColor = COLORS.gold,
    })

    self.movesStat = Sidebar.StatPair(gameSide, L.STAT_MOVES, {
        point = "TOPRIGHT",
        x = -16,
        y = -128,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = COLORS.muted,
        valueColor = COLORS.text,
    })

    self.topList = Sidebar.TopList(gameSide, {
        top = -178,
        bottom = 48,
        rowHeight = 20,
        rowPitch = 22,
        headerHeight = 26,
    })

    self.hintBtn = Sidebar.BottomButton(gameSide, L.BTN_HINT, function()
        if self.board then self.board:ShowHintNow() end
    end, { align = "LEFT", width = 92 })

    self.newRunBtn = Sidebar.BottomButton(gameSide, L.BTN_NEW_RUN, function()
        if self.shell then self.shell:StartGame(true) end
    end, { align = "RIGHT", width = 110, variant = "primary" })
end

function Runecraft:RefreshLocale()
    RefreshLocaleTables()
    if self.colorHeader then self.colorHeader:SetText(L.HDR_RUNE_COLORS) end
    if self.colorRow then
        self.colorRow:Rebuild(COLOR_OPTIONS)
        self.colorRow:SetActive(self:GetActiveColors())
    end
    if self.scoreStat then self.scoreStat:SetLabel(L.STAT_SCORE) end
    if self.newRecordBadge then self.newRecordBadge:SetText(L.NEW_RECORD) end
    if self.movesStat then self.movesStat:SetLabel(L.STAT_MOVES) end
    if self.topList then self.topList:SetEmptyText(ns.L.TOP_LIST_EMPTY) end
    if self.hintBtn then self.hintBtn:SetText(L.BTN_HINT) end
    if self.newRunBtn then self.newRunBtn:SetText(L.BTN_NEW_RUN) end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

---@param stepIdx integer
---@return GamesTutorialStep|nil
function Runecraft:StartTutorialStep(stepIdx)
    local tut = Tutorials.Get()
    local step = tut and tut.steps[stepIdx]
    if not step then return nil end

    self.game:LoadTutorialStep(tut, stepIdx)
    self.board:BindGame(self.game)
    return {
        title = step.title,
        icon = Tex(step.icon or tut.icon or "rune_1"),
        prompt = step.prompt,
        guideText = self.tutorialGuideText,
    }
end

function Runecraft:NewRun()
    local colors = Game.ClampColors(self.db and self.db.numColors)
    self.game:LoadBoard(colors, self:GetBestScore(colors))
end

function Runecraft:OnRestored()
    if self.db then self.db.numColors = self.game.numColors end
    if self.game.runStartBest == nil then self.game.runStartBest = self:GetBestScore(self.game.numColors) end
end

---@return string
function Runecraft:GetHeaderStatus()
    local colors = self:GetActiveColors()
    local diff = COLOR_LABELS[colors] or L.DIFF_NORMAL
    return L.STATUS_FMT:format(colors, diff)
end

---@return string
function Runecraft:GetPickerStats()
    local colors = self:GetActiveColors()
    return L.PICKER_BEST_FMT:format(colors, self:GetBestScore(colors))
end

function Runecraft:RefreshSidebar()
    if self.shell and self.shell.inTutorial then return end
    local g = self.game
    if not g or g.isTutorial or g.state == STATE.IDLE then return end

    local colors = self:GetActiveColors()
    self.colorRow:SetActive(colors)

    local score = g.score or 0
    if self.db and score > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = score end
    self.bestStat:SetLabel(L.BEST_COLORS_FMT:format(colors))
    self.topList:SetTitle(L.TOP_SCORES_FMT:format(colors))
    self.scoreStat:SetValue(score)
    self.bestStat:SetValue(self:GetBestScore(colors))
    self.movesStat:SetValue(g.movesMade or 0)
    self.newRecordBadge:SetShown(score > 0 and score > (g.runStartBest or 0))

    self.topList:Refresh(self:GetTopScores(colors), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.score or 0), L.TOP_ENTRY_RIGHT_FMT:format(entry.moves or 0)
    end)
end

---@param numColors integer
function Runecraft:ChangeColorCount(numColors)
    numColors = Game.ClampColors(numColors)
    if self.db then self.db.numColors = numColors end

    if self.game and self.game.isTutorial then
        if self.db and self.db.savedGame and self.db.savedGame.numColors ~= numColors then self:ClearSession() end
        self:RefreshSidebar()
        return
    end

    if not self.game or self.game.numColors ~= numColors or self.game.state ~= STATE.PLAYING then
        if self.shell then
            self.shell:StartGame(true)
        else
            self:StartGame(true)
        end
        if self.board then
            local diff = COLOR_LABELS[numColors] or L.DIFF_NORMAL
            self.board:SpawnCenterPopup(L.STATUS_FMT:format(numColors, diff), 24, COLORS.tealBright)
        end
    end

    self:RefreshSidebar()
end

-- Board Owner Callbacks --------------------------------------------------------------

---@param deltaScore? integer
function Runecraft:OnValidMovePlayed(deltaScore)
    local xp = 10 + floor(max(0, deltaScore or 0) / 25)
    if self.shell then self.shell:AddPlayerXP(xp) end
end

---@param colors integer
---@param finalScore integer
---@param movesMade integer
function Runecraft:RecordRunScore(colors, finalScore, movesMade)
    if not self.db then return end
    if finalScore > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = finalScore end
    self.db.scoresByColors[colors] = Util.InsertTopN(self.db.scoresByColors[colors], { score = finalScore, moves = movesMade }, CompareScoreDesc, 5)
end

---@param step? table
function Runecraft:OnGameOver(step)
    self:ClearSession()
    local colors = Game.ClampColors((step and step.numColors) or self:GetActiveColors())
    local diff = COLOR_LABELS[colors] or L.DIFF_NORMAL
    local finalScore = (step and step.score) or (self.game and self.game.score) or 0
    local movesMade = (step and step.movesMade) or (self.game and self.game.movesMade) or 0
    local runStartBest = (self.game and self.game.runStartBest) or 0
    local isRecord = finalScore > 0 and finalScore > runStartBest

    self:RecordRunScore(colors, finalScore, movesMade)
    self:RefreshSidebar()

    if self.shell then
        self.shell:ShowResult({
            title = isRecord and L.RESULT_RECORD_TITLE or L.RESULT_OVER_TITLE,
            titleColor = isRecord and COLORS.gold or COLORS.orange,
            detail = L.RESULT_DETAIL_FMT:format(colors, diff, finalScore, movesMade, self:GetBestScore(colors)),
            showXP = true,
        })
    end
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        RefreshLocaleTables()
        Runecraft.name = L.NAME
        Runecraft.shortDesc = L.SHORT_DESC
        Runecraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Runecraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Runecraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Runecraft)
Registry:RegisterGame(Runecraft)
