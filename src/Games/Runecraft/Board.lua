-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- RunecraftBoard: Board renderer, grid-coordinate animations, particle FX, and mouse input.

local _, ns = ...

local abs = math.abs
local atan2 = math.atan2
local cos = math.cos
local floor = math.floor
local max = math.max
local min = math.min
local pi = math.pi
local random = math.random
local sin = math.sin
local remove = table.remove

local STATE = ns.STATE
local UI = ns.UI
local COLORS = UI.COLORS
local FONT_FILE = UI.FONT_FILE
local Util = ns.Util
local FX = ns.FX
local Animator = ns.Animator
local Addon = ns.Addon

local Ease = Util.Ease
local Tex = Util.MediaPath("Runecraft")

ns.Runecraft = ns.Runecraft or {}
local L = ns.Runecraft.L

local TEX_CELL = Tex("cell")
local TEX_GLOW = Tex("glow")
local TEX_RING = Tex("ring")
local TEX_SPARK = Tex("spark")
local TEX_PRISMATIC = Tex("prismatic")
local TEX_SLIDE_ARROW = Tex("slide_arrow")
local TEX_HAND = Tex("hand")

local RUNE_INFO = {
    [1] = { tex = Tex("rune_1"), rgb = { 0.98, 0.30, 0.24 } },
    [2] = { tex = Tex("rune_2"), rgb = { 1.00, 0.62, 0.18 } },
    [3] = { tex = Tex("rune_3"), rgb = { 1.00, 0.90, 0.24 } },
    [4] = { tex = Tex("rune_4"), rgb = { 0.24, 0.92, 0.48 } },
    [5] = { tex = Tex("rune_5"), rgb = { 0.26, 0.74, 1.00 } },
    [6] = { tex = Tex("rune_6"), rgb = { 0.82, 0.38, 1.00 } },
}

local OVERLAY_TEX = {
    stripe_h = Tex("stripe_h"),
    stripe_v = Tex("stripe_v"),
    wrapped = Tex("wrapped"),
}

local HINT_DELAY = 6.0
local DEFAULT_FX_RGB = { 0.45, 0.96, 1.0 }
local HL_DEFAULT_RGB = { 0.35, 0.92, 0.96 }
local FORGE_RING_RGB = { 0.35, 0.92, 0.98 }
local POINTS_POPUP_RGB = { 1.0, 0.92, 0.45 }
local WRAPPED_RING_RGB = { 0.35, 0.92, 1.0 }
local WRAPPED_BURST_RGB = { 0.55, 0.95, 1.0 }
local MEGA_WRAPPED_RING_RGB = { 1.0, 0.65, 0.25 }
local MEGA_WRAPPED_BURST_RGB = { 1.0, 0.78, 0.35 }
local RAINBOW_BURST_RGB = { 0.65, 0.96, 1.0 }
local TUT_NEXT_RGB = { 0.45, 0.96, 1.0 }
local TUT_DONE_RGB = { 0.35, 1.0, 0.65 }
local GAME_OVER_RGB = { 1.0, 0.35, 0.35 }
local ASCENDANT_PRAISE = { textKey = "PRAISE_ASCENDANT", size = 28, rgb = { 0.45, 0.96, 1.0 } }
local EMPTY_OPTS = {}

local COMBO_PRAISE = {
    mega_cross = { textKey = "PRAISE_LEYLINE_CROSS", size = 26, rgb = { 0.45, 0.96, 1.0 } },
    mega_wrapped = { textKey = "PRAISE_NOVA_BLAST", size = 26, rgb = { 1.0, 0.72, 0.25 } },
    rainbow_stripe = { textKey = "PRAISE_PRISMATIC_STORM", size = 26, rgb = { 0.88, 0.58, 1.0 } },
    rainbow_wrapped = { textKey = "PRAISE_PRISMATIC_STORM", size = 26, rgb = { 0.88, 0.58, 1.0 } },
    supernova = { textKey = "PRAISE_TITAN_NOVA", size = 28, rgb = { 0.45, 0.96, 1.0 } },
}

local CASCADE_PRAISE = {
    [2] = { textKey = "PRAISE_RESONANT", size = 22, rgb = { 0.45, 0.95, 0.92 } },
    [3] = { textKey = "PRAISE_EMPOWERED", size = 24, rgb = { 1.0, 0.78, 0.25 } },
    [4] = { textKey = "PRAISE_ARCANE_SURGE", size = 26, rgb = { 0.88, 0.48, 1.0 } },
}

---@class RunecraftBoard
---@field owner RunecraftModule
---@field [string] any
local Board = {}
Board.__index = Board
ns.Runecraft.Board = Board

local function CreateLayers(b, frame)
    local baseLevel = frame:GetFrameLevel()

    b.bgLayer = CreateFrame("Frame", nil, frame)
    b.bgLayer:SetAllPoints()
    b.bgLayer:SetFrameLevel(baseLevel + 1)

    b.pieceLayer = CreateFrame("Frame", nil, frame)
    b.pieceLayer:SetAllPoints()
    b.pieceLayer:SetClipsChildren(true)
    b.pieceLayer:SetFrameLevel(baseLevel + 3)
    b.pieceLayer:EnableMouse(true)
    b.pieceLayer:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then b:OnMouseDown() end
    end)

    b.dimLayer = CreateFrame("Frame", nil, frame)
    b.dimLayer:SetAllPoints()
    b.dimLayer:SetFrameLevel(baseLevel + 5)

    b.fxLayer = CreateFrame("Frame", nil, frame)
    b.fxLayer:SetAllPoints()
    b.fxLayer:SetFrameLevel(baseLevel + 7)
end

local function CreatePools(b)
    b.visualPool = ns.CreatePool(function()
        local layer = b.pieceLayer
        return {
            glow = layer:CreateTexture(nil, "ARTWORK", nil, 0),
            icon = layer:CreateTexture(nil, "ARTWORK", nil, 1),
            overlay = layer:CreateTexture(nil, "ARTWORK", nil, 2),
        }
    end, function(v)
        v.glow:Hide()
        v.icon:Hide()
        v.overlay:Hide()
        v.icon:SetRotation(0)
    end)

    b.fxPool = ns.CreatePool(function()
        return b.fxLayer:CreateTexture(nil, "OVERLAY")
    end, function(t)
        t:Hide()
        t:SetRotation(0)
        t:SetBlendMode("BLEND")
    end)

    b.textPool = FX.CreateTextPool(b.fxLayer, 18)
end

local function CreateGuideTextures(b)
    local sel = b.fxLayer:CreateTexture(nil, "OVERLAY", nil, 2)
    sel:SetTexture(TEX_RING)
    sel:SetBlendMode("ADD")
    sel:SetVertexColor(0.25, 0.95, 0.90)
    sel:Hide()
    b.selectionRing = sel

    b.hintGlows = {}
    for i = 1, 2 do
        local h = b.fxLayer:CreateTexture(nil, "OVERLAY", nil, 1)
        h:SetTexture(TEX_GLOW)
        h:SetBlendMode("ADD")
        h:SetVertexColor(0.55, 0.98, 0.95)
        h:Hide()
        b.hintGlows[i] = h
    end

    b.tutArrow = b.fxLayer:CreateTexture(nil, "OVERLAY", nil, 4)
    b.tutArrow:SetTexture(TEX_SLIDE_ARROW)
    b.tutArrow:Hide()

    b.tutHand = b.fxLayer:CreateTexture(nil, "OVERLAY", nil, 6)
    b.tutHand:SetTexture(TEX_HAND)
    b.tutHand:Hide()
end

---@param parentFrame any
---@param owner RunecraftModule
---@return RunecraftBoard
function Board.New(parentFrame, owner)
    local b = setmetatable({}, Board)
    b.parent = parentFrame
    b.owner = owner
    b.cellSize = 52
    b.rows = 8
    b.cols = 8
    b.visuals = {}
    b.cellWidgets = {}
    b.anim = Animator.New()
    b.queue = {}
    b.stepTimer = 0
    b.idleTime = 0
    b.shakeTime = 0
    b.wasShaking = false
    b.selected = nil
    b.drag = nil
    b.tutCycle = 0
    b.lastTutDimKey = nil

    local frame = CreateFrame("Frame", nil, parentFrame)
    frame:SetPoint("CENTER", parentFrame, "CENTER", 0, 0)
    frame:SetSize(400, 400)
    b.frame = frame

    local bgFill = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    bgFill:SetAllPoints()
    bgFill:SetColorTexture(0.06, 0.07, 0.10, 0.90)

    UI.AddRim(frame, 0, 0, 0, 0.95, { inset = -2, thickness = 1, sublevel = 5 })
    UI.AddRim(frame, 0.14, 0.78, 0.72, 0.75, { inset = -1, thickness = 1, sublevel = 5 })

    CreateLayers(b, frame)
    CreatePools(b)
    CreateGuideTextures(b)

    return b
end

function Board:CellPixelCenter(r, c)
    local cs = self.cellSize
    return (c - 0.5) * cs, (r - 0.5) * cs
end

function Board:PlaceAtGrid(region, r, c)
    local x, y = self:CellPixelCenter(r, c)
    region:ClearAllPoints()
    region:SetPoint("CENTER", self.frame, "TOPLEFT", x, -y)
end

function Board:ConfigureVisual(v, piece)
    v.piece = piece
    v.glow:SetTexture(TEX_GLOW)
    v.glow:SetBlendMode("ADD")

    if piece.kind == "rainbow" then
        v.icon:SetTexture(TEX_PRISMATIC)
        v.glow:SetVertexColor(0.35, 0.92, 0.98)
        v.glow:Show()
        v.overlay:Hide()
    else
        local info = RUNE_INFO[piece.color] or RUNE_INFO[1]
        v.icon:SetTexture(info.tex)
        local overlayTex = piece.special and OVERLAY_TEX[piece.special]
        if overlayTex then
            v.glow:SetVertexColor(info.rgb[1], info.rgb[2], info.rgb[3])
            v.glow:Show()
            v.overlay:SetTexture(overlayTex)
            v.overlay:Show()
        else
            v.glow:Hide()
            v.overlay:Hide()
        end
    end

    v.icon:Show()
    v.dirty = true
end

function Board:SpawnVisual(piece, r, c)
    local v = self.visualPool.Acquire()
    v.r, v.c = r, c
    v.scale = 1
    v.alpha = 1
    self:ConfigureVisual(v, piece)
    self.visuals[piece.id] = v
    return v
end

function Board:RemoveVisual(id)
    local v = self.visuals[id]
    if v then
        self.visuals[id] = nil
        self.visualPool.Release(v)
    end
end

function Board:ClearAllAnimations()
    wipe(self.queue)
    self.anim:Clear()
    self.stepTimer = 0
    self.shakeTime = 0
    if self.wasShaking then
        self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
        self.wasShaking = false
    end
    self.selected = nil
    self.drag = nil
    self.hintPair = nil
    self.idleTime = 0
    self.tutCycle = 0
    self.lastTutDimKey = nil
    self.selectionRing:Hide()
    self.hintGlows[1]:Hide()
    self.hintGlows[2]:Hide()
    self.tutArrow:Hide()
    self.tutHand:Hide()
end

---@param game RunecraftGame
function Board:BindGame(game)
    self.game = game
    self.rows = game.rows
    self.cols = game.cols
    self:ClearAllAnimations()

    for id, _ in pairs(self.visuals) do
        self:RemoveVisual(id)
    end

    for r = 1, #self.cellWidgets do
        for c = 1, #self.cellWidgets[r] do
            local cw = self.cellWidgets[r][c]
            cw.bg:Hide()
            cw.dim:Hide()
        end
    end

    for r = 1, self.rows do
        self.cellWidgets[r] = self.cellWidgets[r] or {}
        for c = 1, self.cols do
            local cw = self.cellWidgets[r][c]
            if not cw then
                cw = {
                    bg = self.bgLayer:CreateTexture(nil, "ARTWORK", nil, 0),
                    dim = self.dimLayer:CreateTexture(nil, "ARTWORK", nil, 3),
                }
                cw.bg:SetTexture(TEX_CELL)
                cw.dim:SetColorTexture(0, 0, 0, 0.58)
                cw.dim:Hide()
                self.cellWidgets[r][c] = cw
            end
        end
    end

    self:SyncFromGame()
    self:Resize(self.parent:GetWidth(), self.parent:GetHeight())
end

function Board:SyncFromGame()
    if not self.game then return end
    for id, _ in pairs(self.visuals) do
        self:RemoveVisual(id)
    end
    for r = 1, self.rows do
        for c = 1, self.cols do
            local cell = self.game:Cell(r, c)
            local cw = self.cellWidgets[r] and self.cellWidgets[r][c]
            if cw and cell then
                cw.bg:Show()
                local shade = ((r + c) % 2 == 0) and 0.14 or 0.20
                cw.bg:SetVertexColor(0.14, 0.17, 0.24, shade + 0.60)
            end
            if cell and cell.piece then self:SpawnVisual(cell.piece, r, c) end
        end
    end
end

---@param availW number
---@param availH number
function Board:Resize(availW, availH)
    if not availW or availW <= 0 or not availH or availH <= 0 then return end
    local cols = max(1, self.cols or 8)
    local rows = max(1, self.rows or 8)
    local cs = Util.Clamp(floor(min((availW - 28) / cols, (availH - 28) / rows)), 34, 76)
    self.cellSize = cs
    self.frame:SetSize(cols * cs, rows * cs)

    for r = 1, rows do
        for c = 1, cols do
            local cw = self.cellWidgets[r] and self.cellWidgets[r][c]
            if cw then
                cw.bg:SetSize(cs - 2, cs - 2)
                self:PlaceAtGrid(cw.bg, r, c)
                cw.dim:SetSize(cs, cs)
                self:PlaceAtGrid(cw.dim, r, c)
            end
        end
    end

    self.selectionRing:SetSize(cs * 1.15, cs * 1.15)
    self.hintGlows[1]:SetSize(cs * 1.30, cs * 1.30)
    self.hintGlows[2]:SetSize(cs * 1.30, cs * 1.30)

    for _, v in pairs(self.visuals) do
        v.dirty = true
    end
end

function Board:DrawVisual(v, now)
    local cs = self.cellSize
    local piece = v.piece
    local isSpecial = piece and (piece.special ~= nil or piece.kind == "rainbow")
    if not v.dirty and not isSpecial then return end
    v.dirty = false

    local scale = v.scale or 1
    local alpha = v.alpha or 1
    local iconSize = cs * 0.84 * scale

    v.icon:SetSize(iconSize, iconSize)
    v.icon:SetAlpha(alpha)
    self:PlaceAtGrid(v.icon, v.r, v.c)

    if v.overlay:IsShown() then
        v.overlay:SetSize(iconSize * 1.04, iconSize * 1.04)
        v.overlay:SetAlpha(alpha)
        self:PlaceAtGrid(v.overlay, v.r, v.c)
    end

    if isSpecial then
        local speed = (piece.primed and 14) or 5
        local pulse = 0.50 + 0.35 * sin(now * speed + v.c * 0.4 + v.r * 0.3)
        v.glow:SetSize(cs * 1.25 * scale, cs * 1.25 * scale)
        v.glow:SetAlpha(pulse * alpha)
        self:PlaceAtGrid(v.glow, v.r, v.c)
        if piece.kind == "rainbow" then v.icon:SetRotation(now * 1.2) end
    end
end

-- Animation helpers (grid-space coordinates via shared Animator) -------------------

function Board:AddTween(v, toR, toC, duration, opts)
    local cfg = opts or EMPTY_OPTS
    local r0 = cfg.r0 or v.r
    local c0 = cfg.c0 or v.c
    local scale0 = cfg.scale0 or v.scale or 1
    local alpha0 = cfg.alpha0 or v.alpha or 1
    local elapsed = -(cfg.delay or 0)
    local easeFn = cfg.ease

    local function Finish()
        v.r, v.c = toR, toC
        if cfg.scale then v.scale = cfg.scale end
        if cfg.alpha then v.alpha = cfg.alpha end
        v.dirty = true
        if cfg.removeId then self:RemoveVisual(cfg.removeId) end
    end

    self.anim:Add({
        update = function(dt)
            elapsed = elapsed + dt
            if elapsed < 0 then return false end
            local p = min(1, elapsed / duration)
            local e = easeFn and easeFn(p) or p
            v.r = r0 + (toR - r0) * e
            v.c = c0 + (toC - c0) * e
            if cfg.scale then v.scale = scale0 + (cfg.scale - scale0) * p end
            if cfg.alpha then v.alpha = alpha0 + (cfg.alpha - alpha0) * p end
            v.dirty = true
            if p >= 1 then
                Finish()
                return true
            end
            return false
        end,
        finish = Finish,
    })
end

function Board:SpawnBurst(r, c, rgb, count)
    for _ = 1, count do
        local tex = self.fxPool.Acquire()
        tex:SetTexture(TEX_SPARK)
        tex:SetBlendMode("ADD")
        tex:SetVertexColor(rgb[1], rgb[2], rgb[3])
        tex:Show()
        local angle = random() * pi * 2
        local speed = 1.6 + random() * 2.4
        local gr, gc = r, c
        local life = 0.32 + random() * 0.22
        local elapsed = 0
        local function Finish()
            self.fxPool.Release(tex)
        end

        self.anim:Add({
            update = function(dt)
                elapsed = elapsed + dt
                local p = elapsed / life
                if p >= 1 then
                    Finish()
                    return true
                end
                gr = gr + sin(angle) * speed * dt
                gc = gc + cos(angle) * speed * dt
                local sz = self.cellSize * 0.34 * (1 - p * 0.6)
                tex:SetSize(sz, sz)
                tex:SetAlpha(1 - p)
                self:PlaceAtGrid(tex, gr, gc)
                return false
            end,
            finish = Finish,
        })
    end
end

function Board:SpawnRing(r, c, rgb, fromCells, toCells, duration)
    local tex = self.fxPool.Acquire()
    tex:SetTexture(TEX_RING)
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(rgb[1], rgb[2], rgb[3])
    tex:Show()
    local elapsed = 0
    local function Finish()
        self.fxPool.Release(tex)
    end

    self.anim:Add({
        update = function(dt)
            elapsed = elapsed + dt
            local p = elapsed / duration
            if p >= 1 then
                Finish()
                return true
            end
            local sz = self.cellSize * (fromCells + (toCells - fromCells) * p)
            tex:SetSize(sz, sz)
            tex:SetAlpha(1 - p)
            self:PlaceAtGrid(tex, r, c)
            return false
        end,
        finish = Finish,
    })
end

function Board:SpawnBeam(r, c, horizontal, rgb)
    local tex = self.fxPool.Acquire()
    tex:SetTexture(TEX_GLOW)
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(rgb[1], rgb[2], rgb[3])
    tex:Show()
    local elapsed = 0
    local function Finish()
        self.fxPool.Release(tex)
    end

    self.anim:Add({
        update = function(dt)
            elapsed = elapsed + dt
            local p = elapsed / 0.42
            if p >= 1 then
                Finish()
                return true
            end
            local cs = self.cellSize
            local thick = cs * 0.95 * (1 - p * 0.55)
            if horizontal then
                tex:SetSize(self.cols * cs + cs * 0.5, thick)
                self:PlaceAtGrid(tex, r, (self.cols + 1) / 2)
            else
                tex:SetSize(thick, self.rows * cs + cs * 0.5)
                self:PlaceAtGrid(tex, (self.rows + 1) / 2, c)
            end
            tex:SetAlpha(1 - p)
            return false
        end,
        finish = Finish,
    })
end

function Board:SpawnPopup(r, c, text, size, rgb)
    local fs = self.textPool.Acquire()
    local col = rgb or COLORS.white
    fs:SetFont(FONT_FILE, size, "OUTLINE")
    fs:SetTextColor(col[1], col[2], col[3])
    fs:SetText(text)
    fs:SetAlpha(1)
    fs:Show()

    local clampedC = Util.Clamp(c, 1.5, max(1.5, (self.cols or 8) - 0.5))
    local elapsed = 0
    local function Finish()
        self.textPool.Release(fs)
    end

    self.anim:Add({
        update = function(dt)
            elapsed = elapsed + dt
            local p = elapsed / 0.85
            if p >= 1 then
                Finish()
                return true
            end
            local rise = 0.75 * Ease.OutCubic(p)
            self:PlaceAtGrid(fs, r - rise, clampedC)
            fs:SetAlpha(Ease.FadeTail(p, 0.6))
            return false
        end,
        finish = Finish,
    })
end

---@param text string
---@param size? number
---@param color? number[]
function Board:SpawnCenterPopup(text, size, color)
    self:SpawnPopup(self.rows * 0.40, self.cols * 0.5 + 0.5, text, size, color)
end

-- Step Queue Playback ----------------------------------------------------------------

---@return boolean
function Board:Busy()
    return self.stepTimer > 0 or #self.queue > 0
end

function Board:EnqueueSteps(steps)
    for _, step in ipairs(steps) do
        self.queue[#self.queue + 1] = step
    end
end

function Board:SpawnHighlightFlash(r, c, rgb, duration, isForge)
    local tile = self.fxPool.Acquire()
    tile:SetTexture(TEX_CELL)
    tile:SetBlendMode("ADD")
    tile:SetVertexColor(rgb[1], rgb[2], rgb[3])
    tile:Show()

    local ring = self.fxPool.Acquire()
    ring:SetTexture(TEX_RING)
    ring:SetBlendMode("ADD")
    if isForge then
        ring:SetVertexColor(1.0, 0.92, 0.40)
    else
        ring:SetVertexColor(1.0, 1.0, 1.0)
    end
    ring:Show()

    local elapsed = 0
    local function Finish()
        self.fxPool.Release(tile)
        self.fxPool.Release(ring)
    end

    self.anim:Add({
        update = function(dt)
            elapsed = elapsed + dt
            local p = elapsed / duration
            if p >= 1 then
                Finish()
                return true
            end
            local pulse = sin(p * pi)
            local tSz = self.cellSize * (0.96 + 0.08 * pulse)
            tile:SetSize(tSz, tSz)
            tile:SetAlpha(0.55 * pulse + 0.25)
            self:PlaceAtGrid(tile, r, c)

            local baseScale = isForge and 1.24 or 1.12
            local rSz = self.cellSize * (baseScale + 0.14 * pulse)
            ring:SetSize(rSz, rSz)
            ring:SetAlpha(0.85 * pulse + 0.15)
            self:PlaceAtGrid(ring, r, c)
            return false
        end,
        finish = Finish,
    })
end

function Board:StepSwap(step)
    local a, b = step.a, step.b
    local vA = step.idA and self.visuals[step.idA]
    local vB = step.idB and self.visuals[step.idB]
    if vA then self:AddTween(vA, b[1], b[2], 0.20, { ease = Ease.OutQuad }) end
    if vB then self:AddTween(vB, a[1], a[2], 0.20, { ease = Ease.OutQuad }) end
    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_ON")
    return 0.20
end

function Board:StepInvalid(step)
    local a, b = step.a, step.b
    local cellA, cellB = self.game:Cell(a[1], a[2]), self.game:Cell(b[1], b[2])
    local vA = (step.idA and self.visuals[step.idA]) or (cellA and cellA.piece and self.visuals[cellA.piece.id])
    local vB = (step.idB and self.visuals[step.idB]) or (cellB and cellB.piece and self.visuals[cellB.piece.id])

    local function BouncePair(v, fromPos, toPos)
        if not v then return end
        local elapsed = 0
        local function Finish()
            v.r, v.c = fromPos[1], fromPos[2]
            v.dirty = true
        end
        self.anim:Add({
            update = function(dt)
                elapsed = elapsed + dt
                if elapsed >= 0.26 then
                    Finish()
                    return true
                end
                local t = (elapsed <= 0.13) and (elapsed / 0.13) or (1 - (elapsed - 0.13) / 0.13)
                v.r = fromPos[1] + (toPos[1] - fromPos[1]) * t
                v.c = fromPos[2] + (toPos[2] - fromPos[2]) * t
                v.dirty = true
                return false
            end,
            finish = Finish,
        })
    end

    BouncePair(vA, a, b)
    BouncePair(vB, b, a)
    Addon:PlaySound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
    return 0.28
end

function Board:StepHighlight(step)
    local dur = (step.kind == "match" or step.kind == "wrapped_pulse") and 0.36 or 0.32
    for _, item in ipairs(step.cells) do
        local info = item.color and RUNE_INFO[item.color]
        local rgb = info and info.rgb or HL_DEFAULT_RGB
        self:SpawnHighlightFlash(item.r, item.c, rgb, dur, item.isForge)
        local v = item.id and self.visuals[item.id]
        if v then
            local elapsed = 0
            local function Finish()
                v.scale = 1.0
                v.dirty = true
            end
            self.anim:Add({
                update = function(dt)
                    elapsed = elapsed + dt
                    if elapsed >= 0.32 then
                        Finish()
                        return true
                    end
                    if elapsed <= 0.14 then
                        v.scale = 1 + 0.24 * Ease.OutQuad(elapsed / 0.14)
                    else
                        v.scale = 1.24 - 0.24 * ((elapsed - 0.14) / 0.18)
                    end
                    v.dirty = true
                    return false
                end,
                finish = Finish,
            })
        end
    end
    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
    return dur
end

function Board:PlayClearVisuals(step)
    local sumR, sumC = 0, 0
    for i, item in ipairs(step.cleared) do
        sumR, sumC = sumR + item.r, sumC + item.c
        local v = self.visuals[item.id]
        if v then
            self:AddTween(v, item.r, item.c, 0.26, {
                delay = min(i, 10) * 0.01,
                scale0 = v.scale or 1,
                scale = 1.48,
                alpha = 0,
                removeId = item.id,
            })
        end
        if i <= 20 then
            local info = item.color and RUNE_INFO[item.color]
            self:SpawnBurst(item.r, item.c, info and info.rgb or DEFAULT_FX_RGB, 3)
        end
    end

    for _, cr in ipairs(step.created) do
        if cr.replacedId then self:RemoveVisual(cr.replacedId) end
        self:RemoveVisual(cr.piece.id)
        local v = self:SpawnVisual(cr.piece, cr.r, cr.c)
        v.scale = 0.4
        self:AddTween(v, cr.r, cr.c, 0.26, { scale = 1.0, ease = Ease.OutQuad })
        local info = cr.color and RUNE_INFO[cr.color]
        self:SpawnRing(cr.r, cr.c, info and info.rgb or FORGE_RING_RGB, 0.5, 2.2, 0.42)
    end

    -- Reset scale explicitly on surviving primed Nova Runes so they never remain enlarged
    for _, pr in ipairs(step.primed or {}) do
        local v = self.visuals[pr.id]
        if v then
            v.scale = 1
            v.dirty = true
        end
    end

    if #step.cleared > 0 then
        local n = #step.cleared
        self:SpawnPopup(sumR / n, sumC / n, "+" .. step.points, 16, POINTS_POPUP_RGB)
    end
end

function Board:PlayExplosionFX(explosions)
    if not explosions then return end
    local bigBlast = false
    for _, ex in ipairs(explosions) do
        if ex.kind == "stripe_h" then
            self:SpawnBeam(ex.r, ex.c, true, DEFAULT_FX_RGB)
        elseif ex.kind == "stripe_v" then
            self:SpawnBeam(ex.r, ex.c, false, DEFAULT_FX_RGB)
        elseif ex.kind == "wrapped" then
            self:SpawnRing(ex.r, ex.c, WRAPPED_RING_RGB, 0.8, 3.6, 0.45)
            self:SpawnBurst(ex.r, ex.c, WRAPPED_BURST_RGB, 10)
            bigBlast = true
        elseif ex.kind == "mega_wrapped" then
            self:SpawnRing(ex.r, ex.c, MEGA_WRAPPED_RING_RGB, 1.0, 5.8, 0.55)
            self:SpawnBurst(ex.r, ex.c, MEGA_WRAPPED_BURST_RGB, 18)
            bigBlast = true
        elseif ex.kind == "mega_cross" then
            for d = -1, 1 do
                if ex.r + d >= 1 and ex.r + d <= self.rows then self:SpawnBeam(ex.r + d, ex.c, true, DEFAULT_FX_RGB) end
                if ex.c + d >= 1 and ex.c + d <= self.cols then self:SpawnBeam(ex.r, ex.c + d, false, DEFAULT_FX_RGB) end
            end
            bigBlast = true
        elseif ex.kind == "rainbow" or ex.kind == "supernova" then
            self:SpawnRing(ex.r, ex.c, DEFAULT_FX_RGB, 0.6, 6.5, 0.60)
            self:SpawnBurst(ex.r, ex.c, RAINBOW_BURST_RGB, 16)
            bigBlast = true
        end
    end
    if bigBlast then self.shakeTime = 0.22 end
end

function Board:SpawnWavePraise(step)
    local combo = COMBO_PRAISE[step.kind]
    if combo then
        self:SpawnPopup(self.rows * 0.35, self.cols * 0.5 + 0.5, L[combo.textKey], combo.size, combo.rgb)
    elseif step.cascade >= 2 then
        local info = CASCADE_PRAISE[step.cascade] or ASCENDANT_PRAISE
        self:SpawnPopup(self.rows * 0.45, self.cols * 0.5 + 0.5, L[info.textKey], info.size, info.rgb)
    end
end

function Board:PlayWaveSound(step)
    if #step.explosions > 0 or step.cascade >= 4 then
        Addon:PlaySound("IG_QUEST_LIST_COMPLETE")
    elseif step.cascade == 3 then
        Addon:PlaySound("ACHIEVEMENT_MENU_OPEN", "IG_QUEST_LIST_COMPLETE")
    elseif step.cascade == 2 then
        Addon:PlaySound("MONEY_FRAME_OPEN", "LOOT_WINDOW_COIN_SOUND")
    else
        Addon:PlaySound("LOOT_WINDOW_COIN_SOUND")
    end
end

function Board:StepClear(step)
    self:PlayClearVisuals(step)
    self:PlayExplosionFX(step.explosions)
    self:SpawnWavePraise(step)
    self:PlayWaveSound(step)
    self.owner:RefreshSidebar()
    return 0.30
end

function Board:StepFall(step)
    local longest = 0
    for _, mv in ipairs(step.moves) do
        local v = self.visuals[mv.id]
        if v then
            local dist = max(1, abs(mv.toR - mv.fromR) + abs(mv.toC - mv.fromC))
            local dur = 0.12 + 0.036 * dist
            self:AddTween(v, mv.toR, mv.toC, dur, { ease = Ease.InQuad })
            if dur > longest then longest = dur end
        end
    end
    for _, sp in ipairs(step.spawns) do
        local v = self:SpawnVisual(sp.piece, sp.fromR, sp.toC)
        local dist = max(1, sp.toR - sp.fromR)
        local dur = 0.12 + 0.036 * dist
        self:AddTween(v, sp.toR, sp.toC, dur, { ease = Ease.InQuad })
        if dur > longest then longest = dur end
    end
    return longest + 0.06
end

function Board:StepTutorialStepDone()
    local hasNext = self.game and self.game.tutorial and (self.game.tutorialStepIndex or 1) < #self.game.tutorial.steps
    local msg = hasNext and L.POPUP_WELL_DONE or L.POPUP_TUT_COMPLETE
    local rgb = hasNext and TUT_NEXT_RGB or TUT_DONE_RGB
    self:SpawnPopup(self.rows * 0.45, self.cols * 0.5 + 0.5, msg, 26, rgb)
    Addon:PlaySound("QUEST_COMPLETED")
    self.queue[#self.queue + 1] = { type = "tutorial_advance" }
    return 0.95
end

function Board:StepTutorialAdvance()
    self.owner:OnTutorialStepDone()
    return 0
end

function Board:StepGameOver(step)
    self:SpawnPopup(self.rows * 0.45, self.cols * 0.5 + 0.5, L.POPUP_NO_MOVES, 28, GAME_OVER_RGB)
    Addon:PlaySound("IG_MAINMENU_CLOSE")
    self.queue[#self.queue + 1] = {
        type = "game_over_modal",
        score = step.score,
        movesMade = step.movesMade,
        numColors = step.numColors,
    }
    return 0.85
end

function Board:StepGameOverModal(step)
    self.owner:OnGameOver(step)
    return 0.1
end

local STEP_HANDLERS = {
    swap = Board.StepSwap,
    invalid = Board.StepInvalid,
    highlight = Board.StepHighlight,
    clear = Board.StepClear,
    fall = Board.StepFall,
    tutorial_step_done = Board.StepTutorialStepDone,
    tutorial_advance = Board.StepTutorialAdvance,
    game_over = Board.StepGameOver,
    game_over_modal = Board.StepGameOverModal,
}

-- Update & Input ---------------------------------------------------------------------

function Board:ShowHintNow()
    if not self.game or self.game.state ~= STATE.PLAYING or self:Busy() then return end
    local mv = self.game:FindValidMove()
    if mv then
        self.hintPair = mv
        self.idleTime = HINT_DELAY
    end
end

function Board:AdvanceStepQueue(dt)
    if self.stepTimer > 0 then self.stepTimer = self.stepTimer - dt end
    while self.stepTimer <= 0 and #self.queue > 0 do
        local step = remove(self.queue, 1)
        local fn = STEP_HANDLERS[step.type]
        if not fn then error("Unknown Runecraft step: " .. tostring(step.type)) end
        self.stepTimer = fn(self, step) or 0
    end
end

function Board:UpdateShake(dt)
    if self.shakeTime > 0 then
        self.shakeTime = self.shakeTime - dt
        local mag = max(0, self.shakeTime / 0.22) * 5
        self.frame:SetPoint("CENTER", self.parent, "CENTER", (random() * 2 - 1) * mag, (random() * 2 - 1) * mag)
        self.wasShaking = true
    elseif self.wasShaking then
        self.frame:SetPoint("CENTER", self.parent, "CENTER", 0, 0)
        self.wasShaking = false
    end
end

function Board:UpdateSelection(now)
    if self.selected and not self:Busy() and self.game and self.game.state == STATE.PLAYING then
        local pulse = 1 + 0.08 * sin(now * 6)
        self.selectionRing:SetSize(self.cellSize * 1.15 * pulse, self.cellSize * 1.15 * pulse)
        self:PlaceAtGrid(self.selectionRing, self.selected[1], self.selected[2])
        self.selectionRing:Show()
    else
        self.selectionRing:Hide()
    end
end

function Board:SyncTutorialDim(showTutGuide)
    local dimKey = showTutGuide and (self.game.tutorialStepIndex or 1) or 0
    if dimKey == self.lastTutDimKey then return end
    self.lastTutDimKey = dimKey

    for r = 1, self.rows do
        for c = 1, self.cols do
            local cw = self.cellWidgets[r] and self.cellWidgets[r][c]
            if cw then cw.dim:SetShown(showTutGuide and not self.game:IsTutorialTargetCell(r, c)) end
        end
    end
end

function Board:UpdateTutorialGuide(dt, now)
    local step = self.game and self.game.tutorialStep
    local f, t = step and step.from, step and step.to
    if not f or not t then return end
    local pulse = 0.55 + 0.40 * sin(now * 6)
    self.hintGlows[1]:SetAlpha(pulse)
    self:PlaceAtGrid(self.hintGlows[1], f[1], f[2])
    self.hintGlows[1]:Show()
    self.hintGlows[2]:SetAlpha(pulse)
    self:PlaceAtGrid(self.hintGlows[2], t[1], t[2])
    self.hintGlows[2]:Show()

    if self.drag then
        self.tutArrow:Hide()
        self.tutHand:Hide()
        return
    end

    local dr, dc = t[1] - f[1], t[2] - f[2]
    self.tutCycle = (self.tutCycle + dt) % 1.35

    self.tutArrow:SetSize(self.cellSize * 0.95, self.cellSize * 0.95)
    self.tutArrow:SetRotation(atan2(-dr, dc))
    self.tutArrow:SetAlpha(0.65 + 0.35 * sin(now * 6))
    self:PlaceAtGrid(self.tutArrow, (f[1] + t[1]) * 0.5, (f[2] + t[2]) * 0.5)
    self.tutArrow:Show()

    local p = self.tutCycle / 1.35
    local tPos, scale, alpha
    if p < 0.22 then
        tPos = 0
        scale = 1.0 - 0.12 * sin((p / 0.22) * pi)
        alpha = min(1, p / 0.10)
    elseif p < 0.78 then
        tPos = Ease.Smooth((p - 0.22) / 0.56)
        scale = 0.92
        alpha = 1.0
    else
        tPos = 1
        scale = 0.96
        alpha = max(0, 1 - (p - 0.78) / 0.22)
    end
    local hr = f[1] + dr * tPos + 0.26
    local hc = f[2] + dc * tPos + 0.22
    self.tutHand:SetSize(self.cellSize * 0.92 * scale, self.cellSize * 0.92 * scale)
    self.tutHand:SetAlpha(alpha)
    self:PlaceAtGrid(self.tutHand, hr, hc)
    self.tutHand:Show()
end

function Board:UpdateIdleHint(dt, now)
    self.tutArrow:Hide()
    self.tutHand:Hide()
    if self.game and self.game.state == STATE.PLAYING and not self:Busy() then
        self.idleTime = self.idleTime + dt
        if self.idleTime >= HINT_DELAY then
            if not self.hintPair then self.hintPair = self.game:FindValidMove() end
            if self.hintPair then
                local pulse = 0.4 + 0.4 * sin(now * 5)
                for idx = 1, 2 do
                    local hr = self.hintPair[(idx - 1) * 2 + 1]
                    local hc = self.hintPair[(idx - 1) * 2 + 2]
                    self.hintGlows[idx]:SetAlpha(pulse)
                    self:PlaceAtGrid(self.hintGlows[idx], hr, hc)
                    self.hintGlows[idx]:Show()
                end
                return
            end
        end
    end
    self.hintGlows[1]:Hide()
    self.hintGlows[2]:Hide()
end

---@param dt number
function Board:OnUpdate(dt)
    local now = GetTime()
    self:AdvanceStepQueue(dt)
    self.anim:Update(dt)

    for _, v in pairs(self.visuals) do
        self:DrawVisual(v, now)
    end

    self:UpdateShake(dt)
    self:UpdateDrag()
    self:UpdateSelection(now)

    local showTutGuide = self.game and self.game.isTutorial and self.game.tutorialStep and self.game.state == STATE.PLAYING and not self:Busy()
    self:SyncTutorialDim(showTutGuide and true or false)

    if showTutGuide then
        self:UpdateTutorialGuide(dt, now)
    else
        self:UpdateIdleHint(dt, now)
    end
end

function Board:CellAtCursor()
    local left, top = self.pieceLayer:GetLeft(), self.pieceLayer:GetTop()
    if not left or not top then return nil end
    local scale = self.pieceLayer:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local x, y = cx / scale - left, top - cy / scale
    local cs = self.cellSize
    local r = floor(y / cs) + 1
    local c = floor(x / cs) + 1
    if r >= 1 and r <= self.rows and c >= 1 and c <= self.cols then return r, c, x, y end
    return nil
end

function Board:FinishAndSnap()
    self:ClearAllAnimations()
    self:SyncFromGame()
    self:Resize(self.parent:GetWidth(), self.parent:GetHeight())
end

function Board:TrySwap(r1, c1, r2, c2)
    self.selected = nil
    self.drag = nil
    local prevScore = (self.game and self.game.score) or 0
    local steps = self.game:Swap(r1, c1, r2, c2)
    if not steps then return end
    self.idleTime = 0
    self.hintPair = nil
    self:EnqueueSteps(steps)
    if not self.game.isTutorial and steps[1] and steps[1].type ~= "invalid" then
        local deltaScore = max(0, (self.game.score or 0) - prevScore)
        if self.owner and self.owner.OnValidMovePlayed then self.owner:OnValidMovePlayed(deltaScore) end
    end
    self.owner:RefreshSidebar()
    if self.game.state == STATE.LOST then
        self.owner:ClearSession()
    else
        self.owner:SaveSession()
    end
end

function Board:OnMouseDown()
    if Addon:IsOverlayShown() then return end
    if not self.game or self.game.state ~= STATE.PLAYING or self:Busy() then return end
    local r, c, x, y = self:CellAtCursor()
    if not r or not c then return end
    if self.game.isTutorial and not self.game:IsTutorialTargetCell(r, c) then
        self.selected = nil
        return
    end
    if not self.game:CanSwapCell(r, c) then
        self.selected = nil
        return
    end
    local sel = self.selected
    if sel and abs(sel[1] - r) + abs(sel[2] - c) == 1 then
        self:TrySwap(sel[1], sel[2], r, c)
        return
    end
    self.selected = { r, c }
    self.drag = { r = r, c = c, x = x, y = y }
    Addon:PlaySound("U_CHAT_SCROLL_BUTTON")
end

function Board:UpdateDrag()
    local drag = self.drag
    if not drag then return end
    if not IsMouseButtonDown("LeftButton") then
        self.drag = nil
        return
    end
    local _, _, x, y = self:CellAtCursor()
    if not x then return end
    local dx, dy = x - drag.x, y - drag.y
    if max(abs(dx), abs(dy)) < self.cellSize * 0.36 then return end
    local r, c = drag.r, drag.c
    if abs(dx) > abs(dy) then
        c = c + (dx > 0 and 1 or -1)
    else
        r = r + (dy > 0 and 1 or -1)
    end
    self.drag = nil
    if r and c and self.game:InBounds(r, c) then self:TrySwap(drag.r, drag.c, r, c) end
end
