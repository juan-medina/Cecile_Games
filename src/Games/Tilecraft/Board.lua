-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TilecraftBoard: Responsive board renderer, UV-sliced tile visuals, tweens, and click/drag input.

local _, ns = ...

local abs = math.abs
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

ns.Tilecraft = ns.Tilecraft or {}
local L = ns.Tilecraft.L
local Game = ns.Tilecraft.Game

local SLIDE_DURATION = 0.11
local TUT_CYCLE_DUR = 1.1
local DEFAULT_RIM_COLOR = { 0.04, 0.05, 0.08, 0.95 }
local WON_RIM_COLOR = { 0.98, 0.82, 0.28, 0.70 }
local HOVER_RIM_COLOR = { 0.22, 0.94, 0.88, 0.95 }
local MAX_TILES = Game.MAX_SIZE * Game.MAX_SIZE

---@class TilecraftBoard
---@field owner TilecraftModule
---@field [string] any
local Board = {}
Board.__index = Board
ns.Tilecraft.Board = Board

local function CreateLayers(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    frame:SetSize(b.boardSize, b.boardSize)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.05, 0.06, 0.09, 0.95)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.75, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local bgLayer = CreateFrame("Frame", nil, frame)
    bgLayer:SetAllPoints()
    bgLayer:SetFrameLevel(baseLevel + 1)

    local emptySlot = CreateFrame("Frame", nil, bgLayer)
    emptySlot:SetSize(b.cellSize, b.cellSize)
    local emptyBg = emptySlot:CreateTexture(nil, "BACKGROUND")
    emptyBg:SetAllPoints()
    emptyBg:SetColorTexture(0.025, 0.03, 0.05, 0.98)
    emptySlot.rim = UI.AddRim(emptySlot, 0.14, 0.78, 0.72, 0.25, { layer = "ARTWORK", sublevel = 1 })
    b.emptySlot = emptySlot

    local pieceLayer = CreateFrame("Frame", nil, frame)
    pieceLayer:SetAllPoints()
    pieceLayer:SetClipsChildren(true)
    pieceLayer:SetFrameLevel(baseLevel + 3)
    pieceLayer:EnableMouse(true)
    pieceLayer:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then b:OnMouseDown() end
    end)
    pieceLayer:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then b:OnMouseUp() end
    end)
    b.pieceLayer = pieceLayer

    local vTile = CreateFrame("Frame", nil, pieceLayer)
    vTile:SetFrameLevel(baseLevel + 4)
    vTile:Hide()
    vTile.tex = vTile:CreateTexture(nil, "ARTWORK", nil, 0)
    vTile.tex:SetAllPoints()
    vTile.rim = UI.AddRim(vTile, 0.98, 0.82, 0.28, 0.95, { sublevel = 2 })
    b.victoryTile = vTile

    local peekFrame = CreateFrame("Frame", nil, frame)
    peekFrame:SetAllPoints()
    peekFrame:SetFrameLevel(baseLevel + 6)
    peekFrame:Hide()
    peekFrame.tex = peekFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    peekFrame.tex:SetAllPoints()
    local peekBanner = peekFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    peekBanner:SetPoint("TOP", peekFrame, "TOP", 0, -8)
    peekBanner:SetSize(110, 22)
    peekBanner:SetColorTexture(0.05, 0.06, 0.09, 0.82)
    local peekText = UI.MakeText(peekFrame, 11, 0.22, 0.94, 0.88)
    peekText:SetPoint("CENTER", peekBanner, "CENTER", 0, 0)
    peekText:SetText(L.FULL_IMAGE)
    b.peekText = peekText
    b.peekFrame = peekFrame

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 8)
    b.fxLayer = fxLayer

    local tutTarget = CreateFrame("Frame", nil, fxLayer)
    tutTarget:Hide()
    tutTarget.rim = UI.AddRim(tutTarget, 0.18, 0.90, 0.85, 0.55, { thickness = 2, sublevel = 2 })
    b.tutTarget = tutTarget

    local tutHighlight = CreateFrame("Frame", nil, fxLayer)
    tutHighlight:Hide()
    tutHighlight.rim = UI.AddRim(tutHighlight, 0.30, 0.98, 0.92, 0.95, { thickness = 2, sublevel = 3 })
    b.tutHighlight = tutHighlight

    local tutDot = fxLayer:CreateTexture(nil, "OVERLAY", nil, 4)
    tutDot:SetSize(18, 18)
    tutDot:SetColorTexture(0.30, 0.98, 0.92, 0.95)
    tutDot:Hide()
    b.tutDot = tutDot
end

---@param parentFrame any
---@param owner TilecraftModule
---@return TilecraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.boardSize = 360
    b.cellSize = 120
    b.size = Game.DEFAULT_SIZE
    b.showNumbers = false
    b.peekActive = false
    b.tileWidgets = {}
    b.anim = Animator.New()
    b.drag = nil
    b.lastHoverKey = nil
    b.wonPending = false
    b.tutCycle = 0
    b.time = 0
    b.tutAnchored = false

    CreateLayers(b, parentFrame)
    b.textPool = FX.CreateTextPool(b.fxLayer, 20)

    for id = 1, MAX_TILES do
        local w = CreateFrame("Frame", nil, b.pieceLayer)
        w:Hide()
        w.tex = w:CreateTexture(nil, "ARTWORK", nil, 0)
        w.tex:SetPoint("TOPLEFT", 1, -1)
        w.tex:SetPoint("BOTTOMRIGHT", -1, 1)

        w.hoverTint = w:CreateTexture(nil, "ARTWORK", nil, 1)
        w.hoverTint:SetPoint("TOPLEFT", 1, -1)
        w.hoverTint:SetPoint("BOTTOMRIGHT", -1, 1)
        w.hoverTint:SetColorTexture(0.18, 0.92, 0.86, 0.16)
        w.hoverTint:Hide()

        w.rim = UI.AddRim(w, DEFAULT_RIM_COLOR[1], DEFAULT_RIM_COLOR[2], DEFAULT_RIM_COLOR[3], DEFAULT_RIM_COLOR[4], { sublevel = 1 })

        w.numBg = w:CreateTexture(nil, "OVERLAY", nil, 2)
        w.numBg:SetPoint("TOPLEFT", 4, -4)
        w.numBg:SetSize(22, 18)
        w.numBg:SetColorTexture(0.04, 0.05, 0.08, 0.82)
        w.numBg:Hide()

        w.numText = UI.MakeText(w, 11, COLORS.white)
        w.numText:SetPoint("CENTER", w.numBg, "CENTER", 0, 0)
        w.numText:Hide()

        w.r, w.c, w.tileId = 1, 1, id
        b.tileWidgets[id] = w
    end

    return b
end

function Board:CellCenter(r, c)
    local cs = self.cellSize
    return (c - 0.5) * cs, -(r - 0.5) * cs
end

function Board:PlaceWidget(region, r, c, w, h)
    local x, y = self:CellCenter(r, c)
    if w and h then region:SetSize(w, h) end
    region:ClearAllPoints()
    region:SetPoint("CENTER", self.frame, "TOPLEFT", x, y)
end

function Board:ApplyTileArt(widget, tileId, size, art)
    if not art or not art.file then return end
    local du = (art.u1 - art.u0) / size
    local dv = (art.v1 - art.v0) / size
    local sr, sc = self.game:IndexToRC(tileId)
    widget.tex:SetTexture(art.file)
    widget.tex:SetTexCoord(art.u0 + (sc - 1) * du, art.u0 + sc * du, art.v0 + (sr - 1) * dv, art.v0 + sr * dv)
end

function Board:SetShowNumbers(show)
    self.showNumbers = show and true or false
    self:RefreshNumberBadges()
end

function Board:SetPeek(enabled)
    if not self.game or not self.game.art or self.game.isTutorial or self.game.state == STATE.WON then
        self.peekActive = false
        self.peekFrame:Hide()
        return
    end
    self.peekActive = enabled and true or false
    if self.peekActive then
        local art = self.game and self.game.art
        if not art then return end
        self.peekFrame.tex:SetTexture(art.file)
        self.peekFrame.tex:SetTexCoord(art.u0, art.u1, art.v0, art.v1)
        self.peekFrame:Show()
    else
        self.peekFrame:Hide()
    end
end

function Board:RefreshNumberBadges()
    local g = self.game
    if not g then return end
    local show = self.showNumbers
    if g.isTutorial and g.tutorialStep and g.tutorialStep.showNumbers ~= nil then show = g.tutorialStep.showNumbers end
    if g.state == STATE.WON then show = false end

    local total = g.size * g.size
    local badgeSize = max(16, min(24, floor(self.cellSize * 0.28)))
    local fontSize = max(9, min(13, floor(badgeSize * 0.54)))

    for id = 1, total - 1 do
        local w = self.tileWidgets[id]
        if w then
            if show then
                local sr, sc = g:IndexToRC(id)
                -- Positions are floats mid-tween, so round to nearest integer cell
                local atHome = (floor(w.r + 0.5) == sr and floor(w.c + 0.5) == sc)
                w.numBg:SetSize(badgeSize + 4, badgeSize)
                w.numText:SetFont(FONT_FILE, fontSize, "OUTLINE")
                w.numText:SetText(tostring(id))
                UI.SetTextColor(w.numText, atHome and COLORS.green or COLORS.white)
                w.numBg:Show()
                w.numText:Show()
            else
                w.numBg:Hide()
                w.numText:Hide()
            end
        end
    end
end

function Board:TintAllTiles(slidableSet)
    local g = self.game
    local total = (g and g.size or self.size) ^ 2
    local baseRim = (g and g.state == STATE.WON) and WON_RIM_COLOR or DEFAULT_RIM_COLOR
    for id = 1, total - 1 do
        local w = self.tileWidgets[id]
        if w and w:IsShown() then
            if slidableSet and slidableSet[id] then
                w.hoverTint:Show()
                UI.SetRimColor(w.rim, HOVER_RIM_COLOR)
            else
                w.hoverTint:Hide()
                UI.SetRimColor(w.rim, baseRim)
            end
        end
    end
end

function Board:LayoutAll()
    local g = self.game
    local size = (g and g.size) or self.size or Game.DEFAULT_SIZE
    self.size = size
    self.cellSize = self.boardSize / size
    local cs = self.cellSize

    if g then
        local er, ec = g:IndexToRC(g.emptyIdx)
        self:PlaceWidget(self.emptySlot, er, ec, cs, cs)
        self.emptySlot:Show()

        local total = size * size
        for id = 1, total - 1 do
            local w = self.tileWidgets[id]
            if w and w:IsShown() then self:PlaceWidget(w, w.r, w.c, cs, cs) end
        end
        if self.victoryTile:IsShown() then self:PlaceWidget(self.victoryTile, size, size, cs, cs) end
    end

    self.tutAnchored = false
    self:RefreshNumberBadges()
end

function Board:RefreshLocale()
    if self.peekText then self.peekText:SetText(L.FULL_IMAGE) end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or not availH then return end
    local usable = min(availW - 24, availH - 24)
    self.boardSize = max(180, floor(usable))
    self.frame:SetSize(self.boardSize, self.boardSize)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
    self:LayoutAll()
end

function Board:ClearAllAnimations()
    self.anim:Clear()
    self.drag = nil
    self.lastHoverKey = nil
    self.wonPending = false
    self.tutAnchored = false
    self:SetPeek(false)
end

function Board:FinishAndSnap()
    self.drag = nil
    self.anim:FinishAll()
    self:LayoutAll()
end

---@param game TilecraftGame
function Board:BindGame(game)
    self:ClearAllAnimations()
    self.game = game
    self.size = game.size

    for id = 1, MAX_TILES do
        self.tileWidgets[id]:Hide()
    end
    self.victoryTile:Hide()
    self.tutHighlight:Hide()
    self.tutTarget:Hide()
    self.tutDot:Hide()

    local size = game.size
    local total = size * size
    local art = game.art

    for idx = 1, total do
        local tileId = game.tiles[idx]
        if tileId and tileId > 0 then
            local r, c = game:IndexToRC(idx)
            local w = self.tileWidgets[tileId]
            w.r, w.c = r, c
            w.hoverTint:Hide()
            UI.SetRimColor(w.rim, DEFAULT_RIM_COLOR)
            self:ApplyTileArt(w, tileId, size, art)
            w:Show()
        end
    end

    if art and art.file then self:ApplyTileArt(self.victoryTile, total, size, art) end

    self:LayoutAll()
end

function Board:CursorToGrid()
    if not self.frame:IsShown() then return nil end
    local scale = self.frame:GetEffectiveScale()
    if not scale or scale <= 0 then return nil end
    local cx, cy = GetCursorPosition()
    cx = cx / scale
    cy = cy / scale
    local left, top = self.frame:GetLeft(), self.frame:GetTop()
    if not left or not top then return nil end

    -- Screen Y grows upward; board rows grow downward from TOPLEFT
    local cs = self.cellSize
    local c = floor((cx - left) / cs) + 1
    local r = floor((top - cy) / cs) + 1
    return r, c, cx, cy
end

function Board:StartSlideTweens(moved)
    local t = 0
    local done = false
    local function Finish()
        if done then return end
        done = true
        for _, m in ipairs(moved) do
            local w = self.tileWidgets[m.tileId]
            if w then
                w.r, w.c = m.toR, m.toC
                self:PlaceWidget(w, w.r, w.c, self.cellSize, self.cellSize)
            end
        end
        self:RefreshNumberBadges()
    end
    self.anim:Add({
        update = function(dt)
            if done then return true end
            t = t + dt
            local p = min(1, t / SLIDE_DURATION)
            local e = Ease.OutCubic(p)
            for _, m in ipairs(moved) do
                local w = self.tileWidgets[m.tileId]
                if w then
                    w.r = m.fromR + (m.toR - m.fromR) * e
                    w.c = m.fromC + (m.toC - m.fromC) * e
                    self:PlaceWidget(w, w.r, w.c, self.cellSize, self.cellSize)
                end
            end
            if p >= 1 then
                Finish()
                return true
            end
            return false
        end,
        finish = Finish,
    })
end

function Board:TrySlide(r, c)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or self.wonPending then return false end

    self.anim:FinishAll()

    local res = g:SlideAt(r, c)
    if not res then return false end

    local er, ec = g:IndexToRC(g.emptyIdx)
    self:PlaceWidget(self.emptySlot, er, ec, self.cellSize, self.cellSize)

    for _, m in ipairs(res.moved) do
        local w = self.tileWidgets[m.tileId]
        if w then
            w.hoverTint:Hide()
            UI.SetRimColor(w.rim, DEFAULT_RIM_COLOR)
        end
    end
    self.lastHoverKey = nil

    self:StartSlideTweens(res.moved)
    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    self.owner:OnSlideMove()

    if res.won then self:StartVictoryReveal() end
    return true
end

function Board:StartVictoryReveal()
    local g = self.game
    if not g then return end
    self:SetPeek(false)
    self.wonPending = true
    local dur = g.isTutorial and 0.85 or 1.15
    local size = g.size

    self.victoryTile:SetAlpha(0)
    self:PlaceWidget(self.victoryTile, size, size, self.cellSize, self.cellSize)
    self.victoryTile:Show()

    self:TintAllTiles(nil)
    self:RefreshNumberBadges()

    local t = 0
    self.anim:Add({
        update = function(dt)
            t = t + dt
            -- Wait 0.08s, then fade in the final tile over 0.32s
            local fadeP = Util.Clamp((t - 0.08) / 0.32, 0, 1)
            self.victoryTile:SetAlpha(fadeP)
            return fadeP >= 1
        end,
        finish = function()
            self.victoryTile:SetAlpha(1)
        end,
    })

    self:SpawnCenterPopup(g.isTutorial and L.POPUP_NICE or L.POPUP_PUZZLE_COMPLETE, 24, COLORS.goldBright)
    Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")

    self.anim:After(dur, function()
        self.wonPending = false
        if g.isTutorial then
            self.owner:OnTutorialStepDone()
        else
            self.owner:OnPuzzleSolved()
        end
    end, "won")
end

function Board:OnMouseDown()
    if not self.game or self.game.state ~= STATE.PLAYING or self.peekActive or self.wonPending then return end
    local r, c, cx, cy = self:CursorToGrid()
    if not r or r < 1 or r > self.size or c < 1 or c > self.size then return end
    self.drag = { r = r, c = c, startX = cx, startY = cy }
end

function Board:OnMouseUp()
    if self.drag then
        self:TrySlide(self.drag.r, self.drag.c)
        self.drag = nil
    end
end

function Board:SpawnPopup(row, col, text, fontSize, color)
    local x, y = self:CellCenter(row, col)
    FX.Popup(self.anim, self.textPool, self.frame, x, y, text, fontSize or 20, color, {
        point = "TOPLEFT",
        rise = self.cellSize * 0.45,
        dur = 1.1,
        fadeStart = 0,
    })
end

---@param text string
---@param fontSize? number
---@param color? number[]
function Board:SpawnCenterPopup(text, fontSize, color)
    local mid = (self.size or Game.DEFAULT_SIZE) * 0.5 + 0.5
    self:SpawnPopup(mid, mid, text, fontSize, color)
end

function Board:UpdateHoverHighlight()
    local g = self.game
    local canHighlight = g and g.state == STATE.PLAYING and not self.peekActive and not self.wonPending and MouseIsOver(self.pieceLayer)
    local hr, hc
    if canHighlight then
        hr, hc = self:CursorToGrid()
        if not hr or hr < 1 or hr > g.size or hc < 1 or hc > g.size then
            hr, hc = nil, nil
        end
    end

    local key = (hr and hc) and (hr * 16 + hc) or (g and g.state == STATE.WON and -1 or 0)
    if key == self.lastHoverKey then return end
    self.lastHoverKey = key

    if hr and hc then
        self:TintAllTiles(g:GetSlidableTiles(hr, hc))
    else
        self:TintAllTiles(nil)
    end
end

function Board:UpdateDrag()
    if not self.drag then return end
    if not IsMouseButtonDown("LeftButton") then
        self:TrySlide(self.drag.r, self.drag.c)
        self.drag = nil
        return
    end
    local _, _, cx, cy = self:CursorToGrid()
    if not cx or not cy then return end
    local dx = cx - self.drag.startX
    local dy = cy - self.drag.startY
    local thresh = self.cellSize * 0.22
    if abs(dx) > thresh or abs(dy) > thresh then
        local ok, dr, dc = self.game:CanSlide(self.drag.r, self.drag.c)
        -- Project drag vector onto slide direction (negating dy because screen Y is inverted vs row)
        if ok and (dx * dc + -dy * dr) > thresh * 0.5 then
            self:TrySlide(self.drag.r, self.drag.c)
            self.drag = nil
        end
    end
end

function Board:UpdateTutorialGuide(dt)
    local g = self.game
    local step = g and g.isTutorial and g.tutorialStep
    local reqIdx = step and step.requireIdx
    local targetR = step and step.targetR
    local targetC = step and step.targetC
    local showTut = g and g.state == STATE.PLAYING and not self.wonPending and reqIdx and targetR and targetC
    if not showTut or not reqIdx or not targetR or not targetC then
        self.tutHighlight:Hide()
        self.tutTarget:Hide()
        self.tutDot:Hide()
        self.tutAnchored = false
        return
    end

    local hr, hc = g:IndexToRC(reqIdx)
    if self.tutAnchored ~= step then
        self.tutAnchored = step
        local cs = self.cellSize
        self:PlaceWidget(self.tutHighlight, hr, hc, cs, cs)
        self:PlaceWidget(self.tutTarget, targetR, targetC, cs - 4, cs - 4)
    end

    local pulse = Ease.Pulse(self.time, 6, 0.55, 0.40)
    UI.SetRimColor(self.tutHighlight.rim, 0.30, 0.98, 0.92, pulse)
    self.tutHighlight:Show()
    UI.SetRimColor(self.tutTarget.rim, 0.18, 0.90, 0.85, pulse * 0.65)
    self.tutTarget:Show()

    self.tutCycle = (self.tutCycle + dt) % TUT_CYCLE_DUR
    local p = self.tutCycle / TUT_CYCLE_DUR
    local u = Ease.Smooth(p)
    local dotR = hr + (targetR - hr) * u
    local dotC = hc + (targetC - hc) * u
    self:PlaceWidget(self.tutDot, dotR, dotC)
    -- Fade out over final 15% of cycle
    self.tutDot:SetAlpha(p < 0.85 and 0.95 or (1 - (p - 0.85) / 0.15))
    self.tutDot:Show()
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    self.anim:Update(dt)
    self:UpdateDrag()
    self:UpdateHoverHighlight()
    self:UpdateTutorialGuide(dt)
end
