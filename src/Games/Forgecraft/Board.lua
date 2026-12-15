-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- ForgecraftBoard: Responsive 2048 relic board renderer, item-icon tiles, drag input, tooltips, and animations.

local _, ns = ...

local abs = math.abs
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

ns.Forgecraft = ns.Forgecraft or {}
local Game = ns.Forgecraft.Game

local SLIDE_DUR = 0.11
local POP_DUR = 0.15
local SPAWN_DUR = 0.11
local DRAG_THRESHOLD = 22
local OUTCOME_DELAY = 0.70
local RETRY_DELAY = 0.85
local KEY_STRIDE = 16 -- Supports grids up to 15x15

local FORGED_2048_RGB = { 1.00, 0.58, 0.12 }
local MERGE_SCORE_RGB = { 0.30, 0.96, 0.72 }
local TUT_RETRY_RGB = { 1.0, 0.72, 0.25 }

local DIR_CUES = {
    RIGHT = ">>>  DRAG RIGHT  >>>",
    LEFT = "<<<  DRAG LEFT  <<<",
    UP = "^^^  DRAG UP  ^^^",
    DOWN = "vvv  DRAG DOWN  vvv",
}

local TIER_LABELS = {}
for t = 1, Game.MAX_TIER do
    TIER_LABELS[t] = tostring(Game.GetTierValue(t))
end

---@class ForgecraftBoard
---@field owner ForgecraftModule
---@field [string] any
local Board = {}
Board.__index = Board
ns.Forgecraft.Board = Board

local function GetTierLabel(tier)
    local lbl = TIER_LABELS[tier]
    if not lbl then
        lbl = tostring(Game.GetTierValue(tier))
        TIER_LABELS[tier] = lbl
    end
    return lbl
end

local function CreateLayers(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.05, 0.06, 0.09, 0.94)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()

    local slotLayer = CreateFrame("Frame", nil, frame)
    slotLayer:SetAllPoints()
    slotLayer:SetFrameLevel(baseLevel + 1)
    b.slotLayer = slotLayer

    local tileLayer = CreateFrame("Frame", nil, frame)
    tileLayer:SetAllPoints()
    tileLayer:SetClipsChildren(true)
    tileLayer:SetFrameLevel(baseLevel + 3)
    tileLayer:EnableMouse(true)
    tileLayer:SetScript("OnMouseDown", function(_, button)
        b:OnMouseDown(button)
    end)
    tileLayer:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then b.drag = nil end
    end)
    tileLayer:SetScript("OnLeave", function()
        b:HideTooltip()
    end)
    b.tileLayer = tileLayer

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 8)
    b.fxLayer = fxLayer

    local tutBanner = UI.MakeText(fxLayer, 18, 0.24, 0.96, 0.90)
    tutBanner:SetPoint("BOTTOM", frame, "BOTTOM", 0, 18)
    tutBanner:Hide()
    b.tutBanner = tutBanner
end

---@param parentFrame any
---@param owner ForgecraftModule
---@return ForgecraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.size = Game.DEFAULT_SIZE
    b.pad = 10
    b.gap = 8
    b.cellSize = 88
    b.time = 0
    b.slots = {}
    b.visuals = {}
    b.anim = Animator.New()
    b.drag = nil
    b.hoverCellKey = nil
    b.lastTutText = nil

    CreateLayers(b, parentFrame)

    b.tilePool = ns.CreatePool(function()
        return b:CreateTileWidget()
    end, function(w)
        w:Hide()
        w:SetAlpha(1)
        w.scale = 1
        w.tile = nil
        w.gloss:Hide()
    end)
    b.textPool = FX.CreateTextPool(b.fxLayer, 18)

    return b
end

function Board:HideTooltip()
    if self.hoverCellKey then
        self.hoverCellKey = nil
        UI.HideTooltip()
    end
end

function Board:CreateTileWidget()
    local f = CreateFrame("Frame", nil, self.tileLayer)
    f:SetSize(80, 80)

    local bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    bg:SetAllPoints()
    f.bg = bg

    local icon = f:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetPoint("TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", -3, 3)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon

    local gloss = f:CreateTexture(nil, "ARTWORK", nil, 2)
    gloss:SetPoint("TOPLEFT", 2, -2)
    gloss:SetPoint("TOPRIGHT", -2, -2)
    gloss:SetHeight(14)
    gloss:SetColorTexture(1, 1, 1, 0.14)
    gloss:Hide()
    f.gloss = gloss

    f.rim = UI.AddRim(f, 0.62, 0.62, 0.62, 0.95, { thickness = 2, sublevel = 2 })

    local pill = CreateFrame("Frame", nil, f)
    pill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    pill:SetSize(38, 18)
    pill:SetFrameLevel(f:GetFrameLevel() + 3)
    local pillBg = pill:CreateTexture(nil, "BACKGROUND")
    pillBg:SetAllPoints()
    pillBg:SetColorTexture(0.04, 0.05, 0.08, 0.86)
    f.pill = pill

    local valText = UI.MakeText(pill, 12, COLORS.white)
    valText:SetPoint("CENTER", 0, 0)
    f.valText = valText

    f.scale = 1
    f.lastFontSize = 12
    f.lastPillW = 38
    return f
end

function Board:CellTopLeft(r, c)
    local x = self.pad + (c - 1) * (self.cellSize + self.gap)
    local y = self.pad + (r - 1) * (self.cellSize + self.gap)
    return x, y
end

function Board:CellCenter(r, c)
    local x, y = self:CellTopLeft(r, c)
    return x + self.cellSize * 0.5, y + self.cellSize * 0.5
end

function Board:PlaceWidget(w, r, c, scale)
    local s = scale or w.scale or 1
    local sz = max(8, self.cellSize * s)
    local cx, cy = self:CellCenter(r, c)
    w:SetSize(sz, sz)
    w:ClearAllPoints()
    w:SetPoint("CENTER", self.frame, "TOPLEFT", cx, -cy)

    local tier = w.tile and w.tile.tier or 1
    local valStr = GetTierLabel(tier)
    local fontSize = max(9, floor(sz * ((#valStr >= 4) and 0.17 or 0.21)))
    local pillW = min(sz - 4, max(floor(sz * 0.34), #valStr * floor(fontSize * 0.66) + 8))
    if w.lastFontSize ~= fontSize or w.lastPillW ~= pillW then
        w.lastFontSize = fontSize
        w.lastPillW = pillW
        w.valText:SetFont(FONT_FILE, fontSize, "OUTLINE")
        w.pill:SetSize(pillW, max(14, floor(fontSize + 5)))
    end
end

function Board:ConfigureWidget(w, tile)
    w.tile = tile
    local info = Game.GetTierInfo(tile.tier)
    w.bg:SetColorTexture(info.bg[1], info.bg[2], info.bg[3], 0.96)
    w.icon:SetTexture(UI.GetItemIconSafe(info.itemID, info.fallback))
    UI.SetRimColor(w.rim, info.border, 0.98)
    w.valText:SetText(GetTierLabel(tile.tier))
    -- Lighten rarity border color toward white so numbers stay legible over dark pill backgrounds.
    w.valText:SetTextColor(
        Util.Clamp(info.border[1] * 0.55 + 0.45, 0, 1),
        Util.Clamp(info.border[2] * 0.55 + 0.45, 0, 1),
        Util.Clamp(info.border[3] * 0.55 + 0.45, 0, 1)
    )
    w.gloss:SetShown(tile.tier >= 9)
    if tile.tier >= 11 then
        w.gloss:SetColorTexture(info.border[1], info.border[2], info.border[3], 0.24)
    elseif tile.tier >= 9 then
        w.gloss:SetColorTexture(info.border[1], info.border[2], info.border[3], 0.16)
    end
end

function Board:SpawnVisual(tile, r, c)
    local w = self.tilePool.Acquire()
    w.r, w.c = r, c
    w.scale = 1
    self:ConfigureWidget(w, tile)
    self:PlaceWidget(w, r, c, 1)
    w:Show()
    self.visuals[tile.id] = w
    return w
end

function Board:RemoveVisual(id)
    local w = self.visuals[id]
    if w then
        self.visuals[id] = nil
        self.tilePool.Release(w)
    end
end

function Board:ClearAllAnimations()
    self.drag = nil
    self.anim:Clear()
    self.tutBanner:Hide()
    self.lastTutText = nil
    self:HideTooltip()
end

---@return boolean
function Board:Busy()
    return self.anim:HasTimers()
end

function Board:EnsureSlots()
    local n = self.size or Game.DEFAULT_SIZE
    for r = 1, #self.slots do
        for c = 1, #self.slots[r] do
            self.slots[r][c]:Hide()
        end
    end
    for r = 1, n do
        self.slots[r] = self.slots[r] or {}
        for c = 1, n do
            local slot = self.slots[r][c]
            if not slot then
                slot = CreateFrame("Frame", nil, self.slotLayer)
                local bg = slot:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints()
                bg:SetColorTexture(0.09, 0.11, 0.15, 0.95)
                UI.AddRim(slot, 0.19, 0.23, 0.30, 0.90, { layer = "OVERLAY", sublevel = 0 })
                self.slots[r][c] = slot
            end
            slot:Show()
        end
    end
end

---@param game ForgecraftGame
function Board:BindGame(game)
    self.game = game
    self.size = (game and game.size) or Game.DEFAULT_SIZE
    self:ClearAllAnimations()
    self:EnsureSlots()
    self:SyncFromGame()
    if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
end

function Board:SyncFromGame()
    for id, _ in pairs(self.visuals) do
        self:RemoveVisual(id)
    end
    if not self.game then return end

    for r = 1, self.game.size do
        for c = 1, self.game.size do
            local t = self.game:GetTile(r, c)
            if t then self:SpawnVisual(t, r, c) end
        end
    end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or availW <= 0 or not availH or availH <= 0 then return end
    local n = max(Game.MIN_SIZE, self.size or Game.DEFAULT_SIZE)
    local side = floor(Util.Clamp(min(availW - 24, availH - 24), 220, 560))
    local pad = 10
    local gap = (n >= 5) and 6 or 8
    local cellSize = (side - pad * 2 - gap * (n - 1)) / n

    self.pad = pad
    self.gap = gap
    self.cellSize = cellSize

    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
    self.frame:SetSize(side, side)

    for r = 1, n do
        for c = 1, n do
            local slot = self.slots[r] and self.slots[r][c]
            if slot then
                local x, y = self:CellTopLeft(r, c)
                slot:SetSize(cellSize, cellSize)
                slot:ClearAllPoints()
                slot:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
            end
        end
    end

    for _, w in pairs(self.visuals) do
        self:PlaceWidget(w, w.r, w.c, w.scale)
    end
end

function Board:SpawnPopup(r, c, text, size, rgb)
    local cx, cy = self:CellCenter(r, c)
    FX.Popup(self.anim, self.textPool, self.frame, cx, -cy, text, size or 18, rgb, {
        point = "TOPLEFT",
        rise = 36,
        dur = 0.90,
        fadeStart = 0.60,
    })
end

---@param text string
---@param size? number
---@param rgb? number[]
function Board:SpawnCenterPopup(text, size, rgb)
    local mid = (self.size or Game.DEFAULT_SIZE) * 0.5 + 0.5
    self:SpawnPopup(mid, mid, text, size, rgb)
end

function Board:StartScaleAnim(w, dur, scaleFn)
    local t = 0
    local function Finish()
        w.scale = 1
        if self.visuals[w.tile and w.tile.id or -1] == w then self:PlaceWidget(w, w.r, w.c, 1) end
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            local s = scaleFn(t / dur)
            w.scale = s
            self:PlaceWidget(w, w.r, w.c, s)
            return false
        end,
        finish = Finish,
    })
end

function Board:StartPopAnim(w)
    self:StartScaleAnim(w, POP_DUR, function(p)
        return 1.0 + 0.18 * sin(p * pi)
    end)
end

function Board:StartSpawnAnim(w)
    w.scale = 0.35
    self:PlaceWidget(w, w.r, w.c, 0.35)
    self:StartScaleAnim(w, SPAWN_DUR, function(p)
        return 0.35 + 0.65 * Ease.OutQuad(p)
    end)
end

function Board:ApplySlideResult(res)
    for _, mv in ipairs(res.moves or {}) do
        if mv.consumed then
            self:RemoveVisual(mv.tile.id)
        else
            local w = self.visuals[mv.tile.id]
            if w then
                w.r, w.c = mv.toR, mv.toC
                self:PlaceWidget(w, mv.toR, mv.toC, 1)
            end
        end
    end

    local maxMergedTier = 1
    for _, m in ipairs(res.merges or {}) do
        local mw = self:SpawnVisual(m.newTile, m.r, m.c)
        self:StartPopAnim(mw)
        if m.tier > maxMergedTier then maxMergedTier = m.tier end
    end

    if res.spawned and res.spawned.tile then
        local sw = self:SpawnVisual(res.spawned.tile, res.spawned.r, res.spawned.c)
        self:StartSpawnAnim(sw)
    end

    if #res.merges > 0 then
        if res.reached2048 then
            Addon:PlaySound("QUEST_COMPLETED")
            self:SpawnCenterPopup("SULFURAS FORGED! (2048)", 22, FORGED_2048_RGB)
        elseif maxMergedTier >= 9 then
            Addon:PlaySound("QUEST_COMPLETED")
            local info = Game.GetTierInfo(maxMergedTier)
            self:SpawnPopup(res.merges[1].r, res.merges[1].c, ("%s!"):format(info.name), 18, info.border)
        elseif maxMergedTier >= 7 or res.newBestTier then
            Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
            if res.newBestTier then
                local info = Game.GetTierInfo(res.newBestTier)
                self:SpawnPopup(res.merges[1].r, res.merges[1].c, ("NEW: %s (%d)"):format(info.name, info.value), 17, info.border)
            end
        else
            Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
        end

        if (res.scoreDelta or 0) > 0 then
            local m0 = res.merges[1]
            self:SpawnPopup(m0.r, m0.c, ("+%d"):format(res.scoreDelta), 16, MERGE_SCORE_RGB)
        end
    else
        Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    end

    if res.tutorialComplete then
        Addon:PlaySound("QUEST_COMPLETED")
        self:SpawnCenterPopup("FORGED!", 22, COLORS.green)
        self.anim:After(OUTCOME_DELAY, function()
            self.owner:OnTutorialStepDone()
        end, "outcome")
    elseif res.tutorialRetry then
        self:SpawnCenterPopup("No merges left — retrying!", 16, TUT_RETRY_RGB)
        self.anim:After(RETRY_DELAY, function()
            self.owner:OnTutorialRetry()
        end, "outcome")
    elseif res.gameOver then
        Addon:PlaySound("IG_MAINMENU_CLOSE")
        self:SpawnCenterPopup("FORGE FULL!", 22, COLORS.red)
        self.anim:After(OUTCOME_DELAY, function()
            self.owner:OnGameOver()
        end, "outcome")
    end
end

function Board:StartSlideAnim(res)
    local t = 0
    local done = false
    local function Finish()
        if done then return end
        done = true
        self:ApplySlideResult(res)
    end
    self.anim:Add({
        update = function(dt)
            if done then return true end
            t = t + dt
            if t >= SLIDE_DUR then
                Finish()
                return true
            end
            local ease = Ease.OutCubic(t / SLIDE_DUR)
            for _, mv in ipairs(res.moves or {}) do
                local w = self.visuals[mv.tile.id]
                if w then
                    local cr = mv.fromR + (mv.toR - mv.fromR) * ease
                    local cc = mv.fromC + (mv.toC - mv.fromC) * ease
                    self:PlaceWidget(w, cr, cc, 1)
                end
            end
            return false
        end,
        finish = Finish,
    })
end

function Board:FinishAndSnap()
    self.drag = nil
    self.anim:FinishAll()
    self.tutBanner:Hide()
    self.lastTutText = nil
    self:HideTooltip()
    if self.game then
        self:SyncFromGame()
        if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
    end
end

function Board:CanInteract()
    return self.game and self.game.state == STATE.PLAYING and not self:Busy() and not Addon:IsOverlayShown()
end

function Board:TryMove(dir)
    if not self:CanInteract() then return end

    -- Finish any running slide/pop effects without canceling outcome timers (none can exist here).
    self.anim:FinishAll()

    local res = self.game:Move(dir)
    if not res then return end

    self:HideTooltip()
    self:StartSlideAnim(res)
    self.owner:OnMovePlayed(res)
end

function Board:OnMouseDown(button)
    if button ~= "LeftButton" or not self:CanInteract() then return end
    local scale = self.tileLayer:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    self.drag = { sx = cx / scale, sy = cy / scale }
    self:HideTooltip()
end

function Board:CellAtCursor()
    local left, top = self.tileLayer:GetLeft(), self.tileLayer:GetTop()
    if not left or not top then return nil end
    local scale = self.tileLayer:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local px = cx / scale - left
    local py = top - cy / scale
    local w = self.tileLayer:GetWidth()
    local h = self.tileLayer:GetHeight()
    if px < 0 or px > w or py < 0 or py > h then return nil end

    local step = self.cellSize + self.gap
    local rx = px - self.pad
    local ry = py - self.pad
    if rx < 0 or ry < 0 then return nil end
    local c = floor(rx / step) + 1
    local r = floor(ry / step) + 1
    if r < 1 or r > self.size or c < 1 or c > self.size then return nil end
    -- Reject clicks inside the gap between cells
    if (rx - (c - 1) * step) > self.cellSize or (ry - (r - 1) * step) > self.cellSize then return nil end
    return r, c
end

function Board:UpdateHoverTooltip(canInteract)
    if not canInteract or self.drag or self.anim:HasEffects() or not self.game or self.game.state ~= STATE.PLAYING then
        self:HideTooltip()
        return
    end

    local r, c = self:CellAtCursor()
    if not r or not c then
        self:HideTooltip()
        return
    end

    local key = r * KEY_STRIDE + c
    local tile = self.game:GetTile(r, c)
    if not tile then
        self:HideTooltip()
        return
    end

    if self.hoverCellKey ~= key then
        self.hoverCellKey = key
        local info = Game.GetTierInfo(tile.tier)
        local nextInfo = Game.GetTierInfo(tile.tier + 1)
        UI.ShowTooltip(self.tileLayer, "ANCHOR_CURSOR", ("%s (%d)"):format(info.name, info.value), {
            { ("%s Relic"):format(info.rarity), 0.80, 0.85, 0.92 },
            { ("Merge two -> %s (%d)"):format(nextInfo.name, nextInfo.value), 0.65, 0.72, 0.82 },
        }, info.border)
    end
end

function Board:UpdateDrag(canInteract)
    if not self.drag then return end
    if not canInteract or not IsMouseButtonDown("LeftButton") then
        self.drag = nil
        return
    end
    local scale = self.tileLayer:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local dx = (cx / scale) - self.drag.sx
    local dy = (cy / scale) - self.drag.sy
    if max(abs(dx), abs(dy)) >= DRAG_THRESHOLD then
        self.drag = nil
        if abs(dx) > abs(dy) then
            self:TryMove(dx > 0 and "RIGHT" or "LEFT")
        else
            -- WoW cursor Y grows upward, so positive dy is UP
            self:TryMove(dy > 0 and "UP" or "DOWN")
        end
    end
end

function Board:UpdateTutorialCue(canInteract)
    local step = self.game and self.game.isTutorial and self.game.tutorialStep
    local dir = step and step.requireDir
    if canInteract and dir and self.game.state == STATE.PLAYING and not self:Busy() then
        self.tutBanner:SetAlpha(Ease.Pulse(self.time, 6, 0.55, 0.45))
        local cue = DIR_CUES[dir]
        if cue ~= self.lastTutText then
            self.lastTutText = cue
            self.tutBanner:SetText(cue)
        end
        self.tutBanner:Show()
    else
        self.tutBanner:Hide()
    end
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    local canInteract = self.frame:IsVisible() and not Addon:IsOverlayShown()

    self:UpdateDrag(canInteract)
    self.anim:Update(dt)
    self:UpdateTutorialCue(canInteract)
    self:UpdateHoverTooltip(canInteract)
end
