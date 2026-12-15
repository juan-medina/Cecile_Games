-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- PeakcraftBoard: Responsive TriPeaks card renderer, pooled flight/FX animations, and tutorial highlights.

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min
local sin = math.sin

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local FONT_FILE = UI.FONT_FILE
local Util = ns.Util
local Ease = Util.Ease
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

ns.Peakcraft = ns.Peakcraft or {}
local L = ns.Peakcraft.L
local Game = ns.Peakcraft.Game

local Tex = Util.MediaPath("Peakcraft")

local TEX_CARD_FRONT = Tex("card_front")
local TEX_CARD_BACK = Tex("card_back")
local TEX_WILD = Tex("wild_hearth")
local TEX_GLOW = Tex("glow")

local SUIT_TEX = {
    [1] = Tex("suit_flame"),
    [2] = Tex("suit_frost"),
    [3] = Tex("suit_sun"),
    [4] = Tex("suit_moon"),
}

local SUIT_COLORS = {
    [1] = { 0.86, 0.20, 0.16 }, -- Flame Crimson
    [2] = { 0.14, 0.56, 0.88 }, -- Frost Cyan-Blue
    [3] = { 0.82, 0.48, 0.08 }, -- Sun Amber
    [4] = { 0.48, 0.30, 0.84 }, -- Moon Violet
}

local RIM_CARD_PLAYABLE = { 0.24, 0.94, 0.88, 0.90 }
local RIM_CARD_IDLE = { 0.30, 0.26, 0.20, 0.55 }
local RIM_CARD_BACK = { 0.80, 0.66, 0.28, 0.70 }
local RIM_CARD_HOVER = { 1.00, 0.86, 0.28, 1.00 }
local RIM_HINT = { 1.00, 0.86, 0.25, 1.00 }
local RIM_WILD = { 0.22, 0.92, 0.88, 0.95 }
local TRANSPARENT = { 0, 0, 0, 0 }

local WIN_DELAY = 0.85
local LOSS_DELAY = 0.85
local TUT_DELAY = 0.65
local FLIGHT_DUR = 0.18

---@class PeakcraftBoard
---@field owner PeakcraftModule
---@field anim GamesAnimator
---@field [string] any
local Board = {}
Board.__index = Board
ns.Peakcraft.Board = Board

local function CreateCardVisual(parent, isButton)
    local f = CreateFrame(isButton and "Button" or "Frame", nil, parent)
    f.bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    f.bg:SetAllPoints()
    f.bg:SetTexture(TEX_CARD_FRONT)

    f.rim = UI.AddRim(f, 0, 0, 0, 0, { thickness = 2, sublevel = 4 })
    UI.SetRimColor(f.rim, TRANSPARENT)

    f.glow = f:CreateTexture(nil, "OVERLAY", nil, 3)
    f.glow:SetPoint("TOPLEFT", -6, 6)
    f.glow:SetPoint("BOTTOMRIGHT", 6, -6)
    f.glow:SetTexture(TEX_GLOW)
    f.glow:SetBlendMode("ADD")
    f.glow:Hide()

    f.rankTop = f:CreateFontString(nil, "OVERLAY", nil, 2)
    f.rankTop:SetFont(FONT_FILE, 14, "OUTLINE")
    f.rankTop:SetPoint("TOPLEFT", 5, -4)
    f.rankTop:SetJustifyH("LEFT")

    f.miniSuit = f:CreateTexture(nil, "ARTWORK", nil, 2)
    f.miniSuit:SetPoint("TOPRIGHT", -5, -5)

    f.centerSuit = f:CreateTexture(nil, "ARTWORK", nil, 1)
    f.centerSuit:SetPoint("CENTER", 0, -2)

    f.rankBot = f:CreateFontString(nil, "OVERLAY", nil, 2)
    f.rankBot:SetFont(FONT_FILE, 12, "OUTLINE")
    f.rankBot:SetPoint("BOTTOMRIGHT", -5, 4)
    f.rankBot:SetJustifyH("RIGHT")

    return f
end

local function PaintCardVisual(w, card, cardW)
    if not card then
        w:Hide()
        return
    end

    local rankSize = max(11, min(18, floor(cardW * 0.25)))
    local botSize = max(10, min(15, floor(cardW * 0.21)))
    local miniSz = max(10, min(18, floor(cardW * 0.24)))
    local centerSz = max(22, min(42, floor(cardW * 0.56)))

    w.miniSuit:SetSize(miniSz, miniSz)
    w.centerSuit:SetSize(centerSz, centerSz)
    w.rankTop:SetFont(FONT_FILE, rankSize, "OUTLINE")
    w.rankBot:SetFont(FONT_FILE, botSize, "OUTLINE")

    if card.isWild then
        w.bg:SetTexture(TEX_CARD_FRONT)
        w.bg:SetVertexColor(0.82, 0.96, 1.00, 1.0)
        w.rankTop:SetText("W")
        w.rankTop:SetTextColor(0.12, 0.65, 0.72)
        w.rankBot:SetText("W")
        w.rankBot:SetTextColor(0.12, 0.65, 0.72)
        w.miniSuit:SetTexture(TEX_WILD)
        w.miniSuit:Show()
        w.centerSuit:SetTexture(TEX_WILD)
        w.centerSuit:Show()
        UI.SetRimColor(w.rim, RIM_WILD)
        w:Show()
        return
    end

    if not card.faceUp then
        w.bg:SetTexture(TEX_CARD_BACK)
        w.bg:SetVertexColor(1, 1, 1, 1)
        w.rankTop:SetText("")
        w.rankBot:SetText("")
        w.miniSuit:Hide()
        w.centerSuit:Hide()
        UI.SetRimColor(w.rim, RIM_CARD_BACK)
        w:Show()
        return
    end

    local sc = SUIT_COLORS[card.suit] or SUIT_COLORS[1]
    local stex = SUIT_TEX[card.suit] or SUIT_TEX[1]
    local rStr = Game.FormatRank(card.rank)

    w.bg:SetTexture(TEX_CARD_FRONT)
    w.bg:SetVertexColor(1, 1, 1, 1)
    w.rankTop:SetText(rStr)
    w.rankTop:SetTextColor(sc[1], sc[2], sc[3])
    w.rankBot:SetText(rStr)
    w.rankBot:SetTextColor(sc[1], sc[2], sc[3])
    w.miniSuit:SetTexture(stex)
    w.miniSuit:Show()
    w.centerSuit:SetTexture(stex)
    w.centerSuit:Show()
    w:Show()
end

local function CreateLayers(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.06, 0.08, 0.11, 0.96)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local tableauLayer = CreateFrame("Frame", nil, frame)
    tableauLayer:SetAllPoints()
    tableauLayer:SetFrameLevel(baseLevel + 2)
    b.tableauLayer = tableauLayer

    local trayLayer = CreateFrame("Frame", nil, frame)
    trayLayer:SetAllPoints()
    trayLayer:SetFrameLevel(baseLevel + 10)
    b.trayLayer = trayLayer

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 16)
    b.fxLayer = fxLayer

    local tutBanner = UI.MakeText(fxLayer, 16, 0.24, 0.96, 0.90)
    tutBanner:SetPoint("TOP", frame, "TOP", 0, -10)
    tutBanner:Hide()
    b.tutBanner = tutBanner
end

local function CreateTableauButtons(b)
    local baseLevel = b.tableauLayer:GetFrameLevel()
    b.slotButtons = {}
    for i = 1, Game.TABLEAU_COUNT do
        local slot = Game.LAYOUT[i]
        local btn = CreateCardVisual(b.tableauLayer, true)
        btn:SetFrameLevel(baseLevel + slot.row * 2)
        btn._idx = i

        btn:SetScript("OnClick", function()
            b:OnCardClicked(i)
        end)
        btn:SetScript("OnEnter", function()
            b:OnCardEnter(i)
        end)
        btn:SetScript("OnLeave", function()
            b:OnCardLeave(i)
        end)
        btn:Hide()
        b.slotButtons[i] = btn
    end
end

local function CreateTrayWidgets(b)
    local tray = b.trayLayer

    local stockLabel = UI.MakeText(tray, 10, COLORS.muted)
    stockLabel:SetText(L.STOCK_LABEL)
    b.stockLabel = stockLabel

    local stockBtn = CreateFrame("Button", nil, tray)
    stockBtn.bg = stockBtn:CreateTexture(nil, "BACKGROUND", nil, 0)
    stockBtn.bg:SetAllPoints()
    stockBtn.bg:SetTexture(TEX_CARD_BACK)
    stockBtn.rim = UI.AddRim(stockBtn, RIM_CARD_BACK[1], RIM_CARD_BACK[2], RIM_CARD_BACK[3], RIM_CARD_BACK[4], { thickness = 2, sublevel = 4 })
    stockBtn.glow = stockBtn:CreateTexture(nil, "OVERLAY", nil, 3)
    stockBtn.glow:SetPoint("TOPLEFT", -6, 6)
    stockBtn.glow:SetPoint("BOTTOMRIGHT", 6, -6)
    stockBtn.glow:SetTexture(TEX_GLOW)
    stockBtn.glow:SetBlendMode("ADD")
    stockBtn.glow:Hide()
    stockBtn.countText = UI.MakeText(stockBtn, 16, COLORS.white)
    stockBtn.countText:SetPoint("CENTER", 0, 0)
    stockBtn:SetScript("OnClick", function()
        b:OnStockClicked()
    end)
    stockBtn:SetScript("OnEnter", function(self)
        if b.game and not b.game.isTutorial and #b.game.stock > 0 then
            UI.SetRimColor(self.rim, RIM_CARD_HOVER)
            UI.ShowTooltip(self, "ANCHOR_TOP", L.STOCK_TT_TITLE, { L.STOCK_TT_LINE }, COLORS.tealBright)
        end
    end)
    stockBtn:SetScript("OnLeave", function()
        UI.HideTooltip()
        b:UpdateTrayVisuals()
    end)
    b.stockBtn = stockBtn

    local wasteLabel = UI.MakeText(tray, 10, COLORS.labelTeal)
    wasteLabel:SetText(L.WASTE_LABEL)
    b.wasteLabel = wasteLabel

    local wasteCard = CreateCardVisual(tray, false)
    b.wasteCard = wasteCard

    local streakChip = UI.MakePanel(tray, { 0.08, 0.16, 0.22, 0.94 }, { 0.22, 0.88, 0.82, 0.85 })
    streakChip:SetSize(102, 26)
    streakChip.text = UI.MakeText(streakChip, 11, COLORS.goldBright)
    streakChip.text:SetPoint("CENTER", 0, 0)
    b.streakChip = streakChip

    local wildLabel = UI.MakeText(tray, 10, COLORS.muted)
    wildLabel:SetText(L.WILD_LABEL)
    b.wildLabel = wildLabel

    local wildBtn = CreateFrame("Button", nil, tray)
    wildBtn.bg = wildBtn:CreateTexture(nil, "BACKGROUND", nil, 0)
    wildBtn.bg:SetAllPoints()
    wildBtn.bg:SetColorTexture(0.08, 0.14, 0.20, 0.96)
    wildBtn.rim = UI.AddRim(wildBtn, 0.24, 0.84, 0.78, 0.90, { thickness = 2, sublevel = 4 })
    wildBtn.icon = wildBtn:CreateTexture(nil, "ARTWORK", nil, 1)
    wildBtn.icon:SetPoint("TOP", 0, -6)
    wildBtn.icon:SetTexture(TEX_WILD)
    wildBtn.glow = wildBtn:CreateTexture(nil, "OVERLAY", nil, 3)
    wildBtn.glow:SetPoint("TOPLEFT", -8, 8)
    wildBtn.glow:SetPoint("BOTTOMRIGHT", 8, -8)
    wildBtn.glow:SetTexture(TEX_GLOW)
    wildBtn.glow:SetBlendMode("ADD")
    wildBtn.glow:Hide()
    wildBtn.label = UI.MakeText(wildBtn, 10, COLORS.tealBright)
    wildBtn.label:SetPoint("BOTTOM", 0, 5)
    wildBtn:SetScript("OnClick", function()
        b:OnWildClicked()
    end)
    wildBtn:SetScript("OnEnter", function(self)
        UI.ShowTooltip(self, "ANCHOR_TOP", L.WILD_TT_TITLE, { L.WILD_TT_LINE1, L.WILD_TT_LINE2 }, COLORS.tealBright)
    end)
    wildBtn:SetScript("OnLeave", UI.HideTooltip)
    b.wildBtn = wildBtn
end

---@param parentFrame any
---@param owner PeakcraftModule
---@return PeakcraftBoard
function Board.New(parentFrame, owner)
    local self = setmetatable({}, Board)
    self.owner = owner
    self.parentFrame = parentFrame
    self.anim = Animator.New()
    self.busy = false
    self.hoveredIdx = nil
    self.hintTarget = nil
    self.hintTimer = 0
    self.tutTime = 0
    self.cardW = 58
    self.cardH = 80
    self.boardW = 640
    self.boardH = 440

    CreateLayers(self, parentFrame)
    CreateTableauButtons(self)
    CreateTrayWidgets(self)

    self.textPool = FX.CreateTextPool(self.fxLayer, 18)
    self.flyPool = ns.CreatePool(function()
        return CreateCardVisual(self.fxLayer, false)
    end, function(w)
        w:Hide()
        w:SetAlpha(1)
    end)

    return self
end

function Board:BindGame(game)
    self.game = game
    self.anim:Clear()
    self.busy = false
    self.hoveredIdx = nil
    self.hintTarget = nil
    self.hintTimer = 0
    self:RefreshAll()
    self:UpdateTutorialBanner()
end

function Board:Resize(availW, availH)
    local w = max(460, floor((availW or 680) - 16))
    local h = max(360, floor((availH or 460) - 12))
    self.boardW = w
    self.boardH = h
    self.frame:SetSize(w, h)

    local gap = 6
    local maxWFromWidth = floor((w - 28 - gap * 9) / 10)
    -- Vertical budget: topPad (28) + 3*yStep + cardH + trayGap (16) + trayH (cardH + 28) + bottomPad (10)
    -- With yStep = 0.47 * cardH and cardH = 1.35 * cardW => 2.41*cardH + 1.0*cardH = 3.41*1.35*cardW = 4.60*cardW
    local maxWFromHeight = floor((h - 74) / 4.60)
    local cardW = max(34, min(72, maxWFromWidth, maxWFromHeight))
    local cardH = floor(cardW * 1.35)
    local yStep = floor(cardH * 0.47)

    self.cardW = cardW
    self.cardH = cardH

    local totalSpanW = 10 * cardW + 9 * gap
    local startX = floor((w - totalSpanW) * 0.5)
    local tableauH = 3 * yStep + cardH
    local trayH = cardH + 22
    local totalContentH = tableauH + 18 + trayH
    local startY = max(28, floor((h - totalContentH) * 0.5))

    for i = 1, Game.TABLEAU_COUNT do
        local slot = Game.LAYOUT[i]
        local btn = self.slotButtons[i]
        local cx = startX + floor(slot.xSlot * (cardW + gap))
        local cy = startY + (slot.row - 1) * yStep
        btn:SetSize(cardW, cardH)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.frame, "TOPLEFT", cx, -cy)
    end

    local trayY = startY + tableauH + 18
    local centerX = floor(w * 0.5)
    local traySpacing = max(86, floor(cardW * 1.65))

    self.wasteCard:SetSize(cardW, cardH)
    self.wasteCard:ClearAllPoints()
    self.wasteCard:SetPoint("TOP", self.frame, "TOP", 0, -trayY)
    self.wasteLabel:ClearAllPoints()
    self.wasteLabel:SetPoint("BOTTOM", self.wasteCard, "TOP", 0, 4)

    self.stockBtn:SetSize(cardW, cardH)
    self.stockBtn:ClearAllPoints()
    self.stockBtn:SetPoint("TOP", self.frame, "TOP", -traySpacing, -trayY)
    self.stockLabel:ClearAllPoints()
    self.stockLabel:SetPoint("BOTTOM", self.stockBtn, "TOP", 0, 4)

    self.wildBtn:SetSize(cardW, cardH)
    self.wildBtn:ClearAllPoints()
    self.wildBtn:SetPoint("TOP", self.frame, "TOP", traySpacing, -trayY)
    local wildIconSz = max(24, min(42, floor(cardW * 0.58)))
    self.wildBtn.icon:SetSize(wildIconSz, wildIconSz)
    self.wildLabel:ClearAllPoints()
    self.wildLabel:SetPoint("BOTTOM", self.wildBtn, "TOP", 0, 4)

    self.streakChip:ClearAllPoints()
    self.streakChip:SetPoint("LEFT", self.wildBtn, "RIGHT", 14, 0)
    self.streakChip:SetShown(centerX - traySpacing - cardW * 0.5 > 40)

    self:RefreshAll()
end

function Board:RefreshAll()
    if not self.game then return end
    self:UpdateTableauVisuals()
    self:UpdateTrayVisuals()
end

function Board:UpdateTableauVisuals()
    local g = self.game
    if not g then return end

    for i = 1, Game.TABLEAU_COUNT do
        local btn = self.slotButtons[i]
        local card = g.tableau[i]
        if not card or card.removed then
            btn:Hide()
        else
            PaintCardVisual(btn, card, self.cardW)
            local canPlay = g:CanPlayCard(i)
            local isHint = self.hintTarget and self.hintTarget.kind == "card" and self.hintTarget.idx == i
            if isHint then
                UI.SetRimColor(btn.rim, RIM_HINT)
            elseif self.hoveredIdx == i and canPlay then
                UI.SetRimColor(btn.rim, RIM_CARD_HOVER)
            elseif not card.faceUp then
                UI.SetRimColor(btn.rim, RIM_CARD_BACK)
            elseif canPlay then
                UI.SetRimColor(btn.rim, RIM_CARD_PLAYABLE)
            else
                UI.SetRimColor(btn.rim, RIM_CARD_IDLE)
            end
        end
    end
end

function Board:UpdateTrayVisuals()
    local g = self.game
    if not g then return end

    local stockCount = #g.stock
    self.stockLabel:SetText(L.STOCK_LABEL)
    self.wasteLabel:SetText(L.WASTE_LABEL)
    self.wildLabel:SetText(L.WILD_LABEL)

    if stockCount > 0 then
        self.stockBtn.bg:SetTexture(TEX_CARD_BACK)
        self.stockBtn.bg:SetVertexColor(1, 1, 1, 1)
        self.stockBtn.countText:SetText(tostring(stockCount))
        UI.SetTextColor(self.stockBtn.countText, COLORS.white)
        if self.hintTarget and self.hintTarget.kind == "draw" then
            UI.SetRimColor(self.stockBtn.rim, RIM_HINT)
        else
            UI.SetRimColor(self.stockBtn.rim, RIM_CARD_BACK)
        end
    else
        self.stockBtn.bg:SetTexture(nil)
        self.stockBtn.bg:SetColorTexture(0.08, 0.10, 0.14, 0.70)
        self.stockBtn.countText:SetText("0")
        UI.SetTextColor(self.stockBtn.countText, COLORS.dim)
        UI.SetRimColor(self.stockBtn.rim, RIM_CARD_IDLE)
    end

    PaintCardVisual(self.wasteCard, g.waste, self.cardW)

    local wilds = g.wildCharges or 0
    local wasteWild = g.waste and g.waste.isWild
    if wasteWild then
        self.wildBtn.label:SetText(L.WILD_ACTIVE)
        UI.SetTextColor(self.wildBtn.label, COLORS.goldBright)
        self.wildBtn.icon:SetDesaturated(false)
        UI.SetRimColor(self.wildBtn.rim, RIM_CARD_HOVER)
    elseif wilds > 0 then
        self.wildBtn.label:SetText(L.WILD_BTN_FMT:format(wilds))
        UI.SetTextColor(self.wildBtn.label, COLORS.tealBright)
        self.wildBtn.icon:SetDesaturated(false)
        if self.hintTarget and self.hintTarget.kind == "wild" then
            UI.SetRimColor(self.wildBtn.rim, RIM_HINT)
        else
            UI.SetRimColor(self.wildBtn.rim, RIM_WILD)
        end
    else
        self.wildBtn.label:SetText(L.WILD_EMPTY)
        UI.SetTextColor(self.wildBtn.label, COLORS.dim)
        self.wildBtn.icon:SetDesaturated(true)
        UI.SetRimColor(self.wildBtn.rim, RIM_CARD_IDLE)
    end

    if g.streak and g.streak > 0 then
        self.streakChip.text:SetText(L.STREAK_CHIP_FMT:format(g.streak))
        UI.SetTextColor(self.streakChip.text, g.streak >= 5 and COLORS.goldBright or COLORS.tealBright)
        self.streakChip:Show()
    else
        self.streakChip:Hide()
    end
end

function Board:UpdateTutorialBanner()
    local g = self.game
    if not g or not g.isTutorial or not g.tutorialStep then
        self.tutBanner:Hide()
        for i = 1, Game.TABLEAU_COUNT do
            self.slotButtons[i].glow:Hide()
        end
        self.wildBtn.glow:Hide()
        return
    end
    self.tutBanner:SetText(g.tutorialStep.bannerText or "")
    self.tutBanner:Show()
end

function Board:SpawnCenterPopup(text, size, color)
    FX.Popup(self.anim, self.textPool, self.frame, 0, 20, text, size or 20, color or COLORS.goldBright, { rise = 34, dur = 1.0 })
end

function Board:SpawnSlotPopup(idx, text, size, color)
    local btn = self.slotButtons[idx]
    if not btn then return end
    local cx = (btn:GetLeft() or 0) - (self.frame:GetLeft() or 0) + self.cardW * 0.5
    local cy = (btn:GetTop() or 0) - (self.frame:GetTop() or 0) - self.cardH * 0.5
    FX.Popup(self.anim, self.textPool, self.frame, cx, cy, text, size or 15, color or COLORS.goldBright, {
        point = "TOPLEFT",
        rise = 28,
        dur = 0.85,
    })
end

function Board:AnimateCardFlight(fromWidget, cardData, onDone)
    local fl = self.flyPool.Acquire()
    fl:SetSize(self.cardW, self.cardH)
    PaintCardVisual(fl, cardData, self.cardW)
    UI.SetRimColor(fl.rim, RIM_CARD_HOVER)

    local fLeft = self.frame:GetLeft() or 0
    local fTop = self.frame:GetTop() or 0
    local sx = (fromWidget:GetLeft() or fLeft) - fLeft
    local sy = (fromWidget:GetTop() or fTop) - fTop
    local dx = (self.wasteCard:GetLeft() or fLeft) - fLeft
    local dy = (self.wasteCard:GetTop() or fTop) - fTop

    fl:ClearAllPoints()
    fl:SetPoint("TOPLEFT", self.frame, "TOPLEFT", sx, sy)
    fl:Show()

    local t = 0
    local function Finish()
        self.flyPool.Release(fl)
        if onDone then onDone() end
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= FLIGHT_DUR then
                Finish()
                return true
            end
            local e = Ease.OutQuad(t / FLIGHT_DUR)
            fl:SetPoint("TOPLEFT", self.frame, "TOPLEFT", sx + (dx - sx) * e, sy + (dy - sy) * e)
            return false
        end,
        finish = Finish,
    })
end

function Board:OnCardEnter(idx)
    self.hoveredIdx = idx
    self:UpdateTableauVisuals()
end

function Board:OnCardLeave(idx)
    if self.hoveredIdx == idx then
        self.hoveredIdx = nil
        self:UpdateTableauVisuals()
    end
end

function Board:OnCardClicked(idx)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING then return end
    if self.busy then return end

    if not g:CanPlayCard(idx) then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    self.hintTarget = nil
    self.hintTimer = 0
    local btn = self.slotButtons[idx]
    local res = g:PlayCard(idx)
    if not res.ok then return end

    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    self:UpdateTableauVisuals()

    if res.points and res.points > 0 and not g.isTutorial then
        self:SpawnSlotPopup(idx, L.POPUP_PTS_FMT:format(res.points), 15, res.streak >= 4 and COLORS.goldBright or COLORS.tealBright)
    end
    if res.peakCleared then
        Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
        if not g.isTutorial then self:SpawnCenterPopup(L.POPUP_PEAK_FMT:format(res.peakBonus or 500), 20, COLORS.goldBright) end
    elseif res.streak and res.streak >= 4 and not g.isTutorial then
        self:SpawnCenterPopup(L.POPUP_STREAK_FMT:format(res.streak), 16, COLORS.green)
    end

    self.busy = true
    self:AnimateCardFlight(btn, res.card, function()
        self.busy = false
        self:RefreshAll()
        self:UpdateTutorialBanner()
        self.owner:OnActionDone(res)

        if res.tutorialDone then
            Addon:PlaySound("QUEST_COMPLETED")
            self.anim:After(TUT_DELAY, function()
                self.owner:OnTutorialStepDone()
            end)
        elseif res.won then
            Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")
            self:SpawnCenterPopup(L.POPUP_ALL_PEAKS, 22, COLORS.goldBright)
            self.anim:After(WIN_DELAY, function()
                self.owner:OnBoardCleared()
            end)
        elseif res.lost then
            Addon:PlaySound("IG_MAINMENU_CLOSE")
            self:SpawnCenterPopup(L.POPUP_NO_MOVES, 20, COLORS.red)
            self.anim:After(LOSS_DELAY, function()
                self.owner:OnOutOfMoves()
            end)
        end
    end)
end

function Board:OnStockClicked()
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or g.isTutorial then return end
    if self.busy then return end

    local res = g:DrawStock()
    if not res.ok then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    self.hintTarget = nil
    self.hintTimer = 0
    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    self:UpdateTrayVisuals()

    self.busy = true
    self:AnimateCardFlight(self.stockBtn, res.card, function()
        self.busy = false
        self:RefreshAll()
        self.owner:OnActionDone(res)

        if res.lost then
            Addon:PlaySound("IG_MAINMENU_CLOSE")
            self:SpawnCenterPopup(L.POPUP_NO_MOVES, 20, COLORS.red)
            self.anim:After(LOSS_DELAY, function()
                self.owner:OnOutOfMoves()
            end)
        end
    end)
end

function Board:OnWildClicked()
    local g = self.game
    if not g or g.state ~= STATE.PLAYING then return end
    if self.busy then return end

    local res = g:UseWild()
    if not res.ok then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    self.hintTarget = nil
    self.hintTimer = 0
    Addon:PlaySound("QUEST_COMPLETED")
    self:SpawnCenterPopup(L.POPUP_WILD_READY, 18, COLORS.tealBright)
    self:RefreshAll()
    self:UpdateTutorialBanner()
    self.owner:OnActionDone(res)
end

function Board:ShowHint(hint)
    self.hintTarget = hint
    self.hintTimer = hint and 2.0 or 0
    self:RefreshAll()
end

function Board:OnUpdate(dt)
    self.anim:Update(dt)
    if self.hintTimer > 0 then
        self.hintTimer = self.hintTimer - dt
        if self.hintTimer <= 0 then
            self.hintTimer = 0
            self.hintTarget = nil
            self:RefreshAll()
        end
    end

    local g = self.game
    if g and g.isTutorial and g.state == STATE.PLAYING and g.tutorialStep then
        self.tutTime = self.tutTime + dt
        local alpha = 0.45 + 0.40 * sin(self.tutTime * 5)
        local step = g.tutorialStep
        local highlightWild = step.requireAction == "wild"
        self.wildBtn.glow:SetShown(highlightWild)
        if highlightWild then self.wildBtn.glow:SetAlpha(alpha) end

        for i = 1, Game.TABLEAU_COUNT do
            local glow = self.slotButtons[i].glow
            local showGlow = not highlightWild and g:CanPlayCard(i)
            glow:SetShown(showGlow)
            if showGlow then glow:SetAlpha(alpha) end
        end
    end
end

function Board:ClearAllAnimations()
    self.busy = false
    self.anim:Clear()
end

function Board:FinishAndSnap()
    self.anim:FinishAll()
    self.busy = false
    self:RefreshAll()
end
