-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Bubblecraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local max = math.max

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local BC = ns.Bubblecraft
local L = BC.L
local Game = BC.Game
local Tutorials = BC.Tutorials
local Board = BC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton
local Tex = Util.MediaPath("Bubblecraft")

local COLOR_LABELS = {
    [4] = L.DIFF_EASY,
    [5] = L.DIFF_NORMAL,
    [6] = L.DIFF_HARD,
}

local GAME_OVER_ORANGE = { 1.0, 0.45, 0.28 }

---@class BubblecraftModule : GamesGameDef
---@field game BubblecraftGame
---@field board BubblecraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Bubblecraft = {
    id = "bubblecraft",
    name = L.NAME,
    shortDesc = L.SHORT_DESC,
    icon = Tex("icon"),
    tutorialOfferBody = L.TUT_OFFER_BODY,
    tutorialCompleteBody = L.TUT_COMPLETE_BODY,
    tutorialGuideText = L.TUT_GUIDE_TEXT,
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

local function RefreshLocaleTables()
    COLOR_LABELS[4] = L.DIFF_EASY
    COLOR_LABELS[5] = L.DIFF_NORMAL
    COLOR_LABELS[6] = L.DIFF_HARD
end

local function BuildColorOptions()
    local colorItems = {}
    for cCount = Game.MIN_COLORS, Game.MAX_COLORS do
        colorItems[#colorItems + 1] = { key = cCount, label = L.COLOR_OPT_FMT:format(cCount, COLOR_LABELS[cCount]) }
    end
    return colorItems
end

local function ScoreDescCmp(a, b)
    return (a.score or 0) > (b.score or 0)
end

---@param gameDB table
function Bubblecraft:InitDB(gameDB)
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
function Bubblecraft:GetActiveColors()
    local c = (self.game and not self.game.isTutorial and self.game.numColors) or self.db.numColors or Game.DEFAULT_COLORS
    return Game.ClampColors(c)
end

---@param colors integer
---@return integer
function Bubblecraft:GetBestScore(colors)
    return self.db.bestByColors[Game.ClampColors(colors)] or 0
end

---@param colors integer
---@return table[]
function Bubblecraft:GetTopScores(colors)
    return self.db.scoresByColors[Game.ClampColors(colors)] or {}
end

---@param side any
function Bubblecraft:CreateSidebar(side)
    self.colorHeader = Sidebar.Header(side, L.HDR_ORB_COLORS, -12)

    local colorItems = BuildColorOptions()
    self.colorRow = Sidebar.OptionRow(side, colorItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(cCount)
            self:ChangeColorCount(cCount)
        end,
    })

    local scoreStat = Sidebar.StatPair(side, L.STAT_SCORE, {
        point = "TOPLEFT",
        x = 16,
        y = -66,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 26,
        labelColor = COLORS.labelTeal,
    })
    self.scoreStat = scoreStat
    self.scoreValue = scoreStat.value

    self.newRecordBadge = MakeText(side, 10, COLORS.green)
    self.newRecordBadge:SetPoint("LEFT", self.scoreValue, "RIGHT", 8, 0)
    self.newRecordBadge:SetText(L.NEW_RECORD)
    self.newRecordBadge:Hide()

    self.bestStat = Sidebar.StatPair(side, L.STAT_BEST, {
        point = "TOPLEFT",
        x = 16,
        y = -120,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = COLORS.gold,
        valueColor = COLORS.gold,
    })
    self.waveStat = Sidebar.StatPair(side, L.STAT_WAVE, {
        point = "TOPRIGHT",
        x = -16,
        y = -120,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = COLORS.headerTeal,
        valueColor = { 0.90, 0.96, 1.0 },
    })

    local statusBox = UI.MakePanel(side)
    statusBox:SetPoint("TOPLEFT", 14, -166)
    statusBox:SetPoint("TOPRIGHT", -14, -166)
    statusBox:SetHeight(42)

    self.ceilingDropText = MakeText(statusBox, 11, 0.88, 0.92, 0.98)
    self.ceilingDropText:SetPoint("TOPLEFT", 10, -7)

    self.comboText = MakeText(statusBox, 10, COLORS.gold)
    self.comboText:SetPoint("BOTTOMLEFT", 10, 7)

    self.topList = Sidebar.TopList(side, { top = -216, bottom = 48, sidePad = 14 })

    local swapBtn = MakeButton(side, 96, 26, L.BTN_SWAP_ORB, function()
        self:SwapOrb()
    end)
    swapBtn:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", 14, 14)
    self.swapBtn = swapBtn

    local newRunBtn = MakeButton(side, 106, 26, L.BTN_NEW_RUN, function()
        self.shell:StartGame(true)
    end, "primary")
    newRunBtn:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", -14, 14)
    self.newRunBtn = newRunBtn
end

function Bubblecraft:RefreshLocale()
    RefreshLocaleTables()
    if self.colorHeader then self.colorHeader:SetText(L.HDR_ORB_COLORS) end
    if self.colorRow then
        self.colorRow:Rebuild(BuildColorOptions())
        self.colorRow:SetActive(self:GetActiveColors())
    end
    if self.scoreStat then self.scoreStat:SetLabel(L.STAT_SCORE) end
    if self.newRecordBadge then self.newRecordBadge:SetText(L.NEW_RECORD) end
    if self.waveStat then self.waveStat:SetLabel(L.STAT_WAVE) end
    if self.topList then self.topList:SetEmptyText(ns.L.TOP_LIST_EMPTY) end
    if self.swapBtn then self.swapBtn:SetText(L.BTN_SWAP_ORB) end
    if self.newRunBtn then self.newRunBtn:SetText(L.BTN_NEW_RUN) end
    if self.board and self.board.RefreshLocale then self.board:RefreshLocale() end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

---@param stepIdx integer
---@return GamesTutorialStep|nil
function Bubblecraft:StartTutorialStep(stepIdx)
    local step = Tutorials.Get(stepIdx)
    if not step then return nil end
    self.game:LoadTutorialStep(step)
    self.board:BindGame(self.game)
    return {
        title = step.title,
        icon = Tex(step.icon or "icon"),
        prompt = step.prompt,
        guideText = self.tutorialGuideText,
    }
end

function Bubblecraft:NewRun()
    local colors = Game.ClampColors(self.db.numColors)
    local best = self:GetBestScore(colors)
    self.runStartBest = best
    self.game:StartRun(colors)
    self.game.runStartBest = best
end

function Bubblecraft:OnRestored()
    self.db.numColors = self.game.numColors
    if (self.game.runStartBest or 0) > 0 then
        self.runStartBest = self.game.runStartBest
    else
        self.runStartBest = self:GetBestScore(self.game.numColors)
        self.game.runStartBest = self.runStartBest
    end
end

---@return string
function Bubblecraft:GetHeaderStatus()
    local colors = self:GetActiveColors()
    local wave = (self.game and not self.game.isTutorial and self.game.wave) or 1
    return L.STATUS_FMT:format(wave, colors, COLOR_LABELS[colors])
end

---@return string
function Bubblecraft:GetPickerStats()
    local colors = self:GetActiveColors()
    return L.PICKER_BEST_FMT:format(colors, self:GetBestScore(colors))
end

function Bubblecraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local colors = self:GetActiveColors()

    self.colorRow:SetActive(colors)

    local score = g.score or 0
    if score > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = score end
    self.bestStat:SetLabel(L.BEST_COLORS_FMT:format(colors))
    self.bestStat:SetValue(self:GetBestScore(colors))
    self.scoreValue:SetText(tostring(score))
    self.waveStat:SetValue(g.wave or 1)
    self.newRecordBadge:SetShown(score > 0 and score > (self.runStartBest or 0))

    local dropIn = g.shotsUntilDrop or 1
    self.ceilingDropText:SetText((dropIn == 1 and L.CEILING_DROP_ONE_FMT or L.CEILING_DROP_MANY_FMT):format(dropIn))
    if dropIn <= 1 then
        self.ceilingDropText:SetTextColor(1.0, 0.36, 0.30)
    elseif dropIn == 2 then
        self.ceilingDropText:SetTextColor(1.0, 0.72, 0.24)
    else
        self.ceilingDropText:SetTextColor(0.88, 0.92, 0.98)
    end
    self.comboText:SetText(L.COMBO_LINE_FMT:format(g.combo or 0, g.bestCombo or 0, g.popsTotal or 0))

    self.topList:SetTitle(L.TOP_SCORES_FMT:format(colors))
    self.topList:Refresh(self:GetTopScores(colors), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.score or 0), L.TOP_ENTRY_RIGHT_FMT:format(entry.wave or 1)
    end)
end

function Bubblecraft:ChangeColorCount(numColors)
    numColors = Game.ClampColors(numColors)
    self.db.numColors = numColors

    if not self.game or self.game.numColors ~= numColors or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnPopup(Game.BOARD_W * 0.5, 5.0, L.COLORS_POPUP_FMT:format(numColors, COLOR_LABELS[numColors]), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

function Bubblecraft:SwapOrb()
    if not self.game or not self.board or self.board:Busy() then return end
    if self.game:SwapQueue() then
        self.shell:PlaySound("U_CHAT_SCROLL_BUTTON")
        self.board:SyncQueueVisuals()
        self.board:UpdateAimGuide()
        self:SaveSession()
    end
end

-- Board Owner Callbacks --------------------------------------------------------------

function Bubblecraft:OnShotResolved(res)
    if self.game.isTutorial then return end

    -- Pop XP: 6 base + scoreDelta/25; Wave clear bonus: 50 + 15*wave.
    if res and res.matched and #res.matched >= 3 then
        local xp = 6 + floor(max(0, res.scoreDelta or 0) / 25)
        if res.waveCleared then xp = xp + 50 + (res.clearedWave or 1) * 15 end
        self.shell:AddPlayerXP(xp)
    end

    if res and res.gameOver then
        self:ClearSession()
    else
        self:SaveSession()
    end
    self:RefreshSidebar()
end

function Bubblecraft:OnTutorialRetry()
    if self.game.isTutorial and self.game.tutorialStep then
        self.game:LoadTutorialStep(self.game.tutorialStep)
        self.board:BindGame(self.game)
    end
end

function Bubblecraft:RecordResult(colors, finalScore, wave)
    if finalScore > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = finalScore end
    Util.InsertTopN(self.db.scoresByColors[colors], { score = finalScore, wave = wave }, ScoreDescCmp, 5)
end

function Bubblecraft:OnGameOver()
    self:ClearSession()
    local g = self.game
    local colors = Game.ClampColors(g.numColors or self:GetActiveColors())
    local finalScore = g.score or 0
    local wave = g.wave or 1
    local isRecord = finalScore > 0 and finalScore > (self.runStartBest or 0)

    self:RecordResult(colors, finalScore, wave)

    self.shell:ShowResult({
        title = isRecord and L.RESULT_RECORD_TITLE or L.RESULT_OVER_TITLE,
        titleColor = isRecord and COLORS.gold or GAME_OVER_ORANGE,
        detail = L.RESULT_DETAIL_FMT:format(
            colors,
            COLOR_LABELS[colors],
            finalScore,
            wave,
            g.popsTotal or 0,
            g.dropsTotal or 0,
            self:GetBestScore(colors)
        ),
        showXP = true,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        RefreshLocaleTables()
        Bubblecraft.name = L.NAME
        Bubblecraft.shortDesc = L.SHORT_DESC
        Bubblecraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Bubblecraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Bubblecraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Bubblecraft)
Registry:RegisterGame(Bubblecraft)
