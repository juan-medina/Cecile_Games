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
local Game = BC.Game
local Tutorials = BC.Tutorials
local Board = BC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton
local Tex = Util.MediaPath("Bubblecraft")

local COLOR_LABELS = {
    [4] = "Easy",
    [5] = "Normal",
    [6] = "Hard",
}

local GAME_OVER_ORANGE = { 1.0, 0.45, 0.28 }

local TUTORIAL_OFFER_BODY = "Aim and launch elemental orbs to match 3+ of the same color, bank shots off the side walls, "
    .. "and drop hanging clusters!\n\nWould you like a quick interactive tutorial?"

---@class BubblecraftModule : GamesGameDef
---@field game BubblecraftGame
---@field board BubblecraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Bubblecraft = {
    id = "bubblecraft",
    name = "Bubblecraft",
    shortDesc = "Aim and launch elemental orbs to pop clusters of 3+ and trigger huge avalanches.",
    icon = Tex("icon"),
    tutorialOfferBody = TUTORIAL_OFFER_BODY,
    tutorialCompleteBody = "You've mastered all Bubblecraft mechanics!\n\nReady to play?",
    tutorialGuideText = "Aim with your mouse and left-click to fire at the glowing ring!",
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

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
    Sidebar.Header(side, "ORB COLORS", -12)

    local colorItems = {}
    for cCount = Game.MIN_COLORS, Game.MAX_COLORS do
        colorItems[#colorItems + 1] = { key = cCount, label = ("%d %s"):format(cCount, COLOR_LABELS[cCount]) }
    end
    self.colorRow = Sidebar.OptionRow(side, colorItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(cCount)
            self:ChangeColorCount(cCount)
        end,
    })

    local scoreStat = Sidebar.StatPair(side, "SCORE", {
        point = "TOPLEFT",
        x = 16,
        y = -66,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 26,
        labelColor = COLORS.labelTeal,
    })
    self.scoreValue = scoreStat.value

    self.newRecordBadge = MakeText(side, 10, COLORS.green)
    self.newRecordBadge:SetPoint("LEFT", self.scoreValue, "RIGHT", 8, 0)
    self.newRecordBadge:SetText("NEW RECORD!")
    self.newRecordBadge:Hide()

    self.bestStat = Sidebar.StatPair(side, "BEST", {
        point = "TOPLEFT",
        x = 16,
        y = -120,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = COLORS.gold,
        valueColor = COLORS.gold,
    })
    self.waveStat = Sidebar.StatPair(side, "WAVE", {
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

    local swapBtn = MakeButton(side, 96, 26, "Swap Orb", function()
        self:SwapOrb()
    end)
    swapBtn:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", 14, 14)

    local newRunBtn = MakeButton(side, 106, 26, "New Run", function()
        self.shell:StartGame(true)
    end, "primary")
    newRunBtn:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", -14, 14)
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
    return ("Wave %d · %d Colors (%s)"):format(wave, colors, COLOR_LABELS[colors])
end

---@return string
function Bubblecraft:GetPickerStats()
    local colors = self:GetActiveColors()
    return ("Best (%d Colors): %d"):format(colors, self:GetBestScore(colors))
end

function Bubblecraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local colors = self:GetActiveColors()

    self.colorRow:SetActive(colors)

    local score = g.score or 0
    if score > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = score end
    self.bestStat:SetLabel(("BEST (%d COLORS)"):format(colors))
    self.bestStat:SetValue(self:GetBestScore(colors))
    self.scoreValue:SetText(tostring(score))
    self.waveStat:SetValue(g.wave or 1)
    self.newRecordBadge:SetShown(score > 0 and score > (self.runStartBest or 0))

    local dropIn = g.shotsUntilDrop or 1
    self.ceilingDropText:SetText(("Ceiling drops in %d %s"):format(dropIn, dropIn == 1 and "shot" or "shots"))
    if dropIn <= 1 then
        self.ceilingDropText:SetTextColor(1.0, 0.36, 0.30)
    elseif dropIn == 2 then
        self.ceilingDropText:SetTextColor(1.0, 0.72, 0.24)
    else
        self.ceilingDropText:SetTextColor(0.88, 0.92, 0.98)
    end
    self.comboText:SetText(("Combo: x%d   Best: x%d   Pops: %d"):format(g.combo or 0, g.bestCombo or 0, g.popsTotal or 0))

    self.topList:SetTitle(("TOP SCORES · %d COLORS"):format(colors))
    self.topList:Refresh(self:GetTopScores(colors), function(i, entry)
        return ("#%d  %d"):format(i, entry.score or 0), ("Wave %d"):format(entry.wave or 1)
    end)
end

function Bubblecraft:ChangeColorCount(numColors)
    numColors = Game.ClampColors(numColors)
    self.db.numColors = numColors

    if not self.game or self.game.numColors ~= numColors or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnPopup(Game.BOARD_W * 0.5, 5.0, ("%d Colors (%s)"):format(numColors, COLOR_LABELS[numColors]), 22, COLORS.tealBright)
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
        title = isRecord and "New High Score!" or "Ceiling Reached!",
        titleColor = isRecord and COLORS.gold or GAME_OVER_ORANGE,
        detail = ("Colors: %d (%s)\nFinal Score: %d\nWave Reached: %d\nOrbs Popped: %d (Dropped: %d)\nBest Score: %d"):format(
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

ns.GameBase.Apply(Bubblecraft)
Registry:RegisterGame(Bubblecraft)
