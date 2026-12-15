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
local Util = ns.Util
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

local Tex = Util.MediaPath("Matchcraft")
local TEX_CARD_BACK = Tex("card_back")

local CARD_BACK_ICON = 133177 -- Interface\ICONS\INV_Helmet_74
local MISMATCH_DELAY = 0.95
local MAX_CARDS = 20
local CARD_GAP = 9

local IDLE_BACK_RIM = { 0.48, 0.40, 0.24, 0.90 }
local HOVER_BACK_RIM = { 0.22, 0.94, 0.88, 1.00 }
local MATCHED_RIM = { 0.24, 0.92, 0.56, 0.95 }
local MISMATCH_RIM = { 0.96, 0.30, 0.32, 1.00 }
local UP_RIM = { 0.22, 0.94, 0.88, 0.95 }
local TRANSPARENT = { 0, 0, 0, 0 }
local BACK_IDLE_TINT = { 0.88, 0.90, 0.95 }
local BACK_HOVER_TINT = { 1.00, 1.00, 1.00 }
local HOVER_SHEEN_ALPHA = 0.20

local DEFAULT_MODEL_OPTS = {
    portraitZoom = 0.0,
    camDistance = 1.18,
    facing = 0.35,
    posX = 0.0,
    posY = 0.0,
    posZ = 0.0,
}

ns.Matchcraft = ns.Matchcraft or {}
local L = ns.Matchcraft.L
local Creatures = ns.Matchcraft.Creatures

---@class MatchcraftBoard
---@field owner MatchcraftModule
---@field [string] any
local Board = {}
Board.__index = Board
Board.CARD_BACK_ICON = CARD_BACK_ICON
Board.CARD_GAP = CARD_GAP
Board.DEFAULT_MODEL_OPTS = DEFAULT_MODEL_OPTS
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

local function SetCardBackHovered(back, hovered)
    local tint = hovered and BACK_HOVER_TINT or BACK_IDLE_TINT
    back.art:SetVertexColor(tint[1], tint[2], tint[3])
    back.hoverSheen:SetAlpha(hovered and HOVER_SHEEN_ALPHA or 0)
    UI.SetRimColor(back.rim, hovered and HOVER_BACK_RIM or IDLE_BACK_RIM)
    UI.SetRimColor(back.hoverRim, hovered and HOVER_BACK_RIM or TRANSPARENT)
end

local function CreateCardBack(btn)
    local back = CreateFrame("Frame", nil, btn)
    back:SetAllPoints()

    local art = back:CreateTexture(nil, "ARTWORK", nil, 0)
    art:SetAllPoints()
    art:SetTexture(TEX_CARD_BACK)
    art:SetVertexColor(BACK_IDLE_TINT[1], BACK_IDLE_TINT[2], BACK_IDLE_TINT[3])
    back.art = art

    local hoverSheen = back:CreateTexture(nil, "ARTWORK", nil, 1)
    hoverSheen:SetPoint("TOPLEFT", 1, -1)
    hoverSheen:SetPoint("BOTTOMRIGHT", -1, 1)
    hoverSheen:SetColorTexture(0.22, 0.94, 0.88, 1.0)
    hoverSheen:SetBlendMode("ADD")
    hoverSheen:SetAlpha(0)
    back.hoverSheen = hoverSheen

    back.rim = UI.AddRim(back, IDLE_BACK_RIM[1], IDLE_BACK_RIM[2], IDLE_BACK_RIM[3], IDLE_BACK_RIM[4], { sublevel = 2 })
    back.hoverRim = UI.AddRim(back, HOVER_BACK_RIM[1], HOVER_BACK_RIM[2], HOVER_BACK_RIM[3], 0, { thickness = 2, sublevel = 3 })
    UI.SetRimColor(back.hoverRim, TRANSPARENT)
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
        if btn._onModelLoaded then
            btn._onModelLoaded()
        else
            board:ApplyCardAppearance(btn)
        end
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
            SetCardBackHovered(btn.backFrame, true)
        end
    end)
    btn:SetScript("OnLeave", function()
        SetCardBackHovered(btn.backFrame, false)
    end)

    return btn
end

---@param availW number
---@param availH number
---@param rows integer
---@param cols integer
---@return integer, integer
function Board.ComputeCardSize(availW, availH, rows, cols)
    local gap = CARD_GAP
    -- Maintain 0.78 portrait aspect ratio while fitting within available stage minus padding.
    local maxCardW = floor((availW - 36 - (cols - 1) * gap) / cols)
    local maxCardH = floor((availH - 36 - (rows - 1) * gap) / rows)
    local ch = max(64, min(maxCardH, floor(maxCardW / 0.78)))
    local cw = max(50, floor(ch * 0.78))
    return cw, ch
end

---@param model any
---@param opts? table
function Board.ApplyModelAppearance(model, opts)
    if not model then return end
    local d = DEFAULT_MODEL_OPTS
    local portraitZoom = (opts and opts.portraitZoom ~= nil) and opts.portraitZoom or d.portraitZoom
    local camDistance = (opts and opts.camDistance ~= nil) and opts.camDistance or d.camDistance
    local posX = (opts and opts.posX ~= nil) and opts.posX or d.posX
    local posY = (opts and opts.posY ~= nil) and opts.posY or d.posY
    local posZ = (opts and opts.posZ ~= nil) and opts.posZ or d.posZ
    local facing = (opts and opts.facing ~= nil) and opts.facing or d.facing

    if model.SetPortraitZoom then pcall(model.SetPortraitZoom, model, portraitZoom) end
    if model.SetCamDistanceScale then pcall(model.SetCamDistanceScale, model, camDistance) end
    if model.RefreshCamera then pcall(model.RefreshCamera, model) end
    if model.SetPosition then pcall(model.SetPosition, model, posX, posY, posZ) end
    if model.SetFacing then pcall(model.SetFacing, model, facing) end
    if model.SetAnimation then pcall(model.SetAnimation, model, 0) end
    ApplyModelLight(model)
end

local function GetCreatureModelOpts(c)
    if not c then return nil end
    local hasOpts = c.camDistance ~= nil or c.portraitZoom ~= nil or c.facing ~= nil or c.posX ~= nil or c.posY ~= nil or c.posZ ~= nil
    if hasOpts then return c end
    return Creatures and Creatures.GetModelOpts and Creatures.GetModelOpts(c.displayID) or nil
end

---@param owner table
---@param model any
---@param displayID integer|nil
---@param getOpts fun(): table|nil
---@param isActive fun(): boolean
function Board.LoadDisplayModel(owner, model, displayID, getOpts, isActive)
    if not owner or not model then return end
    owner.loadToken = (owner.loadToken or 0) + 1
    local token = owner.loadToken
    owner.modelApplied = false

    local function ApplyIfCurrent()
        if owner.loadToken ~= token or not isActive() then return end
        owner.modelApplied = true
        Board.ApplyModelAppearance(model, getOpts())
    end

    model:Show()
    if model.ClearModel then pcall(model.ClearModel, model) end

    owner._onModelLoaded = function()
        if owner.loadToken ~= token or not isActive() then return end
        ApplyIfCurrent()
        C_Timer.After(0, ApplyIfCurrent)
        C_Timer.After(0.05, ApplyIfCurrent)
    end

    -- Defer SetDisplayInfo until after the frame layout pass so PlayerModel has final dimensions,
    -- then re-apply framing across staggered ticks so large uncached models settle after streaming.
    C_Timer.After(0, function()
        if owner.loadToken ~= token or not isActive() then return end
        if displayID and model.SetDisplayInfo then pcall(model.SetDisplayInfo, model, displayID) end
        ApplyIfCurrent()
        C_Timer.After(0, ApplyIfCurrent)
        C_Timer.After(0.05, ApplyIfCurrent)
        C_Timer.After(0.15, ApplyIfCurrent)
        C_Timer.After(0.35, ApplyIfCurrent)
    end)
end

function Board:ApplyCardAppearance(slot)
    local card = slot and slot.activeCard
    if not card or card.state == "DOWN" or not slot.frontFrame:IsShown() then return end
    slot.modelApplied = true
    Board.ApplyModelAppearance(slot.model, GetCreatureModelOpts(card.creature))
end

function Board:ShowCardModel(slot, card)
    slot.activeCard = card
    local displayID = card.creature and card.creature.displayID
    Board.LoadDisplayModel(slot, slot.model, displayID, function()
        return slot.activeCard and GetCreatureModelOpts(slot.activeCard.creature)
    end, function()
        return slot:IsVisible() and slot.frontFrame:IsShown() and slot.activeCard == card
    end)
end

function Board:HideCardModel(slot)
    slot.loadToken = (slot.loadToken or 0) + 1
    slot._onModelLoaded = nil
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
        SetCardBackHovered(slot.backFrame, false)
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
    for idx = 1, MAX_CARDS do
        local slot = self.slots[idx]
        if idx <= total then
            local r = floor((idx - 1) / cols) + 1
            local c = ((idx - 1) % cols) + 1
            slot:SetSize(cw, ch)
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", self.gridHost, "TOPLEFT", (c - 1) * (cw + gap), -((r - 1) * (ch + gap)))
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

    local cw, ch = Board.ComputeCardSize(availW, availH, rows, cols)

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
