-- Matchcraft: Game module registered with the shared Games shell.
-- Implements sidebar controls, 2-step tutorial lifecycle, persistence, best clear records, and XP rewards.

local _, ns = ...

local STATE = ns.STATE
local UI = ns.UI
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local MC = ns.Matchcraft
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

local function RecordKey(presetKey, deckKey)
    return ("%s:%s"):format(presetKey or Game.DEFAULT_PRESET, deckKey or Game.DEFAULT_DECK)
end

local function RecordAscCmp(a, b)
    if (a.turns or 0) ~= (b.turns or 0) then return (a.turns or 0) < (b.turns or 0) end
    return (a.time or 0) < (b.time or 0)
end

local Matchcraft = {
    id = "matchcraft",
    name = "Matchcraft",
    shortDesc = "Flip cards to match 3D Azeroth NPCs, creatures, mounts, and bosses.",
    icon = Board.CARD_BACK_ICON,
    tutorialOfferBody = "Flip cards to reveal 3D Azeroth creatures and match every pair!\n\nChoose 3x4, 4x4, or 4x5 boards. Would you like a quick interactive tutorial?",
    tutorialCompleteBody = "You've mastered Matchcraft!\n\nPick a board size and creature deck to begin.",
    tutorialGuideText = "Click two cards to reveal 3D Azeroth creatures and match every pair!",
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}
ns.GameBase.Apply(Matchcraft)

function Matchcraft:InitDB(gameDB)
    Creatures.EnsureLoaded()
    gameDB.presetKey = Game.GetPreset(gameDB.presetKey).key
    gameDB.deckKey = Creatures.ClampDeck(gameDB.deckKey)
    gameDB.clearedCount = Util.ClampInt(gameDB.clearedCount, 0, 0)
    gameDB.bestByMode = gameDB.bestByMode or {}
    gameDB.recordsByMode = gameDB.recordsByMode or {}
    self.db = gameDB
end

function Matchcraft:GetActivePresetKey()
    local k = (self.game and not self.game.isTutorial and self.game.presetKey) or self.db.presetKey
    return Game.GetPreset(k).key
end

function Matchcraft:GetActiveDeckKey()
    local k = (self.game and not self.game.isTutorial and self.game.deckKey) or self.db.deckKey
    return Creatures.ClampDeck(k)
end

function Matchcraft:GetBestRecord(presetKey, deckKey)
    return self.db.bestByMode[RecordKey(presetKey, deckKey)]
end

function Matchcraft:GetTopRecords(presetKey, deckKey)
    return self.db.recordsByMode[RecordKey(presetKey, deckKey)] or {}
end

local function BuildDeckItems()
    local items = {}
    for _, info in ipairs(Creatures.GetDecks()) do
        items[#items + 1] = { key = info.key, label = info.shortLabel or info.label }
    end
    return items
end

function Matchcraft:CreateSidebar(side)
    self.lastShownSecond = -1
    self.knownDeckCount = 0

    Sidebar.Header(side, "BOARD SIZE", -12)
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

    Sidebar.Header(side, "CREATURE DECK", -66)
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

    self.pairsStat = Sidebar.StatPair(side, "PAIRS", {
        point = "TOPLEFT",
        x = 14,
        y = -142,
        valOffsetY = -14,
        valueSize = 18,
        labelColor = UI.COLORS.labelTeal,
        valueColor = UI.COLORS.green,
    })
    self.turnsStat = Sidebar.StatPair(side, "TURNS", { point = "TOP", x = 0, y = -142, valOffsetY = -14, valueSize = 18 })
    self.timeStat = Sidebar.StatPair(side, "TIME", { point = "TOPRIGHT", x = -14, y = -142, valOffsetY = -14, valueSize = 18 })

    self.streakText = MakeText(side, 11, UI.COLORS.gold)
    self.streakText:SetPoint("TOP", 0, -184)

    self.topList = Sidebar.TopList(side, {
        top = -206,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = "No clears yet",
    })

    Sidebar.BottomButton(side, "New Deal", function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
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
    self.lastShownSecond = math.floor(self.game.elapsed or 0)
end

function Matchcraft:StartTutorialStep(stepIdx)
    Creatures.EnsureLoaded()
    return ns.GameBase.StartTutorialStep(self, stepIdx)
end

function Matchcraft:StartGame(forceNew)
    Creatures.EnsureLoaded()
    ns.GameBase.StartGame(self, forceNew)
end

function Matchcraft:GetHeaderStatus()
    local p = self:GetActivePresetKey()
    local info = Creatures.GetDeckInfo(self:GetActiveDeckKey())
    return ("%s · %s"):format(p, (info and info.label) or "Classic Cast")
end

function Matchcraft:GetPickerStats()
    local p = self:GetActivePresetKey()
    local d = self:GetActiveDeckKey()
    local info = Creatures.GetDeckInfo(d)
    local best = self:GetBestRecord(p, d)
    if best then
        return ("Best (%s %s): %d turns (%s)"):format(p, (info and info.shortLabel) or "Classic", best.turns or 0, Util.FormatTime(best.time or 0))
    end
    return ("Cleared: %d"):format(self.db.clearedCount or 0)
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
    local sec = math.floor(g.elapsed or 0)
    self.lastShownSecond = sec
    self.timeStat:SetValue(Util.FormatTime(sec))
    self.streakText:SetText(("Streak: %d   Best Streak: %d"):format(g.streak or 0, g.bestStreak or 0))

    local short = (deckInfo and deckInfo.shortLabel) or "Classic"
    self.topList:SetTitle(("BEST · %s · %s"):format(presetKey, short:upper()))
    self.topList:SetRightHeader(("Cleared: %d"):format(self.db.clearedCount or 0))
    self.topList:Refresh(self:GetTopRecords(presetKey, deckKey), function(i, entry)
        return ("#%d  %d turns"):format(i, entry.turns or 0), Util.FormatTime(entry.time or 0)
    end)
end

function Matchcraft:OnUpdate(dt)
    self.board:OnUpdate(dt)
    local g = self.game
    if self:IsPlaying() and g.hasStartedMove and self.shell.frame:IsShown() and not self.shell:IsOverlayShown() then
        g:Tick(dt)
        local sec = math.floor(g.elapsed)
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
    local isBest = (not prevBest) or (turns < (prevBest.turns or math.huge)) or (turns == prevBest.turns and elapsed < (prevBest.time or math.huge))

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
    local elapsed = math.floor(g.elapsed or 0)
    local bestStreak = g.bestStreak or 0

    local isBest, best = self:RecordClear(presetKey, deckKey, turns, elapsed)
    local clearBonus = (CLEAR_BONUS_XP[presetKey] or 40) + (isBest and 25 or 0)
    self.shell:AddPlayerXP(clearBonus)

    local bestLine = best and ("%d turns (%s)"):format(best.turns or 0, Util.FormatTime(best.time or 0)) or "-"

    self.shell:ShowResult({
        title = isBest and "New Best Clear!" or "Board Cleared!",
        titleColor = isBest and UI.COLORS.gold or UI.COLORS.green,
        detail = ("Board: %s (%s)\nTurns: %d\nTime: %s\nBest Streak: %d\nBest Record: %s"):format(
            presetKey,
            (deckInfo and deckInfo.label) or "Classic Cast",
            turns,
            Util.FormatTime(elapsed),
            bestStreak,
            bestLine
        ),
        showXP = true,
    })
end

Registry:RegisterGame(Matchcraft)
