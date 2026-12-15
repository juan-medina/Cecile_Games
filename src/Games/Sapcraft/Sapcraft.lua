-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Sapcraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local huge = math.huge

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local SC = ns.Sapcraft
local L = SC.L
local Game = SC.Game
local Tutorials = SC.Tutorials
local Board = SC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

local CLEAR_BONUS_XP = {
    [9] = 45,
    [12] = 90,
    [16] = 160,
}

local MILESTONE_XP = {
    [25] = 5,
    [50] = 5,
    [75] = 5,
}

local SCANNER_RIM_READY = { 0.24, 0.84, 0.78, 0.85 }
local SCANNER_RIM_ARMED = { 0.25, 0.96, 0.55, 1.00 }
local SCANNER_RIM_USED = { 0.24, 0.28, 0.36, 0.65 }
local LOSS_RED = { 1.00, 0.38, 0.32 }

---@class SapcraftModule : GamesGameDef
---@field game SapcraftGame
---@field board SapcraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Sapcraft = {
    id = "sapcraft",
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
    return (a.clicks or 0) < (b.clicks or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        time = Util.ClampInt(entry.time, 0, 0),
        clicks = Util.ClampInt(entry.clicks, 0, 0),
    }
end

---@param gameDB table
function Sapcraft:InitDB(gameDB)
    gameDB.gridSize = Game.ClampSize(gameDB.gridSize)
    gameDB.clearedCount = Util.ClampInt(gameDB.clearedCount, 0, 0)
    if type(gameDB.bestBySize) ~= "table" then gameDB.bestBySize = {} end
    if type(gameDB.recordsBySize) ~= "table" then gameDB.recordsBySize = {} end
    for _, s in ipairs(Game.SIZES) do
        gameDB.bestBySize[s] = SanitizeRecord(gameDB.bestBySize[s])
        if type(gameDB.recordsBySize[s]) ~= "table" then gameDB.recordsBySize[s] = {} end
    end
    self.db = gameDB
end

---@return integer
function Sapcraft:GetActiveSize()
    local s = (self.game and not self.game.isTutorial and self.game.size) or self.db.gridSize or Game.DEFAULT_SIZE
    return Game.ClampSize(s)
end

---@param size integer
---@return { time: integer, clicks: integer }|nil
function Sapcraft:GetBestRecord(size)
    return self.db.bestBySize[Game.ClampSize(size)]
end

---@param size integer
---@return table[]
function Sapcraft:GetTopRecords(size)
    return self.db.recordsBySize[Game.ClampSize(size)] or {}
end

---@param side any
function Sapcraft:CreateSidebar(side)
    self.lastShownSecond = -1

    self.sizeHeader = Sidebar.Header(side, L.HDR_FIELD_SIZE, -12)
    local sizeItems = {}
    for _, s in ipairs(Game.SIZES) do
        sizeItems[#sizeItems + 1] = { key = s, label = ("%dx%d"):format(s, s) }
    end
    self.sizeRow = Sidebar.OptionRow(side, sizeItems, -30, {
        btnW = 68,
        btnH = 24,
        gap = 6,
        onSelect = function(s)
            self:ChangeSize(s)
        end,
    })

    self.minesStat = Sidebar.StatPair(side, L.STAT_MINES, {
        point = "TOPLEFT",
        x = 14,
        y = -66,
        valOffsetY = -14,
        valueSize = 18,
        labelColor = COLORS.labelTeal,
        valueColor = COLORS.gold,
    })
    self.clicksStat = Sidebar.StatPair(side, L.STAT_CLICKS, { point = "TOP", x = 0, y = -66, valOffsetY = -14, valueSize = 18 })
    self.timeStat = Sidebar.StatPair(side, L.STAT_TIME, { point = "TOPRIGHT", x = -14, y = -66, valOffsetY = -14, valueSize = 18 })

    -- 1-use Goblin Scanner Gadget Card
    local scannerCard = UI.MakePanel(side)
    scannerCard:SetPoint("TOPLEFT", 14, -112)
    scannerCard:SetPoint("TOPRIGHT", -14, -112)
    scannerCard:SetHeight(58)
    scannerCard:EnableMouse(true)

    local iconFrame = CreateFrame("Frame", nil, scannerCard)
    iconFrame:SetSize(34, 34)
    iconFrame:SetPoint("LEFT", 8, 0)
    self.scannerIconRim = UI.AddRim(iconFrame, SCANNER_RIM_READY[1], SCANNER_RIM_READY[2], SCANNER_RIM_READY[3], SCANNER_RIM_READY[4], 0)
    local scanIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    scanIcon:SetPoint("TOPLEFT", 1, -1)
    scanIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    scanIcon:SetTexture(Game.SCANNER_ICON)
    scanIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.scannerIcon = scanIcon

    self.scannerTitle = MakeText(scannerCard, 11, COLORS.tealBright)
    self.scannerTitle:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 8, -1)
    self.scannerTitle:SetPoint("RIGHT", scannerCard, "RIGHT", -84, 0)
    self.scannerTitle:SetJustifyH("LEFT")
    self.scannerTitle:SetWordWrap(false)
    self.scannerTitle:SetText(L.GADGET_NAME)

    self.scannerDesc = MakeText(scannerCard, 9, COLORS.muted)
    self.scannerDesc:SetPoint("TOPLEFT", self.scannerTitle, "BOTTOMLEFT", 0, -2)
    self.scannerDesc:SetPoint("RIGHT", scannerCard, "RIGHT", -84, 0)
    self.scannerDesc:SetJustifyH("LEFT")
    self.scannerDesc:SetWordWrap(true)
    self.scannerDesc:SetText(L.GADGET_DESC)

    self.scannerBtn = MakeButton(scannerCard, 74, 24, L.BTN_SCAN_READY, function()
        self:ToggleScanner()
    end, "primary", 10)
    self.scannerBtn:SetPoint("RIGHT", -8, 0)

    scannerCard:SetScript("OnEnter", function(card)
        local g = self.game
        local used = g and g.gadgetCharges <= 0
        local lines = used and { L.GADGET_TT_USED } or { L.GADGET_TT_LINE1, L.GADGET_TT_LINE2 }
        UI.ShowTooltip(card, "ANCHOR_LEFT", L.GADGET_NAME, lines, COLORS.tealBright)
    end)
    scannerCard:SetScript("OnLeave", UI.HideTooltip)
    self.scannerCard = scannerCard

    self.controlsHint = MakeText(side, 9, COLORS.dim)
    self.controlsHint:SetPoint("TOP", 0, -176)
    self.controlsHint:SetText(L.CONTROLS_HINT)

    self.topList = Sidebar.TopList(side, {
        top = -196,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_CLEARS,
    })

    self.newFieldBtn = Sidebar.BottomButton(side, L.BTN_NEW_FIELD, function()
        self.shell:StartGame(true)
    end, { pad = 12, bottom = 12 })
end

function Sapcraft:RefreshScannerUI()
    if not self.scannerBtn then return end
    local g = self.game
    local canUse = g and not g.isTutorial and g.state == STATE.PLAYING and g.gadgetCharges > 0
    local armed = canUse and self.board and self.board.scannerArmed

    if armed then
        self.scannerBtn:SetText(L.BTN_SCAN_ARMED)
        self.scannerBtn:SetStyle("active")
        self.scannerBtn:Enable()
        UI.SetRimColor(self.scannerIconRim, SCANNER_RIM_ARMED)
        self.scannerIcon:SetDesaturated(false)
    elseif canUse then
        self.scannerBtn:SetText(L.BTN_SCAN_READY)
        self.scannerBtn:SetStyle("primary")
        self.scannerBtn:Enable()
        UI.SetRimColor(self.scannerIconRim, SCANNER_RIM_READY)
        self.scannerIcon:SetDesaturated(false)
    else
        self.scannerBtn:SetText(L.BTN_SCAN_USED)
        self.scannerBtn:SetStyle("toggle_off")
        self.scannerBtn:Disable()
        UI.SetRimColor(self.scannerIconRim, SCANNER_RIM_USED)
        self.scannerIcon:SetDesaturated(true)
    end
end

function Sapcraft:ToggleScanner()
    local g = self.game
    if not g or g.isTutorial or g.state ~= STATE.PLAYING or g.gadgetCharges <= 0 then return end
    if self.board then
        self.board:SetScannerArmed(not self.board.scannerArmed)
        self.shell:PlaySound("U_CHAT_SCROLL_BUTTON")
        self:RefreshScannerUI()
    end
end

function Sapcraft:RefreshLocale()
    if self.sizeHeader then self.sizeHeader:SetText(L.HDR_FIELD_SIZE) end
    if self.minesStat then self.minesStat:SetLabel(L.STAT_MINES) end
    if self.clicksStat then self.clicksStat:SetLabel(L.STAT_CLICKS) end
    if self.timeStat then self.timeStat:SetLabel(L.STAT_TIME) end
    if self.scannerTitle then self.scannerTitle:SetText(L.GADGET_NAME) end
    if self.scannerDesc then self.scannerDesc:SetText(L.GADGET_DESC) end
    if self.controlsHint then self.controlsHint:SetText(L.CONTROLS_HINT) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_CLEARS) end
    if self.newFieldBtn then self.newFieldBtn:SetText(L.BTN_NEW_FIELD) end
    if self.board then self.board:UpdateTutorialBanner() end
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

function Sapcraft:NewRun()
    self.lastShownSecond = -1
    self.game:NewGame(Game.ClampSize(self.db.gridSize))
end

function Sapcraft:OnRestored()
    self.db.gridSize = self.game.size
    self.lastShownSecond = floor(self.game.elapsed or 0)
end

---@return string
function Sapcraft:GetHeaderStatus()
    local s = self:GetActiveSize()
    local rem = (self.game and not self.game.isTutorial and self.game:RemainingMines()) or Game.GetPreset(s).mines
    return L.STATUS_FMT:format(s, s, rem)
end

---@return string
function Sapcraft:GetPickerStats()
    local s = self:GetActiveSize()
    local best = self:GetBestRecord(s)
    if best then return L.PICKER_BEST_FMT:format(s, s, Util.FormatTime(best.time or 0)) end
    return L.CLEARED_FMT:format(self.db.clearedCount or 0)
end

function Sapcraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local size = self:GetActiveSize()

    self.sizeRow:SetActive(size)
    self.minesStat:SetValue(g:RemainingMines())
    self.clicksStat:SetValue(g.clicks or 0)

    local sec = floor(g.elapsed or 0)
    self.lastShownSecond = sec
    self.timeStat:SetValue(Util.FormatTime(sec))

    self:RefreshScannerUI()

    self.topList:SetTitle(L.BEST_SIZE_FMT:format(size, size))
    self.topList:SetRightHeader(L.CLEARED_FMT:format(self.db.clearedCount or 0))
    self.topList:Refresh(self:GetTopRecords(size), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, Util.FormatTime(entry.time or 0)), L.TOP_ENTRY_RIGHT_FMT:format(entry.clicks or 0)
    end)
end

function Sapcraft:ChangeSize(size)
    size = Game.ClampSize(size)
    self.db.gridSize = size
    if not self.game or self.game.size ~= size or self.game.state ~= STATE.PLAYING then
        self.shell:StartGame(true)
        self.board:SpawnCenterPopup(L.SIZE_POPUP_FMT:format(size, size), 22, COLORS.tealBright)
    end
    self:RefreshSidebar()
end

---@param dt number
function Sapcraft:OnUpdate(dt)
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

function Sapcraft:OnHide()
    if self.board then self.board:SetScannerArmed(false) end
    ns.GameBase.OnHide(self)
    self:RefreshScannerUI()
end

function Sapcraft:ResetProgress()
    self.lastShownSecond = -1
    if self.board then
        self.board:SetScannerArmed(false)
        self.board:ClearAllAnimations()
    end
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Sapcraft:AwardProgressXP()
    local g = self.game
    local safeTotal = g:SafeTileCount()
    if safeTotal <= 0 then return end
    local pct = floor((g.revealedCount / safeTotal) * 100)
    local xp = 0
    for pctMark, bonus in pairs(MILESTONE_XP) do
        if pct >= pctMark and not g.milestoneAwarded[pctMark] then
            g.milestoneAwarded[pctMark] = true
            xp = xp + bonus
        end
    end
    if xp > 0 then self.shell:AddPlayerXP(xp) end
end

function Sapcraft:OnActionDone(res)
    if self.game.isTutorial then return end
    self:AwardProgressXP()
    if not res or (not res.won and not res.lost) then self:SaveSession() end
    self.shell:RefreshChrome()
end

function Sapcraft:OnTutorialRetry()
    if self.game.isTutorial and self.game.tutorialStep then
        self.game:LoadTutorialStep(self.game.tutorialStep)
        self.board:BindGame(self.game)
    end
end

function Sapcraft:RecordClear(size, elapsed, clicks)
    local prevBest = self:GetBestRecord(size)
    local isBest = (not prevBest) or (elapsed < (prevBest.time or huge)) or (elapsed == prevBest.time and clicks < (prevBest.clicks or huge))

    self.db.clearedCount = (self.db.clearedCount or 0) + 1
    if isBest then self.db.bestBySize[size] = { time = elapsed, clicks = clicks } end
    self.db.recordsBySize[size] = Util.InsertTopN(self.db.recordsBySize[size] or {}, { time = elapsed, clicks = clicks }, RecordAscCmp, 5)
    return isBest, self:GetBestRecord(size)
end

function Sapcraft:OnFieldCleared()
    self:ClearSession()
    local g = self.game
    local size = Game.ClampSize(g.size)
    local elapsed = floor(g.elapsed or 0)
    local clicks = g.clicks or 0

    local isBest, best = self:RecordClear(size, elapsed, clicks)
    local bonus = (CLEAR_BONUS_XP[size] or 45) + (isBest and 25 or 0) + (not g.gadgetUsed and 15 or 0)
    self.shell:AddPlayerXP(bonus)

    local bestStr = best and Util.FormatTime(best.time or 0) or "-"
    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_WIN_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_WIN_DETAIL_FMT:format(size, size, g.mineCount, Util.FormatTime(elapsed), clicks, size, size, bestStr),
        showXP = true,
    })
end

function Sapcraft:OnMineDetonated()
    self:ClearSession()
    local g = self.game
    local size = Game.ClampSize(g.size)
    local elapsed = floor(g.elapsed or 0)
    local clicks = g.clicks or 0

    self.shell:ShowResult({
        title = L.RESULT_LOSS_TITLE,
        titleColor = LOSS_RED,
        detail = L.RESULT_LOSS_DETAIL_FMT:format(size, size, g.mineCount, g.revealedCount or 0, g:SafeTileCount(), Util.FormatTime(elapsed), clicks),
        showXP = true,
        playAgainLabel = L.BTN_TRY_AGAIN,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Sapcraft.name = L.NAME
        Sapcraft.shortDesc = L.SHORT_DESC
        Sapcraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Sapcraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Sapcraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Sapcraft)
Registry:RegisterGame(Sapcraft)
