-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GlyphcraftBoard: Responsive Nonogram renderer, clue strips, crosshair hover, and drag painting.

local _, ns = ...

local concat = table.concat
local floor = math.floor
local max = math.max
local min = math.min

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local FONT_FILE = UI.FONT_FILE
local Util = ns.Util
local Ease = Util.Ease
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

ns.Glyphcraft = ns.Glyphcraft or {}
local L = ns.Glyphcraft.L
local Game = ns.Glyphcraft.Game
local Puzzles = ns.Glyphcraft.Puzzles
local CELL = Game.CELL

local MAX_GRID_SIZE = 15
local ICON_REVEAL_AT = 0.85
local ICON_FADE_DUR = 0.35
local WIN_DELAY = 2.00
local TUT_DELAY = 0.65
local TUT_ICON_DELAY = 1.60

local RIM_EMPTY = { 0.24, 0.29, 0.38, 0.90 }
local RIM_FILLED = { 0.28, 0.96, 0.90, 0.95 }
local RIM_MARKED = { 0.20, 0.24, 0.32, 0.80 }
local RIM_HOVER = { 0.96, 0.84, 0.32, 1.00 }
local MARK_COLOR = { 0.82, 0.42, 0.40 }
local CLUE_ACTIVE = { 0.92, 0.96, 1.00 }
local CLUE_DONE = { 0.28, 0.82, 0.64 }
local FILLED_BG = { 0.14, 0.78, 0.74 }

---@class GlyphcraftBoard
---@field owner GlyphcraftModule
---@field anim GamesAnimator
---@field [string] any
local Board = {}
Board.__index = Board
ns.Glyphcraft.Board = Board

local function FormatRowClue(clues)
    local parts = {}
    for i = 1, #clues do
        parts[i] = tostring(clues[i])
    end
    return concat(parts, " ")
end

local function FormatColClue(clues)
    local parts = {}
    for i = 1, #clues do
        parts[i] = tostring(clues[i])
    end
    return concat(parts, "\n")
end

local function CreateLayers(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.05, 0.06, 0.09, 0.95)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local clueLayer = CreateFrame("Frame", nil, frame)
    clueLayer:SetAllPoints()
    clueLayer:SetFrameLevel(baseLevel + 1)
    b.clueLayer = clueLayer

    local cornerBox = CreateFrame("Frame", nil, clueLayer)
    local cornerBg = cornerBox:CreateTexture(nil, "BACKGROUND")
    cornerBg:SetAllPoints()
    cornerBg:SetColorTexture(0.07, 0.09, 0.13, 0.92)
    UI.AddRim(cornerBox, 0.18, 0.24, 0.32, 0.75, 0)
    local cornerText = UI.MakeText(cornerBox, 12, COLORS.teal)
    cornerText:SetPoint("CENTER", 0, 0)
    b.cornerBox = cornerBox
    b.cornerText = cornerText

    local gridLayer = CreateFrame("Frame", nil, frame)
    gridLayer:SetAllPoints()
    gridLayer:SetFrameLevel(baseLevel + 2)
    b.gridLayer = gridLayer

    local divLayer = CreateFrame("Frame", nil, frame)
    divLayer:SetAllPoints()
    divLayer:SetFrameLevel(baseLevel + 5)
    b.divLayer = divLayer

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 8)
    b.fxLayer = fxLayer

    local revealOverlay = CreateFrame("Frame", nil, frame)
    revealOverlay:SetFrameLevel(baseLevel + 7)
    revealOverlay:Hide()
    local revealShade = revealOverlay:CreateTexture(nil, "BACKGROUND")
    revealShade:SetAllPoints()
    revealShade:SetColorTexture(0.04, 0.05, 0.08, 0.72)

    local revealIconFrame = CreateFrame("Frame", nil, revealOverlay)
    revealIconFrame:SetPoint("CENTER", revealOverlay, "CENTER", 0, 0)
    revealIconFrame:SetSize(96, 96)
    UI.AddRim(revealIconFrame, 0.94, 0.76, 0.28, 0.95, 0)
    local revealIcon = revealIconFrame:CreateTexture(nil, "ARTWORK")
    revealIcon:SetPoint("TOPLEFT", 2, -2)
    revealIcon:SetPoint("BOTTOMRIGHT", -2, 2)
    revealIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.revealOverlay = revealOverlay
    b.revealIconFrame = revealIconFrame
    b.revealIcon = revealIcon
end

local function CreateStrip(parent, alignH, alignV)
    local f = CreateFrame("Frame", nil, parent)
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    f.bg = bg

    local hl = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    hl:SetAllPoints()
    hl:SetColorTexture(0.18, 0.88, 0.84, 0.16)
    hl:Hide()
    f.hl = hl

    local flash = f:CreateTexture(nil, "OVERLAY", nil, 1)
    flash:SetAllPoints()
    flash:SetColorTexture(0.24, 0.96, 0.65, 0.35)
    flash:Hide()
    f.flash = flash

    local fs = UI.MakeText(f, 11, CLUE_ACTIVE)
    if alignH == "RIGHT" then
        fs:SetPoint("RIGHT", f, "RIGHT", -6, 0)
        fs:SetPoint("LEFT", f, "LEFT", 2, 0)
        fs:SetJustifyH("RIGHT")
    else
        fs:SetPoint("BOTTOM", f, "BOTTOM", 0, 4)
        fs:SetPoint("TOP", f, "TOP", 0, -2)
        fs:SetJustifyH("CENTER")
        fs:SetJustifyV(alignV or "BOTTOM")
    end
    f.text = fs
    f.lastFontSize = 11
    return f
end

local function CreateCellButton(b, idx)
    local btn = CreateFrame("Button", nil, b.gridLayer)
    btn._idx = idx

    local bg = btn:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    btn.bg = bg

    local bevel = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
    bevel:SetPoint("TOPLEFT", 1, -1)
    bevel:SetPoint("TOPRIGHT", -1, -1)
    bevel:SetHeight(2)
    bevel:SetColorTexture(1, 1, 1, 0.16)
    bevel:Hide()
    btn.bevel = bevel

    btn.rim = UI.AddRim(btn, RIM_EMPTY[1], RIM_EMPTY[2], RIM_EMPTY[3], RIM_EMPTY[4], { thickness = 1, sublevel = 2 })

    local markText = UI.MakeText(btn, 14, MARK_COLOR)
    markText:SetPoint("CENTER", 0, 0)
    markText:SetText("X")
    markText:Hide()
    btn.markText = markText

    local flashTex = btn:CreateTexture(nil, "OVERLAY", nil, 3)
    flashTex:SetAllPoints()
    flashTex:SetColorTexture(0.24, 0.96, 0.90, 1)
    flashTex:Hide()
    btn.flashTex = flashTex

    btn.lastFontSize = 14

    btn:SetScript("OnMouseDown", function(self, button)
        b:OnCellMouseDown(self._r, self._c, button)
    end)
    btn:SetScript("OnMouseUp", function()
        b:EndDrag()
    end)
    btn:SetScript("OnEnter", function(self)
        b:OnCellEnter(self)
    end)
    btn:SetScript("OnLeave", function(self)
        b:OnCellLeave(self)
    end)

    return btn
end

---@param parentFrame any
---@param owner GlyphcraftModule
---@return GlyphcraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.size = Game.DEFAULT_SIZE
    b.cellSize = 40
    b.gap = 2
    b.time = 0
    b.hoverR = nil
    b.hoverC = nil
    b.hoverBtn = nil
    b.dragBrush = nil
    b.dragButton = nil
    b.dragChanged = false
    b.hintAxis = nil
    b.hintIndex = nil
    b.hintConflict = false
    b.hintTimer = 0
    b.cellButtons = {}
    b.rowStrips = {}
    b.colStrips = {}
    b.hDividers = {}
    b.vDividers = {}
    b.anim = Animator.New()

    CreateLayers(b, parentFrame)
    b.textPool = FX.CreateTextPool(b.fxLayer, 18)

    for r = 1, MAX_GRID_SIZE do
        b.rowStrips[r] = CreateStrip(b.clueLayer, "RIGHT", "MIDDLE")
    end
    for c = 1, MAX_GRID_SIZE do
        b.colStrips[c] = CreateStrip(b.clueLayer, "CENTER", "BOTTOM")
    end
    for i = 1, 2 do
        local hd = b.divLayer:CreateTexture(nil, "ARTWORK", nil, 2)
        hd:SetColorTexture(0.24, 0.86, 0.82, 0.65)
        hd:Hide()
        b.hDividers[i] = hd

        local vd = b.divLayer:CreateTexture(nil, "ARTWORK", nil, 2)
        vd:SetColorTexture(0.24, 0.86, 0.82, 0.65)
        vd:Hide()
        b.vDividers[i] = vd
    end

    return b
end

---@param text string
---@param size? number
---@param color? number[]
function Board:SpawnCenterPopup(text, size, color)
    FX.Popup(self.anim, self.textPool, self.frame, 0, 0, text, size or 22, color or COLORS.goldBright, {
        rise = 32,
        dur = 0.95,
    })
end

---@param game GlyphcraftGame
function Board:BindGame(game)
    self:ClearAllAnimations()
    self.game = game
    self.size = game.size
    self.hoverR = nil
    self.hoverC = nil
    self.hoverBtn = nil
    self.dragBrush = nil
    self.dragButton = nil
    self.dragChanged = false
    self:Resize(self.availW or 560, self.availH or 460)
    self:SyncAll()
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    self.availW = availW
    self.availH = availH

    local g = self.game
    local s = (g and g.size) or self.size or Game.DEFAULT_SIZE
    self.size = s

    local maxRowClues = (g and g.maxRowClues) or 2
    local maxColClues = (g and g.maxColClues) or 2

    local pad = 10
    local gap = (s >= 12) and 1 or 2
    local rowClueW = max(56, min(114, 22 + maxRowClues * 14))
    local colClueH = max(50, min(106, 18 + maxColClues * 13))
    local innerGap = 6

    local maxGridW = max(120, (availW or 560) - pad * 2 - rowClueW - innerGap)
    local maxGridH = max(120, (availH or 460) - pad * 2 - colClueH - innerGap)

    local cellW = floor((maxGridW - (s - 1) * gap) / s)
    local cellH = floor((maxGridH - (s - 1) * gap) / s)
    local cellSize = min(56, max(16, min(cellW, cellH)))
    local gridDim = s * cellSize + (s - 1) * gap

    local contentW = rowClueW + innerGap + gridDim
    local frameW = pad * 2 + contentW
    local frameH = pad * 2 + colClueH + innerGap + gridDim
    local contentLeft = pad

    self.pad = pad
    self.gap = gap
    self.cellSize = cellSize

    self.frame:SetSize(frameW, frameH)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)

    local gridLeft = contentLeft + rowClueW + innerGap
    local gridTop = pad + colClueH + innerGap

    self.cornerBox:SetSize(rowClueW, colClueH)
    self.cornerBox:ClearAllPoints()
    self.cornerBox:SetPoint("TOPLEFT", self.frame, "TOPLEFT", contentLeft, -pad)
    self.cornerText:SetText(("%dx%d"):format(s, s))

    local clueFontSize = max(9, min(14, floor(cellSize * 0.44)))
    for r = 1, MAX_GRID_SIZE do
        local strip = self.rowStrips[r]
        if r <= s then
            local y = gridTop + (r - 1) * (cellSize + gap)
            strip:SetSize(rowClueW, cellSize)
            strip:ClearAllPoints()
            strip:SetPoint("TOPLEFT", self.frame, "TOPLEFT", contentLeft, -y)
            local even = (r % 2) == 0
            strip.bg:SetColorTexture(even and 0.08 or 0.07, even and 0.10 or 0.085, even and 0.14 or 0.12, 0.92)
            if strip.lastFontSize ~= clueFontSize then
                strip.lastFontSize = clueFontSize
                strip.text:SetFont(FONT_FILE, clueFontSize, "OUTLINE")
            end
            strip:Show()
        else
            strip:Hide()
        end
    end

    for c = 1, MAX_GRID_SIZE do
        local strip = self.colStrips[c]
        if c <= s then
            local x = gridLeft + (c - 1) * (cellSize + gap)
            strip:SetSize(cellSize, colClueH)
            strip:ClearAllPoints()
            strip:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -pad)
            local even = (c % 2) == 0
            strip.bg:SetColorTexture(even and 0.08 or 0.07, even and 0.10 or 0.085, even and 0.14 or 0.12, 0.92)
            if strip.lastFontSize ~= clueFontSize then
                strip.lastFontSize = clueFontSize
                strip.text:SetFont(FONT_FILE, clueFontSize, "OUTLINE")
            end
            strip:Show()
        else
            strip:Hide()
        end
    end

    local markFontSize = max(10, floor(cellSize * 0.56))
    local needed = s * s
    for idx = 1, max(needed, #self.cellButtons) do
        local btn = self.cellButtons[idx]
        if idx <= needed then
            if not btn then
                btn = CreateCellButton(self, idx)
                self.cellButtons[idx] = btn
            end
            local r = floor((idx - 1) / s) + 1
            local c = ((idx - 1) % s) + 1
            btn._r = r
            btn._c = c

            local x = gridLeft + (c - 1) * (cellSize + gap)
            local y = gridTop + (r - 1) * (cellSize + gap)
            btn:SetSize(cellSize, cellSize)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", self.gridLayer, "TOPLEFT", x, -y)

            if btn.lastFontSize ~= markFontSize then
                btn.lastFontSize = markFontSize
                btn.markText:SetFont(FONT_FILE, markFontSize, "OUTLINE")
            end
            btn:Show()
        elseif btn then
            btn:Hide()
        end
    end

    -- 5x5 major dividers for 10x10 and 15x15 grids
    for i = 1, 2 do
        local divStep = i * 5
        local hd = self.hDividers[i]
        local vd = self.vDividers[i]
        if s > divStep then
            local divY = gridTop + divStep * cellSize + (divStep - 1) * gap + floor(gap * 0.5)
            hd:ClearAllPoints()
            hd:SetPoint("TOPLEFT", self.frame, "TOPLEFT", contentLeft, -divY)
            hd:SetSize(contentW, 2)
            hd:Show()

            local divX = gridLeft + divStep * cellSize + (divStep - 1) * gap + floor(gap * 0.5)
            vd:ClearAllPoints()
            vd:SetPoint("TOPLEFT", self.frame, "TOPLEFT", divX, -pad)
            vd:SetSize(2, colClueH + innerGap + gridDim)
            vd:Show()
        else
            hd:Hide()
            vd:Hide()
        end
    end

    self.revealOverlay:ClearAllPoints()
    self.revealOverlay:SetPoint("TOPLEFT", self.frame, "TOPLEFT", gridLeft, -gridTop)
    self.revealOverlay:SetSize(gridDim, gridDim)
    local iconDim = min(112, max(48, floor(gridDim * 0.46)))
    self.revealIconFrame:SetSize(iconDim, iconDim)

    if self.game then self:SyncAll() end
end

function Board:SyncCell(r, c)
    local g = self.game
    if not g then return end
    local btn = self.cellButtons[g:CellIndex(r, c)]
    local val = g:GetCell(r, c)
    if not btn or val == nil then return end

    local isWon = g.state == STATE.WON or g.state == STATE.TUTORIAL_DONE
    if val == CELL.FILLED then
        local col = (isWon and g.puzzle and g.puzzle.color) or FILLED_BG
        btn.bg:SetColorTexture(col[1], col[2], col[3], 0.98)
        btn.bevel:Show()
        btn.markText:Hide()
        UI.SetRimColor(btn.rim, (self.hoverR == r and self.hoverC == c) and RIM_HOVER or (isWon and col or RIM_FILLED))
    elseif val == CELL.MARKED then
        btn.bg:SetColorTexture(0.08, 0.09, 0.13, 0.96)
        btn.bevel:Hide()
        btn.markText:SetShown(not isWon)
        UI.SetRimColor(btn.rim, (self.hoverR == r and self.hoverC == c) and RIM_HOVER or RIM_MARKED)
    else
        btn.bg:SetColorTexture(0.14, 0.17, 0.23, 0.96)
        btn.bevel:Hide()
        btn.markText:Hide()
        UI.SetRimColor(btn.rim, (self.hoverR == r and self.hoverC == c) and RIM_HOVER or RIM_EMPTY)
    end
end

function Board:SyncClues()
    local g = self.game
    if not g then return end
    for r = 1, g.size do
        local strip = self.rowStrips[r]
        strip.text:SetText(FormatRowClue(g.rowClues[r]))
        UI.SetTextColor(strip.text, g.rowSatisfied[r] and CLUE_DONE or CLUE_ACTIVE)
    end
    for c = 1, g.size do
        local strip = self.colStrips[c]
        strip.text:SetText(FormatColClue(g.colClues[c]))
        UI.SetTextColor(strip.text, g.colSatisfied[c] and CLUE_DONE or CLUE_ACTIVE)
    end
end

function Board:SyncAll()
    if not self.game then return end
    local s = self.game.size
    local isWon = self.game.state == STATE.WON or self.game.state == STATE.TUTORIAL_DONE
    for r = 1, s do
        for c = 1, s do
            self:SyncCell(r, c)
        end
    end
    for i = 1, 2 do
        local showDiv = (not isWon) and (s > i * 5)
        self.hDividers[i]:SetShown(showDiv)
        self.vDividers[i]:SetShown(showDiv)
    end
    self:SyncClues()
    self:UpdateCrosshair()
end

function Board:UpdateCrosshair()
    local g = self.game
    local s = (g and g.size) or self.size
    local active = g and g.state == STATE.PLAYING
    for r = 1, s do
        self.rowStrips[r].hl:SetShown(active and self.hoverR == r)
    end
    for c = 1, s do
        self.colStrips[c].hl:SetShown(active and self.hoverC == c)
    end
end

function Board:FlashStrip(strip)
    if not strip then return end
    local tex = strip.flash
    local dur = 0.28
    local t = 0
    local function Finish()
        tex:Hide()
        tex:SetAlpha(1)
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            tex:SetColorTexture(0.24, 0.96, 0.65, 0.35 * (1 - Ease.OutQuad(t / dur)))
            tex:Show()
            return false
        end,
        finish = Finish,
    })
end

function Board:FlashCell(r, c, rCol, gCol, bCol, dur)
    if not self.game then return end
    local btn = self.cellButtons[self.game:CellIndex(r, c)]
    if not btn then return end
    local tex = btn.flashTex
    local total = dur or 0.30
    local t = 0
    local function Finish()
        tex:Hide()
        tex:SetAlpha(1)
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= total then
                Finish()
                return true
            end
            tex:SetColorTexture(rCol, gCol, bCol, 0.55 * (1 - Ease.OutQuad(t / total)))
            tex:Show()
            return false
        end,
        finish = Finish,
    })
end

function Board:ShowRevealIcon(iconTex)
    if not iconTex or not self.revealOverlay then return end
    self.revealIcon:SetTexture(iconTex)
    self.revealOverlay:SetAlpha(0)
    self.revealOverlay:Show()

    local overlay = self.revealOverlay
    local t = 0
    local function Finish()
        overlay:SetAlpha(1)
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= ICON_FADE_DUR then
                Finish()
                return true
            end
            overlay:SetAlpha(Ease.OutQuad(t / ICON_FADE_DUR))
            return false
        end,
        finish = Finish,
    })
end

function Board:ClearHintHighlight()
    if self.hintAxis and self.hintIndex then
        local strip = (self.hintAxis == "row") and self.rowStrips[self.hintIndex] or self.colStrips[self.hintIndex]
        if strip then
            strip.flash:Hide()
            strip.flash:SetAlpha(1)
        end
    end
    self.hintAxis = nil
    self.hintIndex = nil
    self.hintConflict = false
    self.hintTimer = 0
end

---@param res table
function Board:ShowHint(res)
    if not res or not res.axis or not res.index then return end
    self:ClearHintHighlight()
    self.hintAxis = res.axis
    self.hintIndex = res.index
    self.hintConflict = (res.kind == "conflict")
    self.hintTimer = 3.5

    if self.hintConflict then
        local fmt = (res.axis == "row") and L.POPUP_CONFLICT_ROW_FMT or L.POPUP_CONFLICT_COL_FMT
        self:SpawnCenterPopup(fmt:format(res.index), 20, COLORS.red)
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
    else
        local fmt = (res.axis == "row") and L.POPUP_HINT_ROW_FMT or L.POPUP_HINT_COL_FMT
        self:SpawnCenterPopup(fmt:format(res.index), 20, COLORS.goldBright)
        Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
    end
end

function Board:HandleActionResult(res)
    if not res then return end
    self:SyncCell(res.r, res.c)
    self:SyncClues()

    if self.hintTimer > 0 then
        if (self.hintAxis == "row" and res.r == self.hintIndex) or (self.hintAxis == "col" and res.c == self.hintIndex) then
            self:ClearHintHighlight()
        end
    end

    if res.rowNewlySatisfied then self:FlashStrip(self.rowStrips[res.r]) end
    if res.colNewlySatisfied then self:FlashStrip(self.colStrips[res.c]) end

    if res.value == CELL.FILLED then
        if res.rowNewlySatisfied or res.colNewlySatisfied then
            Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
        else
            Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
        end
    elseif res.value == CELL.MARKED then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
    else
        Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    end

    if self.owner and self.owner.OnCellChanged then self.owner:OnCellChanged(res) end

    if res.tutorialDone then
        self:EndDrag(true)
        self:SyncAll()
        Addon:PlaySound("QUEST_COMPLETED")
        local tutIcon = self.game and self.game.puzzle and self.game.puzzle.icon
        if tutIcon then self.anim:After(0.50, function()
            self:ShowRevealIcon(tutIcon)
        end) end
        self.anim:After(tutIcon and TUT_ICON_DELAY or TUT_DELAY, function()
            if self.owner and self.owner.OnTutorialStepDone then self.owner:OnTutorialStepDone() end
        end)
        return
    end

    if res.won then
        self:EndDrag(true)
        self:SyncAll()
        local puzzle = self.game and self.game.puzzle
        local name = Puzzles.GetName(puzzle)
        local winCol = (puzzle and puzzle.color) or COLORS.goldBright
        Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")
        self.anim:After(ICON_REVEAL_AT, function()
            if puzzle and puzzle.icon then self:ShowRevealIcon(puzzle.icon) end
            self:SpawnCenterPopup(L.POPUP_SOLVED_FMT:format(name), 24, winCol)
        end)
        self.anim:After(WIN_DELAY, function()
            if self.owner and self.owner.OnPuzzleSolved then self.owner:OnPuzzleSolved() end
        end)
    end
end

---@param r integer
---@param c integer
---@param button string
function Board:OnCellMouseDown(r, c, button)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or not r or not c then return end
    if self.anim:HasTimers() then return end

    local res, mode = g:StartBrush(r, c, button)
    if res and mode then
        self.dragBrush = mode
        self.dragButton = button
        self.dragChanged = true
        self:HandleActionResult(res)
    end
end

function Board:EndDrag(skipNotify)
    local changed = self.dragChanged
    self.dragBrush = nil
    self.dragButton = nil
    self.dragChanged = false
    if changed and not skipNotify and self.owner and self.owner.OnStrokeEnd then self.owner:OnStrokeEnd() end
end

function Board:OnCellEnter(btn)
    local prevR, prevC = self.hoverR, self.hoverC
    self.hoverR = btn._r
    self.hoverC = btn._c
    self.hoverBtn = btn
    if prevR and prevC then self:SyncCell(prevR, prevC) end
    self:SyncCell(btn._r, btn._c)
    self:UpdateCrosshair()

    local g = self.game
    if self.dragBrush and self.dragButton and g and g.state == STATE.PLAYING and not self.anim:HasTimers() then
        if IsMouseButtonDown and IsMouseButtonDown(self.dragButton) then
            local res = g:ApplyBrush(btn._r, btn._c, self.dragBrush)
            if res then
                self.dragChanged = true
                self:HandleActionResult(res)
            end
        else
            self:EndDrag()
        end
    end
end

function Board:OnCellLeave(btn)
    if self.hoverBtn == btn then
        local prevR, prevC = self.hoverR, self.hoverC
        self.hoverR = nil
        self.hoverC = nil
        self.hoverBtn = nil
        if prevR and prevC then self:SyncCell(prevR, prevC) end
        self:UpdateCrosshair()
    end
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    self.anim:Update(dt)

    if self.dragBrush and self.dragButton and IsMouseButtonDown and not IsMouseButtonDown(self.dragButton) then self:EndDrag() end

    if self.hintTimer > 0 then
        self.hintTimer = self.hintTimer - dt
        if self.hintTimer <= 0 then
            self:ClearHintHighlight()
        else
            local strip = (self.hintAxis == "row") and self.rowStrips[self.hintIndex] or self.colStrips[self.hintIndex]
            if strip then
                local pulse = Ease.Pulse(self.time, 7, 0.36, 0.24)
                if self.hintConflict then
                    strip.flash:SetColorTexture(1.00, 0.36, 0.32, pulse)
                else
                    strip.flash:SetColorTexture(0.98, 0.80, 0.24, pulse)
                end
                strip.flash:Show()
            end
        end
    end

    local g = self.game
    local step = g and g.tutorialStep
    if g and g.isTutorial and g.state == STATE.PLAYING and step then
        local pulse = Ease.Pulse(self.time, 5, 0.22, 0.18)
        if step.highlightCells then
            local isMark = step.requireMode == Game.BRUSH.MARK
            for _, pos in ipairs(step.highlightCells) do
                local r, c = pos[1], pos[2]
                local cur = g:GetCell(r, c)
                local btn = self.cellButtons[g:CellIndex(r, c)]
                if btn then
                    if (isMark and cur ~= CELL.MARKED) or (not isMark and cur ~= CELL.FILLED) then
                        if isMark then
                            btn.flashTex:SetColorTexture(0.96, 0.76, 0.24, pulse)
                        else
                            btn.flashTex:SetColorTexture(0.24, 0.96, 0.90, pulse)
                        end
                        btn.flashTex:Show()
                    else
                        btn.flashTex:Hide()
                    end
                end
            end
        end
        local cluePulse = Ease.Pulse(self.time, 5, 0.24, 0.16)
        if step.highlightRowClues then
            for _, r in ipairs(step.highlightRowClues) do
                local strip = self.rowStrips[r]
                if strip then
                    strip.flash:SetColorTexture(0.96, 0.78, 0.24, cluePulse)
                    strip.flash:Show()
                end
            end
        end
        if step.highlightColClues then
            for _, c in ipairs(step.highlightColClues) do
                local strip = self.colStrips[c]
                if strip then
                    strip.flash:SetColorTexture(0.96, 0.78, 0.24, cluePulse)
                    strip.flash:Show()
                end
            end
        end
    end
end

function Board:ClearAllAnimations()
    self.anim:Clear()
    self.dragBrush = nil
    self.dragButton = nil
    self.dragChanged = false
    self:ClearHintHighlight()
    if self.revealOverlay then
        self.revealOverlay:Hide()
        self.revealOverlay:SetAlpha(1)
    end
    for _, btn in ipairs(self.cellButtons) do
        btn.flashTex:Hide()
        btn.flashTex:SetAlpha(1)
    end
    for _, strip in ipairs(self.rowStrips) do
        strip.flash:Hide()
        strip.flash:SetAlpha(1)
    end
    for _, strip in ipairs(self.colStrips) do
        strip.flash:Hide()
        strip.flash:SetAlpha(1)
    end
end

function Board:FinishAndSnap()
    self.anim:FinishAll()
    self:EndDrag(true)
    self:ClearHintHighlight()
    if self.revealOverlay then
        self.revealOverlay:Hide()
        self.revealOverlay:SetAlpha(1)
    end
    for _, btn in ipairs(self.cellButtons) do
        btn.flashTex:Hide()
        btn.flashTex:SetAlpha(1)
    end
    for _, strip in ipairs(self.rowStrips) do
        strip.flash:Hide()
        strip.flash:SetAlpha(1)
    end
    for _, strip in ipairs(self.colStrips) do
        strip.flash:Hide()
        strip.flash:SetAlpha(1)
    end
    self:SyncAll()
end
