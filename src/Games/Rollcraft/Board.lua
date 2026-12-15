-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RollcraftBoard: Responsive tavern dice tray, Relic shelf, tumble animations, and Relic draft overlay.

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min
local sin = math.sin

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

ns.Rollcraft = ns.Rollcraft or {}
local L = ns.Rollcraft.L
local Relics = ns.Rollcraft.Relics
local Game = ns.Rollcraft.Game

local Tex = Util.MediaPath("Rollcraft")

local DIE_TEX = {
    [1] = Tex("die_1"),
    [2] = Tex("die_2"),
    [3] = Tex("die_3"),
    [4] = Tex("die_4"),
    [5] = Tex("die_5"),
    [6] = Tex("die_6"),
}
local TEX_DIE_LOCKED = Tex("die_locked")
local TEX_GLOW = Tex("glow")

local RIM_SLOT_EMPTY = { 0.20, 0.24, 0.32, 0.70 }
local RIM_DIE_IDLE = { 0.26, 0.32, 0.42, 0.80 }
local RIM_DIE_SCORING = { 0.22, 0.92, 0.86, 0.95 }
local RIM_DIE_LOCKED = { 0.98, 0.80, 0.24, 1.00 }
local RIM_RELIC_IDLE = { 0.28, 0.34, 0.44, 0.90 }
local RIM_RELIC_HOVER = { 0.28, 0.96, 0.90, 1.00 }

local ROLL_DUR = 0.26
local WIN_DELAY = 0.85
local LOSS_DELAY = 0.85
local RELIC_DELAY = 0.45
local TUT_DELAY = 0.65

---@class RollcraftBoard
---@field owner RollcraftModule
---@field anim GamesAnimator
---@field [string] any
local Board = {}
Board.__index = Board
ns.Rollcraft.Board = Board

local function CreateLayers(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.06, 0.07, 0.11, 0.96)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local hudLayer = CreateFrame("Frame", nil, frame)
    hudLayer:SetAllPoints()
    hudLayer:SetFrameLevel(baseLevel + 3)
    b.hudLayer = hudLayer

    local trayLayer = CreateFrame("Frame", nil, frame)
    trayLayer:SetAllPoints()
    trayLayer:SetFrameLevel(baseLevel + 5)
    b.trayLayer = trayLayer

    local pickLayer = CreateFrame("Frame", nil, frame)
    pickLayer:SetAllPoints()
    pickLayer:SetFrameLevel(baseLevel + 10)
    pickLayer:Hide()
    b.pickLayer = pickLayer

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 16)
    b.fxLayer = fxLayer

    local tutBanner = UI.MakeText(fxLayer, 16, 0.24, 0.96, 0.90)
    tutBanner:SetPoint("BOTTOM", frame, "BOTTOM", 0, 12)
    tutBanner:Hide()
    b.tutBanner = tutBanner
end

local function CreateRoundHud(b)
    local hud = b.hudLayer

    local banner = UI.MakePanel(hud, { 0.09, 0.12, 0.17, 0.95 }, { 0.22, 0.28, 0.38, 0.90 })
    b.banner = banner

    b.roundText = UI.MakeText(banner, 14, COLORS.tealBright)
    b.roundText:SetPoint("LEFT", 14, 0)

    b.handsText = UI.MakeText(banner, 13, COLORS.gold)
    b.handsText:SetPoint("RIGHT", -14, 0)

    local barBg = UI.MakePanel(banner, { 0.04, 0.05, 0.08, 0.95 }, { 0.24, 0.30, 0.40, 0.90 })
    barBg:SetHeight(20)
    b.barBg = barBg

    local barFill = barBg:CreateTexture(nil, "ARTWORK", nil, 1)
    barFill:SetPoint("TOPLEFT", 1, -1)
    barFill:SetPoint("BOTTOMLEFT", 1, 1)
    barFill:SetWidth(1)
    barFill:SetColorTexture(0.18, 0.84, 0.78, 0.88)
    b.barFill = barFill

    b.barLabel = UI.MakeText(barBg, 11, COLORS.white)
    b.barLabel:SetPoint("CENTER", 0, 0)

    -- Relic Shelf
    b.relicLabel = UI.MakeText(hud, 10, COLORS.labelTeal)
    b.relicLabel:SetText(L.RELICS_LABEL)

    b.relicSlots = {}
    for i = 1, Game.MAX_RELIC_SLOTS do
        local slot = CreateFrame("Frame", nil, hud)
        slot.bg = slot:CreateTexture(nil, "BACKGROUND", nil, 0)
        slot.bg:SetAllPoints()
        slot.bg:SetColorTexture(0.08, 0.10, 0.15, 0.92)
        slot.rim = UI.AddRim(slot, RIM_SLOT_EMPTY[1], RIM_SLOT_EMPTY[2], RIM_SLOT_EMPTY[3], RIM_SLOT_EMPTY[4], { thickness = 2, sublevel = 3 })
        slot.icon = slot:CreateTexture(nil, "ARTWORK", nil, 1)
        slot.icon:SetPoint("TOPLEFT", 3, -3)
        slot.icon:SetPoint("BOTTOMRIGHT", -3, 3)
        slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        slot.icon:Hide()
        slot:EnableMouse(true)
        slot:SetScript("OnEnter", function(self)
            b:ShowRelicSlotTooltip(self, i)
        end)
        slot:SetScript("OnLeave", UI.HideTooltip)
        b.relicSlots[i] = slot
    end
end

local function CreateDiceAndPreview(b)
    local tray = b.trayLayer

    b.diceButtons = {}
    for i = 1, 6 do
        local btn = CreateFrame("Button", nil, tray)
        btn._idx = i

        btn.face = btn:CreateTexture(nil, "ARTWORK", nil, 1)
        btn.face:SetAllPoints()
        btn.face:SetTexture(DIE_TEX[1])

        btn.lockOverlay = btn:CreateTexture(nil, "OVERLAY", nil, 2)
        btn.lockOverlay:SetAllPoints()
        btn.lockOverlay:SetTexture(TEX_DIE_LOCKED)
        btn.lockOverlay:Hide()

        btn.rim = UI.AddRim(btn, RIM_DIE_IDLE[1], RIM_DIE_IDLE[2], RIM_DIE_IDLE[3], RIM_DIE_IDLE[4], { thickness = 2, sublevel = 3 })

        btn.glow = btn:CreateTexture(nil, "OVERLAY", nil, 4)
        btn.glow:SetPoint("TOPLEFT", -8, 8)
        btn.glow:SetPoint("BOTTOMRIGHT", 8, -8)
        btn.glow:SetTexture(TEX_GLOW)
        btn.glow:SetBlendMode("ADD")
        btn.glow:Hide()

        btn.heldBadge = UI.MakeText(btn, 10, COLORS.goldBright)
        btn.heldBadge:SetPoint("TOP", btn, "BOTTOM", 0, -4)
        btn.heldBadge:SetText(L.DIE_HELD)
        btn.heldBadge:Hide()

        btn:SetScript("OnClick", function()
            b:OnDieClicked(i)
        end)
        btn:SetScript("OnEnter", function()
            b:OnDieEnter(i)
        end)
        btn:SetScript("OnLeave", function()
            b:OnDieLeave(i)
        end)
        btn:Hide()
        b.diceButtons[i] = btn
    end

    local previewBox = UI.MakePanel(tray, { 0.09, 0.13, 0.19, 0.96 }, { 0.22, 0.84, 0.78, 0.85 })
    b.previewBox = previewBox

    b.previewText = UI.MakeText(previewBox, 16, COLORS.white)
    b.previewText:SetPoint("TOP", 0, -10)

    b.previewSub = UI.MakeText(previewBox, 11, COLORS.gold)
    b.previewSub:SetPoint("BOTTOM", 0, 8)

    b.rerollBtn = UI.MakeButton(tray, 152, 34, L.BTN_REROLL_FMT:format(2), function()
        b:OnRerollClicked()
    end, "default", 13)
    b.rerollGlow = b.rerollBtn:CreateTexture(nil, "OVERLAY", nil, 5)
    b.rerollGlow:SetPoint("TOPLEFT", -8, 8)
    b.rerollGlow:SetPoint("BOTTOMRIGHT", 8, -8)
    b.rerollGlow:SetTexture(TEX_GLOW)
    b.rerollGlow:SetBlendMode("ADD")
    b.rerollGlow:Hide()

    b.scoreBtn = UI.MakeButton(tray, 152, 34, L.BTN_SCORE_HAND, function()
        b:OnScoreClicked()
    end, "primary", 13)
    b.scoreGlow = b.scoreBtn:CreateTexture(nil, "OVERLAY", nil, 5)
    b.scoreGlow:SetPoint("TOPLEFT", -8, 8)
    b.scoreGlow:SetPoint("BOTTOMRIGHT", 8, -8)
    b.scoreGlow:SetTexture(TEX_GLOW)
    b.scoreGlow:SetBlendMode("ADD")
    b.scoreGlow:Hide()
end

local function CreateRelicPickOverlay(b)
    local layer = b.pickLayer

    local shade = layer:CreateTexture(nil, "BACKGROUND", nil, 0)
    shade:SetAllPoints()
    shade:SetColorTexture(0.03, 0.04, 0.07, 0.86)

    b.pickTitle = UI.MakeText(layer, 18, COLORS.goldBright)
    b.pickTitle:SetText(L.RELIC_PICK_TITLE)

    b.pickSub = UI.MakeText(layer, 11, COLORS.muted)
    b.pickSub:SetText(L.RELIC_PICK_SUB)

    b.pickCards = {}
    for i = 1, 3 do
        local card = CreateFrame("Button", nil, layer)
        card.bg = card:CreateTexture(nil, "BACKGROUND", nil, 1)
        card.bg:SetAllPoints()
        card.bg:SetColorTexture(0.10, 0.13, 0.19, 0.98)
        card.rim = UI.AddRim(card, RIM_RELIC_IDLE[1], RIM_RELIC_IDLE[2], RIM_RELIC_IDLE[3], RIM_RELIC_IDLE[4], { thickness = 2, sublevel = 4 })

        card.glow = card:CreateTexture(nil, "OVERLAY", nil, 3)
        card.glow:SetPoint("TOPLEFT", -8, 8)
        card.glow:SetPoint("BOTTOMRIGHT", 8, -8)
        card.glow:SetTexture(TEX_GLOW)
        card.glow:SetBlendMode("ADD")
        card.glow:Hide()

        card.iconFrame = CreateFrame("Frame", nil, card)
        card.iconFrame:SetSize(48, 48)
        card.iconFrame:SetPoint("TOP", 0, -18)
        card.iconRim = UI.AddRim(card.iconFrame, 0.94, 0.76, 0.28, 0.95, 0)

        card.icon = card.iconFrame:CreateTexture(nil, "ARTWORK")
        card.icon:SetPoint("TOPLEFT", 2, -2)
        card.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        card.rarity = UI.MakeText(card, 10, COLORS.teal)
        card.rarity:SetPoint("TOP", card.iconFrame, "BOTTOM", 0, -10)

        card.title = UI.MakeText(card, 13, COLORS.white)
        card.title:SetPoint("TOP", card.rarity, "BOTTOM", 0, -6)
        card.title:SetPoint("LEFT", 10, 0)
        card.title:SetPoint("RIGHT", -10, 0)
        card.title:SetJustifyH("CENTER")

        card.desc = UI.MakeText(card, 11, COLORS.text)
        card.desc:SetPoint("TOP", card.title, "BOTTOM", 0, -10)
        card.desc:SetPoint("LEFT", 12, 0)
        card.desc:SetPoint("RIGHT", -12, 0)
        card.desc:SetJustifyH("CENTER")
        card.desc:SetWordWrap(true)

        card:SetScript("OnClick", function()
            if card._relicId then b:OnRelicCardClicked(card._relicId) end
        end)
        card:SetScript("OnEnter", function()
            UI.SetRimColor(card.rim, RIM_RELIC_HOVER)
        end)
        card:SetScript("OnLeave", function()
            local r = card._rarityColor or RIM_RELIC_IDLE
            UI.SetRimColor(card.rim, r)
        end)
        b.pickCards[i] = card
    end
end

---@param parentFrame any
---@param owner RollcraftModule
---@return RollcraftBoard
function Board.New(parentFrame, owner)
    local self = setmetatable({}, Board)
    self.owner = owner
    self.parentFrame = parentFrame
    self.anim = Animator.New()
    self.busy = false
    self.hoveredDie = nil
    self.tutTime = 0
    self.boardW = 640
    self.boardH = 440

    CreateLayers(self, parentFrame)
    CreateRoundHud(self)
    CreateDiceAndPreview(self)
    CreateRelicPickOverlay(self)

    self.textPool = FX.CreateTextPool(self.fxLayer, 20)
    return self
end

function Board:BindGame(game)
    self.game = game
    self.anim:Clear()
    self.busy = false
    self.hoveredDie = nil
    self:RefreshAll()
    self:UpdateTutorialBanner()
end

function Board:Resize(availW, availH)
    local w = max(460, floor((availW or 680) - 16))
    local h = max(360, floor((availH or 460) - 12))
    self.boardW = w
    self.boardH = h
    self.frame:SetSize(w, h)

    -- Banner
    self.banner:SetSize(w - 28, 44)
    self.banner:ClearAllPoints()
    self.banner:SetPoint("TOP", self.frame, "TOP", 0, -12)
    local barW = max(140, min(260, floor((w - 28) * 0.42)))
    self.barBg:SetWidth(barW)
    self.barBg:ClearAllPoints()
    self.barBg:SetPoint("CENTER", self.banner, "CENTER", 0, 0)

    -- Relic Shelf
    local relicSz = max(30, min(40, floor((w - 140) / Game.MAX_RELIC_SLOTS)))
    local relicGap = 8
    local shelfW = Game.MAX_RELIC_SLOTS * relicSz + (Game.MAX_RELIC_SLOTS - 1) * relicGap
    local shelfX = floor((w - shelfW) * 0.5)
    local shelfY = 74

    self.relicLabel:ClearAllPoints()
    self.relicLabel:SetPoint("BOTTOM", self.frame, "TOP", 0, -(shelfY - 4))
    for i = 1, Game.MAX_RELIC_SLOTS do
        local s = self.relicSlots[i]
        s:SetSize(relicSz, relicSz)
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", self.frame, "TOPLEFT", shelfX + (i - 1) * (relicSz + relicGap), -shelfY)
    end

    -- Preview + Actions anchored upward from bottom, Dice centered between shelf & preview
    local actionY = 44
    self.rerollBtn:ClearAllPoints()
    self.rerollBtn:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOM", -10, actionY)
    self.scoreBtn:ClearAllPoints()
    self.scoreBtn:SetPoint("BOTTOMLEFT", self.frame, "BOTTOM", 10, actionY)

    local previewW = min(460, w - 40)
    self.previewBox:SetSize(previewW, 54)
    self.previewBox:ClearAllPoints()
    self.previewBox:SetPoint("BOTTOM", self.frame, "BOTTOM", 0, actionY + 48)

    self:LayoutDice()

    -- Relic Pick Overlay cards
    local pickCardW = max(132, min(176, floor((w - 64) / 3)))
    local pickCardH = max(188, min(230, floor(h * 0.54)))
    local pickGap = 14
    local pickTotalW = 3 * pickCardW + 2 * pickGap
    local pickX = floor((w - pickTotalW) * 0.5)
    local pickY = floor((h - pickCardH) * 0.5) + 18

    self.pickTitle:ClearAllPoints()
    self.pickTitle:SetPoint("TOP", self.pickLayer, "TOP", 0, -(pickY - 54))
    self.pickSub:ClearAllPoints()
    self.pickSub:SetPoint("TOP", self.pickTitle, "BOTTOM", 0, -6)

    for i = 1, 3 do
        local card = self.pickCards[i]
        card:SetSize(pickCardW, pickCardH)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", self.pickLayer, "TOPLEFT", pickX + (i - 1) * (pickCardW + pickGap), -pickY)
    end

    self:RefreshAll()
end

function Board:LayoutDice()
    local g = self.game
    local count = (g and g.dice and #g.dice > 0) and #g.dice or Game.BASE_DICE
    local w, h = self.boardW, self.boardH
    local dieGap = max(8, min(16, floor(w * 0.02)))
    local maxFromW = floor((w - 56 - (count - 1) * dieGap) / count)
    local availMidH = max(60, h - 275)
    local dieSz = max(48, min(86, maxFromW, availMidH))

    local totalW = count * dieSz + (count - 1) * dieGap
    local startX = floor((w - totalW) * 0.5)
    local midY = floor(124 + (h - 146 - 134 - dieSz) * 0.5)

    for i = 1, 6 do
        local btn = self.diceButtons[i]
        btn:SetSize(dieSz, dieSz)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.frame, "TOPLEFT", startX + (i - 1) * (dieSz + dieGap), -midY)
    end
end

function Board:RefreshAll()
    local g = self.game
    if not g then return end

    self:LayoutDice()

    -- Top banner
    self.roundText:SetText(L.ROUND_BANNER_FMT:format(g.round or 1, Game.TOTAL_ROUNDS))
    self.handsText:SetText(L.HANDS_LEFT_FMT:format(g.handsLeft or 0))
    local target = max(1, g.roundTarget or 150)
    local rScore = g.roundScore or 0
    self.barLabel:SetText(L.ROUND_PROGRESS_FMT:format(rScore, target))
    local frac = min(1.0, max(0.0, rScore / target))
    local innerW = max(1, (self.barBg:GetWidth() or 180) - 2)
    self.barFill:SetWidth(max(1, floor(innerW * frac)))
    if rScore >= target then
        self.barFill:SetColorTexture(0.24, 0.92, 0.56, 0.92)
    else
        self.barFill:SetColorTexture(0.18, 0.84, 0.78, 0.88)
    end

    -- Relic Shelf
    self.relicLabel:SetText(L.RELICS_LABEL)
    for i = 1, Game.MAX_RELIC_SLOTS do
        local slot = self.relicSlots[i]
        local rid = g.relics and g.relics[i]
        local relic = rid and Relics.GetById(rid)
        if relic then
            slot.icon:SetTexture(relic.icon)
            slot.icon:Show()
            UI.SetRimColor(slot.rim, Relics.RARITY_COLORS[relic.rarity] or RIM_RELIC_IDLE)
        else
            slot.icon:Hide()
            UI.SetRimColor(slot.rim, RIM_SLOT_EMPTY)
        end
    end

    local isPick = g.phase == "RELIC_PICK" and g.state == STATE.PLAYING
    self.trayLayer:SetShown(not isPick)
    self.pickLayer:SetShown(isPick)

    if isPick then
        self:RefreshRelicPick()
        return
    end

    -- Dice + Live Eval
    local eval = (#g.dice > 0) and g:EvaluateCurrentHand() or nil
    for i = 1, 6 do
        local btn = self.diceButtons[i]
        local val = g.dice and g.dice[i]
        if val then
            btn.face:SetTexture(DIE_TEX[val] or DIE_TEX[1])
            local isLocked = g.locked and g.locked[i]
            local isScoring = eval and eval.scoringIndices and eval.scoringIndices[i]
            btn.lockOverlay:SetShown(isLocked)
            btn.heldBadge:SetText(L.DIE_HELD)
            btn.heldBadge:SetShown(isLocked)
            if isLocked then
                UI.SetRimColor(btn.rim, RIM_DIE_LOCKED)
            elseif self.hoveredDie == i then
                UI.SetRimColor(btn.rim, COLORS.goldBright)
            elseif isScoring then
                UI.SetRimColor(btn.rim, RIM_DIE_SCORING)
            else
                UI.SetRimColor(btn.rim, RIM_DIE_IDLE)
            end
            btn:Show()
        else
            btn:Hide()
        end
    end

    if eval then
        self.previewText:SetText(L.PREVIEW_CALC_FMT:format(eval.handName, eval.chips, eval.mult, eval.total))
        local beatsRound = (rScore + eval.total) >= target
        UI.SetTextColor(self.previewText, beatsRound and COLORS.green or COLORS.white)

        local trigCount = 0
        for _ in pairs(eval.triggeredRelics) do
            trigCount = trigCount + 1
        end
        if trigCount > 0 then
            self.previewSub:SetText(L.PREVIEW_RELICS_FMT:format(trigCount))
            self.previewSub:Show()
        else
            self.previewSub:Hide()
        end
    else
        self.previewText:SetText("")
        self.previewSub:Hide()
    end

    self.rerollBtn:SetText(L.BTN_REROLL_FMT:format(g.rerollsLeft or 0))
    if g:CanReroll() then
        self.rerollBtn:Enable()
        self.rerollBtn:SetStyle("default")
    else
        self.rerollBtn:Disable()
        self.rerollBtn:SetStyle("toggle_off")
    end

    self.scoreBtn:SetText(L.BTN_SCORE_HAND)
    if g.state == STATE.PLAYING and (not g.isTutorial or (g.tutorialStep and g.tutorialStep.requireAction == "score")) then
        self.scoreBtn:Enable()
        self.scoreBtn:SetStyle("primary")
    else
        self.scoreBtn:Disable()
        self.scoreBtn:SetStyle("toggle_off")
    end
end

function Board:RefreshRelicPick()
    local g = self.game
    if not g then return end
    self.pickTitle:SetText(L.RELIC_PICK_TITLE)
    self.pickSub:SetText(L.RELIC_PICK_SUB)

    local offers = g.pendingOffers or {}
    for i = 1, 3 do
        local card = self.pickCards[i]
        local rid = offers[i]
        local relic = rid and Relics.GetById(rid)
        if relic then
            local rc = Relics.RARITY_COLORS[relic.rarity] or RIM_RELIC_IDLE
            card._relicId = relic.id
            card._rarityColor = rc
            card.icon:SetTexture(relic.icon)
            card.rarity:SetText(Relics.RARITY_LABELS[relic.rarity] or relic.rarity)
            UI.SetTextColor(card.rarity, rc)
            UI.SetRimColor(card.iconRim, rc)
            UI.SetRimColor(card.rim, rc)
            card.title:SetText(relic.name)
            card.desc:SetText(relic.desc)
            card:Show()
        else
            card._relicId = nil
            card:Hide()
        end
    end
end

function Board:ShowRelicSlotTooltip(slotFrame, idx)
    local g = self.game
    local rid = g and g.relics and g.relics[idx]
    local relic = rid and Relics.GetById(rid)
    if relic then
        local rc = Relics.RARITY_COLORS[relic.rarity] or COLORS.tealBright
        local rLabel = Relics.RARITY_LABELS[relic.rarity] or relic.rarity
        UI.ShowTooltip(slotFrame, "ANCHOR_BOTTOM", relic.name, {
            { rLabel, rc[1], rc[2], rc[3] },
            relic.desc,
        }, rc)
    else
        UI.ShowTooltip(slotFrame, "ANCHOR_BOTTOM", L.RELIC_SLOT_EMPTY, { L.RELIC_SLOT_HINT }, COLORS.muted)
    end
end

function Board:UpdateTutorialBanner()
    local g = self.game
    if not g or not g.isTutorial or not g.tutorialStep then
        self.tutBanner:Hide()
        for i = 1, 6 do
            self.diceButtons[i].glow:Hide()
        end
        self.rerollGlow:Hide()
        self.scoreGlow:Hide()
        for i = 1, 3 do
            self.pickCards[i].glow:Hide()
        end
        return
    end
    local step = g.tutorialStep
    if step.requireAction == "lock_then_reroll" and step.stepPhase == "reroll" then
        self.tutBanner:SetText(step.secondBannerText or step.bannerText or "")
    else
        self.tutBanner:SetText(step.bannerText or "")
    end
    self.tutBanner:Show()
end

function Board:SpawnCenterPopup(text, size, color)
    FX.Popup(self.anim, self.textPool, self.frame, 0, 10, text, size or 20, color or COLORS.goldBright, { rise = 32, dur = 1.0 })
end

function Board:AnimateReroll(rolledIndices, finalDice, onDone)
    local t = 0
    local lastStep = -1
    local function Finish()
        for i = 1, #finalDice do
            local btn = self.diceButtons[i]
            if btn then btn.face:SetTexture(DIE_TEX[finalDice[i]] or DIE_TEX[1]) end
        end
        if onDone then onDone() end
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= ROLL_DUR then
                Finish()
                return true
            end
            local step = floor(t / 0.055)
            if step ~= lastStep then
                lastStep = step
                for k = 1, #rolledIndices do
                    local idx = rolledIndices[k]
                    local btn = self.diceButtons[idx]
                    if btn then
                        local fakeVal = ((step + idx * 2) % 6) + 1
                        btn.face:SetTexture(DIE_TEX[fakeVal])
                    end
                end
            end
            return false
        end,
        finish = Finish,
    })
end

function Board:OnDieEnter(idx)
    self.hoveredDie = idx
    self:RefreshAll()
end

function Board:OnDieLeave(idx)
    if self.hoveredDie == idx then
        self.hoveredDie = nil
        self:RefreshAll()
    end
end

function Board:OnDieClicked(idx)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or g.phase ~= "ROLLING" then return end
    if self.busy then return end

    local res = g:ToggleLock(idx)
    if not res.ok then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    self:RefreshAll()
    self:UpdateTutorialBanner()
    self.owner:OnActionDone(res)
end

function Board:OnRerollClicked()
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or g.phase ~= "ROLLING" then return end
    if self.busy then return end

    local res = g:Reroll()
    if not res.ok then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    self.busy = true
    self:AnimateReroll(res.rolledIndices, res.dice, function()
        self.busy = false
        self:RefreshAll()
        self:UpdateTutorialBanner()
        self.owner:OnActionDone(res)

        if res.tutorialDone then
            Addon:PlaySound("QUEST_COMPLETED")
            self.anim:After(TUT_DELAY, function()
                self.owner:OnTutorialStepDone()
            end)
        end
    end)
end

function Board:OnScoreClicked()
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or g.phase ~= "ROLLING" then return end
    if self.busy then return end

    local res = g:ScoreHand()
    if not res.ok then
        Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
        return
    end

    Addon:PlaySound("MONEY_FRAME_OPEN", "LOOT_WINDOW_COIN_SOUND", "QUEST_COMPLETED")
    self:SpawnCenterPopup(("+" .. tostring(res.eval.total)), 22, res.roundCleared and COLORS.goldBright or COLORS.tealBright)

    if res.tutorialDone then
        self:RefreshAll()
        Addon:PlaySound("QUEST_COMPLETED")
        self.anim:After(TUT_DELAY, function()
            self.owner:OnTutorialStepDone()
        end)
        return
    end

    if res.won then
        self.owner:OnActionDone(res)
        Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")
        self:SpawnCenterPopup(L.POPUP_VICTORY, 22, COLORS.goldBright)
        self.busy = true
        self.anim:After(WIN_DELAY, function()
            self.busy = false
            self:RefreshAll()
            self.owner:OnRunWon()
        end)
    elseif res.roundCleared then
        self.owner:OnActionDone(res)
        Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
        self:SpawnCenterPopup(L.POPUP_ROUND_CLEAR, 20, COLORS.green)
        self.busy = true
        self.anim:After(RELIC_DELAY, function()
            self.busy = false
            self:RefreshAll()
        end)
    elseif res.lost then
        self.owner:OnActionDone(res)
        Addon:PlaySound("IG_MAINMENU_CLOSE")
        self:SpawnCenterPopup(L.POPUP_BUST, 20, COLORS.red)
        self.busy = true
        self.anim:After(LOSS_DELAY, function()
            self.busy = false
            self:RefreshAll()
            self.owner:OnRunLost()
        end)
    else
        self:RefreshAll()
        self.owner:OnActionDone(res)
    end
end

function Board:OnRelicCardClicked(relicId)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or g.phase ~= "RELIC_PICK" then return end
    if self.busy then return end

    local res = g:PickRelic(relicId)
    if not res.ok then return end

    Addon:PlaySound("QUEST_COMPLETED")
    self:RefreshAll()
    self:UpdateTutorialBanner()
    self.owner:OnActionDone(res)

    if res.tutorialDone then self.anim:After(TUT_DELAY, function()
        self.owner:OnTutorialStepDone()
    end) end
end

function Board:OnUpdate(dt)
    self.anim:Update(dt)
    local g = self.game
    if g and g.isTutorial and g.state == STATE.PLAYING and g.tutorialStep then
        self.tutTime = self.tutTime + dt
        local alpha = 0.45 + 0.40 * sin(self.tutTime * 5)
        local step = g.tutorialStep

        local showLockGlow = step.requireAction == "lock_then_reroll" and step.stepPhase == "lock"
        local showRerollGlow = step.requireAction == "lock_then_reroll" and step.stepPhase == "reroll"
        local showScoreGlow = step.requireAction == "score"
        local showPickGlow = step.requireAction == "pick_relic"

        for i = 1, 6 do
            local show = showLockGlow and step.requireIdx == i
            self.diceButtons[i].glow:SetShown(show)
            if show then self.diceButtons[i].glow:SetAlpha(alpha) end
        end

        self.rerollGlow:SetShown(showRerollGlow)
        if showRerollGlow then self.rerollGlow:SetAlpha(alpha) end

        self.scoreGlow:SetShown(showScoreGlow)
        if showScoreGlow then self.scoreGlow:SetAlpha(alpha) end

        for i = 1, 3 do
            self.pickCards[i].glow:SetShown(showPickGlow)
            if showPickGlow then self.pickCards[i].glow:SetAlpha(alpha) end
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
