-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftBoard: Responsive 3D PlayerModel card grid, creature nameplates, flip/mismatch state, and popups.

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

local CARD_BACK_ICON = 133177 -- Interface\ICONS\INV_Helmet_74
local MISMATCH_DELAY = 0.95
local MAX_CARDS = 20
local CARD_GAP = 9

local IDLE_BACK_RIM = { 0.26, 0.30, 0.40, 0.95 }
local HOVER_BACK_RIM = { 0.22, 0.94, 0.88, 1.00 }
local MATCHED_RIM = { 0.24, 0.92, 0.56, 0.95 }
local MISMATCH_RIM = { 0.96, 0.30, 0.32, 1.00 }
local UP_RIM = { 0.22, 0.94, 0.88, 0.95 }

ns.Matchcraft = ns.Matchcraft or {}
local L = ns.Matchcraft.L

---@class MatchcraftBoard
---@field owner MatchcraftModule
---@field [string] any
local Board = {}
Board.__index = Board
Board.CARD_BACK_ICON = CARD_BACK_ICON
ns.Matchcraft.Board = Board

local function ApplyModelLight(model)
    if not model or not model.SetLight then return end
    local pt = CreateVector3D and CreateVector3D(-0.6, 0.8, -0.7) or { -0.6, 0.8, -0.7 }
    local col = CreateColor and CreateColor(1, 1, 1, 1) or { 1, 1, 1 }

    -- Try modern Retail table signature first, then fall back to Classic positional SetLight args.
    local ok = pcall(model.SetLight, model, true, {
        omnidirectional = false,
        point = pt,
        ambientIntensity = 0.85,
        ambientColor = col,
        diffuseIntensity = 0.95,
        diffuseColor = col,
    })
    if not ok then pcall(model.SetLight, model, true, false, -0.6, 0.8, -0.7, 0.85, 1, 1, 1, 0.95, 1, 1, 1) end
end

local function CreateCardBack(btn)
    local back = CreateFrame("Frame", nil, btn)
    back:SetAllPoints()
    local backBg = back:CreateTexture(nil, "BACKGROUND")
    backBg:SetAllPoints()
    backBg:SetColorTexture(0.10, 0.12, 0.18, 0.98)

    local innerGlow = back:CreateTexture(nil, "ARTWORK", nil, 0)
    innerGlow:SetPoint("TOPLEFT", 4, -4)
    innerGlow:SetPoint("BOTTOMRIGHT", -4, 4)
    innerGlow:SetColorTexture(0.14, 0.17, 0.25, 0.65)

    local emblem = back:CreateTexture(nil, "ARTWORK", nil, 1)
    emblem:SetSize(34, 34)
    emblem:SetPoint("CENTER", 0, 0)
    emblem:SetTexture(CARD_BACK_ICON)
    emblem:SetDesaturated(true)
    emblem:SetAlpha(0.40)
    back.emblem = emblem

    back.rim = UI.AddRim(back, IDLE_BACK_RIM[1], IDLE_BACK_RIM[2], IDLE_BACK_RIM[3], IDLE_BACK_RIM[4], { sublevel = 2 })
    return back
end

local function CreateCardFront(board, btn)
    local front = CreateFrame("Frame", nil, btn)
    front:SetAllPoints()
    front:Hide()

    local frontBg = front:CreateTexture(nil, "BACKGROUND")
    frontBg:SetAllPoints()
    frontBg:SetColorTexture(0.09, 0.11, 0.16, 0.98)

    local nameBg = front:CreateTexture(nil, "ARTWORK", nil, 1)
    nameBg:SetPoint("BOTTOMLEFT", 1, 1)
    nameBg:SetPoint("BOTTOMRIGHT", -1, 1)
    nameBg:SetHeight(18)
    nameBg:SetColorTexture(0.04, 0.05, 0.08, 0.94)

    local nameLine = front:CreateTexture(nil, "ARTWORK", nil, 2)
    nameLine:SetPoint("BOTTOMLEFT", nameBg, "TOPLEFT", 0, 0)
    nameLine:SetPoint("BOTTOMRIGHT", nameBg, "TOPRIGHT", 0, 0)
    nameLine:SetHeight(1)
    nameLine:SetColorTexture(0.22, 0.28, 0.36, 0.80)

    local nameText = UI.MakeText(front, 10, 0.95, 0.97, 1.0)
    nameText:SetPoint("LEFT", nameBg, "LEFT", 4, 0)
    nameText:SetPoint("RIGHT", nameBg, "RIGHT", -4, 0)
    nameText:SetJustifyH("CENTER")
    nameText:SetWordWrap(false)
    front.nameText = nameText

    front.rim = UI.AddRim(front, UP_RIM[1], UP_RIM[2], UP_RIM[3], UP_RIM[4], { thickness = 2, sublevel = 3 })

    local badge = front:CreateTexture(nil, "OVERLAY", nil, 4)
    badge:SetSize(12, 12)
    badge:SetPoint("TOPRIGHT", -4, -4)
    badge:SetColorTexture(MATCHED_RIM[1], MATCHED_RIM[2], MATCHED_RIM[3], MATCHED_RIM[4])
    badge:Hide()
    front.matchBadge = badge

    local model = CreateFrame("PlayerModel", nil, front)
    model:SetPoint("TOPLEFT", 2, -2)
    model:SetPoint("BOTTOMRIGHT", -2, 20)
    model:EnableMouse(false)
    model:Hide()
    model:SetScript("OnModelLoaded", function()
        board:ApplyCardAppearance(btn)
    end)

    return front, model
end

---@param parentFrame any
---@param owner MatchcraftModule
---@return MatchcraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.rows = 4
    b.cols = 4
    b.cardW = 90
    b.cardH = 115
    b.gap = CARD_GAP
    b.slots = {}
    b.anim = Animator.New()
    b.wonPending = false

    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.05, 0.06, 0.09, 0.90)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.75, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local gridHost = CreateFrame("Frame", nil, frame)
    gridHost:SetPoint("CENTER", frame, "CENTER", 0, 0)
    gridHost:SetFrameLevel(baseLevel + 2)
    b.gridHost = gridHost

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 10)
    b.fxLayer = fxLayer
    b.textPool = FX.CreateTextPool(fxLayer, 20)

    for idx = 1, MAX_CARDS do
        b.slots[idx] = b:CreateCardSlot(idx, gridHost)
    end

    -- Re-initialize active PlayerModels whenever the window is shown again,
    -- because hiding a parent frame tears down PlayerModel GPU state in WoW.
    frame:SetScript("OnShow", function()
        b:RefreshVisibleModels()
    end)

    return b
end

function Board:CreateCardSlot(idx, parent)
    local btn = CreateFrame("Button", nil, parent)
    btn:Hide()
    btn.idx = idx
    btn.modelApplied = false
    btn.activeCard = nil

    btn.backFrame = CreateCardBack(btn)
    btn.frontFrame, btn.model = CreateCardFront(self, btn)

    btn:SetScript("OnClick", function()
        self:TryFlip(btn.idx)
    end)
    btn:SetScript("OnEnter", function()
        if btn.activeCard and btn.activeCard.state == "DOWN" and self.game and self.game.state == STATE.PLAYING then
            UI.SetRimColor(btn.backFrame.rim, HOVER_BACK_RIM)
            btn.backFrame.emblem:SetAlpha(0.75)
        end
    end)
    btn:SetScript("OnLeave", function()
        UI.SetRimColor(btn.backFrame.rim, IDLE_BACK_RIM)
        btn.backFrame.emblem:SetAlpha(0.40)
    end)

    return btn
end

function Board:ApplyCardAppearance(slot)
    local card = slot and slot.activeCard
    if not card or card.state == "DOWN" or not slot.frontFrame:IsShown() then return end
    slot.modelApplied = true
    local m = slot.model

    if m.SetPortraitZoom then pcall(m.SetPortraitZoom, m, 0.0) end
    if m.SetCamDistanceScale then pcall(m.SetCamDistanceScale, m, 1.18) end
    if m.SetFacing then pcall(m.SetFacing, m, 0.35) end
    if m.SetAnimation then pcall(m.SetAnimation, m, 0) end
    ApplyModelLight(m)
end

function Board:ShowCardModel(slot, card)
    slot.activeCard = card
    slot.modelApplied = false
    slot.model:Show()
    local displayID = card.creature and card.creature.displayID
    if displayID and slot.model.SetDisplayInfo then pcall(slot.model.SetDisplayInfo, slot.model, displayID) end
    -- Defer one frame because OnModelLoaded doesn't always fire for already-cached displayIDs.
    C_Timer.After(0, function()
        if slot:IsVisible() and slot.frontFrame:IsShown() and slot.activeCard == card and not slot.modelApplied then
            self:ApplyCardAppearance(slot)
        end
    end)
end

function Board:HideCardModel(slot)
    slot.modelApplied = false
    slot.model:Hide()
    if slot.model.ClearModel then pcall(slot.model.ClearModel, slot.model) end
end

function Board:SyncSlot(idx, isMismatch)
    local g = self.game
    local slot = self.slots[idx]
    local card = g and g.cards and g.cards[idx]
    if not slot or not card then return end

    slot.activeCard = card
    if card.state == "DOWN" then
        self:HideCardModel(slot)
        slot.frontFrame:Hide()
        slot.backFrame:Show()
        return
    end

    slot.backFrame:Hide()
    slot.frontFrame.nameText:SetText((card.creature and card.creature.name) or "")

    if card.state == "MATCHED" then
        UI.SetRimColor(slot.frontFrame.rim, MATCHED_RIM)
        slot.frontFrame.matchBadge:Show()
    elseif isMismatch then
        UI.SetRimColor(slot.frontFrame.rim, MISMATCH_RIM)
        slot.frontFrame.matchBadge:Hide()
    else
        UI.SetRimColor(slot.frontFrame.rim, UP_RIM)
        slot.frontFrame.matchBadge:Hide()
    end

    local wasHidden = not slot.frontFrame:IsShown()
    slot.frontFrame:Show()
    if wasHidden then self:ShowCardModel(slot, card) end
end

function Board:RefreshVisibleModels()
    local g = self.game
    if not g or not g.cards then return end
    for idx, card in ipairs(g.cards) do
        local slot = self.slots[idx]
        if slot and card.state ~= "DOWN" and slot.frontFrame:IsShown() then self:ShowCardModel(slot, card) end
    end
end

function Board:ClearPendingMismatch()
    self.anim:CancelTag("mismatch")
    if self.game and self.game.mismatchPending then
        local cleared = self.game:ResolveMismatch()
        if cleared then
            self:SyncSlot(cleared[1], false)
            self:SyncSlot(cleared[2], false)
        end
    end
end

function Board:LayoutAll()
    local g = self.game
    local rows = (g and g.rows) or self.rows
    local cols = (g and g.cols) or self.cols
    local cw, ch, gap = self.cardW, self.cardH, self.gap

    local gridW = cols * cw + (cols - 1) * gap
    local gridH = rows * ch + (rows - 1) * gap
    self.gridHost:SetSize(gridW, gridH)
    self.frame:SetSize(gridW + 20, gridH + 20)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)

    local total = rows * cols
    local emblemSize = max(22, min(40, floor(cw * 0.40)))
    for idx = 1, MAX_CARDS do
        local slot = self.slots[idx]
        if idx <= total then
            local r = floor((idx - 1) / cols) + 1
            local c = ((idx - 1) % cols) + 1
            slot:SetSize(cw, ch)
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", self.gridHost, "TOPLEFT", (c - 1) * (cw + gap), -((r - 1) * (ch + gap)))
            slot.backFrame.emblem:SetSize(emblemSize, emblemSize)
            slot:Show()
        else
            self:HideCardModel(slot)
            slot:Hide()
        end
    end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or not availH then return end
    local g = self.game
    local rows = (g and g.rows) or self.rows
    local cols = (g and g.cols) or self.cols
    local gap = self.gap

    -- Maintain 0.78 portrait aspect ratio while fitting within available stage minus padding.
    local maxCardW = floor((availW - 36 - (cols - 1) * gap) / cols)
    local maxCardH = floor((availH - 36 - (rows - 1) * gap) / rows)
    local ch = max(64, min(maxCardH, floor(maxCardW / 0.78)))
    local cw = max(50, floor(ch * 0.78))

    self.rows = rows
    self.cols = cols
    self.cardW = cw
    self.cardH = ch
    self:LayoutAll()
end

function Board:ClearAllAnimations()
    self.anim:Clear()
    self.wonPending = false
end

function Board:FinishAndSnap()
    self.anim:FinishAll()
    self:ClearPendingMismatch()
end

---@param game MatchcraftGame
function Board:BindGame(game)
    self:ClearAllAnimations()
    self.game = game
    self.rows = game.rows
    self.cols = game.cols

    for idx = 1, MAX_CARDS do
        self:HideCardModel(self.slots[idx])
        self.slots[idx].activeCard = nil
    end

    self:LayoutAll()
    for idx = 1, #game.cards do
        self:SyncSlot(idx, false)
    end
end

function Board:GridCellPos(row, col)
    local x = (col - 0.5) * self.cardW + (col - 1) * self.gap
    local y = -((row - 0.5) * self.cardH + (row - 1) * self.gap)
    return x, y
end

function Board:CardCenterPos(idx)
    local r = floor((idx - 1) / self.cols) + 1
    local c = ((idx - 1) % self.cols) + 1
    return self:GridCellPos(r, c)
end

function Board:SpawnPopupXY(x, y, text, fontSize, color)
    FX.Popup(self.anim, self.textPool, self.gridHost, x, y, text, fontSize or 20, color, {
        point = "TOPLEFT",
        rise = 28,
        dur = 1.05,
        fadeStart = 0,
    })
end

---@param text string
---@param fontSize? number
---@param color? number[]
function Board:SpawnCenterPopup(text, fontSize, color)
    local midX = (self.cols * self.cardW + (self.cols - 1) * self.gap) * 0.5
    local midY = -(self.rows * self.cardH + (self.rows - 1) * self.gap) * 0.5
    self:SpawnPopupXY(midX, midY, text, fontSize, color)
end

function Board:TryFlip(idx)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or self.wonPending then return end

    local res = g:FlipCard(idx)
    if not res then return end

    if res.clearedMismatch then self:CancelMismatchTimerAndSync(res.clearedMismatch) end

    self:SyncSlot(idx, false)
    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")

    if not res.secondFlip then return end

    if res.matched then
        self:SyncSlot(res.a, false)
        self:SyncSlot(res.b, false)
        Addon:PlaySound("IG_QUEST_LIST_COMPLETE", "QUEST_COMPLETED")

        local x, y = self:CardCenterPos(idx)
        local msg = (res.streak and res.streak >= 2) and L.POPUP_MATCH_STREAK_FMT:format(res.streak) or L.POPUP_MATCH
        local col = (res.streak and res.streak >= 2) and COLORS.goldBright or COLORS.green
        self:SpawnPopupXY(x, y, msg, 18, col)

        self.owner:OnMatchFound(res)

        if res.won then
            self.wonPending = true
            local dur = g.isTutorial and 0.95 or 1.25
            self:SpawnCenterPopup(g.isTutorial and L.POPUP_STEP_COMPLETE or L.POPUP_ALL_MATCHED, 24, COLORS.goldBright)
            Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")
            self.anim:After(dur, function()
                self.wonPending = false
                if g.isTutorial then
                    self.owner:OnTutorialStepDone()
                else
                    self.owner:OnBoardCleared()
                end
            end, "won")
        end
    else
        self:SyncSlot(res.a, true)
        self:SyncSlot(res.b, true)
        self.anim:After(MISMATCH_DELAY, function()
            local cleared = g:ResolveMismatch()
            if cleared then
                self:SyncSlot(cleared[1], false)
                self:SyncSlot(cleared[2], false)
            end
        end, "mismatch")
        self.owner:OnTurnFinished()
    end
end

function Board:CancelMismatchTimerAndSync(cleared)
    self.anim:CancelTag("mismatch")
    self:SyncSlot(cleared[1], false)
    self:SyncSlot(cleared[2], false)
end

---@param dt number
function Board:OnUpdate(dt)
    self.anim:Update(dt)
end
