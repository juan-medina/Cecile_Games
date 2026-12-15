-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Tilecraft: Game module registered with the shared Games shell.

local _, ns = ...

local floor = math.floor
local huge = math.huge

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Sidebar = ns.Sidebar
local Registry = ns.Registry

local TC = ns.Tilecraft
local L = TC.L
local ArtCatalog = TC.ArtCatalog
local Game = TC.Game
local Tutorials = TC.Tutorials
local Board = TC.Board

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

local ICON_TEXTURE = 134269 -- Interface\ICONS\INV_Misc_Map_01

local BASE_SOLVE_XP = {
    [3] = 45,
    [4] = 120,
    [5] = 260,
    [6] = 480,
}

---@class TilecraftModule : GamesGameDef
---@field game TilecraftGame
---@field board TilecraftBoard
---@field shell GamesAddon
---@field db table
---@field [string] any
local Tilecraft = {
    id = "tilecraft",
    name = L.NAME,
    shortDesc = L.SHORT_DESC,
    icon = ICON_TEXTURE,
    tutorialOfferBody = L.TUT_OFFER_BODY,
    tutorialCompleteBody = L.TUT_COMPLETE_BODY,
    tutorialGuideText = L.TUT_GUIDE_TEXT,
    Game = Game,
    Board = Board,
    Tutorials = Tutorials,
}

local function RecordAscCmp(a, b)
    if (a.moves or 0) ~= (b.moves or 0) then return (a.moves or 0) < (b.moves or 0) end
    return (a.time or 0) < (b.time or 0)
end

local function SanitizeRecord(entry)
    if type(entry) ~= "table" then return nil end
    return {
        moves = Util.ClampInt(entry.moves, 0, 0),
        time = Util.ClampInt(entry.time, 0, 0),
    }
end

---@param gameDB table
function Tilecraft:InitDB(gameDB)
    gameDB.gridSize = Game.ClampSize(gameDB.gridSize)
    gameDB.showNumbers = gameDB.showNumbers and true or false
    if type(gameDB.category) ~= "string" or gameDB.category == "" then gameDB.category = "All" end
    gameDB.solvedCount = Util.ClampInt(gameDB.solvedCount, 0, 0)
    if type(gameDB.bestBySize) ~= "table" then gameDB.bestBySize = {} end
    if type(gameDB.recordsBySize) ~= "table" then gameDB.recordsBySize = {} end
    for _, s in ipairs(Game.SIZES) do
        if gameDB.bestBySize[s] ~= nil then gameDB.bestBySize[s] = SanitizeRecord(gameDB.bestBySize[s]) end
        if type(gameDB.recordsBySize[s]) ~= "table" then gameDB.recordsBySize[s] = {} end
    end
    self.db = gameDB
end

---@return integer
function Tilecraft:GetActiveSize()
    local s = (self.game and not self.game.isTutorial and self.game.size) or self.db.gridSize or Game.DEFAULT_SIZE
    return Game.ClampSize(s)
end

---@param size integer
---@return { moves: integer, time: integer }|nil
function Tilecraft:GetBestRecord(size)
    return self.db.bestBySize[Game.ClampSize(size)]
end

---@param size integer
---@return table[]
function Tilecraft:GetTopRecords(size)
    return self.db.recordsBySize[Game.ClampSize(size)] or {}
end

---@param side any
function Tilecraft:CreateArtCard(side)
    local artCard = UI.MakePanel(side)
    artCard:SetPoint("TOPLEFT", 12, -62)
    artCard:SetPoint("TOPRIGHT", -12, -62)
    artCard:SetHeight(114)

    local previewFrame = CreateFrame("Frame", nil, artCard)
    previewFrame:SetSize(74, 74)
    previewFrame:SetPoint("TOPLEFT", 8, -8)
    previewFrame:EnableMouse(true)
    UI.AddRim(previewFrame, 0.16, 0.84, 0.78, 0.70, 0)
    self.previewTex = previewFrame:CreateTexture(nil, "ARTWORK")
    self.previewTex:SetPoint("TOPLEFT", 1, -1)
    self.previewTex:SetPoint("BOTTOMRIGHT", -1, 1)

    previewFrame:SetScript("OnEnter", function()
        self.board:SetPeek(true)
        local art = self.game and self.game.art
        if art then
            UI.ShowTooltip(previewFrame, "ANCHOR_LEFT", art.title or L.ART_FALLBACK_TITLE, {
                L.ART_SUB_FMT:format(art.categoryLabel or art.category or L.ART_FALLBACK_CAT, art.kindLabel or art.kind or L.ART_FALLBACK_KIND),
                { L.PREVIEW_HOVER_HINT, 0.65, 0.72, 0.82 },
            })
        end
    end)
    previewFrame:SetScript("OnLeave", function()
        self.board:SetPeek(false)
        UI.HideTooltip()
    end)

    self.artTitle = MakeText(artCard, 12, 0.96, 0.98, 1.0)
    self.artTitle:SetPoint("TOPLEFT", previewFrame, "TOPRIGHT", 10, -2)
    self.artTitle:SetPoint("RIGHT", artCard, "RIGHT", -8, 0)
    self.artTitle:SetJustifyH("LEFT")
    self.artTitle:SetWordWrap(true)
    if self.artTitle.SetMaxLines then self.artTitle:SetMaxLines(2) end

    self.artSub = MakeText(artCard, 10, 0.22, 0.88, 0.84)
    self.artSub:SetPoint("TOPLEFT", self.artTitle, "BOTTOMLEFT", 0, -4)
    self.artSub:SetPoint("RIGHT", artCard, "RIGHT", -8, 0)
    self.artSub:SetJustifyH("LEFT")
    self.artSub:SetWordWrap(true)
    if self.artSub.SetMaxLines then self.artSub:SetMaxLines(2) end

    local navRow = CreateFrame("Frame", nil, artCard)
    navRow:SetPoint("BOTTOMLEFT", 8, 6)
    navRow:SetPoint("BOTTOMRIGHT", -8, 6)
    navRow:SetHeight(22)

    local prevBtn = MakeButton(navRow, 46, 22, "<", function()
        self:StepArtwork(-1)
    end)
    prevBtn:SetPoint("LEFT", 0, 0)

    local nextBtn = MakeButton(navRow, 46, 22, ">", function()
        self:StepArtwork(1)
    end)
    nextBtn:SetPoint("RIGHT", 0, 0)

    local randBtn = MakeButton(navRow, 90, 22, L.BTN_RANDOM, function()
        self:PickRandomArtwork()
    end, "default", 11)
    randBtn:SetPoint("LEFT", prevBtn, "RIGHT", 6, 0)
    randBtn:SetPoint("RIGHT", nextBtn, "LEFT", -6, 0)
    self.randBtn = randBtn
end

---@param side any
function Tilecraft:CreateBottomBar(side)
    local numBtn = MakeButton(side, 70, 26, L.BTN_NUMBERS, function()
        self:ToggleNumbers()
    end, "default", 11)
    numBtn:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", 12, 12)
    self.numBtn = numBtn

    local shufBtn = MakeButton(side, 74, 26, L.BTN_SHUFFLE, function()
        self.shell:StartGame(true)
    end, "primary", 11)
    shufBtn:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", -12, 12)
    self.shufBtn = shufBtn

    local peekBtn = MakeButton(side, 56, 26, L.BTN_PEEK, nil, "default", 11)
    peekBtn:SetPoint("LEFT", numBtn, "RIGHT", 6, 0)
    peekBtn:SetPoint("RIGHT", shufBtn, "LEFT", -6, 0)
    self.peekBtn = peekBtn
    peekBtn:HookScript("OnMouseDown", function()
        self.board:SetPeek(true)
    end)
    peekBtn:HookScript("OnMouseUp", function()
        self.board:SetPeek(false)
    end)
    peekBtn:HookScript("OnLeave", function()
        self.board:SetPeek(false)
        UI.HideTooltip()
    end)
    peekBtn:HookScript("OnEnter", function(btn)
        UI.ShowTooltip(btn, "ANCHOR_TOP", L.PEEK_TOOLTIP_TITLE, {
            { L.PEEK_TOOLTIP_BODY, 0.85, 0.88, 0.95, true },
        })
    end)
end

---@param side any
function Tilecraft:CreateSidebar(side)
    self.lastShownSecond = -1
    self.gridHeader = Sidebar.Header(side, L.HDR_GRID_SIZE, -12)

    local sizeItems = {}
    for _, s in ipairs(Game.SIZES) do
        sizeItems[#sizeItems + 1] = { key = s, label = ("%dx%d"):format(s, s) }
    end
    self.sizeRow = Sidebar.OptionRow(side, sizeItems, -30, {
        btnW = 50,
        btnH = 24,
        gap = 5,
        onSelect = function(s)
            self:ChangeSize(s)
        end,
    })

    self:CreateArtCard(side)

    local catBtn = MakeButton(side, 100, 24, "", nil, "default", 11)
    catBtn:SetPoint("TOPLEFT", 12, -182)
    catBtn:SetPoint("TOPRIGHT", -12, -182)
    catBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    catBtn:SetScript("OnClick", function(_, button)
        self:CycleCategory(1, button == "RightButton")
    end)
    catBtn:HookScript("OnEnter", function(btn)
        UI.ShowTooltip(btn, "ANCHOR_LEFT", L.CAT_TOOLTIP_TITLE, {
            { L.CAT_TOOLTIP_LEFT, 0.88, 0.90, 0.96 },
            { L.CAT_TOOLTIP_RIGHT, 0.65, 0.72, 0.82 },
        })
    end)
    catBtn:HookScript("OnLeave", UI.HideTooltip)
    self.catBtn = catBtn

    self.movesStat = Sidebar.StatPair(side, L.STAT_MOVES, { point = "TOPLEFT", x = 14, y = -214, valOffsetY = -14, valueSize = 18 })
    self.timeStat = Sidebar.StatPair(side, L.STAT_TIME, { point = "TOP", x = 0, y = -214, valOffsetY = -14, valueSize = 18 })
    self.placedStat = Sidebar.StatPair(side, L.STAT_PLACED, {
        point = "TOPRIGHT",
        x = -14,
        y = -214,
        valOffsetY = -14,
        valueSize = 18,
        labelColor = COLORS.labelTeal,
        valueColor = COLORS.green,
    })

    self.topList = Sidebar.TopList(side, {
        top = -256,
        bottom = 48,
        sidePad = 12,
        rowHeight = 18,
        rowPitch = 19,
        headerHeight = 28,
        emptyText = L.EMPTY_SOLVES,
    })

    self:CreateBottomBar(side)
end

function Tilecraft:RefreshLocale()
    if self.gridHeader then self.gridHeader:SetText(L.HDR_GRID_SIZE) end
    if self.randBtn then self.randBtn:SetText(L.BTN_RANDOM) end
    if self.numBtn then self.numBtn:SetText(L.BTN_NUMBERS) end
    if self.shufBtn then self.shufBtn:SetText(L.BTN_SHUFFLE) end
    if self.peekBtn then self.peekBtn:SetText(L.BTN_PEEK) end
    if self.movesStat then self.movesStat:SetLabel(L.STAT_MOVES) end
    if self.timeStat then self.timeStat:SetLabel(L.STAT_TIME) end
    if self.placedStat then self.placedStat:SetLabel(L.STAT_PLACED) end
    if self.topList then self.topList:SetEmptyText(L.EMPTY_SOLVES) end
    if self.board and self.board.RefreshLocale then self.board:RefreshLocale() end
    self:RefreshSidebar()
end

-- Artwork & Settings Helpers ---------------------------------------------------------

---@return TilecraftArtEntry|nil
function Tilecraft:ResolveStartingArt()
    ArtCatalog.EnsureLoaded()
    local cat = self.db.category or "All"
    local savedKey = self.db.artKey
    if savedKey then
        local found = ArtCatalog.GetByKey(savedKey)
        if found and (cat == "All" or found.category == cat) then return found end
    end
    local pick = ArtCatalog.GetRandom(cat, nil)
    if pick then self.db.artKey = pick.key end
    return pick
end

function Tilecraft:StartFreshPuzzle(size, art)
    size = Game.ClampSize(size or self.db.gridSize)
    art = art or self:ResolveStartingArt()
    self.db.gridSize = size
    if art then self.db.artKey = art.key end

    self.shell:ResetRunXP()
    self:ClearSession()
    self.lastShownSecond = -1
    self.game:NewPuzzle(size, art)
    self.board:SetShowNumbers(self.db.showNumbers)
    self.board:BindGame(self.game)
    self:SaveSession()
    self:RefreshSidebar()
end

function Tilecraft:ChangeSize(size)
    size = Game.ClampSize(size)
    self.db.gridSize = size
    if not self.game or self.game.size ~= size or self.game.state ~= STATE.PLAYING then
        self:StartFreshPuzzle(size, self.game and self.game.art or nil)
        self.shell:RefreshChrome()
    end
end

function Tilecraft:ApplyArtwork(art)
    if not art then return end
    self:StartFreshPuzzle(self:GetActiveSize(), art)
    self.shell:RefreshChrome()
end

function Tilecraft:StepArtwork(delta)
    local curKey = (self.game.art and self.game.art.key) or self.db.artKey
    self:ApplyArtwork(ArtCatalog.GetAdjacent(self.db.category or "All", curKey, delta))
end

function Tilecraft:PickRandomArtwork()
    local curKey = (self.game.art and self.game.art.key) or self.db.artKey
    self:ApplyArtwork(ArtCatalog.GetRandom(self.db.category or "All", curKey))
end

function Tilecraft:CycleCategory(delta, resetToAll)
    local cats = ArtCatalog.GetCategories()
    if #cats == 0 then return end

    local nextCat = "All"
    if not resetToAll then
        local cur = self.db.category or "All"
        local curIdx = 1
        for i, c in ipairs(cats) do
            if c == cur then
                curIdx = i
                break
            end
        end
        nextCat = cats[((curIdx - 1 + (delta or 1)) % #cats) + 1]
    end
    self.db.category = nextCat

    local curArt = self.game.art
    if not curArt or (nextCat ~= "All" and curArt.category ~= nextCat) then
        local pick = ArtCatalog.GetRandom(nextCat, curArt and curArt.key or nil)
        if pick then self:StartFreshPuzzle(self:GetActiveSize(), pick) end
    else
        self:RefreshSidebar()
    end
    self.shell:RefreshChrome()
end

function Tilecraft:ToggleNumbers()
    self.db.showNumbers = not self.db.showNumbers
    self.board:SetShowNumbers(self.db.showNumbers)
    self:RefreshSidebar()
end

-- Game Contract ----------------------------------------------------------------------

---@param stepIdx integer
---@return GamesTutorialStep|nil
function Tilecraft:StartTutorialStep(stepIdx)
    local step = Tutorials.Get(stepIdx)
    if not step then return nil end
    ArtCatalog.EnsureLoaded()
    self.game:LoadTutorialStep(step, ArtCatalog.GetTutorialArt())
    self.board:BindGame(self.game)
    return {
        title = step.title,
        icon = ICON_TEXTURE,
        prompt = step.prompt,
        guideText = self.tutorialGuideText,
    }
end

function Tilecraft:NewRun()
    ArtCatalog.EnsureLoaded()
    local art = self:ResolveStartingArt()
    local size = Game.ClampSize(self.db and self.db.gridSize)
    if self.db then
        self.db.gridSize = size
        if art then self.db.artKey = art.key end
    end
    self.lastShownSecond = -1
    self.game:NewPuzzle(size, art)
    self.board:SetShowNumbers(self.db and self.db.showNumbers)
end

function Tilecraft:OnRestored()
    self.db.gridSize = self.game.size
    if self.game.art then self.db.artKey = self.game.art.key end
    self.lastShownSecond = floor(self.game.elapsed or 0)
    self.board:SetShowNumbers(self.db.showNumbers)
end

---@param forceNew? boolean
function Tilecraft:StartGame(forceNew)
    ArtCatalog.EnsureLoaded()
    if not forceNew and self:IsPlaying() then
        self.board:FinishAndSnap()
        self:SaveSession()
        self.board:SetShowNumbers(self.db.showNumbers)
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    if not forceNew and self.db.savedGame and self.game:RestoreState(self.db.savedGame, ArtCatalog) then
        self:OnRestored()
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    self:StartFreshPuzzle(self.db.gridSize, nil)
end

---@return string
function Tilecraft:GetHeaderStatus()
    local s = self:GetActiveSize()
    local title = (self.game and self.game.art and self.game.art.title) or L.ART_FALLBACK_TITLE_SHORT
    return L.STATUS_FMT:format(s, s, title)
end

---@return string
function Tilecraft:GetPickerStats()
    local s = self:GetActiveSize()
    local best = self:GetBestRecord(s)
    if best then return L.PICKER_BEST_FMT:format(s, s, best.moves or 0, Util.FormatTime(best.time or 0)) end
    return L.SOLVED_FMT:format(self.db.solvedCount or 0)
end

function Tilecraft:RefreshSidebar()
    if self.shell.inTutorial or self.game.isTutorial then return end
    local g = self.game
    local size = self:GetActiveSize()

    self.sizeRow:SetActive(size)

    local art = g.art
    if art then
        self.previewTex:SetTexture(art.file)
        self.previewTex:SetTexCoord(art.u0, art.u1, art.v0, art.v1)
        self.artTitle:SetText(art.title or L.ART_FALLBACK_TITLE)
        self.artSub:SetText(
            L.ART_SUB_FMT:format(art.categoryLabel or art.category or L.ART_FALLBACK_CAT, art.kindLabel or art.kind or L.ART_FALLBACK_KIND)
        )
    end

    local cat = self.db.category or "All"
    local catCount = #ArtCatalog.GetFiltered(cat)
    if cat == "All" then
        self.catBtn:SetText(L.CAT_ALL_BTN_FMT:format(catCount))
    else
        self.catBtn:SetText(L.CAT_FILTER_BTN_FMT:format(ArtCatalog.GetCategoryLabel(cat), catCount))
    end

    local totalTiles = size * size - 1
    self.movesStat:SetValue(g.moves or 0)
    local sec = floor(g.elapsed or 0)
    self.lastShownSecond = sec
    self.timeStat:SetValue(Util.FormatTime(sec))
    self.placedStat:SetValue(("%d/%d"):format(g:CountCorrectTiles(), totalTiles))

    self.numBtn:SetStyle(self.db.showNumbers and "toggle_on" or "toggle_off")

    self.topList:SetTitle(L.BEST_SIZE_FMT:format(size, size))
    self.topList:SetRightHeader(L.SOLVED_FMT:format(self.db.solvedCount or 0))
    self.topList:Refresh(self:GetTopRecords(size), function(i, entry)
        return L.TOP_ENTRY_LEFT_FMT:format(i, entry.moves or 0), Util.FormatTime(entry.time or 0)
    end)
end

---@param dt number
function Tilecraft:OnUpdate(dt)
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

function Tilecraft:OnHide()
    if self.board then
        self.board:SetPeek(false)
        self.board:FinishAndSnap()
    end
    self:SaveSession()
end

function Tilecraft:ResetProgress()
    self.lastShownSecond = -1
    self.board:ClearAllAnimations()
    self.game:ResetToIdle()
end

-- Board Owner Callbacks --------------------------------------------------------------

function Tilecraft:OnSlideMove()
    if not self.game.isTutorial then
        self:SaveSession()
        self:RefreshSidebar()
    end
end

---@param size integer
---@param moves integer
---@param elapsed integer
---@return boolean
function Tilecraft:RecordSolve(size, moves, elapsed)
    local prevBest = self:GetBestRecord(size)
    -- Fewer moves wins; ties break on faster solve time.
    local isBest = (not prevBest) or (moves < (prevBest.moves or huge)) or (moves == prevBest.moves and elapsed < (prevBest.time or huge))

    self.db.solvedCount = (self.db.solvedCount or 0) + 1
    if isBest then self.db.bestBySize[size] = { moves = moves, time = elapsed } end
    Util.InsertTopN(self.db.recordsBySize[size], { moves = moves, time = elapsed }, RecordAscCmp, 5)
    return isBest
end

function Tilecraft:OnPuzzleSolved()
    self:ClearSession()
    local g = self.game
    local size = Game.ClampSize(g.size)
    local moves = g.moves or 0
    local elapsed = floor(g.elapsed or 0)
    local artTitle = (g.art and g.art.title) or L.ART_FALLBACK_TITLE

    local isBest = self:RecordSolve(size, moves, elapsed)
    local xp = (BASE_SOLVE_XP[size] or 45) + (isBest and 25 or 0)
    self.shell:AddPlayerXP(xp)

    local best = self:GetBestRecord(size)
    local bestLine = best and L.RESULT_BEST_LINE_FMT:format(best.moves or 0, Util.FormatTime(best.time or 0)) or "-"

    self.shell:ShowResult({
        title = isBest and L.RESULT_BEST_TITLE or L.RESULT_COMPLETE_TITLE,
        titleColor = isBest and COLORS.gold or COLORS.green,
        detail = L.RESULT_DETAIL_FMT:format(artTitle, size, size, size * size - 1, moves, Util.FormatTime(elapsed), size, size, bestLine),
        showXP = true,
    })
end

if ns.Locale and ns.Locale.OnChange then
    ns.Locale.OnChange(function()
        Tilecraft.name = L.NAME
        Tilecraft.shortDesc = L.SHORT_DESC
        Tilecraft.tutorialOfferBody = L.TUT_OFFER_BODY
        Tilecraft.tutorialCompleteBody = L.TUT_COMPLETE_BODY
        Tilecraft.tutorialGuideText = L.TUT_GUIDE_TEXT
    end)
end

ns.GameBase.Apply(Tilecraft)
Registry:RegisterGame(Tilecraft)
