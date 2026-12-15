-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Triadcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local TC = ns.Triadcraft
local Game = TC.Game
local Tutorials = TC.Tutorials
local Board = TC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton
local Tex = Util.MediaPath("Triadcraft")

local WIN_XP = {
    novice = 45,
    adept = 75,
    master = 120,
}

local EMPTY_STATS = { wins = 0, draws = 0, losses = 0, streak = 0, bestStreak = 0 }

local TUTORIAL_OFFER_BODY = "Outscore your opponent on a 3x3 board using Azeroth hero & creature cards! "
    .. "Features authentic FFXIV Plus, Same, Combo, Reverse, and Fallen Ace rules.\n\nWould you like a quick interactive tutorial?"

---@class TriadcraftModule : GamesGameDef
---@field game TriadcraftGame
---@field board TriadcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Triadcraft = {
    id = "triadcraft",
    name = "Triadcraft",
    shortDesc = "FFXIV-style Triple Triad with Azeroth cards, Plus/Same combos, Reverse, and Fallen Ace.",
    icon = Tex("icon"),
    tutorialOfferBody = TUTORIAL_OFFER_BODY,
    tutorialCompleteBody = "You've mastered FFXIV Triple Triad rules!\n\nChoose an opponent difficulty and match rule to begin.",
    tutorialGuideText = "Select a card from your hand, then click the glowing slot on the board!",
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

---@param gameDB table
function Triadcraft:InitDB(gameDB)
    gameDB.difficulty = Game.ClampDifficulty(gameDB.difficulty)
    gameDB.ruleKey = Game.ClampRule(gameDB.ruleKey)
    gameDB.fallenAce = gameDB.fallenAce and true or false
    if type(gameDB.statsByDiff) ~= "table" then gameDB.statsByDiff = {} end
    for _, d in ipairs(Game.DIFFICULTIES) do
        local st = type(gameDB.statsByDiff[d]) == "table" and gameDB.statsByDiff[d] or {}
        st.wins = Util.ClampInt(st.wins, 0, 0)
        st.draws = Util.ClampInt(st.draws, 0, 0)
        st.losses = Util.ClampInt(st.losses, 0, 0)
        st.streak = Util.ClampInt(st.streak, 0, 0)
        st.bestStreak = Util.ClampInt(st.bestStreak, 0, 0)
        gameDB.statsByDiff[d] = st
    end
    self.db = gameDB
end

---@return string
function Triadcraft:GetActiveDiff()
    local d = (self.game and not self.game.isTutorial and self.game.difficulty) or self.db.difficulty or Game.DEFAULT_DIFF
    return Game.ClampDifficulty(d)
end

---@return string
function Triadcraft:GetActiveRule()
    local r = (self.game and not self.game.isTutorial and self.game.ruleKey) or self.db.ruleKey or Game.DEFAULT_RULE
    return Game.ClampRule(r)
end

---@return boolean
function Triadcraft:GetActiveFallenAce()
    if self.game and not self.game.isTutorial then return self.game.fallenAce and true or false end
    return self.db.fallenAce and true or false
end

---@param diff string
---@return table
function Triadcraft:GetStats(diff)
    return self.db.statsByDiff[Game.ClampDifficulty(diff)] or EMPTY_STATS
end

---@param side any
function Triadcraft:CreateSidebar(side)
    Sidebar.Header(side, "OPPONENT", -10)
    local diffItems = {}
    for _, d in ipairs(Game.DIFFICULTIES) do
        diffItems[#diffItems + 1] = { key = d, label = Game.DIFF_LABELS[d] }
    end
    self.diffRow = Sidebar.OptionRow(side, diffItems, -26, {
        btnW = 68,
        btnH = 22,
        gap = 6,
        onSelect = function(d)
            self:ChangeOption("difficulty", Game.ClampDifficulty(d))
        end,
    })

    Sidebar.Header(side, "MATCH RULE", -56)
    self.ruleBtns = {}
    local rBtnW, rBtnGap = 104, 6
    local rStartX = -(rBtnW + rBtnGap * 0.5) + rBtnW * 0.5
    for idx, rKey in ipairs(Game.RULES) do
        local col = (idx - 1) % 2
        local row = floor((idx - 1) / 2)
        local b = MakeButton(side, rBtnW, 22, Game.RULE_LABELS[rKey], function()
            self:ChangeOption("ruleKey", Game.ClampRule(rKey))
        end, "default", 11)
        b:SetPoint("TOP", side, "TOP", rStartX + col * (rBtnW + rBtnGap), -72 - row * 26)
        self.ruleBtns[rKey] = b
    end

    local faBtn = MakeButton(side, 214, 22, "Fallen Ace: OFF", function()
        self:ChangeOption("fallenAce", not self.db.fallenAce)
    end, "default", 11)
    faBtn:SetPoint("TOP", side, "TOP", 0, -126)
    self.fallenAceBtn = faBtn

    local scoreCard = UI.MakePanel(side)
    scoreCard:SetPoint("TOPLEFT", 14, -156)
    scoreCard:SetPoint("TOPRIGHT", -14, -156)
    scoreCard:SetHeight(46)
    self.sidePlayerScore = MakeText(scoreCard, 18, COLORS.blue)
    self.sidePlayerScore:SetPoint("TOPLEFT", 12, -6)
    self.sideAiScore = MakeText(scoreCard, 18, COLORS.red)
    self.sideAiScore:SetPoint("TOPRIGHT", -12, -6)
    self.sideTurnText = MakeText(scoreCard, 10, 0.24, 0.94, 0.88)
    self.sideTurnText:SetPoint("BOTTOM", 0, 5)

    local ruleBox = UI.MakePanel(side, { 0.08, 0.09, 0.14, 0.90 }, { 0.20, 0.24, 0.32, 0.80 })
    ruleBox:SetPoint("TOPLEFT", 14, -210)
    ruleBox:SetPoint("TOPRIGHT", -14, -210)
    ruleBox:SetHeight(56)
    self.ruleInfoText = MakeText(ruleBox, 10, 0.82, 0.86, 0.94)
    self.ruleInfoText:SetPoint("TOPLEFT", 8, -7)
    self.ruleInfoText:SetPoint("BOTTOMRIGHT", -8, 7)
    self.ruleInfoText:SetJustifyH("LEFT")
    self.ruleInfoText:SetJustifyV("TOP")
    self.ruleInfoText:SetWordWrap(true)

    local recBox = UI.MakePanel(side)
    recBox:SetPoint("TOPLEFT", 14, -274)
    recBox:SetPoint("TOPRIGHT", -14, -274)
    recBox:SetPoint("BOTTOM", side, "BOTTOM", 0, 44)
    self.recTitle = MakeText(recBox, 11, COLORS.labelTeal)
    self.recTitle:SetPoint("TOPLEFT", 10, -8)
    self.recWDL = MakeText(recBox, 13, 0.96, 0.98, 1.0)
    self.recWDL:SetPoint("TOPLEFT", 10, -30)
    self.recStreak = MakeText(recBox, 11, COLORS.gold)
    self.recStreak:SetPoint("TOPLEFT", 10, -52)

    Sidebar.BottomButton(side, "New Match", function()
        self.shell:StartGame(true)
    end, { pad = 14, bottom = 10 })
end

-- Game Contract ----------------------------------------------------------------------

function Triadcraft:NewRun()
    self.game:StartMatch(Game.ClampDifficulty(self.db.difficulty), Game.ClampRule(self.db.ruleKey), self.db.fallenAce and true or false)
end

function Triadcraft:OnRestored()
    self.db.difficulty = self.game.difficulty
    self.db.ruleKey = self.game.ruleKey
    self.db.fallenAce = self.game.fallenAce
end

---@return string
function Triadcraft:GetHeaderStatus()
    local diffLabel = Game.DIFF_LABELS[self:GetActiveDiff()]
    local ruleLabel = Game.RULE_LABELS[self:GetActiveRule()]
    local fa = self:GetActiveFallenAce() and " + Fallen Ace" or ""
    return ("%s · %s%s"):format(diffLabel, ruleLabel, fa)
end

---@return string
function Triadcraft:GetPickerStats()
    local diff = self:GetActiveDiff()
    local st = self:GetStats(diff)
    return ("%s: %dW-%dD-%dL"):format(Game.DIFF_LABELS[diff], st.wins or 0, st.draws or 0, st.losses or 0)
end

function Triadcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local diff = self:GetActiveDiff()
    local ruleKey = self:GetActiveRule()
    local fallenAce = self:GetActiveFallenAce()

    self.diffRow:SetActive(diff)
    for rk, btn in pairs(self.ruleBtns) do
        btn:SetStyle(rk == ruleKey and "active" or "default")
    end
    self.fallenAceBtn:SetText(fallenAce and "Fallen Ace: ON" or "Fallen Ace: OFF")
    self.fallenAceBtn:SetStyle(fallenAce and "toggle_on" or "toggle_off")

    local pScore, aScore = g:GetScores()
    self.sidePlayerScore:SetText(("YOU  %d"):format(pScore))
    self.sideAiScore:SetText(("%d  AI"):format(aScore))
    if g.state ~= STATE.PLAYING then
        self.sideTurnText:SetText("Match Complete")
        UI.SetTextColor(self.sideTurnText, COLORS.gold)
    elseif g.turn == "PLAYER" then
        self.sideTurnText:SetText("Your Turn — Pick a card & slot")
        UI.SetTextColor(self.sideTurnText, { 0.24, 0.94, 0.88 })
    else
        self.sideTurnText:SetText("Opponent's Turn...")
        UI.SetTextColor(self.sideTurnText, { 1.0, 0.56, 0.36 })
    end

    local desc = Game.RULE_DESCS[ruleKey] or ""
    if fallenAce then desc = desc .. " Fallen Ace: 1 captures A!" end
    self.ruleInfoText:SetText(desc)

    local st = self:GetStats(diff)
    self.recTitle:SetText(("RECORD · %s"):format(Game.DIFF_LABELS[diff]:upper()))
    self.recWDL:SetText(("Wins: %d   Draws: %d   Losses: %d"):format(st.wins or 0, st.draws or 0, st.losses or 0))
    self.recStreak:SetText(("Win Streak: %d   Best: %d"):format(st.streak or 0, st.bestStreak or 0))
end

function Triadcraft:ChangeOption(dbKey, value)
    self.db[dbKey] = value
    self.shell:StartGame(true)
end

-- Board Owner Callbacks --------------------------------------------------------------

function Triadcraft:OnTurnResolved(res)
    if self.game.isTutorial then return end
    if not res or not res.finished then self:SaveSession() end
    self:RefreshSidebar()
end

function Triadcraft:OnTutorialRetry()
    if self.game.isTutorial and self.game.tutorialStep then
        self.game:LoadTutorialStep(self.game.tutorialStep)
        self.board:BindGame(self.game)
    end
end

function Triadcraft:UpdateStatsAndXP(diff, outcome, pScore)
    local st = self.db.statsByDiff[diff]
    if outcome == "WIN" then
        st.wins = (st.wins or 0) + 1
        st.streak = (st.streak or 0) + 1
        if st.streak > (st.bestStreak or 0) then st.bestStreak = st.streak end
        local streakBonus = 15 * min(max(0, st.streak - 1), 4)
        local sweepBonus = (pScore >= 8) and 20 or 0
        return (WIN_XP[diff] or 75) + streakBonus + sweepBonus, st
    elseif outcome == "DRAW" then
        st.draws = (st.draws or 0) + 1
        st.streak = 0
        return 20, st
    end
    st.losses = (st.losses or 0) + 1
    st.streak = 0
    return 10, st
end

function Triadcraft:OnMatchFinished(res)
    self:ClearSession()
    local g = self.game
    local diff = Game.ClampDifficulty(g.difficulty)
    local pScore, aScore = g:GetScores()
    local outcome = (res and res.outcome) or ((pScore > aScore and "WIN") or (pScore < aScore and "LOSS") or "DRAW")

    local xp, st = self:UpdateStatsAndXP(diff, outcome, pScore)
    self.shell:AddPlayerXP(xp)

    local title, titleCol, soundKit
    if outcome == "WIN" then
        title = (pScore >= 8) and "Dominant Victory!" or "Victory!"
        titleCol, soundKit = COLORS.green, "QUEST_COMPLETED"
    elseif outcome == "DRAW" then
        title, titleCol, soundKit = "Draw!", COLORS.gold, "IG_QUEST_LIST_COMPLETE"
    else
        title, titleCol, soundKit = "Defeat", COLORS.red, "IG_MAINMENU_CLOSE"
    end
    self.shell:PlaySound(soundKit)

    self.shell:ShowResult({
        title = title,
        titleColor = titleCol,
        playAgainLabel = "Play Again",
        detail = ("Mode: %s\nFinal Score: YOU %d — %d AI\nStreak: %d (Best: %d)"):format(
            self:GetHeaderStatus(),
            pScore,
            aScore,
            st and st.streak or 0,
            st and st.bestStreak or 0
        ),
        showXP = true,
    })
end

ns.GameBase.Apply(Triadcraft)
Registry:RegisterGame(Triadcraft)
