-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- BubblecraftBoard: Responsive hex-grid bubble shooter renderer, aim guide, flight, FX, and input.

local _, ns = ...

local atan2 = math.atan2
local cos = math.cos
local floor = math.floor
local max = math.max
local min = math.min
local pi = math.pi
local random = math.random
local sin = math.sin
local sqrt = math.sqrt
local remove = table.remove

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Ease = Util.Ease
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

ns.Bubblecraft = ns.Bubblecraft or {}
local L = ns.Bubblecraft.L
local Game = ns.Bubblecraft.Game

local Tex = Util.MediaPath("Bubblecraft")

local TEX_AIM_DOT = Tex("aim_dot")
local TEX_CEILING = Tex("ceiling_tile")
local TEX_GLOW = Tex("glow")
local TEX_LAUNCHER_ARROW = Tex("launcher_arrow")
local TEX_LAUNCHER_BASE = Tex("launcher_base")
local TEX_RING = Tex("ring")
local TEX_SPARK = Tex("spark")

local ORB_INFO = {
    [1] = { tex = Tex("bubble_1"), rgb = { 0.96, 0.24, 0.24 } },
    [2] = { tex = Tex("bubble_2"), rgb = { 1.00, 0.82, 0.20 } },
    [3] = { tex = Tex("bubble_3"), rgb = { 0.22, 0.90, 0.42 } },
    [4] = { tex = Tex("bubble_4"), rgb = { 0.24, 0.74, 1.00 } },
    [5] = { tex = Tex("bubble_5"), rgb = { 0.80, 0.38, 1.00 } },
    [6] = { tex = Tex("bubble_6"), rgb = { 0.86, 0.94, 1.00 } },
}

local ORB_VISUAL_SCALE = 0.96
local AIM_DOT_COUNT = 22
local AIM_DOT_STEP = 0.42
local AIM_PREVIEW_DIST = 7.6
local AIM_TUT_BANK_DIST = 26.0
local SHAKE_DURATION = 0.14
local SPARK_GRAVITY = 1.5
local AVALANCHE_GRAVITY = 28

local WALL_BOUNCE_RGB = { 0.30, 0.95, 0.92 }
local POP_SCORE_RGB = { 0.30, 0.96, 0.72 }
local BANK_SCORE_RGB = { 0.28, 0.92, 1.00 }
local COMBO_SCORE_RGB = { 0.98, 0.82, 0.25 }
local AVALANCHE_RGB = { 1.0, 0.84, 0.28 }
local TUT_RETRY_RGB = { 1.0, 0.76, 0.28 }

---@class BubblecraftBoard
---@field owner BubblecraftModule
---@field [string] any
local Board = {}
Board.__index = Board
ns.Bubblecraft.Board = Board

local function CreateStageAndCeiling(b, parentFrame)
    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.05, 0.06, 0.09, 0.94)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.78, { inset = -1, sublevel = 5 })

    local baseLevel = frame:GetFrameLevel()
    local bgLayer = CreateFrame("Frame", nil, frame)
    bgLayer:SetAllPoints()
    bgLayer:SetClipsChildren(true)
    bgLayer:SetFrameLevel(baseLevel + 1)
    b.bgLayer = bgLayer

    for _, side in ipairs({ "LEFT", "RIGHT" }) do
        local rail = bgLayer:CreateTexture(nil, "ARTWORK", nil, 1)
        rail:SetColorTexture(0.16, 0.78, 0.74, 0.25)
        rail:SetPoint("TOP" .. side, 0, 0)
        rail:SetPoint("BOTTOM" .. side, 0, 0)
        rail:SetWidth(2)
    end

    local ceilingSlab = CreateFrame("Frame", nil, bgLayer)
    ceilingSlab:SetPoint("TOPLEFT", bgLayer, "TOPLEFT", 0, 0)
    ceilingSlab:SetPoint("TOPRIGHT", bgLayer, "TOPRIGHT", 0, 0)
    ceilingSlab:SetHeight(1)
    ceilingSlab:SetClipsChildren(true)
    b.ceilingSlab = ceilingSlab

    local ceilingBg = ceilingSlab:CreateTexture(nil, "BACKGROUND", nil, 0)
    ceilingBg:SetAllPoints()
    ceilingBg:SetColorTexture(0.09, 0.11, 0.16, 0.96)

    b.ceilingTiles = {}
    for i = 1, 8 do
        local tile = ceilingSlab:CreateTexture(nil, "ARTWORK", nil, 1)
        tile:SetTexture(TEX_CEILING)
        tile:SetAlpha(0.85)
        b.ceilingTiles[i] = tile
    end

    local ceilingEdge = ceilingSlab:CreateTexture(nil, "OVERLAY", nil, 2)
    ceilingEdge:SetPoint("BOTTOMLEFT", 0, 0)
    ceilingEdge:SetPoint("BOTTOMRIGHT", 0, 0)
    ceilingEdge:SetHeight(3)
    ceilingEdge:SetColorTexture(0.16, 0.84, 0.78, 0.90)
    b.ceilingEdge = ceilingEdge

    local dangerLine = bgLayer:CreateTexture(nil, "ARTWORK", nil, 2)
    dangerLine:SetColorTexture(0.18, 0.72, 0.70, 0.35)
    dangerLine:SetHeight(2)
    b.dangerLine = dangerLine

    local dangerLabel = UI.MakeText(bgLayer, 9, 0.55, 0.65, 0.75)
    dangerLabel:SetText(L.DANGER_LINE)
    b.dangerLabel = dangerLabel

    return baseLevel
end

local function CreateLauncherAndFX(b, baseLevel)
    local frame = b.frame
    local pieceLayer = CreateFrame("Frame", nil, frame)
    pieceLayer:SetAllPoints()
    pieceLayer:SetClipsChildren(true)
    pieceLayer:SetFrameLevel(baseLevel + 3)
    pieceLayer:EnableMouse(true)
    pieceLayer:SetScript("OnMouseDown", function(_, button)
        b:OnMouseDown(button)
    end)
    b.pieceLayer = pieceLayer

    local launcherBase = pieceLayer:CreateTexture(nil, "ARTWORK", nil, 0)
    launcherBase:SetTexture(TEX_LAUNCHER_BASE)
    b.launcherBase = launcherBase

    local launcherArrow = pieceLayer:CreateTexture(nil, "ARTWORK", nil, 1)
    launcherArrow:SetTexture(TEX_LAUNCHER_ARROW)
    b.launcherArrow = launcherArrow

    local loadedOrb = pieceLayer:CreateTexture(nil, "ARTWORK", nil, 3)
    loadedOrb:SetTexture(ORB_INFO[1].tex)
    b.loadedOrb = loadedOrb

    local nextBtn = CreateFrame("Button", nil, pieceLayer)
    nextBtn:SetFrameLevel(baseLevel + 6)
    nextBtn:RegisterForClicks("LeftButtonUp")
    nextBtn:SetScript("OnClick", function()
        b.owner:SwapOrb()
    end)
    nextBtn:SetScript("OnEnter", function(btn)
        if b.game and b.game.isTutorial then return end
        UI.ShowTooltip(btn, "ANCHOR_TOP", L.NEXT_ORB_TITLE, {
            { L.NEXT_ORB_TOOLTIP, 0.85, 0.88, 0.95, true },
        })
    end)
    nextBtn:SetScript("OnLeave", UI.HideTooltip)
    b.nextBtn = nextBtn

    local nextBg = nextBtn:CreateTexture(nil, "BACKGROUND")
    nextBg:SetTexture(TEX_LAUNCHER_BASE)
    nextBg:SetAlpha(0.55)
    nextBg:SetAllPoints()

    local nextOrb = nextBtn:CreateTexture(nil, "ARTWORK", nil, 2)
    nextOrb:SetTexture(ORB_INFO[2].tex)
    b.nextOrb = nextOrb

    local nextLabel = UI.MakeText(nextBtn, 10, 0.70, 0.78, 0.88)
    nextLabel:SetPoint("BOTTOM", nextBtn, "TOP", 0, 2)
    nextLabel:SetText(L.NEXT_LABEL)
    b.nextLabel = nextLabel

    local swapHint = UI.MakeText(pieceLayer, 10, 0.55, 0.64, 0.76)
    swapHint:SetAlpha(0.80)
    swapHint:SetText(L.SWAP_HINT)
    b.swapHint = swapHint

    local fxLayer = CreateFrame("Frame", nil, frame)
    fxLayer:SetAllPoints()
    fxLayer:SetFrameLevel(baseLevel + 8)
    b.fxLayer = fxLayer

    b.aimDots = {}
    for i = 1, AIM_DOT_COUNT do
        local dot = fxLayer:CreateTexture(nil, "ARTWORK", nil, 1)
        dot:SetTexture(TEX_AIM_DOT)
        dot:SetBlendMode("ADD")
        dot:Hide()
        b.aimDots[i] = dot
    end

    local tutGlow = fxLayer:CreateTexture(nil, "ARTWORK", nil, 0)
    tutGlow:SetTexture(TEX_GLOW)
    tutGlow:SetBlendMode("ADD")
    tutGlow:SetVertexColor(0.25, 0.95, 0.90)
    tutGlow:Hide()
    b.tutGlow = tutGlow

    local tutRing = fxLayer:CreateTexture(nil, "ARTWORK", nil, 2)
    tutRing:SetTexture(TEX_RING)
    tutRing:SetBlendMode("ADD")
    tutRing:SetVertexColor(0.35, 0.98, 0.95)
    tutRing:Hide()
    b.tutRing = tutRing
end

---@param parentFrame any
---@param owner BubblecraftModule
---@return BubblecraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.bubbleSize = 44
    b.aimAngle = 0
    b.visuals = {}
    b.falling = {}
    b.anim = Animator.New()
    b.flight = nil
    b.visualCeilingRows = 0
    b.shakeTime = 0
    b.time = 0
    b.cachedAimAngle = nil
    b.cachedAimVersion = -1
    b.cachedAimWaypoints = nil
    b.cachedAimWaypointCount = 0
    b.aimSimOut = { waypoints = {} }

    local baseLevel = CreateStageAndCeiling(b, parentFrame)
    CreateLauncherAndFX(b, baseLevel)

    b.visualPool = ns.CreatePool(function()
        return { icon = b.pieceLayer:CreateTexture(nil, "ARTWORK", nil, 2) }
    end, function(v)
        v.icon:Hide()
        v.icon:SetRotation(0)
        v.icon:SetAlpha(1)
    end)

    b.fxPool = ns.CreatePool(function()
        return b.fxLayer:CreateTexture(nil, "OVERLAY")
    end, function(t)
        t:Hide()
        t:SetRotation(0)
        t:SetBlendMode("BLEND")
        t:SetAlpha(1)
    end)

    b.textPool = FX.CreateTextPool(b.fxLayer, 18)
    return b
end

---@return boolean
function Board:Busy()
    return self.flight ~= nil or self.anim:HasTag("ceiling") or self.anim:HasTag("flow")
end

function Board:PlaceNorm(region, nx, ny, sx, sy)
    local bs = self.bubbleSize
    region:ClearAllPoints()
    region:SetPoint("CENTER", self.frame, "TOPLEFT", nx * bs + (sx or 0), -ny * bs + (sy or 0))
end

function Board:AcquireOrbTexture(color, nx, ny)
    local v = self.visualPool.Acquire()
    local info = ORB_INFO[color] or ORB_INFO[1]
    local sz = self.bubbleSize * ORB_VISUAL_SCALE
    v.icon:SetTexture(info.tex)
    v.icon:SetSize(sz, sz)
    v.icon:SetAlpha(1)
    v.icon:Show()
    self:PlaceNorm(v.icon, nx, ny)
    return v
end

function Board:SpawnVisual(bubble, nx, ny)
    local v = self:AcquireOrbTexture(bubble.color, nx, ny)
    v.nx, v.ny = nx, ny
    self.visuals[bubble.id] = v
    return v
end

function Board:RemoveVisual(id)
    local v = self.visuals[id]
    if v then
        self.visuals[id] = nil
        self.visualPool.Release(v)
    end
end

function Board:ClearFalling()
    for i = 1, #self.falling do
        self.visualPool.Release(self.falling[i].visual)
    end
    wipe(self.falling)
end

function Board:ClearAllAnimations()
    if self.flight and self.flight.visual then self.visualPool.Release(self.flight.visual) end
    self.flight = nil
    self.shakeTime = 0
    self.anim:Clear()
    self:ClearFalling()
    for _, dot in ipairs(self.aimDots) do
        dot:Hide()
    end
    self.tutGlow:Hide()
    self.tutRing:Hide()
end

---@param game BubblecraftGame
function Board:BindGame(game)
    self.game = game
    self:ClearAllAnimations()
    self.visualCeilingRows = (game and game.ceilingRows) or 0
    self.aimAngle = 0
    self.cachedAimVersion = -1
    self.cachedAimWaypoints = nil
    self.cachedAimWaypointCount = 0
    self:SyncFromGame()
    if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
end

function Board:SyncFromGame()
    for id, _ in pairs(self.visuals) do
        self:RemoveVisual(id)
    end
    if not self.game then return end

    self.visualCeilingRows = self.game.ceilingRows or 0
    self.game:ForEachBubble(function(r, c, b)
        local x, y = self.game:CellCenter(r, c, self.visualCeilingRows)
        self:SpawnVisual(b, x, y)
    end)
    self:SyncQueueVisuals()
    self:LayoutCeilingAndDanger()
end

function Board:SyncQueueVisuals()
    if not self.game then return end
    local playing = (self.game.state == STATE.PLAYING)
    local curInfo = ORB_INFO[self.game.currentColor] or ORB_INFO[1]
    local nextInfo = ORB_INFO[self.game.nextColor] or ORB_INFO[2]

    if playing and self.flight == nil then
        self.loadedOrb:SetTexture(curInfo.tex)
        self.loadedOrb:Show()
    else
        self.loadedOrb:Hide()
    end

    self.nextOrb:SetTexture(nextInfo.tex)
    self.nextBtn:SetShown(playing)
    self.swapHint:SetShown(playing and not self.game.isTutorial)
end

function Board:LayoutCeilingAndDanger()
    local bs = self.bubbleSize
    local ceilH = max(4, self.visualCeilingRows * Game.ROW_STEP * bs + 4)
    self.ceilingSlab:SetHeight(ceilH)

    for i = 1, 8 do
        local tile = self.ceilingTiles[i]
        tile:ClearAllPoints()
        tile:SetPoint("BOTTOMLEFT", self.ceilingSlab, "BOTTOMLEFT", (i - 1) * bs, 2)
        tile:SetSize(bs, max(bs, ceilH))
        tile:SetShown(self.visualCeilingRows > 0)
    end

    local dangerPx = Game.DANGER_Y * bs
    self.dangerLine:ClearAllPoints()
    self.dangerLine:SetPoint("TOPLEFT", self.bgLayer, "TOPLEFT", 2, -dangerPx)
    self.dangerLine:SetPoint("TOPRIGHT", self.bgLayer, "TOPRIGHT", -2, -dangerPx)

    self.dangerLabel:ClearAllPoints()
    self.dangerLabel:SetPoint("BOTTOMRIGHT", self.dangerLine, "TOPRIGHT", -6, 2)
    self:UpdateDangerPulse()
end

function Board:RefreshLocale()
    if self.dangerLabel then self.dangerLabel:SetText(L.DANGER_LINE) end
    if self.nextLabel then self.nextLabel:SetText(L.NEXT_LABEL) end
    if self.swapHint then self.swapHint:SetText(L.SWAP_HINT) end
end

function Board:UpdateDangerPulse()
    local g = self.game
    if g and not g.isTutorial and g.shotsUntilDrop == 1 then
        self.ceilingEdge:SetColorTexture(1.0, 0.62, 0.16, Ease.Pulse(self.time, 8, 0.65, 0.35))
    else
        self.ceilingEdge:SetColorTexture(0.16, 0.84, 0.78, 0.85)
    end

    local inDanger = g and not g.isTutorial and (g:GetMaxEffectiveRow() >= Game.DEADLINE_ROW - 2)
    if inDanger then
        local pulse = Ease.Pulse(self.time, 9, 0.55, 0.45)
        self.dangerLine:SetColorTexture(0.98, 0.24, 0.24, pulse)
        self.dangerLabel:SetTextColor(0.98, 0.38, 0.38, pulse)
    else
        self.dangerLine:SetColorTexture(0.18, 0.72, 0.70, 0.32)
        self.dangerLabel:SetTextColor(0.55, 0.65, 0.75, 0.50)
    end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or availW <= 0 or not availH or availH <= 0 then return end
    local bs = Util.Clamp(floor(min((availW - 24) / Game.BOARD_W, (availH - 24) / Game.BOARD_H)), 24, 64)
    self.bubbleSize = bs

    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
    self.frame:SetSize(Game.BOARD_W * bs, Game.BOARD_H * bs)

    self.launcherBase:SetSize(bs * 2.1, bs * 2.1)
    self:PlaceNorm(self.launcherBase, Game.LAUNCH_X, Game.LAUNCH_Y)

    self.launcherArrow:SetSize(bs * 2.35, bs * 2.35)
    self:PlaceNorm(self.launcherArrow, Game.LAUNCH_X, Game.LAUNCH_Y)
    self.launcherArrow:SetRotation(-self.aimAngle)

    self.loadedOrb:SetSize(bs * ORB_VISUAL_SCALE, bs * ORB_VISUAL_SCALE)
    self:PlaceNorm(self.loadedOrb, Game.LAUNCH_X, Game.LAUNCH_Y)

    self.nextBtn:SetSize(bs * 1.15, bs * 1.15)
    self:PlaceNorm(self.nextBtn, 1.35, 10.55)
    self.nextOrb:SetSize(bs * 0.78, bs * 0.78)
    self.nextOrb:ClearAllPoints()
    self.nextOrb:SetPoint("CENTER", self.nextBtn, "CENTER", 0, 0)

    self:PlaceNorm(self.swapHint, 6.65, 10.55)

    for _, v in pairs(self.visuals) do
        v.icon:SetSize(bs * ORB_VISUAL_SCALE, bs * ORB_VISUAL_SCALE)
        self:PlaceNorm(v.icon, v.nx, v.ny)
    end

    self:LayoutCeilingAndDanger()
    self:UpdateAimGuide()
end

function Board:SpawnPopup(nx, ny, text, size, rgb)
    local bs = self.bubbleSize
    local px, py = nx * bs, -ny * bs
    local fontSize = max(12, floor((size or 18) * (bs / 44)))
    FX.Popup(self.anim, self.textPool, self.frame, px, py, text, fontSize, rgb, {
        point = "TOPLEFT",
        rise = 1.05 * bs,
        dur = 0.95,
        fadeStart = 0.65,
    })
end

---@param text string
---@param size? number
---@param rgb? number[]
function Board:SpawnCenterPopup(text, size, rgb)
    self:SpawnPopup(Game.BOARD_W * 0.5, 4.2, text, size, rgb)
end

function Board:SpawnBurst(nx, ny, rgb, count, ringScale)
    local ring = self.fxPool.Acquire()
    ring:SetTexture(TEX_RING)
    ring:SetBlendMode("ADD")
    ring:SetVertexColor(rgb[1], rgb[2], rgb[3])
    ring:Show()

    local rt, rDur = 0, 0.28
    local function RFinish()
        self.fxPool.Release(ring)
    end
    self.anim:Add({
        update = function(dt)
            rt = rt + dt
            if rt >= rDur then
                RFinish()
                return true
            end
            local p = rt / rDur
            local sz = self.bubbleSize * (0.7 + p * (ringScale or 1.45))
            ring:SetSize(sz, sz)
            ring:SetAlpha(1 - p)
            self:PlaceNorm(ring, nx, ny)
            return false
        end,
        finish = RFinish,
    })

    local n = count or 4
    for i = 1, n do
        local sp = self.fxPool.Acquire()
        sp:SetTexture(TEX_SPARK)
        sp:SetBlendMode("ADD")
        sp:SetVertexColor(rgb[1], rgb[2], rgb[3])
        sp:Show()

        local ang = ((i - 1) / n) * pi * 2 + random() * 0.6
        local spd = 1.6 + random() * 1.8
        local vx, vy = cos(ang) * spd, sin(ang) * spd
        local st, sDur = 0, 0.32 + random() * 0.14
        local function SFinish()
            self.fxPool.Release(sp)
        end
        self.anim:Add({
            update = function(dt)
                st = st + dt
                if st >= sDur then
                    SFinish()
                    return true
                end
                local p = st / sDur
                local sz = self.bubbleSize * (0.42 * (1 - p * 0.5))
                sp:SetSize(sz, sz)
                sp:SetAlpha(1 - p)
                sp:SetRotation(st * 8)
                self:PlaceNorm(sp, nx + vx * st, ny + vy * st + SPARK_GRAVITY * st * st)
                return false
            end,
            finish = SFinish,
        })
    end
end

function Board:SpawnPopVisual(entry)
    local v = self:AcquireOrbTexture(entry.color, entry.x, entry.y)
    local info = ORB_INFO[entry.color] or ORB_INFO[1]
    local t, dur = 0, 0.22
    local function Finish()
        self.visualPool.Release(v)
    end
    self.anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            local p = t / dur
            local sz = self.bubbleSize * ORB_VISUAL_SCALE * (1.0 + 0.38 * sin(p * pi))
            v.icon:SetSize(sz, sz)
            v.icon:SetAlpha(1 - p)
            self:PlaceNorm(v.icon, entry.x, entry.y)
            return false
        end,
        finish = Finish,
    })
    self:SpawnBurst(entry.x, entry.y, info.rgb, 4, 1.35)
end

function Board:SpawnFallingOrb(entry)
    local v = self:AcquireOrbTexture(entry.color, entry.x, entry.y)
    self.falling[#self.falling + 1] = {
        visual = v,
        x = entry.x,
        y = entry.y,
        vx = (random() - 0.5) * 2.8,
        vy = -1.6 - random() * 1.4,
        rot = 0,
        vrot = (random() - 0.5) * 8,
    }
end

function Board:CursorBoardCoords()
    local left, top = self.pieceLayer:GetLeft(), self.pieceLayer:GetTop()
    if not left or not top then return nil end
    local scale = self.pieceLayer:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local px = cx / scale - left
    local py = top - cy / scale
    local w, h = self.pieceLayer:GetWidth(), self.pieceLayer:GetHeight()
    if px < 0 or px > w or py < 0 or py > h then return nil end
    local bs = self.bubbleSize
    return px / bs, py / bs
end

function Board:UpdateAimFromCursor()
    local nx, ny = self:CursorBoardCoords()
    if not nx or ny > Game.LAUNCH_Y + 0.55 then return false end
    local dy = max(0.25, Game.LAUNCH_Y - ny)
    self.aimAngle = Util.Clamp(atan2(nx - Game.LAUNCH_X, dy), -Game.MAX_ANGLE, Game.MAX_ANGLE)
    self.launcherArrow:SetRotation(-self.aimAngle)
    return true
end

function Board:UpdateAimGuide()
    local show = self.game and self.game.state == STATE.PLAYING and not self:Busy() and self.frame:IsVisible() and not Addon:IsOverlayShown()

    if not show then
        for _, dot in ipairs(self.aimDots) do
            dot:Hide()
        end
        return
    end

    local ver = self.game.boardVersion or 0
    if not self.cachedAimWaypoints or self.cachedAimAngle ~= self.aimAngle or self.cachedAimVersion ~= ver then
        local maxDist = (self.game.isTutorial and self.game.tutorialStep and self.game.tutorialStep.fullPreview) and AIM_TUT_BANK_DIST
            or AIM_PREVIEW_DIST
        local sim = self.game:SimulateShot(self.aimAngle, maxDist, self.aimSimOut)
        self.cachedAimWaypoints = sim.waypoints
        self.cachedAimWaypointCount = sim.waypointCount or #sim.waypoints
        self.cachedAimAngle = self.aimAngle
        self.cachedAimVersion = ver
    end

    local info = ORB_INFO[self.game.currentColor] or ORB_INFO[1]
    local wps = self.cachedAimWaypoints
    local wpCount = self.cachedAimWaypointCount
    local dotSize = self.bubbleSize * 0.24

    local phase = (self.time * 1.4) % AIM_DOT_STEP
    local dotIdx = 1
    local accum = 0
    local nextTarget = phase + 0.55

    for i = 1, wpCount - 1 do
        local a, b = wps[i], wps[i + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local segLen = sqrt(dx * dx + dy * dy)
        if segLen > 1e-4 then
            while nextTarget <= accum + segLen and dotIdx <= AIM_DOT_COUNT do
                local u = (nextTarget - accum) / segLen
                local dot = self.aimDots[dotIdx]
                local fade = Util.Clamp(1 - (dotIdx - 1) / (AIM_DOT_COUNT + 2), 0.22, 1.0)
                dot:SetSize(dotSize, dotSize)
                dot:SetVertexColor(info.rgb[1], info.rgb[2], info.rgb[3])
                dot:SetAlpha(fade * 0.90)
                self:PlaceNorm(dot, a.x + dx * u, a.y + dy * u)
                dot:Show()
                dotIdx = dotIdx + 1
                nextTarget = nextTarget + AIM_DOT_STEP
            end
            accum = accum + segLen
        end
    end

    for i = dotIdx, AIM_DOT_COUNT do
        self.aimDots[i]:Hide()
    end
end

function Board:Shoot()
    if not self.game or self.game.state ~= STATE.PLAYING or self:Busy() then return end

    local res = self.game:Fire(self.aimAngle)
    if not res then return end

    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")

    self.flight = {
        visual = self:AcquireOrbTexture(res.color, Game.LAUNCH_X, Game.LAUNCH_Y),
        waypoints = res.waypoints,
        segIdx = 1,
        segProgress = 0,
        result = res,
    }

    self:SyncQueueVisuals()
    self:UpdateAimGuide()
end

function Board:StartCeilingTween(fromRows, toRows)
    local t, dur = 0, 0.22
    local function Apply(rowsVal)
        self.visualCeilingRows = rowsVal
        local g = self.game
        if g then
            for r = 1, Game.MAX_ROWS do
                local row = g.grid[r]
                if row then
                    for c = 1, Game.RowCols(r) do
                        local b = row[c]
                        if b then
                            local v = self.visuals[b.id]
                            if v then
                                local x, y = g:CellCenter(r, c, rowsVal)
                                v.nx, v.ny = x, y
                                self:PlaceNorm(v.icon, x, y)
                            end
                        end
                    end
                end
            end
        end
        self:LayoutCeilingAndDanger()
    end
    self.anim:Add({
        tag = "ceiling",
        update = function(dt)
            t = t + dt
            if t >= dur then
                Apply(toRows)
                return true
            end
            Apply(fromRows + (toRows - fromRows) * Ease.OutQuad(t / dur))
            return false
        end,
        finish = function()
            Apply(toRows)
        end,
    })
end

function Board:CommitShotArrival(res)
    self:SpawnVisual(res.bubble, res.snapX, res.snapY)

    if #res.matched >= 3 then
        for _, entry in ipairs(res.matched) do
            self:RemoveVisual(entry.id)
            self:SpawnPopVisual(entry)
        end
        for _, entry in ipairs(res.dropped) do
            self:RemoveVisual(entry.id)
            self:SpawnFallingOrb(entry)
        end

        if #res.dropped >= 3 or #res.matched >= 5 then
            Addon:PlaySound("ACHIEVEMENT_MENU_OPEN", "IG_QUEST_LIST_COMPLETE")
        else
            Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
        end

        if res.scoreDelta > 0 then
            local popupText = ("+%d"):format(res.scoreDelta)
            local color = POP_SCORE_RGB
            if res.bounced then
                popupText = L.POPUP_BANK_SHOT_FMT:format(res.scoreDelta)
                color = BANK_SCORE_RGB
            elseif (res.combo or 0) >= 2 then
                popupText = L.POPUP_COMBO_FMT:format(res.combo, res.scoreDelta)
                color = COMBO_SCORE_RGB
            end
            self:SpawnPopup(res.snapX, res.snapY, popupText, 18, color)
        end

        if #res.dropped > 0 then
            self:SpawnPopup(Game.BOARD_W * 0.5, res.snapY + 0.9, L.POPUP_AVALANCHE_FMT:format(#res.dropped), 20, AVALANCHE_RGB)
        end
    else
        Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    end

    if res.ceilingDropped then
        self:StartCeilingTween(max(0, res.newCeilingRows - 1), res.newCeilingRows)
        self.shakeTime = SHAKE_DURATION
        Addon:PlaySound("IG_MAINMENU_CLOSE")
    end

    if res.waveCleared then
        self:SpawnCenterPopup(L.POPUP_WAVE_CLEARED_FMT:format(res.clearedWave or 1, res.waveBonus or 0), 22, COLORS.goldBright)
        Addon:PlaySound("QUEST_COMPLETED")
        self.anim:After(0.90, function()
            self:SyncFromGame()
            if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
            self:SpawnPopup(Game.BOARD_W * 0.5, 4.6, L.POPUP_WAVE_FMT:format(self.game and self.game.wave or 2), 26, COLORS.tealBright)
            self.owner:RefreshSidebar()
        end, "flow")
    elseif res.gameOver then
        self:SpawnPopup(Game.BOARD_W * 0.5, 5.2, L.POPUP_DANGER_CROSSED, 22, COLORS.red)
        Addon:PlaySound("IG_MAINMENU_CLOSE")
        self.anim:After(0.65, function()
            self.owner:OnGameOver()
        end, "flow")
    elseif res.tutorialComplete then
        self:SpawnPopup(res.snapX, res.snapY - 0.4, L.POPUP_NICE_SHOT, 20, COLORS.green)
        Addon:PlaySound("QUEST_COMPLETED")
        self.anim:After(0.75, function()
            self.owner:OnTutorialStepDone()
        end, "flow")
    elseif res.tutorialRetry then
        self:SpawnPopup(Game.BOARD_W * 0.5, 5.4, L.POPUP_AIM_GLOWING, 18, TUT_RETRY_RGB)
        self.anim:After(0.85, function()
            self.owner:OnTutorialRetry()
        end, "flow")
    end

    self:SyncQueueVisuals()
    self:LayoutCeilingAndDanger()
    self.owner:OnShotResolved(res)
end

function Board:OnMouseDown(button)
    if not self.game or self.game.state ~= STATE.PLAYING or self:Busy() then return end
    if Addon:IsOverlayShown() then return end

    if button == "RightButton" then
        self.owner:SwapOrb()
        return
    end

    if button == "LeftButton" then
        local nx, ny = self:CursorBoardCoords()
        if not nx or ny > Game.LAUNCH_Y + 0.55 then return end
        self:UpdateAimFromCursor()
        self:Shoot()
    end
end

function Board:FinishAndSnap()
    -- Commit any in-flight projectile so hiding mid-shot still awards XP and handles loss/wave clear.
    if self.flight then
        local res = self.flight.result
        self.visualPool.Release(self.flight.visual)
        self.flight = nil
        self:CommitShotArrival(res)
    end

    self.shakeTime = 0
    self.anim:FinishAll()
    self:ClearFalling()
    if self.game then
        self:SyncFromGame()
        if self.parent then self:Resize(self.parent:GetWidth(), self.parent:GetHeight()) end
    end
end

function Board:UpdateFlight(dt)
    local fl = self.flight
    if not fl then return end
    local wps = fl.waypoints
    local travel = Game.SHOT_SPEED * dt

    while travel > 0 and fl.segIdx < #wps do
        local a, b = wps[fl.segIdx], wps[fl.segIdx + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local segLen = sqrt(dx * dx + dy * dy)
        if segLen < 1e-5 then
            fl.segIdx = fl.segIdx + 1
            fl.segProgress = 0
        else
            local remain = segLen - fl.segProgress
            if travel >= remain then
                travel = travel - remain
                fl.segIdx = fl.segIdx + 1
                fl.segProgress = 0
                if fl.segIdx < #wps then
                    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
                    self:SpawnBurst(b.x, b.y, WALL_BOUNCE_RGB, 3, 0.9)
                end
            else
                fl.segProgress = fl.segProgress + travel
                travel = 0
            end
        end
    end

    if fl.segIdx >= #wps then
        local res = fl.result
        self.visualPool.Release(fl.visual)
        self.flight = nil
        self:CommitShotArrival(res)
    else
        local a, b = wps[fl.segIdx], wps[fl.segIdx + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local segLen = sqrt(dx * dx + dy * dy)
        local u = (segLen > 1e-5) and (fl.segProgress / segLen) or 0
        self:PlaceNorm(fl.visual.icon, a.x + dx * u, a.y + dy * u)
    end
end

function Board:UpdateFallingAndShake(dt)
    if self.shakeTime > 0 then
        self.shakeTime = max(0, self.shakeTime - dt)
        local mag = (self.shakeTime / SHAKE_DURATION) * 3.5
        local sx = (random() - 0.5) * 2 * mag
        local sy = (random() - 0.5) * 2 * mag
        self.frame:ClearAllPoints()
        self.frame:SetPoint("CENTER", self.parent, "CENTER", sx, sy)
        if self.shakeTime <= 0 then
            self.frame:ClearAllPoints()
            self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
        end
    end

    for i = #self.falling, 1, -1 do
        local f = self.falling[i]
        f.vy = f.vy + AVALANCHE_GRAVITY * dt
        f.x = f.x + f.vx * dt
        f.y = f.y + f.vy * dt
        f.rot = f.rot + f.vrot * dt
        if f.y > Game.BOARD_H + 1.0 then
            self.visualPool.Release(f.visual)
            remove(self.falling, i)
        else
            local alpha = (f.y > Game.BOARD_H - 1.2) and Util.Clamp(1 - (f.y - (Game.BOARD_H - 1.2)) / 1.8, 0, 1) or 1
            f.visual.icon:SetAlpha(alpha)
            f.visual.icon:SetRotation(f.rot)
            self:PlaceNorm(f.visual.icon, f.x, f.y)
        end
    end
end

function Board:UpdateTutorialRing(canInteract)
    local tc = canInteract
        and self.game
        and self.game.isTutorial
        and self.game.tutorialStep
        and self.game.state == STATE.PLAYING
        and not self:Busy()
        and self.game.tutorialStep.targetCell
    if not tc then
        self.tutGlow:Hide()
        self.tutRing:Hide()
        return
    end
    local tx, ty = self.game:CellCenter(tc[1], tc[2], self.visualCeilingRows)
    local sinVal = sin(self.time * 6)
    local pulse = 0.65 + 0.35 * sinVal
    local bs = self.bubbleSize
    self.tutGlow:SetSize(bs * 1.45, bs * 1.45)
    self.tutGlow:SetAlpha(pulse * 0.75)
    self:PlaceNorm(self.tutGlow, tx, ty)
    self.tutGlow:Show()

    local ringSz = bs * (1.06 + 0.12 * sinVal)
    self.tutRing:SetSize(ringSz, ringSz)
    self.tutRing:SetAlpha(pulse)
    self:PlaceNorm(self.tutRing, tx, ty)
    self.tutRing:Show()
end

---@param dt number
function Board:OnUpdate(dt)
    self.time = self.time + dt
    local canInteract = self.frame:IsVisible() and not Addon:IsOverlayShown()

    if canInteract and self.game and self.game.state == STATE.PLAYING and not self:Busy() then self:UpdateAimFromCursor() end
    self:UpdateAimGuide()
    self:UpdateTutorialRing(canInteract)
    self:UpdateFlight(dt)
    self:UpdateFallingAndShake(dt)
    self.anim:Update(dt)
    self:UpdateDangerPulse()
end
