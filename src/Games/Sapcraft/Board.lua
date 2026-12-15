-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- SapcraftBoard: Responsive Minesweeper grid renderer, pooling, animations, and Goblin Scanner targeting.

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

ns.Sapcraft = ns.Sapcraft or {}
local L = ns.Sapcraft.L
local Game = ns.Sapcraft.Game

local SHAKE_DUR = 0.24
local WIN_DELAY = 0.75
local LOSS_DELAY = 0.85
local TUT_DELAY = 0.65

local NUM_COLORS = {
    [1] = { 0.38, 0.78, 1.00 }, -- Frost Blue
    [2] = { 0.34, 0.94, 0.58 }, -- Fel Green
    [3] = { 1.00, 0.42, 0.38 }, -- Crimson
    [4] = { 0.72, 0.52, 1.00 }, -- Arcane Violet
    [5] = { 1.00, 0.68, 0.26 }, -- Ember Gold
    [6] = { 0.24, 0.92, 0.88 }, -- Teal
    [7] = { 0.94, 0.94, 0.98 }, -- Silver
    [8] = { 0.70, 0.74, 0.82 }, -- Slate
}

local RIM_HIDDEN = { 0.28, 0.34, 0.45, 0.95 }
local RIM_HIDDEN_HOVER = { 0.24, 0.92, 0.88, 1.00 }
local RIM_SCAN_HOVER = { 0.25, 0.96, 0.55, 1.00 }
local RIM_FLAGGED = { 0.94, 0.72, 0.24, 0.95 }
local RIM_REVEALED = { 0.15, 0.18, 0.25, 0.60 }
local RIM_EXPLODED = { 1.00, 0.30, 0.24, 1.00 }
local RIM_MINE = { 0.82, 0.28, 0.26, 0.90 }
local RIM_GOOD_FLAG = { 0.26, 0.92, 0.56, 0.95 }
local RIM_WRONG_FLAG = { 1.00, 0.36, 0.32, 0.95 }
local SCAN_GREEN = { 0.28, 0.96, 0.62 }
local LOSS_RED = { 1.00, 0.36, 0.30 }

---@class SapcraftBoard
---@field owner SapcraftModule
---@field anim GamesAnimator
---@field [string] any
local Board = {}
Board.__index = Board
ns.Sapcraft.Board = Board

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

    local gridLayer = CreateFrame("Frame", nil, frame)
    gridLayer:SetAllPoints()
    gridLayer:SetFrameLevel(baseLevel + 2)
    b.gridLayer = gridLayer

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 8)
    b.fxLayer = fxLayer

    local tutBanner = UI.MakeText(fxLayer, 16, 0.24, 0.96, 0.90)
    tutBanner:SetPoint("BOTTOM", frame, "BOTTOM", 0, 12)
    tutBanner:Hide()
    b.tutBanner = tutBanner
end

local function CreateCellButton(b, idx)
    local btn = CreateFrame("Button", nil, b.gridLayer)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn._idx = idx

    local bg = btn:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    btn.bg = bg

    local hiTex = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
    hiTex:SetPoint("TOPLEFT", 1, -1)
    hiTex:SetPoint("TOPRIGHT", -1, -1)
    hiTex:SetHeight(2)
    hiTex:SetColorTexture(1, 1, 1, 0.12)
    btn.hiTex = hiTex

    local loTex = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
    loTex:SetPoint("BOTTOMLEFT", 1, 1)
    loTex:SetPoint("BOTTOMRIGHT", -1, 1)
    loTex:SetHeight(2)
    loTex:SetColorTexture(0, 0, 0, 0.28)
    btn.loTex = loTex

    btn.rim = UI.AddRim(btn, RIM_HIDDEN[1], RIM_HIDDEN[2], RIM_HIDDEN[3], RIM_HIDDEN[4], { thickness = 1, sublevel = 2 })

    local icon = btn:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetPoint("TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", -3, 3)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:Hide()
    btn.icon = icon

    local numText = UI.MakeText(btn, 16, COLORS.white)
    numText:SetPoint("CENTER", 0, 0)
    numText:Hide()
    btn.numText = numText

    local crossText = UI.MakeText(btn, 16, LOSS_RED)
    crossText:SetPoint("CENTER", 0, 0)
    crossText:SetText("X")
    crossText:Hide()
    btn.crossText = crossText

    local flashTex = btn:CreateTexture(nil, "OVERLAY", nil, 3)
    flashTex:SetAllPoints()
    flashTex:SetColorTexture(0.24, 0.92, 0.88, 0)
    flashTex:Hide()
    btn.flashTex = flashTex

    btn.lastFontSize = 16
    btn.lastCrossSize = 16

    btn:SetScript("OnClick", function(self, button)
        b:OnCellClick(self._r, self._c, button)
    end)
    btn:SetScript("OnEnter", function(self)
        b.hoverBtn = self
        b:UpdateButtonHover(self, true)
    end)
    btn:SetScript("OnLeave", function(self)
        if b.hoverBtn == self then b.hoverBtn = nil end
        b:UpdateButtonHover(self, false)
    end)

    return btn
end

---@param parentFrame any
---@param owner SapcraftModule
---@return SapcraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.size = Game.DEFAULT_SIZE
    b.pad = 10
    b.gap = 3
    b.cellSize = 38
    b.time = 0
    b.shakeTimer = 0
    b.scannerArmed = false
    b.hoverBtn = nil
    b.lastTutText = nil
    b.cellButtons = {}
    b.anim = Animator.New()
    b.textPool = nil

    CreateLayers(b, parentFrame)
    b.textPool = FX.CreateTextPool(b.fxLayer, 18)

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

---@param armed boolean
function Board:SetScannerArmed(armed)
    local nextState = armed and true or false
    if self.scannerArmed == nextState then return end
    self.scannerArmed = nextState
    if self.hoverBtn then self:UpdateButtonHover(self.hoverBtn, true) end
end

---@param game SapcraftGame
function Board:BindGame(game)
    self:ClearAllAnimations()
    self.game = game
    self.scannerArmed = false
    self.hoverBtn = nil
    self.size = game.size
    self:Resize(self.availW or 460, self.availH or 460)
    self:SyncAllCells()
    self:UpdateTutorialBanner()
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    self.availW = availW
    self.availH = availH

    local s = (self.game and self.game.size) or self.size or Game.DEFAULT_SIZE
    self.size = s
    local pad = 10
    local gap = s >= 12 and 2 or 3
    local maxDim = max(180, min(availW or 460, availH or 460))
    local cellSize = min(64, max(18, floor((maxDim - pad * 2 - gap * (s - 1)) / s)))
    local boardDim = pad * 2 + s * cellSize + (s - 1) * gap

    self.pad = pad
    self.gap = gap
    self.cellSize = cellSize

    self.frame:SetSize(boardDim, boardDim)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)

    local fontSize = max(10, floor(cellSize * 0.54))
    local crossSize = max(11, floor(cellSize * 0.62))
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

            local x = pad + (c - 1) * (cellSize + gap)
            local y = pad + (r - 1) * (cellSize + gap)
            btn:SetSize(cellSize, cellSize)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", self.gridLayer, "TOPLEFT", x, -y)

            if btn.lastFontSize ~= fontSize then
                btn.lastFontSize = fontSize
                btn.numText:SetFont(FONT_FILE, fontSize, "OUTLINE")
            end
            if btn.lastCrossSize ~= crossSize then
                btn.lastCrossSize = crossSize
                btn.crossText:SetFont(FONT_FILE, crossSize, "OUTLINE")
            end
            btn:Show()
        elseif btn then
            btn:Hide()
        end
    end

    if self.game then self:SyncAllCells() end
end

function Board:UpdateButtonHover(btn, hovered)
    if not btn or not self.game or not btn._r or not btn._c then return end
    local cell = self.game:GetCell(btn._r, btn._c)
    if not cell then return end

    if self.game.state ~= STATE.PLAYING or cell.revealed then
        if hovered and cell.revealed and cell.adj > 0 and self.game.state == STATE.PLAYING then
            UI.SetRimColor(btn.rim, RIM_HIDDEN_HOVER)
        else
            self:ApplyCellRim(btn, cell)
        end
        return
    end

    if hovered then
        if self.scannerArmed and not cell.flagged then
            UI.SetRimColor(btn.rim, RIM_SCAN_HOVER)
        else
            UI.SetRimColor(btn.rim, RIM_HIDDEN_HOVER)
        end
    else
        self:ApplyCellRim(btn, cell)
    end
end

function Board:ApplyCellRim(btn, cell)
    local isLost = self.game and self.game.state == STATE.LOST
    if isLost then
        if cell.exploded then
            UI.SetRimColor(btn.rim, RIM_EXPLODED)
            return
        elseif cell.mine and cell.flagged then
            UI.SetRimColor(btn.rim, RIM_GOOD_FLAG)
            return
        elseif cell.mine then
            UI.SetRimColor(btn.rim, RIM_MINE)
            return
        elseif cell.flagged then
            UI.SetRimColor(btn.rim, RIM_WRONG_FLAG)
            return
        end
    end

    if cell.revealed then
        UI.SetRimColor(btn.rim, RIM_REVEALED)
    elseif cell.flagged then
        UI.SetRimColor(btn.rim, RIM_FLAGGED)
    else
        UI.SetRimColor(btn.rim, RIM_HIDDEN)
    end
end

---@param r integer
---@param c integer
function Board:SyncCell(r, c)
    local g = self.game
    if not g then return end
    local idx = g:CellIndex(r, c)
    local btn = self.cellButtons[idx]
    local cell = g:GetCell(r, c)
    if not btn or not cell then return end

    local isLost = g.state == STATE.LOST

    if isLost and cell.mine and not cell.flagged then
        btn.hiTex:Hide()
        btn.loTex:Hide()
        btn.numText:Hide()
        btn.crossText:Hide()
        btn.icon:SetTexture(Game.MINE_ICON)
        btn.icon:Show()
        if cell.exploded then
            btn.bg:SetColorTexture(0.42, 0.10, 0.10, 0.98)
        else
            btn.bg:SetColorTexture(0.22, 0.10, 0.12, 0.96)
        end
    elseif cell.revealed then
        btn.bg:SetColorTexture(0.08, 0.09, 0.13, 0.96)
        btn.hiTex:Hide()
        btn.loTex:Hide()
        btn.icon:Hide()
        btn.crossText:Hide()
        if cell.adj > 0 then
            local col = NUM_COLORS[cell.adj] or COLORS.white
            btn.numText:SetText(tostring(cell.adj))
            btn.numText:SetTextColor(col[1], col[2], col[3])
            btn.numText:Show()
        else
            btn.numText:Hide()
        end
    elseif cell.flagged then
        btn.bg:SetColorTexture(0.18, 0.19, 0.25, 0.96)
        btn.hiTex:Show()
        btn.loTex:Show()
        btn.numText:Hide()
        btn.icon:SetTexture(Game.FLAG_ICON)
        btn.icon:Show()
        btn.crossText:SetShown(isLost and not cell.mine)
    else
        btn.bg:SetColorTexture(0.16, 0.19, 0.26, 0.96)
        btn.hiTex:Show()
        btn.loTex:Show()
        btn.icon:Hide()
        btn.numText:Hide()
        btn.crossText:Hide()
    end

    self:ApplyCellRim(btn, cell)
end

function Board:SyncAllCells()
    if not self.game then return end
    local s = self.game.size
    for r = 1, s do
        for c = 1, s do
            self:SyncCell(r, c)
        end
    end
end

function Board:FlashCell(r, c, delay, rCol, gCol, bCol, maxAlpha, dur)
    if not self.game then return end
    local btn = self.cellButtons[self.game:CellIndex(r, c)]
    if not btn then return end
    local tex = btn.flashTex
    local total = dur or 0.24
    local peak = maxAlpha or 0.42
    local t = -(delay or 0)

    local function Finish()
        tex:Hide()
        tex:SetAlpha(1)
    end

    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t < 0 then return false end
            if t >= total then
                Finish()
                return true
            end
            local p = t / total
            tex:SetColorTexture(rCol, gCol, bCol, peak * (1 - Ease.OutQuad(p)))
            tex:Show()
            return false
        end,
        finish = Finish,
    })
end

function Board:FlashNeighborsHint(r, c)
    local g = self.game
    if not g then return end
    for dr = -1, 1 do
        for dc = -1, 1 do
            if dr ~= 0 or dc ~= 0 then
                local nr, nc = r + dr, c + dc
                local nCell = g:GetCell(nr, nc)
                if nCell and not nCell.revealed and not nCell.flagged then self:FlashCell(nr, nc, 0, 0.96, 0.74, 0.22, 0.38, 0.22) end
            end
        end
    end
end

function Board:PlayRevealEffects(res)
    if not res or not res.revealed then return end
    for _, pos in ipairs(res.revealed) do
        self:SyncCell(pos.r, pos.c)
        local delay = min(0.24, (pos.dist or 0) * 0.022)
        self:FlashCell(pos.r, pos.c, delay, 0.24, 0.92, 0.88, 0.40, 0.24)
    end
end

function Board:HandlePostAction(res)
    if not res then return end

    if res.tutorialDone then
        Addon:PlaySound("QUEST_COMPLETED")
        self:UpdateTutorialBanner()
        self.anim:After(TUT_DELAY, function()
            if self.owner and self.owner.OnTutorialStepDone then self.owner:OnTutorialStepDone() end
        end)
        return
    end

    if res.won then
        self:SyncAllCells()
        self:SpawnCenterPopup(L.POPUP_CLEARED, 24, COLORS.goldBright)
        Addon:PlaySound("UI_BONUS_LOOT_ROLL_END", "QUEST_COMPLETED", "IG_QUEST_LIST_COMPLETE")
        self.anim:After(WIN_DELAY, function()
            if self.owner and self.owner.OnFieldCleared then self.owner:OnFieldCleared() end
        end)
        return
    end

    if res.lost then
        self:SyncAllCells()
        self.shakeTimer = SHAKE_DUR
        self:SpawnCenterPopup(L.POPUP_BOOM, 26, LOSS_RED)
        Addon:PlaySound("IG_MAINMENU_CLOSE")
        self.anim:After(LOSS_DELAY, function()
            if self.owner and self.owner.OnMineDetonated then self.owner:OnMineDetonated() end
        end)
    end
end

---@param r integer
---@param c integer
---@param button string
function Board:OnCellClick(r, c, button)
    local g = self.game
    if not g or g.state ~= STATE.PLAYING or not r or not c then return end
    if self.anim:HasTimers() then return end

    if self.scannerArmed then
        if button == "RightButton" then
            self:SetScannerArmed(false)
            if self.owner and self.owner.RefreshScannerUI then self.owner:RefreshScannerUI() end
            return
        end
        if button == "LeftButton" then
            local res = g:ScanCell(r, c)
            if not res then return end
            self:SetScannerArmed(false)
            if res.defused then
                self:SyncCell(r, c)
                self:FlashCell(r, c, 0, 0.96, 0.78, 0.24, 0.55, 0.35)
                self:SpawnCenterPopup(L.POPUP_DEFUSED, 20, COLORS.goldBright)
            else
                self:PlayRevealEffects(res)
                self:SpawnCenterPopup(L.POPUP_ALL_CLEAR, 18, SCAN_GREEN)
            end
            Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
            if self.owner and self.owner.OnActionDone then self.owner:OnActionDone(res) end
            self:HandlePostAction(res)
            return
        end
    end

    local cell = g:GetCell(r, c)
    if not cell then return end

    if button == "RightButton" then
        local res = g:ToggleFlag(r, c)
        if not res then return end
        self:SyncCell(r, c)
        self:FlashCell(r, c, 0, 0.94, 0.76, 0.28, 0.34, 0.18)
        Addon:PlaySound(res.flagged and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
        if self.owner and self.owner.OnActionDone then self.owner:OnActionDone(res) end
        self:HandlePostAction(res)
        return
    end

    if button == "LeftButton" then
        if cell.revealed then
            if cell.adj > 0 then
                local res = g:Chord(r, c)
                if res then
                    if not res.lost then
                        self:PlayRevealEffects(res)
                        Addon:PlaySound(res.count >= 6 and "IG_QUEST_LIST_COMPLETE" or "U_CHAT_SCROLL_BUTTON")
                    end
                    if self.owner and self.owner.OnActionDone then self.owner:OnActionDone(res) end
                    self:HandlePostAction(res)
                elseif not g.isTutorial then
                    self:FlashNeighborsHint(r, c)
                end
            end
        elseif not cell.flagged then
            local res = g:Reveal(r, c)
            if not res then return end
            if not res.lost then
                self:PlayRevealEffects(res)
                Addon:PlaySound(res.count >= 8 and "IG_QUEST_LIST_COMPLETE" or "U_CHAT_SCROLL_BUTTON")
            end
            if self.owner and self.owner.OnActionDone then self.owner:OnActionDone(res) end
            self:HandlePostAction(res)
        end
    end
end

function Board:UpdateTutorialBanner()
    local g = self.game
    if not g or not g.isTutorial or not g.tutorialStep or g.state ~= STATE.PLAYING then
        if self.lastTutText ~= false then
            self.lastTutText = false
            self.tutBanner:Hide()
        end
        return
    end
    local text = g.tutorialStep.bannerText or ""
    if text ~= self.lastTutText then
        self.lastTutText = text
        self.tutBanner:SetText(text)
    end
    self.tutBanner:Show()
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    self.anim:Update(dt)

    if self.shakeTimer > 0 then
        self.shakeTimer = max(0, self.shakeTimer - dt)
        if self.shakeTimer > 0 then
            local amp = 5 * (self.shakeTimer / SHAKE_DUR)
            local ox = sin(self.time * 68) * amp
            local oy = sin(self.time * 54) * amp * 0.5
            self.frame:ClearAllPoints()
            self.frame:SetPoint("CENTER", self.parent, "CENTER", ox, oy)
        else
            self.frame:ClearAllPoints()
            self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
        end
    end

    local g = self.game
    local step = g and g.tutorialStep
    if g and g.isTutorial and g.state == STATE.PLAYING and step then
        if step.requireR and step.requireC then
            local btn = self.cellButtons[g:CellIndex(step.requireR, step.requireC)]
            if btn then
                local pulse = Ease.Pulse(self.time, 5, 0.25, 0.20)
                if step.requireAction == "flag" then
                    btn.flashTex:SetColorTexture(0.96, 0.76, 0.24, pulse)
                else
                    btn.flashTex:SetColorTexture(0.24, 0.96, 0.90, pulse)
                end
                btn.flashTex:Show()
            end
        end
    end
end

function Board:ClearAllAnimations()
    self.anim:Clear()
    self.shakeTimer = 0
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
    for _, btn in ipairs(self.cellButtons) do
        btn.flashTex:Hide()
        btn.flashTex:SetAlpha(1)
    end
end

function Board:FinishAndSnap()
    self.anim:FinishAll()
    self.shakeTimer = 0
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
    for _, btn in ipairs(self.cellButtons) do
        btn.flashTex:Hide()
        btn.flashTex:SetAlpha(1)
    end
    self:SyncAllCells()
end
