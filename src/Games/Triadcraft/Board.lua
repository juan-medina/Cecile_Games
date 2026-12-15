-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- TriadcraftBoard: Responsive 3x3 Triple Triad board, hands, flip-wave animations, and input.

local _, ns = ...

local abs = math.abs
local cos = math.cos
local floor = math.floor
local max = math.max
local min = math.min
local pi = math.pi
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

ns.Triadcraft = ns.Triadcraft or {}
local L = ns.Triadcraft.L
local Game = ns.Triadcraft.Game

local Tex = Util.MediaPath("Triadcraft")

local TEX_CARD_BLUE = Tex("card_blue")
local TEX_CARD_RED = Tex("card_red")
local TEX_GLOW = Tex("glow")
local TEX_RING = Tex("ring")
local TEX_STAR = Tex("star")

local BOARD_PAD = 8
local BOARD_GAP = 6
local HAND_CARD_LIMIT = Game.HAND_CARD_LIMIT
local DEFAULT_CARD_ICON = 134169
local SLOT_IDLE_RIM = { 0.22, 0.27, 0.36, 0.90 }
local SLOT_HOVER_RIM = { 0.22, 0.96, 0.90, 1.00 }
local LAST_RIM_GOLD = { 1.00, 0.86, 0.25, 0.95 }
local TRANSPARENT = { 0, 0, 0, 0 }
local TURN_PLAYER_RGB = { 0.24, 0.96, 0.88 }
local TURN_AI_RGB = { 1.0, 0.56, 0.36 }
local DEFAULT_RANKS = { 1, 1, 1, 1 }

---@class TriadcraftBoard
---@field owner TriadcraftModule
---@field [string] any
local Board = {}
Board.__index = Board
ns.Triadcraft.Board = Board

local function FormatClashText(flip)
    local aStr = Game.FormatRank(flip.atkRank or 1)
    local dStr = Game.FormatRank(flip.defRank or 1)
    if flip.reason == "SAME" then
        return ("= %s"):format(aStr)
    elseif flip.reason == "PLUS" then
        return ("%s+%s=%d"):format(aStr, dStr, (flip.atkRank or 0) + (flip.defRank or 0))
    elseif flip.reason == "ACE" then
        return (flip.atkRank == 1) and "1 > A!" or "A > 1!"
    end
    return ("%s %s %s"):format(aStr, flip.reverse and "<" or ">", dStr)
end

local function CreateBoardSlots(b, boardFrame, baseLevel)
    for r = 1, Game.BOARD_SIZE do
        b.boardSlots[r] = {}
        for c = 1, Game.BOARD_SIZE do
            local slot = CreateFrame("Button", nil, boardFrame)
            slot:SetFrameLevel(baseLevel + 3)
            slot.bg = slot:CreateTexture(nil, "BACKGROUND")
            slot.bg:SetAllPoints()
            slot.bg:SetColorTexture(0.09, 0.11, 0.16, 0.95)
            slot.rim = UI.AddRim(slot, SLOT_IDLE_RIM[1], SLOT_IDLE_RIM[2], SLOT_IDLE_RIM[3], SLOT_IDLE_RIM[4], { sublevel = 1 })

            local lastFrame = CreateFrame("Frame", nil, slot)
            lastFrame:SetAllPoints()
            lastFrame:SetFrameLevel(baseLevel + 8)
            slot.lastRim = UI.AddRim(lastFrame, 0, 0, 0, 0, { thickness = 3, sublevel = 2 })
            UI.SetRimColor(slot.lastRim, TRANSPARENT)

            local cw = b:CreateCardWidget(slot, baseLevel + 4)
            cw:SetAllPoints()
            cw:Hide()
            slot.cardWidget = cw

            slot:SetScript("OnClick", function()
                b:OnSlotClicked(r, c)
            end)
            slot:SetScript("OnEnter", function()
                b:OnSlotEnter(r, c, slot)
            end)
            slot:SetScript("OnLeave", function()
                b:OnSlotLeave(slot)
            end)
            b.boardSlots[r][c] = slot
        end
    end
end

local function CreateHandButtons(b, baseLevel)
    local aiHandFrame = CreateFrame("Frame", nil, b.frame)
    aiHandFrame:SetFrameLevel(baseLevel + 3)
    b.aiHandFrame = aiHandFrame

    local playerHandFrame = CreateFrame("Frame", nil, b.frame)
    playerHandFrame:SetFrameLevel(baseLevel + 4)
    b.playerHandFrame = playerHandFrame

    local function BindHandTooltip(btn, ownerSide)
        btn:SetScript("OnEnter", function()
            if btn.cardData then b:ShowCardTooltip(btn, btn.cardData, ownerSide) end
        end)
        btn:SetScript("OnLeave", UI.HideTooltip)
    end

    for i = 1, HAND_CARD_LIMIT do
        local aBtn = CreateFrame("Frame", nil, aiHandFrame)
        aBtn.cardWidget = b:CreateCardWidget(aBtn, baseLevel + 4)
        aBtn.cardWidget:SetAllPoints()
        aBtn:EnableMouse(true)
        BindHandTooltip(aBtn, "AI")
        b.aiHandBtns[i] = aBtn

        local pBtn = CreateFrame("Button", nil, playerHandFrame)
        pBtn.cardWidget = b:CreateCardWidget(pBtn, baseLevel + 5)
        pBtn.cardWidget:SetAllPoints()
        local selFrame = CreateFrame("Frame", nil, pBtn)
        selFrame:SetAllPoints()
        selFrame:SetFrameLevel(baseLevel + 9)
        pBtn.selRim = UI.AddRim(selFrame, 0, 0, 0, 0, { thickness = 2, sublevel = 2 })
        UI.SetRimColor(pBtn.selRim, TRANSPARENT)
        pBtn:SetScript("OnClick", function()
            b:OnPlayerHandClicked(i)
        end)
        BindHandTooltip(pBtn, "PLAYER")
        b.playerHandBtns[i] = pBtn
    end
end

local function CreateFXAndPools(b, boardFrame, baseLevel)
    local fxLayer = CreateFrame("Frame", nil, boardFrame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 15)
    b.fxLayer = fxLayer

    local tutGlow = fxLayer:CreateTexture(nil, "ARTWORK", nil, 0)
    tutGlow:SetTexture(TEX_GLOW)
    tutGlow:SetBlendMode("ADD")
    tutGlow:SetVertexColor(0.98, 0.82, 0.25)
    tutGlow:Hide()
    b.tutGlow = tutGlow

    local tutRing = fxLayer:CreateTexture(nil, "ARTWORK", nil, 2)
    tutRing:SetTexture(TEX_RING)
    tutRing:SetBlendMode("ADD")
    tutRing:SetVertexColor(0.98, 0.86, 0.30)
    tutRing:Hide()
    b.tutRing = tutRing

    b.fxPool = ns.CreatePool(function()
        return fxLayer:CreateTexture(nil, "OVERLAY")
    end, function(t)
        t:Hide()
        t:SetBlendMode("BLEND")
        t:SetVertexColor(1, 1, 1)
        t:SetAlpha(1)
    end)

    b.textPool = FX.CreateTextPool(fxLayer, 18)

    b.clashPool = ns.CreatePool(function()
        local f = CreateFrame("Frame", nil, fxLayer)
        f:SetSize(56, 20)
        f:SetFrameLevel(baseLevel + 18)
        f.bg = f:CreateTexture(nil, "BACKGROUND")
        f.bg:SetAllPoints()
        f.bg:SetColorTexture(0.04, 0.05, 0.09, 0.94)
        f.rim = UI.AddRim(f, 1.0, 0.86, 0.25, 0.95, { sublevel = 0 })
        f.text = UI.MakeText(f, 12, COLORS.white)
        f.text:SetPoint("CENTER", 0, 0)
        return f
    end, function(f)
        f:Hide()
        f:SetAlpha(1)
    end)
end

---@param parentFrame any
---@param owner TriadcraftModule
---@return TriadcraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.handCardS = 72
    b.boardCardS = 96
    b.selectedHandIdx = nil
    b.lastPlaced = nil
    b.playerHandBtns = {}
    b.aiHandBtns = {}
    b.boardSlots = {}
    b.anim = Animator.New()
    b.time = 0
    b.tutAnchoredSlot = nil

    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetAllPoints(parentFrame)
    b.frame = frame

    local baseLevel = frame:GetFrameLevel()
    local boardFrame = CreateFrame("Frame", nil, frame)
    boardFrame:SetPoint("CENTER", frame, "CENTER", 0, 0)
    boardFrame:SetFrameLevel(baseLevel + 2)
    b.boardFrame = boardFrame

    local boardBg = boardFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    boardBg:SetAllPoints()
    boardBg:SetColorTexture(0.05, 0.06, 0.09, 0.94)

    UI.AddRim(boardFrame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(boardFrame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    CreateBoardSlots(b, boardFrame, baseLevel)
    CreateHandButtons(b, baseLevel)

    b.aiScoreText = UI.MakeText(frame, 15, COLORS.red)
    b.playerScoreText = UI.MakeText(frame, 15, COLORS.blue)
    b.turnText = UI.MakeText(frame, 13, 0.24, 0.94, 0.88)

    CreateFXAndPools(b, boardFrame, baseLevel)
    return b
end

function Board:CreateCardWidget(parent, baseLevel)
    local w = CreateFrame("Frame", nil, parent)
    w:SetFrameLevel(baseLevel)

    w.plate = w:CreateTexture(nil, "BACKGROUND", nil, 0)
    w.plate:SetAllPoints()

    w.ownerRim = UI.AddRim(w, 0.24, 0.74, 1.0, 1.0, { thickness = 3, sublevel = 5 })

    local header = CreateFrame("Frame", nil, w)
    header:SetPoint("TOPLEFT", w, "TOPLEFT", 3, -3)
    header:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -3)
    header:SetFrameLevel(baseLevel + 2)
    header.bg = header:CreateTexture(nil, "BACKGROUND")
    header.bg:SetAllPoints()
    w.header = header

    w.ownerTag = UI.MakeText(header, 10, COLORS.white)
    w.ownerTag:SetPoint("RIGHT", header, "RIGHT", -3, 0)

    w.stars = {}
    for i = 1, 5 do
        local st = header:CreateTexture(nil, "OVERLAY", nil, 3)
        st:SetTexture(TEX_STAR)
        st:Hide()
        w.stars[i] = st
    end

    w.icon = w:CreateTexture(nil, "ARTWORK", nil, 1)
    w.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    w.ownerWash = w:CreateTexture(nil, "ARTWORK", nil, 2)
    w.ownerWash:SetAllPoints(w.icon)

    local badge = CreateFrame("Frame", nil, w)
    badge:SetPoint("BOTTOMLEFT", 5, 5)
    badge:SetSize(34, 34)
    badge:SetFrameLevel(baseLevel + 3)
    local bBg = badge:CreateTexture(nil, "BACKGROUND")
    bBg:SetAllPoints()
    bBg:SetColorTexture(0.03, 0.04, 0.07, 0.90)
    w.rankRim = UI.AddRim(badge, 0.24, 0.74, 1.0, 0.95, { sublevel = 0 })
    w.rankBadge = badge

    w.rankN = UI.MakeText(badge, 11, COLORS.white)
    w.rankN:SetPoint("TOP", badge, "TOP", 0, -1)
    w.rankS = UI.MakeText(badge, 11, COLORS.white)
    w.rankS:SetPoint("BOTTOM", badge, "BOTTOM", 0, 1)
    w.rankW = UI.MakeText(badge, 11, COLORS.white)
    w.rankW:SetPoint("LEFT", badge, "LEFT", 2, 0)
    w.rankE = UI.MakeText(badge, 11, COLORS.white)
    w.rankE:SetPoint("RIGHT", badge, "RIGHT", -2, 0)

    w.rankFields = { w.rankN, w.rankE, w.rankS, w.rankW }
    return w
end

function Board:ConfigureCardWidget(w, card, owner, cardSize)
    local isPlayer = (owner == "PLAYER")
    w.plate:SetTexture(isPlayer and TEX_CARD_BLUE or TEX_CARD_RED)
    w.icon:SetTexture(UI.GetItemIconSafe(card and card.itemID, card and card.icon or DEFAULT_CARD_ICON))

    if isPlayer then
        UI.SetRimColor(w.ownerRim, 0.24, 0.74, 1.0, 1.0)
        UI.SetRimColor(w.rankRim, 0.28, 0.76, 1.0, 0.95)
        w.header.bg:SetColorTexture(0.08, 0.34, 0.80, 0.96)
        w.ownerWash:SetColorTexture(0.18, 0.55, 1.0, 0.12)
        w.ownerTag:SetText(L.OWNER_YOU)
        w.ownerTag:SetTextColor(0.84, 0.96, 1.0)
    else
        UI.SetRimColor(w.ownerRim, 1.0, 0.28, 0.28, 1.0)
        UI.SetRimColor(w.rankRim, 1.0, 0.34, 0.34, 0.95)
        w.header.bg:SetColorTexture(0.70, 0.10, 0.14, 0.96)
        w.ownerWash:SetColorTexture(1.0, 0.20, 0.22, 0.12)
        w.ownerTag:SetText(L.OWNER_AI)
        w.ownerTag:SetTextColor(1.0, 0.88, 0.68)
    end

    local headerH = Util.Clamp(floor(cardSize * 0.22), 11, 18)
    w.header:SetHeight(headerH)
    w.ownerTag:SetFont(FONT_FILE, Util.Clamp(floor(cardSize * 0.14), 8, 11), "OUTLINE")

    w.icon:ClearAllPoints()
    w.icon:SetPoint("TOPLEFT", w, "TOPLEFT", 6, -(headerH + 4))
    w.icon:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -6, 6)

    local starSz = Util.Clamp(floor(cardSize * 0.14), 7, 12)
    for i = 1, 5 do
        local st = w.stars[i]
        st:SetSize(starSz, starSz)
        st:ClearAllPoints()
        st:SetPoint("LEFT", w.header, "LEFT", 2 + (i - 1) * (starSz - 1), 0)
        st:SetShown(i <= (card.stars or 1))
    end

    local badgeSz = Util.Clamp(floor(cardSize * 0.44), 26, 42)
    w.rankBadge:SetSize(badgeSz, badgeSz)

    local fontSz = Util.Clamp(floor(cardSize * 0.155), 9, 13)
    local ranks = card.ranks or DEFAULT_RANKS
    for idx, fs in ipairs(w.rankFields) do
        local v = ranks[idx] or 1
        fs:SetFont(FONT_FILE, fontSz, "OUTLINE")
        fs:SetText(Game.FormatRank(v))
        UI.SetTextColor(fs, (v == 10) and COLORS.goldBright or COLORS.white)
    end
end

---@return boolean
function Board:Busy()
    return self.anim:HasTimers()
end

function Board:ShowCardTooltip(ownerFrame, card, ownerSide)
    if not card then return end
    local r = card.ranks or DEFAULT_RANKS
    UI.ShowTooltip(ownerFrame, "ANCHOR_TOP", ("%s (%d*)"):format(card.name, card.stars or 1), {
        {
            L.CARD_RANKS_FMT:format(Game.FormatRank(r[1]), Game.FormatRank(r[2]), Game.FormatRank(r[3]), Game.FormatRank(r[4])),
            0.95,
            0.95,
            0.98,
        },
    }, (ownerSide == "PLAYER") and COLORS.blue or COLORS.red)
end

function Board:ClearAllAnimations()
    self.anim:Clear()
    self.tutAnchoredSlot = nil
    self.tutGlow:Hide()
    self.tutRing:Hide()
    UI.HideTooltip()
end

---@param game TriadcraftGame
function Board:BindGame(game)
    self.game = game
    self:ClearAllAnimations()
    self.lastPlaced = nil
    self.selectedHandIdx = (game and game.turn == "PLAYER" and #game.playerHand >= 1) and 1 or nil
    self:SyncFromGame()
    if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
    if game and game.state == STATE.PLAYING and game.turn == "AI" then self.anim:After(0.70, function()
        self:RunAITurn()
    end, "ai") end
end

function Board:UpdateLastPlacedRim(lastR, lastC)
    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            local isLast = (lastR == r and lastC == c)
            UI.SetRimColor(self.boardSlots[r][c].lastRim, isLast and LAST_RIM_GOLD or TRANSPARENT)
        end
    end
end

function Board:SyncFromGame()
    if not self.game then return end
    local lp = self.lastPlaced
    self:UpdateLastPlacedRim(lp and lp[1], lp and lp[2])

    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            local slot = self.boardSlots[r][c]
            local cell = self.game.board[r] and self.game.board[r][c]
            if cell then
                self:ConfigureCardWidget(slot.cardWidget, cell.card, cell.owner, self.boardCardS)
                slot.cardWidget:SetWidth(self.boardCardS)
                slot.cardWidget:Show()
            else
                slot.cardWidget:Hide()
            end
        end
    end

    self:SyncHandsAndHUD()
end

function Board:LayoutHand(btns, hand, owner, handFrame, selectedIdx)
    local s = self.handCardS
    local gap = 5
    local count = #hand
    local totalW = count * s + max(0, count - 1) * gap
    local canSelect = (owner == "PLAYER" and self.game.turn == "PLAYER" and self.game.state == STATE.PLAYING)

    for i = 1, HAND_CARD_LIMIT do
        local btn = btns[i]
        local card = hand[i]
        if card then
            btn.cardData = card
            self:ConfigureCardWidget(btn.cardWidget, card, owner, s)
            local isSel = canSelect and (selectedIdx == i)
            local x = -totalW * 0.5 + (i - 0.5) * s + (i - 1) * gap
            btn:SetSize(s, s)
            btn:ClearAllPoints()
            btn:SetPoint("CENTER", handFrame, "CENTER", x, isSel and 8 or 0)
            if btn.selRim then UI.SetRimColor(btn.selRim, isSel and SLOT_HOVER_RIM or TRANSPARENT) end
            btn:Show()
        else
            btn.cardData = nil
            btn:Hide()
        end
    end
end

function Board:SyncHandsAndHUD()
    if not self.game then return end
    self:LayoutHand(self.playerHandBtns, self.game.playerHand, "PLAYER", self.playerHandFrame, self.selectedHandIdx)
    self:LayoutHand(self.aiHandBtns, self.game.aiHand, "AI", self.aiHandFrame, nil)

    local pScore, aScore = self.game:GetScores()
    self.playerScoreText:SetText(L.HUD_PLAYER_SCORE_FMT:format(pScore))
    self.aiScoreText:SetText(L.HUD_AI_SCORE_FMT:format(aScore))
    if self.game.state ~= STATE.PLAYING then
        self.turnText:SetText("")
    elseif self.game.turn == "PLAYER" then
        self.turnText:SetText(L.TURN_YOURS)
        UI.SetTextColor(self.turnText, TURN_PLAYER_RGB)
    else
        self.turnText:SetText(L.TURN_AI)
        UI.SetTextColor(self.turnText, TURN_AI_RGB)
    end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or availW <= 0 or not availH or availH <= 0 then return end

    local handS = Util.Clamp(floor(min((availW - 90) / 5.4, availH * 0.21)), 46, 84)
    local boardAvailH = availH - 2 * handS - 28
    local boardSide = Util.Clamp(floor(min(availW - 24, boardAvailH)), 176, 360)
    local cardS = floor((boardSide - BOARD_PAD * 2 - BOARD_GAP * 2) / 3)
    boardSide = cardS * 3 + BOARD_GAP * 2 + BOARD_PAD * 2

    self.handCardS = handS
    self.boardCardS = cardS
    self.tutAnchoredSlot = nil

    self.boardFrame:ClearAllPoints()
    self.boardFrame:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    self.boardFrame:SetSize(boardSide, boardSide)

    for r = 1, Game.BOARD_SIZE do
        for c = 1, Game.BOARD_SIZE do
            local slot = self.boardSlots[r][c]
            local x = BOARD_PAD + (c - 1) * (cardS + BOARD_GAP)
            local y = BOARD_PAD + (r - 1) * (cardS + BOARD_GAP)
            slot:SetSize(cardS, cardS)
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", self.boardFrame, "TOPLEFT", x, -y)
            local cell = self.game and self.game.board[r][c]
            if slot.cardWidget:IsShown() and cell and cell.card and cell.owner then
                self:ConfigureCardWidget(slot.cardWidget, cell.card, cell.owner, cardS)
                slot.cardWidget:SetWidth(cardS)
            end
        end
    end

    self.aiHandFrame:SetSize(availW, handS + 4)
    self.aiHandFrame:ClearAllPoints()
    self.aiHandFrame:SetPoint("BOTTOM", self.boardFrame, "TOP", 0, 8)

    self.playerHandFrame:SetSize(availW, handS + 14)
    self.playerHandFrame:ClearAllPoints()
    self.playerHandFrame:SetPoint("TOP", self.boardFrame, "BOTTOM", 0, -6)

    self.aiScoreText:ClearAllPoints()
    self.playerScoreText:ClearAllPoints()
    self.turnText:ClearAllPoints()
    if availW - boardSide >= 170 then
        self.aiScoreText:SetPoint("TOPRIGHT", self.boardFrame, "TOPLEFT", -10, -8)
        self.playerScoreText:SetPoint("BOTTOMRIGHT", self.boardFrame, "BOTTOMLEFT", -10, 8)
        self.turnText:SetPoint("LEFT", self.boardFrame, "RIGHT", 10, 0)
    else
        self.aiScoreText:SetPoint("BOTTOMLEFT", self.boardFrame, "TOPLEFT", 4, 2)
        self.playerScoreText:SetPoint("TOPLEFT", self.boardFrame, "BOTTOMLEFT", 4, -2)
        self.turnText:SetPoint("TOPRIGHT", self.boardFrame, "BOTTOMRIGHT", -4, -2)
    end

    self:SyncHandsAndHUD()
end

function Board:SpawnPopup(r, c, text, size, rgb)
    local slot = self.boardSlots[r] and self.boardSlots[r][c]
    local target = slot or self.boardFrame
    FX.Popup(self.anim, self.textPool, target, 0, 0, text, size or 18, rgb, {
        point = "CENTER",
        rise = 28,
        dur = 0.90,
        fadeStart = 0.60,
    })
end

---@param text string
---@param size? number
---@param rgb? number[]
function Board:SpawnCenterPopup(text, size, rgb)
    self:SpawnPopup(2, 2, text, size, rgb)
end

function Board:SpawnRing(r, c, rgb)
    local slot = self.boardSlots[r] and self.boardSlots[r][c]
    if not slot then return end
    local ring = self.fxPool.Acquire()
    ring:SetTexture(TEX_RING)
    ring:SetBlendMode("ADD")
    ring:SetVertexColor(rgb[1], rgb[2], rgb[3])
    ring:ClearAllPoints()
    ring:SetPoint("CENTER", slot, "CENTER", 0, 0)
    ring:Show()

    local t, dur = 0, 0.28
    local function Finish()
        self.fxPool.Release(ring)
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            local p = t / dur
            local sz = self.boardCardS * (0.7 + p * 0.75)
            ring:SetSize(sz, sz)
            ring:SetAlpha(1 - p)
            return false
        end,
        finish = Finish,
    })
end

function Board:SlotCenter(r, c)
    return BOARD_PAD + (c - 0.5) * self.boardCardS + (c - 1) * BOARD_GAP, BOARD_PAD + (r - 0.5) * self.boardCardS + (r - 1) * BOARD_GAP
end

function Board:SpawnClashFeedback(flip)
    if not flip or not flip.fromR or not flip.fromC then return end
    local ax, ay = self:SlotCenter(flip.fromR, flip.fromC)
    local bx, by = self:SlotCenter(flip.r, flip.c)
    local mx, my = (ax + bx) * 0.5, (ay + by) * 0.5

    local isPlayer = (flip.toOwner == "PLAYER")
    local isSpecial = (flip.reason == "SAME" or flip.reason == "PLUS" or flip.reason == "COMBO")
    local beamCol = isSpecial and COLORS.goldBright or (isPlayer and COLORS.blue or COLORS.red)

    local atkGlow = self.fxPool.Acquire()
    atkGlow:SetTexture(TEX_GLOW)
    atkGlow:SetBlendMode("ADD")
    atkGlow:SetVertexColor(beamCol[1], beamCol[2], beamCol[3])
    atkGlow:SetSize(self.boardCardS * 1.15, self.boardCardS * 1.15)
    atkGlow:ClearAllPoints()
    atkGlow:SetPoint("CENTER", self.boardFrame, "TOPLEFT", ax, -ay)
    atkGlow:Show()

    local beam = self.fxPool.Acquire()
    beam:SetColorTexture(beamCol[1], beamCol[2], beamCol[3], 0.90)
    beam:SetBlendMode("ADD")
    local beamLen = max(28, floor(self.boardCardS * 0.48))
    beam:SetSize(flip.fromR == flip.r and beamLen or 7, flip.fromR == flip.r and 7 or beamLen)
    beam:ClearAllPoints()
    beam:SetPoint("CENTER", self.boardFrame, "TOPLEFT", mx, -my)
    beam:Show()

    local bt, bDur = 0, 0.55
    local function BFinish()
        self.fxPool.Release(atkGlow)
        self.fxPool.Release(beam)
    end
    self.anim:Add({
        update = function(dt)
            bt = bt + dt
            if bt >= bDur then
                BFinish()
                return true
            end
            local a = 1 - (bt / bDur)
            atkGlow:SetAlpha(a * 0.85)
            beam:SetAlpha(a)
            return false
        end,
        finish = BFinish,
    })

    local txt = FormatClashText(flip)
    local badge = self.clashPool.Acquire()
    badge.text:SetText(txt)
    UI.SetTextColor(badge.text, beamCol)
    UI.SetRimColor(badge.rim, beamCol, 0.98)
    badge:SetSize(max(46, #txt * 8 + 14), 20)
    badge:ClearAllPoints()
    badge:SetPoint("CENTER", self.boardFrame, "TOPLEFT", mx, -my)
    badge:Show()

    local ct, cDur = 0, 1.20
    local function CFinish()
        self.clashPool.Release(badge)
    end
    self.anim:Add({
        update = function(dt)
            ct = ct + dt
            if ct >= cDur then
                CFinish()
                return true
            end
            local rise = (ct > 0.80) and ((ct - 0.80) / 0.40) * 14 or 0
            badge:SetPoint("CENTER", self.boardFrame, "TOPLEFT", mx, -my + rise)
            badge:SetAlpha(Ease.FadeTail(ct / cDur, 0.70))
            return false
        end,
        finish = CFinish,
    })
end

function Board:SpawnFlipAnim(r, c, toOwner)
    local slot = self.boardSlots[r] and self.boardSlots[r][c]
    local cell = self.game and self.game.board[r] and self.game.board[r][c]
    if not slot or not cell then return end
    local cw = slot.cardWidget
    local t, dur = 0, 0.32
    local swapped = false

    self:SpawnRing(r, c, (toOwner == "PLAYER") and COLORS.blue or COLORS.red)

    local function Finish()
        self:ConfigureCardWidget(cw, cell.card, toOwner, self.boardCardS)
        cw:SetWidth(self.boardCardS)
        cw:Show()
    end

    -- Horizontal cosine squeeze flips the card visually and swaps owner colors at the midpoint.
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            local p = t / dur
            cw:SetWidth(max(2, self.boardCardS * abs(cos(p * pi))))
            if p >= 0.5 and not swapped then
                swapped = true
                self:ConfigureCardWidget(cw, cell.card, toOwner, self.boardCardS)
            end
            return false
        end,
        finish = Finish,
    })
end

function Board:QueueWave(delay, soundKit, popupR, popupC, popupText, popupCol, flips, fallbackSound)
    self.anim:After(delay, function()
        if fallbackSound then
            Addon:PlaySound(soundKit, fallbackSound)
        else
            Addon:PlaySound(soundKit)
        end
        if popupText then self:SpawnPopup(popupR, popupC, popupText, 22, popupCol) end
        for _, f in ipairs(flips) do
            self:SpawnClashFeedback(f)
            self:SpawnFlipAnim(f.r, f.c, f.toOwner)
        end
    end, "wave")
end

function Board:EnqueueResAnimations(res)
    self.lastPlaced = { res.r, res.c }
    self:UpdateLastPlacedRim(res.r, res.c)

    local slot = self.boardSlots[res.r][res.c]
    self:ConfigureCardWidget(slot.cardWidget, res.card, res.owner, self.boardCardS)
    slot.cardWidget:SetWidth(self.boardCardS)
    slot.cardWidget:Show()
    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")

    local playedLabel = (res.owner == "PLAYER") and L.POPUP_PLAYED or L.POPUP_AI_PLAYED
    local playedCol = (res.owner == "PLAYER") and COLORS.blue or COLORS.red
    self:SpawnPopup(res.r, res.c, playedLabel, 14, playedCol)

    local delay = 0.26
    if #res.sameFlips > 0 or #res.plusFlips > 0 then
        local spList = (#res.sameFlips > 0) and res.sameFlips or res.plusFlips
        local label = (#res.sameFlips > 0) and L.POPUP_SAME or L.POPUP_PLUS
        local col = (#res.sameFlips > 0) and COLORS.tealBright or COLORS.goldBright
        self:QueueWave(delay, "ACHIEVEMENT_MENU_OPEN", res.r, res.c, label, col, spList, "IG_QUEST_LIST_COMPLETE")
        delay = delay + 0.36
    end
    if #res.basicFlips > 0 then
        self:QueueWave(delay, "IG_MAINMENU_OPTION_CHECKBOX_ON", nil, nil, nil, nil, res.basicFlips)
        delay = delay + 0.34
    end
    for _, wave in ipairs(res.comboWaves or {}) do
        local r1, c1 = wave[1] and wave[1].r, wave[1] and wave[1].c
        self:QueueWave(delay, "IG_QUEST_LIST_COMPLETE", r1, c1, r1 and L.POPUP_COMBO or nil, COLORS.goldBright, wave)
        delay = delay + 0.34
    end

    self.anim:After(delay, function()
        if res.finished then
            self.anim:After(0.65, function()
                self.owner:OnMatchFinished(res)
            end, "outcome")
        elseif res.tutorialComplete then
            Addon:PlaySound("QUEST_COMPLETED")
            self:SpawnPopup(res.r, res.c, L.POPUP_CAPTURED, 20, COLORS.green)
            self.anim:After(0.75, function()
                self.owner:OnTutorialStepDone()
            end, "outcome")
        elseif res.tutorialRetry then
            self:SpawnPopup(res.r, res.c, L.POPUP_TRY_GLOWING, 16, COLORS.goldBright)
            self.anim:After(0.80, function()
                self.owner:OnTutorialRetry()
            end, "outcome")
        elseif self.game and self.game.turn == "AI" then
            self.anim:After(0.80, function()
                self:RunAITurn()
            end, "ai")
        elseif self.game and self.game.turn == "PLAYER" then
            self.selectedHandIdx = (#self.game.playerHand >= 1) and 1 or nil
            self:SyncHandsAndHUD()
        end
    end, "wave")
end

function Board:OnPlayerHandClicked(idx)
    if not self.game or self.game.state ~= STATE.PLAYING or self.game.turn ~= "PLAYER" or self:Busy() then return end
    if not self.game.playerHand[idx] then return end
    self.selectedHandIdx = idx
    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    self:SyncHandsAndHUD()
end

function Board:OnSlotEnter(r, c, slot)
    local cell = self.game and self.game.board[r] and self.game.board[r][c]
    if cell and cell.card and cell.owner then
        self:ShowCardTooltip(slot, cell.card, cell.owner)
        return
    end
    if self.game and self.game.state == STATE.PLAYING and self.game.turn == "PLAYER" and self.selectedHandIdx and not self:Busy() then
        local tc = self.game.isTutorial and self.game.tutorialStep and self.game.tutorialStep.targetCell
        if not tc or (tc[1] == r and tc[2] == c) then UI.SetRimColor(slot.rim, SLOT_HOVER_RIM) end
    end
end

function Board:OnSlotLeave(slot)
    UI.HideTooltip()
    UI.SetRimColor(slot.rim, SLOT_IDLE_RIM)
end

function Board:OnSlotClicked(r, c)
    if not self.game or self.game.state ~= STATE.PLAYING or self.game.turn ~= "PLAYER" or self:Busy() then return end
    if Addon:IsOverlayShown() then return end

    if not self.selectedHandIdx then self.selectedHandIdx = (#self.game.playerHand >= 1) and 1 or nil end
    if not self.selectedHandIdx then return end

    local res = self.game:PlaceCard("PLAYER", self.selectedHandIdx, r, c)
    if not res then return end

    self.selectedHandIdx = nil
    UI.HideTooltip()
    UI.SetRimColor(self.boardSlots[r][c].rim, SLOT_IDLE_RIM)
    self:SyncHandsAndHUD()
    self:EnqueueResAnimations(res)
    self.owner:OnTurnResolved(res)
end

function Board:RunAITurn()
    if not self.game or self.game.state ~= STATE.PLAYING or self.game.turn ~= "AI" then return end
    local hIdx, r, c = self.game:ChooseAIMove()
    if not hIdx or not r or not c then return end

    local res = self.game:PlaceCard("AI", hIdx, r, c)
    if not res then return end

    self:SyncHandsAndHUD()
    self:EnqueueResAnimations(res)
    self.owner:OnTurnResolved(res)
end

function Board:FinishAndSnap()
    -- Cancel pending AI thinking on snap/hide without skipping match finish or tutorial outcome.
    self.anim:CancelTag("ai")
    self.anim:FinishAll()
    if self.game then
        self:SyncFromGame()
        if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
    end
end

function Board:UpdateTutorialPulse()
    local tc = not Addon:IsOverlayShown()
        and self.frame:IsVisible()
        and self.game
        and self.game.isTutorial
        and self.game.tutorialStep
        and self.game.state == STATE.PLAYING
        and not self:Busy()
        and self.game.tutorialStep.targetCell
    local slot = tc and self.boardSlots[tc[1]] and self.boardSlots[tc[1]][tc[2]]
    if not slot then
        self.tutGlow:Hide()
        self.tutRing:Hide()
        self.tutAnchoredSlot = nil
        return
    end

    if self.tutAnchoredSlot ~= slot then
        self.tutAnchoredSlot = slot
        self.tutGlow:SetSize(self.boardCardS * 1.32, self.boardCardS * 1.32)
        self.tutGlow:ClearAllPoints()
        self.tutGlow:SetPoint("CENTER", slot, "CENTER", 0, 0)
        self.tutRing:ClearAllPoints()
        self.tutRing:SetPoint("CENTER", slot, "CENTER", 0, 0)
    end

    local sinVal = sin(self.time * 6)
    local pulse = 0.65 + 0.35 * sinVal
    self.tutGlow:SetAlpha(pulse * 0.70)
    self.tutGlow:Show()

    local ringSz = self.boardCardS * (0.92 + 0.10 * sinVal)
    self.tutRing:SetSize(ringSz, ringSz)
    self.tutRing:SetAlpha(pulse)
    self.tutRing:Show()
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    self.anim:Update(dt)
    self:UpdateTutorialPulse()
end
