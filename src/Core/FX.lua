-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- FX: Shared pooled floating-text popup helper working in parent-relative pixels.

local _, ns = ...

local UI = ns.UI
local COLORS = UI.COLORS
local FONT_FILE = UI.FONT_FILE
local FadeTail = ns.Util.Ease.FadeTail

local EMPTY_OPTS = {}

---@class GamesFX
local FX = {}
ns.FX = FX

---@class GamesPopupOpts
---@field point? string
---@field rise? number
---@field dur? number
---@field fadeStart? number
---@field ease? fun(p: number): number

---@param parent any
---@param defaultSize? number
---@return GamesPool
function FX.CreateTextPool(parent, defaultSize)
    return ns.CreatePool(function()
        return UI.MakeText(parent, defaultSize or 16, 1, 1, 1)
    end, function(fs)
        fs:Hide()
        fs:SetAlpha(1)
        fs:SetText("")
    end)
end

-- Spawns a pooled floating popup anchored at (x, y) relative to anchorPoint (default "CENTER").
---@param anim GamesAnimator
---@param textPool GamesPool
---@param parent any
---@param x number
---@param y number
---@param text string
---@param size? number
---@param color? number[]
---@param opts? GamesPopupOpts
function FX.Popup(anim, textPool, parent, x, y, text, size, color, opts)
    local cfg = opts or EMPTY_OPTS
    local fs = textPool.Acquire()
    local c = color or COLORS.white
    local anchorPoint = cfg.point or "CENTER"
    local rise = cfg.rise or 28
    local dur = cfg.dur or 0.90
    local fadeStart = cfg.fadeStart or 0.60
    local ease = cfg.ease

    fs:SetFont(FONT_FILE, size or 16, "OUTLINE")
    fs:SetText(text)
    fs:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1)
    fs:SetAlpha(1)
    fs:ClearAllPoints()
    fs:SetPoint("CENTER", parent, anchorPoint, x, y)
    fs:Show()

    local t = 0
    local function Finish()
        textPool.Release(fs)
    end
    anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                Finish()
                return true
            end
            local p = t / dur
            local e = ease and ease(p) or p
            fs:SetPoint("CENTER", parent, anchorPoint, x, y + rise * e)
            fs:SetAlpha(FadeTail(p, fadeStart))
            return false
        end,
        finish = Finish,
    })
end
