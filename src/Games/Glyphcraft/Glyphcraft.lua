-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Glyphcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local huge = math.huge

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local GC = ns.Glyphcraft
local L = GC.L
local Puzzles = GC.Puzzles
local Game = GC.Game
local Tutorials = GC.Tutorials
local Board = GC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

local CLEAR_BONUS_XP = {
    [5] = 35,
    [10] = 85,
    [15] = 160,
}

local MILESTONE_XP = {
    [25] = 4,
    [50] = 4,
    [75] = 4,
}

---@class GlyphcraftModule : GamesGameDef
---@field game GlyphcraftGame
---@field board GlyphcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Glyphcraft = {
    id = "glyphcraft",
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

local function RecordAscCmp(a, b)
    if (a.time or 0) ~= (b.time or 0) then return (a.time or 0) < (b.time or 0) end
    return (a.moves or 0) < (b.moves or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        time = Util.ClampInt(entry.time, 0, 0),
        moves = Util.ClampInt(entry.moves, 0, 0),
        puzzleId = type(entry.puzzleId) == "string" and entry.puzzleId or nil,
    }
end

---@param gameDB table
function Glyphcraft:InitDB(gameDB)
    gameDB.gridSize = Puzzles.ClampSize(gameDB.gridSize)
    gameDB.clearedCount = Util.ClampInt(gameDB.clearedCount, 0, 0)
    if type(gameDB.activePuzzleBySize) ~= "table" then gameDB.activePuzzleBySize = {} end
    if type(gameDB.solvedPuzzles) ~= "table" then gameDB.solvedPuzzles = {} end
    if type(gameDB.bestBySize) ~= "table" then gameDB.bestBySize = {} end
    if type(gameDB.recordsBySize) ~= "table" then gameDB.recordsBySize = {} end

    for _, s in ipairs(Puzzles.SIZES) do
        local p = Puzzles.GetById(gameDB.activePuzzleBySize[s])
        if not p or p.size ~= s then gameDB.activePuzzleBySize[s] = Puzzles.GetDefault(s).id end
        gameDB.bestBySize[s] = SanitizeRecord(gameDB.bestBySize[s])
        if type(gameDB.recordsBySize[s]) ~= "table" then gameDB.recordsBySize[s] = {} end
    end
    self.db = gameDB
end

---@return integer
function Glyphcraft:GetActiveSize()
    local s = (self.game and not self.game.isTutorial and self.game.size) or self.db.gridSize or Puzzles.DEFAULT_SIZE
    return Puzzles.ClampSize(s)
end

---@return string
function Glyphcraft:GetActivePuzzleId()
    local s = self:GetActiveSize()
    if self.game and not self.game.isTutorial and self.game.puzzleId then return self.game.puzzleId end
    return self.db.activePuzzleBySize[s] or Puzzles.GetDefault(s).id
end

---@param size integer
---@return integer, integer
function Glyphcraft:GetSizeSolvedProgress(size)
    local list = Puzzles.GetBySize(size)
    local solved = 0
    for _, p in ipairs(list) do
        if self.db.solvedPuzzles[p.id] then solved = solved + 1 end
    end
    return solved, #list
end

---@param size integer
---@return { time: integer, moves: integer }|nil
function Glyphcraft:GetBestRecord(size)
    return self.db.bestBySize[Puzzles.ClampSize(size)]
end

---@param size integer
---@return table[]
function Glyphcraft:GetTopRecords(size)
    return self.db.recordsBySize[Puzzles.ClampSize(size)] or {}
end

---@param side any
function Glyphcraft:CreateSidebar(side)
    self.lastShownSecond = -1

    self.sizeHeader = Sidebar.Header(side, L.HDR_GRID_SIZE, -10)
    local sizeItems = {}
    for _, s in ipairs(Puzzles.SIZES) do
        sizeItems[#sizeItems + 1] = { key = s, label = ("%dx%d"):format(s, s) }
    end
    self.sizeRow = Sidebar.OptionRow(side, sizeItems, -28, {
        btnW = 68,
        btnH = 22,
        gap = 6,
        onSelect = function(s)
            self:ChangeSize(s)
        end,
    })

    self.puzzleHeader = Sidebar.Header(side, L.HDR_PUZZLE, -56)

    local puzzleBox = UI.MakePanel(side)
    puzzleBox:SetPoint("TOPLEFT", 14, -72)
    puzzleBox:SetPoint("TOPRIGHT", -14, -72)
    puzzleBox:SetHeight(48)

    local prevBtn = MakeButton(puzzleBox, 24, 28, "<", function()
        self:StepPuzzle(-1)
    end)
    prevBtn:SetPoint("LEFT", 6, 0)

    local nextBtn = MakeButton(puzzleBox, 24, 28, ">", function()
        self:StepPuzzle(1)
    end)
    nextBtn:SetPoint("RIGHT", -6, 0)

    local iconFrame = CreateFrame("Frame", nil, puzzleBox)
    iconFrame:SetSize(30, 30)
    iconFrame:SetPoint("LEFT", prevBtn, "RIGHT", 6, 0)
    self.puzzleIconRim = UI.AddRim(iconFrame, 0.24, 0.29, 0.38, 0.90, 0)
    local pIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    pIcon:SetPoint("TOPLEFT", 1, -1)
    pIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    pIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.puzzleIcon = pIcon

    self.puzzleTitle = MakeText(puzzleBox, 11, COLORS.white)
    self.puzzleTitle:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 6, -1)
    self.puzzleTitle:SetPoint("TOPRIGHT", nextBtn, "TOPLEFT", -4, -1)
    self.puzzleTitle:SetJustifyH("LEFT")
    self.puzzleTitle:SetWordWrap(false)

    self.puzzlePackText = MakeText(puzzleBox, 9, COLORS.gold)
    self.puzzlePackText:SetPoint("TOPLEFT", self.puzzleTitle, "BOTTOMLEFT", 0, -2)
    self.puzzlePackText:SetPoint("TOPRIGHT", self.puzzleTitle, "BOTTOMRIGHT", 0, -2)
    self.puzzlePackText:SetJustifyH("LEFT")

    self.progressStat = Sidebar.StatPair(side, L.STAT_PROGRESS, {
        point = "TOPLEFT",
        x = 14,
        y = -128,
        valOffsetY = -13,
        valueSize = 18,
        labelColor = COLORS.labelTeal,
        valueColor = COLORS.green,
    })
    self.movesStat = Sidebar.StatPair(side, L.STAT_MOVES, { point = "TOP", x = 0, y = -128, valOffsetY = -13, valueSize = 18 })
    self.timeStat = Sidebar.StatPair(side, L.STAT_TIME, { point = "TOPRIGHT", x = -14, y = -128, valOffsetY = -13, valueSize = 18 })

    self.hintBtn = MakeButton(side, 118, 24, L.BTN_HINT, function()
        self:DoHint()
    end, "primary", 11)
    self.hintBtn:SetPoint("TOP", 0, -168)
    self.hintBtn:SetScript("OnEnter", function(btn)
        UI.ShowTooltip(btn, "ANCHOR_LEFT", L.HINT_TT_TITLE, { L.HINT_TT_LINE1, L.HINT_TT_LINE2 }, COLORS.tealBright)
    end)
    self.hintBtn:SetScript("OnLeave", UI.HideTooltip)

    self.controlsHint = MakeText(side, 9, COLORS.dim)
    self.controlsHint:SetPoint("TOP", self.hintBtn, "BOTTOM", 0, -4)
    self.controlsHint:SetText(L.CONTROLS_HINT)

    self.topList = Sidebar.TopList(side, {
        top = -208,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_CLEARS,
    })

    self.resetBtn = Sidebar.BottomButton(side, L.BTN_RESET_PUZZLE, function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
end

function Glyphcraft:RefreshLocale()
    if self.sizeHeader then self.sizeHeader:SetText(L.HDR_GRID_SIZE) end
    if self.puzzleHeader then self.puzzleHeader:SetText(L.HDR_PUZZLE) end
    if self.progressStat then self.progressStat:SetLabel(L.STAT_PROGRESS) end
    if self.movesStat then self.movesStat:SetLabel(L.STAT_MOVES) end
    if self.timeStat then self.timeStat:SetLabel(L.STAT_TIME) end
    if self.hintBtn then self.hintBtn:SetText(L.BTN_HINT) end
    if self.controlsHint then self.controlsHint:SetText(L.CONTROLS_HINT) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_CLEARS) end
    if self.resetBtn then self.resetBtn:SetText(L.BTN_RESET_PUZZLE) end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

function Glyphcraft:NewRun()
    self.lastShownSecond = -1
    local size = Puzzles.ClampSize(self.db.gridSize)
    local pid = self.db.activePuzzleBySize[size] or Puzzles.GetDefault(size).id
    self.game:NewGame(size, pid)
end

function Glyphcraft:OnRestored()
    self.db.gridSize = self.game.size
    if self.game.puzzleId then self.db.activePuzzleBySize[self.game.size] = self.game.puzzleId end
    self.lastShownSecond = floor(self.game.elapsed or 0)
end

---@return string
function Glyphcraft:GetDisplayPuzzleTitle()
    local puzzle = (self.game and self.game.puzzle) or Puzzles.GetById(self:GetActivePuzzleId())
    local idx = Puzzles.GetIndexInSize(puzzle)
    if puzzle and self.db.solvedPuzzles[puzzle.id] then return L.SOLVED_GLYPH_FMT:format(idx, Puzzles.GetName(puzzle)) end
    return L.MYSTERY_GLYPH_FMT:format(idx)
end

---@return string
function Glyphcraft:GetHeaderStatus()
    local s = self:GetActiveSize()
    return L.STATUS_FMT:format(s, s, self:GetDisplayPuzzleTitle())
end

---@return string
function Glyphcraft:GetPickerStats()
    local s = self:GetActiveSize()
    local best = self:GetBestRecord(s)
    if best then return L.PICKER_BEST_FMT:format(s, s, Util.FormatTime(best.time or 0)) end
    return L.CLEARED_FMT:format(self.db.clearedCount or 0)
end

function Glyphcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local size = self:GetActiveSize()

    self.sizeRow:SetActive(size)
    self.puzzleTitle:SetText(self:GetDisplayPuzzleTitle())

    local activePuzzle = (g and g.puzzle) or Puzzles.GetById(self:GetActivePuzzleId())
    local isPuzzleSolved = activePuzzle and self.db.solvedPuzzles[activePuzzle.id]
    if self.puzzleIcon and self.puzzleIconRim then
        if isPuzzleSolved and activePuzzle.icon then
            self.puzzleIcon:SetTexture(activePuzzle.icon)
            self.puzzleIcon:SetDesaturated(false)
            UI.SetRimColor(self.puzzleIconRim, activePuzzle.color or COLORS.gold, 0.95)
        else
            self.puzzleIcon:SetTexture(Puzzles.LOCKED_ICON)
            self.puzzleIcon:SetDesaturated(true)
            UI.SetRimColor(self.puzzleIconRim, 0.24, 0.29, 0.38, 0.90)
        end
    end

    local solvedInSize, totalInSize = self:GetSizeSolvedProgress(size)
    self.puzzlePackText:SetText(L.PACK_PROGRESS_FMT:format(solvedInSize, totalInSize))

    local pct = floor(g:GetCorrectFillRatio() * 100 + 0.5)
    self.progressStat:SetValue(("%d%%"):format(pct))
    self.movesStat:SetValue(g.moves or 0)

    local sec = floor(g.elapsed or 0)
    self.lastShownSecond = sec
    self.timeStat:SetValue(Util.FormatTime(sec))

    if self.hintBtn then
        if g.state == STATE.PLAYING then
            self.hintBtn:Enable()
        else
            self.hintBtn:Disable()
        end
    end

    self.topList:SetTitle(L.BEST_SIZE_FMT:format(size, size))
    self.topList:SetRightHeader(L.CLEARED_FMT:format(self.db.clearedCount or 0))
    self.topList:Refresh(self:GetTopRecords(size), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, Util.FormatTime(entry.time or 0)), ("%d"):format(entry.moves or 0)
    end)
end

function Glyphcraft:ChangeSize(size)
    size = Puzzles.ClampSize(size)
    self.db.gridSize = size
    if not self.game or self.game.size ~= size or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(L.SIZE_POPUP_FMT:format(size, size), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

---@param delta integer
function Glyphcraft:StepPuzzle(delta)
    local size = self:GetActiveSize()
    local list = Puzzles.GetBySize(size)
    if #list == 0 then return end
    local cur = Puzzles.GetById(self:GetActivePuzzleId())
    local idx = Puzzles.GetIndexInSize(cur)
    local nextIdx = ((idx - 1 + delta) % #list) + 1
    self.db.activePuzzleBySize[size] = list[nextIdx].id
    self.shell:PlaySound("U_CHAT_SCROLL_BUTTON")
    self.shell:StartGame(true)
end

---@return string
function Glyphcraft:FindNextPuzzleId()
    local size = self:GetActiveSize()
    local list = Puzzles.GetBySize(size)
    local curIdx = Puzzles.GetIndexInSize(self.game and self.game.puzzle)
    local nextId = list[(curIdx % #list) + 1].id
    for offset = 1, #list do
        local candidate = list[((curIdx - 1 + offset) % #list) + 1]
        if not self.db.solvedPuzzles[candidate.id] then
            nextId = candidate.id
            break
        end
    end
    return nextId
end

function Glyphcraft:DoHint()
    if self.game.isTutorial or self.game.state ~= STATE.PLAYING then return end
    local res = self.game:FindHint()
    if res then
        self.board:ShowHint(res)
        self:SaveSession()
        self.shell:RefreshChrome()
    end
end

---@param dt number
function Glyphcraft:OnUpdate(dt)
    self.board:OnUpdate(dt)
    local g = self.game
    if self:IsPlaying() and g.hasStartedMove and self.shell.frame:IsShown() and not self.shell:IsOverlayShown() then
        g:Tick(dt)
        local sec = floor(g.elapsed)
        if sec ~= self.lastShownSecond then
            self.lastShownSecond = sec
            self.timeStat:SetValue(Util.FormatTime(sec))
        end
    end
end

function Glyphcraft:ResetProgress()
    self.lastShownSecond = -1
    if self.board then self.board:ClearAllAnimations() end
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Glyphcraft:AwardProgressXP()
    local g = self.game
    local pct = floor(g:GetCorrectFillRatio() * 100)
    local xp = 0
    for pctMark, bonus in pairs(MILESTONE_XP) do
        if pct >= pctMark and not g.milestoneAwarded[pctMark] then
            g.milestoneAwarded[pctMark] = true
            xp = xp + bonus
        end
    end
    if xp > 0 then self.shell:AddPlayerXP(xp) end
end

function Glyphcraft:OnCellChanged(res)
    if self.game.isTutorial then return end
    self:AwardProgressXP()
    if res and res.action == "hint" and not res.won then self:SaveSession() end
    self.shell:RefreshChrome()
end

function Glyphcraft:OnStrokeEnd()
    if self.game.isTutorial then return end
    if self:IsPlaying() then self:SaveSession() end
end

function Glyphcraft:OnTutorialRetry()
    if self.game.isTutorial and self.game.tutorialStep then
        self.game:LoadTutorialStep(self.game.tutorialStep)
        self.board:BindGame(self.game)
    end
end

function Glyphcraft:RecordSolve(size, puzzleId, elapsed, moves)
    local firstTime = not self.db.solvedPuzzles[puzzleId]
    self.db.solvedPuzzles[puzzleId] = true

    local prevBest = self:GetBestRecord(size)
    local isBest = (not prevBest) or (elapsed < (prevBest.time or huge)) or (elapsed == prevBest.time and moves < (prevBest.moves or huge))

    self.db.clearedCount = (self.db.clearedCount or 0) + 1
    if isBest then self.db.bestBySize[size] = { time = elapsed, moves = moves, puzzleId = puzzleId } end
    self.db.recordsBySize[size] =
        Util.InsertTopN(self.db.recordsBySize[size] or {}, { time = elapsed, moves = moves, puzzleId = puzzleId }, RecordAscCmp, 5)
    return isBest, firstTime
end

function Glyphcraft:OnPuzzleSolved()
    self:ClearSession()
    local g = self.game
    local size = Puzzles.ClampSize(g.size)
    local elapsed = floor(g.elapsed or 0)
    local moves = g.moves or 0
    local hints = g.hintsUsed or 0
    local puzzleName = Puzzles.GetName(g.puzzle)

    local isBest, firstTime = self:RecordSolve(size, g.puzzleId, elapsed, moves)
    local bonus = (CLEAR_BONUS_XP[size] or 35) + (firstTime and 25 or 0) + (hints == 0 and 15 or 0)
    self.shell:AddPlayerXP(bonus)

    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_WIN_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_DETAIL_FMT:format(puzzleName, size, size, Util.FormatTime(elapsed), moves, hints),
        icon = g.puzzle and g.puzzle.icon,
        showXP = true,
        playAgainLabel = L.BTN_NEXT_GLYPH,
    })
end

function Glyphcraft:StartGame(forceNew)
    -- When "Next Glyph" is clicked from the Win Result modal, advance to the next unsolved glyph.
    if forceNew and self.game and self.game.state == STATE.WON and self.shell and self.shell.resultPage and self.shell.resultPage:IsShown() then
        self.db.activePuzzleBySize[self:GetActiveSize()] = self:FindNextPuzzleId()
    end
    ns.GameBase.StartGame(self, forceNew)
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Glyphcraft.name = L.NAME
        Glyphcraft.shortDesc = L.SHORT_DESC
        Glyphcraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Glyphcraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Glyphcraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Glyphcraft)
Registry:RegisterGame(Glyphcraft)
