-- Forgecraft: Game module registered with the shared Games shell.
-- Implements sidebar controls, 3-step tutorial lifecycle, persistence, and XP rewards.

local _, ns = ...

local STATE = ns.STATE
local UI = ns.UI
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry
local Addon = ns.Addon

local FC = ns.Forgecraft
local Game = FC.Game
local Tutorials = FC.Tutorials
local Board = FC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

local MILESTONE_XP = {
    [7] = 15, -- Phantom Blade (128)
    [9] = 40, -- Arcanite Reaper (512)
    [11] = 150, -- Sulfuras (2048)
    [12] = 250, -- Thunderfury (4096)
}

local DPAD_BTNS = {
    { dir = "UP", label = "^", point = "TOP", y = 0 },
    { dir = "LEFT", label = "<", point = "BOTTOMLEFT", y = 2 },
    { dir = "DOWN", label = "v", point = "BOTTOM", y = 2 },
    { dir = "RIGHT", label = ">", point = "BOTTOMRIGHT", y = 2 },
}

local function ScoreDescCmp(a, b)
    return (a.score or 0) > (b.score or 0)
end

local Forgecraft = {
    id = "forgecraft",
    name = "Forgecraft",
    shortDesc = "Slide and merge Azeroth relics from Rough Stone up to Legendary Sulfuras (2048).",
    icon = Game.ICON_TEXTURE,
    tutorialOfferBody = "Slide relics across the forge to merge matching pairs up the WoW rarity ladder — all the way to Legendary Sulfuras (2048)!\n\nChoose 3x3, 4x4, or 5x5 grids. Would you like a quick interactive tutorial?",
    tutorialCompleteBody = "You've mastered Forgecraft!\n\nDrag across the forge (or use the sidebar arrows) to start forging.",
    tutorialGuideText = "Click and drag across the forge in the direction you want relics to slide!",
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}
ns.GameBase.Apply(Forgecraft)

function Forgecraft:InitDB(gameDB)
    gameDB.gridSize = Game.ClampSize(gameDB.gridSize)
    gameDB.bestBySize = gameDB.bestBySize or {}
    gameDB.scoresBySize = gameDB.scoresBySize or {}
    for _, s in ipairs(Game.SIZES) do
        gameDB.bestBySize[s] = gameDB.bestBySize[s] or 0
        gameDB.scoresBySize[s] = gameDB.scoresBySize[s] or {}
    end
    self.db = gameDB
end

function Forgecraft:GetActiveSize()
    local s = (self.game and not self.game.isTutorial and self.game.size) or self.db.gridSize or Game.DEFAULT_SIZE
    return Game.ClampSize(s)
end

function Forgecraft:GetBestScore(size)
    return self.db.bestBySize[Game.ClampSize(size)] or 0
end

function Forgecraft:GetTopScores(size)
    return self.db.scoresBySize[Game.ClampSize(size)] or {}
end

function Forgecraft:CreateSidebar(side)
    Sidebar.Header(side, "FORGE SIZE", -10)

    local sizeItems = {}
    for _, s in ipairs(Game.SIZES) do
        sizeItems[#sizeItems + 1] = { key = s, label = ("%dx%d"):format(s, s) }
    end
    self.sizeRow = Sidebar.OptionRow(side, sizeItems, -26, {
        btnW = 68,
        btnH = 22,
        gap = 6,
        onSelect = function(s)
            self:ChangeSize(s)
        end,
    })

    local scoreStat = Sidebar.StatPair(side, "SCORE", {
        point = "TOPLEFT",
        x = 14,
        y = -56,
        valOffsetY = -13,
        labelSize = 10,
        valueSize = 24,
        labelColor = UI.COLORS.labelTeal,
    })
    self.scoreValue = scoreStat.value

    self.newRecordBadge = MakeText(side, 10, UI.COLORS.green)
    self.newRecordBadge:SetPoint("LEFT", self.scoreValue, "RIGHT", 8, 0)
    self.newRecordBadge:SetText("NEW RECORD!")
    self.newRecordBadge:Hide()

    self.bestStat = Sidebar.StatPair(side, "BEST", {
        point = "TOPLEFT",
        x = 14,
        y = -100,
        valOffsetY = -13,
        labelSize = 10,
        valueSize = 17,
        labelColor = UI.COLORS.gold,
        valueColor = UI.COLORS.gold,
    })
    self.movesStat = Sidebar.StatPair(side, "MOVES", {
        point = "TOPRIGHT",
        x = -14,
        y = -100,
        valOffsetY = -13,
        labelSize = 10,
        valueSize = 17,
        valueColor = { 0.92, 0.96, 1.0 },
    })

    -- Highest Forged Relic Card
    local relicCard = UI.MakePanel(side)
    relicCard:SetPoint("TOPLEFT", 14, -138)
    relicCard:SetPoint("TOPRIGHT", -14, -138)
    relicCard:SetHeight(46)

    local iconFrame = CreateFrame("Frame", nil, relicCard)
    iconFrame:SetSize(32, 32)
    iconFrame:SetPoint("LEFT", 8, 0)
    self.relicIconRim = UI.AddRim(iconFrame, 0.62, 0.62, 0.62, 0.95, 0)
    self.relicIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    self.relicIcon:SetPoint("TOPLEFT", 1, -1)
    self.relicIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    self.relicIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local relicCaption = MakeText(relicCard, 9, UI.COLORS.muted)
    relicCaption:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 10, -2)
    relicCaption:SetText("HIGHEST FORGED")

    self.relicName = MakeText(relicCard, 12, 0.96, 0.98, 1.0)
    self.relicName:SetPoint("TOPLEFT", relicCaption, "BOTTOMLEFT", 0, -2)
    self.relicName:SetPoint("RIGHT", relicCard, "RIGHT", -8, 0)
    self.relicName:SetJustifyH("LEFT")
    self.relicName:SetWordWrap(false)

    -- Compact Directional Pad
    local dpad = CreateFrame("Frame", nil, side)
    dpad:SetPoint("TOP", side, "TOP", 0, -192)
    dpad:SetSize(134, 52)
    for _, cfg in ipairs(DPAD_BTNS) do
        local btn = MakeButton(dpad, 40, 22, cfg.label, function()
            self.board:TryMove(cfg.dir)
        end)
        btn:SetPoint(cfg.point, dpad, cfg.point, 0, cfg.y)
    end

    local dragHint = MakeText(side, 9, UI.COLORS.dim)
    dragHint:SetPoint("TOP", dpad, "BOTTOM", 0, -2)
    dragHint:SetText("Drag board or click arrows")

    self.topList = Sidebar.TopList(side, { top = -262, bottom = 44, sidePad = 14, rowHeight = 17, rowPitch = 18, headerHeight = 26 })
    Sidebar.BottomButton(side, "New Forge", function()
        self.shell:StartGame(true)
    end, { pad = 14, bottom = 10 })
end

-- Game Contract ----------------------------------------------------------------------

function Forgecraft:NewRun()
    local size = Game.ClampSize(self.db.gridSize)
    local best = self:GetBestScore(size)
    self.runStartBest = best
    self.game:NewGame(size)
    self.game.runStartBest = best
end

function Forgecraft:OnRestored()
    self.db.gridSize = self.game.size
    if (self.game.runStartBest or 0) > 0 then
        self.runStartBest = self.game.runStartBest
    else
        self.runStartBest = self:GetBestScore(self.game.size)
        self.game.runStartBest = self.runStartBest
    end
end

function Forgecraft:GetHeaderStatus()
    local s = self:GetActiveSize()
    local tier = (not self.game.isTutorial and self.game.highestTier) or 1
    local info = Game.GetTierInfo(tier)
    return ("%dx%d · %s (%d)"):format(s, s, info.name, info.value)
end

function Forgecraft:GetPickerStats()
    local s = self:GetActiveSize()
    return ("Best (%dx%d): %d"):format(s, s, self:GetBestScore(s))
end

function Forgecraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local size = self:GetActiveSize()
    local tier = g.highestTier or 1
    local info = Game.GetTierInfo(tier)

    self.sizeRow:SetActive(size)

    local score = g.score or 0
    if score > (self.db.bestBySize[size] or 0) then self.db.bestBySize[size] = score end
    self.bestStat:SetLabel(("BEST (%dx%d)"):format(size, size))
    self.bestStat:SetValue(self:GetBestScore(size))
    self.scoreValue:SetText(tostring(score))
    self.movesStat:SetValue(g.moves or 0)
    self.newRecordBadge:SetShown(score > 0 and score > (self.runStartBest or 0))

    self.relicIcon:SetTexture(Game.ResolveTierIcon(tier))
    UI.SetRimColor(self.relicIconRim, info.border, 0.95)
    self.relicName:SetText(("%s (%d)"):format(info.name, info.value))
    UI.SetTextColor(self.relicName, info.border)

    self.topList:SetTitle(("TOP SCORES · %dx%d"):format(size, size))
    self.topList:Refresh(self:GetTopScores(size), function(i, entry)
        return ("#%d  %d"):format(i, entry.score or 0), ("%d"):format(entry.bestVal or 2)
    end)
end

function Forgecraft:ChangeSize(size)
    size = Game.ClampSize(size)
    self.db.gridSize = size

    if not self.game or self.game.size ~= size or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(("%dx%d Forge"):format(size, size), 22, UI.COLORS.tealBright)
    end
    self:RefreshSidebar()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Forgecraft:OnMovePlayed(res)
    if self.game.isTutorial then return end

    -- XP per move scales with merge score delta (min 2), plus one-time relic tier milestones.
    if res and (res.scoreDelta or 0) > 0 then
        local xp = math.max(2, math.floor(res.scoreDelta / 16))
        for tier, bonus in pairs(MILESTONE_XP) do
            if (self.game.highestTier or 1) >= tier and not self.game.milestoneAwarded[tier] then
                self.game.milestoneAwarded[tier] = true
                xp = xp + bonus
            end
        end
        self.shell:AddPlayerXP(xp)
    end

    if not res or not res.gameOver then self:SaveSession() end
    self:RefreshSidebar()
end

function Forgecraft:OnTutorialRetry()
    if self.game.isTutorial and self.game.tutorialStep then
        self.game:LoadTutorialStep(self.game.tutorialStep)
        self.board:BindGame(self.game)
    end
end

function Forgecraft:RecordResult(size, finalScore, bestVal)
    if finalScore > (self.db.bestBySize[size] or 0) then self.db.bestBySize[size] = finalScore end
    Util.InsertTopN(self.db.scoresBySize[size], { score = finalScore, bestVal = bestVal }, ScoreDescCmp, 5)
end

function Forgecraft:OnGameOver()
    self:ClearSession()
    local g = self.game
    local size = Game.ClampSize(g.size)
    local finalScore = g.score or 0
    local moves = g.moves or 0
    local bestInfo = Game.GetTierInfo(g.highestTier or 1)
    local isRecord = finalScore > 0 and finalScore > (self.runStartBest or 0)

    self:RecordResult(size, finalScore, bestInfo.value)

    self.shell:ShowResult({
        title = isRecord and "New High Score!" or "Forge Full!",
        titleColor = isRecord and UI.COLORS.gold or { 1.0, 0.45, 0.28 },
        detail = ("Grid: %dx%d\nFinal Score: %d\nMoves: %d\nHighest Relic: %s (%d)\nBest Score: %d"):format(
            size,
            size,
            finalScore,
            moves,
            bestInfo.name,
            bestInfo.value,
            self:GetBestScore(size)
        ),
        showXP = true,
    })
end

Registry:RegisterGame(Forgecraft)
