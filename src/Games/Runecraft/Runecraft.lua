-- Runecraft: Game module registered with the shared Games shell.
-- Implements Runecraft's sidebar, tutorial hook, scoreboards, and XP rewards via GameBase.

local _, ns = ...

local STATE = ns.STATE
local UI = ns.UI
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local RC = ns.Runecraft
local Game = RC.Game
local Tutorials = RC.Tutorials
local Board = RC.Board
local Tex = Util.MediaPath("Runecraft")

local COLOR_LABELS = {
    [4] = "Easy",
    [5] = "Normal",
    [6] = "Hard",
}

local COLOR_OPTIONS = {
    { key = 4, label = "4 Easy" },
    { key = 5, label = "5 Normal" },
    { key = 6, label = "6 Hard" },
}

local Runecraft = {
    id = "runecraft",
    name = "Runecraft",
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
    shortDesc = "Match 3+ elemental runes to forge Surge Runes, Nova Runes, and Prismatic Cores.",
    icon = Tex("icon"),
    tutorialCompleteIcon = Tex("prismatic"),
    tutorialOfferBody = "Match 3+ elemental runes to earn XP and high scores. Forge Surge Runes, Nova Runes, and Prismatic Cores for huge combos!\n\nWould you like a quick interactive tutorial?",
    tutorialCompleteBody = "You've mastered all Runecraft mechanics!\n\nReady to play?",
    tutorialGuideText = "Follow the pointing hand and slide the highlighted runes!",
}

function Runecraft:InitDB(gameDB)
    if gameDB.numColors == nil then
        local hasLegacySave = (gameDB.savedGame ~= nil)
        gameDB.numColors = hasLegacySave and 6 or Game.DEFAULT_COLORS
    end
    gameDB.numColors = Game.ClampColors(gameDB.numColors)

    gameDB.bestByColors = gameDB.bestByColors or {}
    gameDB.scoresByColors = gameDB.scoresByColors or {}
    for c = Game.MIN_COLORS, Game.MAX_COLORS do
        gameDB.bestByColors[c] = gameDB.bestByColors[c] or 0
        gameDB.scoresByColors[c] = gameDB.scoresByColors[c] or {}
    end

    self.db = gameDB
end

function Runecraft:GetActiveColors()
    local c = (self.game and not self.game.isTutorial and self.game.numColors) or (self.db and self.db.numColors) or Game.DEFAULT_COLORS
    return Game.ClampColors(c)
end

function Runecraft:GetBestScore(colors)
    local c = Game.ClampColors(colors)
    return (self.db and self.db.bestByColors and self.db.bestByColors[c]) or 0
end

function Runecraft:GetTopScores(colors)
    local c = Game.ClampColors(colors)
    return (self.db and self.db.scoresByColors and self.db.scoresByColors[c]) or {}
end

function Runecraft:CreateSidebar(gameSide)
    Sidebar.Header(gameSide, "RUNE COLORS", -14)
    self.colorRow = Sidebar.OptionRow(gameSide, COLOR_OPTIONS, -34, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(cCount)
            self:ChangeColorCount(cCount)
        end,
    })

    self.scoreStat = Sidebar.StatPair(gameSide, "SCORE", {
        point = "TOPLEFT",
        x = 16,
        y = -72,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 26,
        labelColor = UI.COLORS.labelTeal,
    })

    self.newRecordBadge = UI.MakeText(gameSide, 10, UI.COLORS.green)
    self.newRecordBadge:SetPoint("LEFT", self.scoreStat.value, "RIGHT", 8, 0)
    self.newRecordBadge:SetText("NEW RECORD!")
    self.newRecordBadge:Hide()

    self.bestStat = Sidebar.StatPair(gameSide, "BEST", {
        point = "TOPLEFT",
        x = 16,
        y = -128,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = UI.COLORS.gold,
        valueColor = UI.COLORS.gold,
    })

    self.movesStat = Sidebar.StatPair(gameSide, "MOVES", {
        point = "TOPRIGHT",
        x = -16,
        y = -128,
        valOffsetY = -16,
        labelSize = 11,
        valueSize = 18,
        labelColor = UI.COLORS.muted,
        valueColor = UI.COLORS.text,
    })

    self.topList = Sidebar.TopList(gameSide, {
        top = -178,
        bottom = 48,
        rowHeight = 20,
        rowPitch = 22,
        headerHeight = 26,
    })

    Sidebar.BottomButton(gameSide, "Hint", function()
        if self.board then self.board:ShowHintNow() end
    end, { align = "LEFT", width = 92 })

    Sidebar.BottomButton(gameSide, "New Run", function()
        if self.shell then self.shell:StartGame(true) end
    end, { align = "RIGHT", width = 110, variant = "primary" })
end

-- Game Contract ----------------------------------------------------------------------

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

function Runecraft:GetHeaderStatus()
    local colors = self:GetActiveColors()
    local diff = COLOR_LABELS[colors] or "Normal"
    return ("%d Colors (%s)"):format(colors, diff)
end

function Runecraft:GetPickerStats()
    local colors = self:GetActiveColors()
    return ("Best (%d Colors): %d"):format(colors, self:GetBestScore(colors))
end

function Runecraft:RefreshSidebar()
    if self.shell and self.shell.inTutorial then return end
    local g = self.game
    if not g or g.isTutorial or g.state == STATE.IDLE then return end

    local colors = self:GetActiveColors()
    self.colorRow:SetActive(colors)

    local score = g.score or 0
    if self.db and score > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = score end
    self.bestStat:SetLabel(("BEST (%d COLORS)"):format(colors))
    self.topList:SetTitle(("TOP SCORES · %d COLORS"):format(colors))
    self.scoreStat:SetValue(score)
    self.bestStat:SetValue(self:GetBestScore(colors))
    self.movesStat:SetValue(g.movesMade or 0)
    self.newRecordBadge:SetShown(score > 0 and score > (g.runStartBest or 0))

    self.topList:Refresh(self:GetTopScores(colors), function(i, entry)
        return ("#%d  %d"):format(i, entry.score or 0), ("%d moves"):format(entry.moves or 0)
    end)
end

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
            local diff = COLOR_LABELS[numColors] or "Normal"
            self.board:SpawnCenterPopup(("%d Colors (%s)"):format(numColors, diff), 24, UI.COLORS.tealBright)
        end
    end

    self:RefreshSidebar()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Runecraft:OnValidMovePlayed(deltaScore)
    local xp = 10 + math.floor(math.max(0, deltaScore or 0) / 25)
    if self.shell then self.shell:AddPlayerXP(xp) end
end

function Runecraft:RecordRunScore(colors, finalScore, movesMade)
    if not self.db then return end
    if finalScore > (self.db.bestByColors[colors] or 0) then self.db.bestByColors[colors] = finalScore end
    self.db.scoresByColors[colors] = Util.InsertTopN(self.db.scoresByColors[colors], { score = finalScore, moves = movesMade }, function(a, b)
        return (a.score or 0) > (b.score or 0)
    end, 5)
end

function Runecraft:OnGameOver(step)
    self:ClearSession()
    local colors = Game.ClampColors((step and step.numColors) or self:GetActiveColors())
    local diff = COLOR_LABELS[colors] or "Normal"
    local finalScore = (step and step.score) or (self.game and self.game.score) or 0
    local movesMade = (step and step.movesMade) or (self.game and self.game.movesMade) or 0
    local runStartBest = (self.game and self.game.runStartBest) or 0
    local isRecord = finalScore > 0 and finalScore > runStartBest

    self:RecordRunScore(colors, finalScore, movesMade)
    self:RefreshSidebar()

    if self.shell then
        self.shell:ShowResult({
            title = isRecord and "New High Score!" or "No Moves Left!",
            titleColor = isRecord and UI.COLORS.gold or UI.COLORS.orange,
            detail = ("Colors: %d (%s)\nFinal Score: %d\nMoves Made: %d\nBest Score: %d"):format(
                colors,
                diff,
                finalScore,
                movesMade,
                self:GetBestScore(colors)
            ),
            showXP = true,
        })
    end
end

ns.GameBase.Apply(Runecraft)
Registry:RegisterGame(Runecraft)
