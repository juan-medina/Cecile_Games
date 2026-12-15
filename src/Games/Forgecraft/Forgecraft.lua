-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Forgecraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local max = math.max

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local FC = ns.Forgecraft
local L = FC.L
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

local GAME_OVER_ORANGE = { 1.0, 0.45, 0.28 }

---@class ForgecraftModule : GamesGameDef
---@field game ForgecraftGame
---@field board ForgecraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Forgecraft = {
    id = "forgecraft",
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
    return (a.score or 0) > (b.score or 0)
end

---@param gameDB table
function Forgecraft:InitDB(gameDB)
    gameDB.gridSize = Game.ClampSize(gameDB.gridSize)
    if type(gameDB.bestBySize) ~= "table" then gameDB.bestBySize = {} end
    if type(gameDB.scoresBySize) ~= "table" then gameDB.scoresBySize = {} end
    for _, s in ipairs(Game.SIZES) do
        gameDB.bestBySize[s] = Util.ClampInt(gameDB.bestBySize[s], 0, 0)
        if type(gameDB.scoresBySize[s]) ~= "table" then gameDB.scoresBySize[s] = {} end
    end
    self.db = gameDB
end

---@return integer
function Forgecraft:GetActiveSize()
    local s = (self.game and not self.game.isTutorial and self.game.size) or self.db.gridSize or Game.DEFAULT_SIZE
    return Game.ClampSize(s)
end

---@param size integer
---@return integer
function Forgecraft:GetBestScore(size)
    return self.db.bestBySize[Game.ClampSize(size)] or 0
end

---@param size integer
---@return table[]
function Forgecraft:GetTopScores(size)
    return self.db.scoresBySize[Game.ClampSize(size)] or {}
end

---@param side any
function Forgecraft:CreateSidebar(side)
    self.sizeHeader = Sidebar.Header(side, L.HDR_FORGE_SIZE, -10)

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

    local scoreStat = Sidebar.StatPair(side, L.STAT_SCORE, {
        point = "TOPLEFT",
        x = 14,
        y = -56,
        valOffsetY = -13,
        labelSize = 10,
        valueSize = 24,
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
        x = 14,
        y = -100,
        valOffsetY = -13,
        labelSize = 10,
        valueSize = 17,
        labelColor = COLORS.gold,
        valueColor = COLORS.gold,
    })
    self.movesStat = Sidebar.StatPair(side, L.STAT_MOVES, {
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

    local relicCaption = MakeText(relicCard, 9, COLORS.muted)
    relicCaption:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 10, -2)
    relicCaption:SetText(L.HDR_HIGHEST_FORGED)
    self.relicCaption = relicCaption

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

    local dragHint = MakeText(side, 9, COLORS.dim)
    dragHint:SetPoint("TOP", dpad, "BOTTOM", 0, -2)
    dragHint:SetText(L.DRAG_HINT)
    self.dragHint = dragHint

    self.topList = Sidebar.TopList(side, { top = -262, bottom = 44, sidePad = 14, rowHeight = 17, rowPitch = 18, headerHeight = 26 })
    self.newForgeBtn = Sidebar.BottomButton(side, L.BTN_NEW_FORGE, function()
        self.shell:StartGame(true)
    end, { pad = 14, bottom = 10 })
end

function Forgecraft:RefreshLocale()
    if self.sizeHeader then self.sizeHeader:SetText(L.HDR_FORGE_SIZE) end
    if self.scoreStat then self.scoreStat:SetLabel(L.STAT_SCORE) end
    if self.newRecordBadge then self.newRecordBadge:SetText(L.NEW_RECORD) end
    if self.movesStat then self.movesStat:SetLabel(L.STAT_MOVES) end
    if self.relicCaption then self.relicCaption:SetText(L.HDR_HIGHEST_FORGED) end
    if self.dragHint then self.dragHint:SetText(L.DRAG_HINT) end
    if self.topList then self.topList:SetEmptyText(ns.L.TOP_LIST_EMPTY) end
    if self.newForgeBtn then self.newForgeBtn:SetText(L.BTN_NEW_FORGE) end
    self:RefreshSidebar()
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

---@return string
function Forgecraft:GetHeaderStatus()
    local s = self:GetActiveSize()
    local tier = (not self.game.isTutorial and self.game.highestTier) or 1
    local info = Game.GetTierInfo(tier)
    return ("%dx%d · %s (%d)"):format(s, s, info.name, info.value)
end

---@return string
function Forgecraft:GetPickerStats()
    local s = self:GetActiveSize()
    return L.PICKER_BEST_FMT:format(s, s, self:GetBestScore(s))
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
    self.bestStat:SetLabel(L.BEST_SIZE_FMT:format(size, size))
    self.bestStat:SetValue(self:GetBestScore(size))
    self.scoreValue:SetText(tostring(score))
    self.movesStat:SetValue(g.moves or 0)
    self.newRecordBadge:SetShown(score > 0 and score > (self.runStartBest or 0))

    self.relicIcon:SetTexture(UI.GetItemIconSafe(info.itemID, info.fallback))
    UI.SetRimColor(self.relicIconRim, info.border, 0.95)
    self.relicName:SetText(("%s (%d)"):format(info.name, info.value))
    UI.SetTextColor(self.relicName, info.border)

    self.topList:SetTitle(L.TOP_SCORES_FMT:format(size, size))
    self.topList:Refresh(self:GetTopScores(size), function(i, entry)
        return ("#%d  %d"):format(i, entry.score or 0), ("%d"):format(entry.bestVal or 2)
    end)
end

function Forgecraft:ChangeSize(size)
    size = Game.ClampSize(size)
    self.db.gridSize = size

    if not self.game or self.game.size ~= size or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(L.SIZE_POPUP_FMT:format(size, size), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Forgecraft:OnMovePlayed(res)
    if self.game.isTutorial then return end

    -- XP per move scales with merge score delta (min 2), plus one-time relic tier milestones.
    if res and (res.scoreDelta or 0) > 0 then
        local xp = max(2, floor(res.scoreDelta / 16))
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
        title = isRecord and L.RESULT_RECORD_TITLE or L.RESULT_OVER_TITLE,
        titleColor = isRecord and COLORS.gold or GAME_OVER_ORANGE,
        detail = L.RESULT_DETAIL_FMT:format(size, size, finalScore, moves, bestInfo.name, bestInfo.value, self:GetBestScore(size)),
        showXP = true,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Forgecraft.name = L.NAME
        Forgecraft.shortDesc = L.SHORT_DESC
        Forgecraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Forgecraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Forgecraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Forgecraft)
Registry:RegisterGame(Forgecraft)
