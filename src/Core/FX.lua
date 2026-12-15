-- Games: Shared pooled floating-text popup helper working in parent-relative pixels.

local _, ns = ...

local UI = ns.UI
local Util = ns.Util

local FX = {}
ns.FX = FX

function FX.CreateTextPool(parent, defaultSize)
    return ns.CreatePool(
        function()
            return UI.MakeText(parent, defaultSize or 16, 1, 1, 1)
        end,
        function(fs)
            fs:Hide()
            fs:SetAlpha(1)
            fs:SetText("")
        end
    )
end

-- Spawns a pooled floating popup anchored at (x, y) relative to anchorPoint (default "CENTER").
function FX.Popup(anim, textPool, parent, x, y, text, size, color, opts)
    opts = opts or {}
    local fs = textPool.Acquire()
    local c = color or UI.COLORS.white
    local anchorPoint = opts.point or "CENTER"
    local rise = opts.rise or 28
    local dur = opts.dur or 0.90
    local fadeStart = opts.fadeStart or 0.60
    local ease = opts.ease

    fs:SetFont(UI.FONT_FILE, size or 16, "OUTLINE")
    fs:SetText(text)
    fs:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1)
    fs:SetAlpha(1)
    fs:ClearAllPoints()
    fs:SetPoint("CENTER", parent, anchorPoint, x, y)
    fs:Show()

    local t = 0
    local function finish()
        textPool.Release(fs)
    end
    anim:Add({
        update = function(dt)
            t = t + dt
            if t >= dur then
                finish()
                return true
            end
            local p = t / dur
            local e = ease and ease(p) or p
            fs:SetPoint("CENTER", parent, anchorPoint, x, y + rise * e)
            fs:SetAlpha(Util.Ease.fadeTail(p, fadeStart))
            return false
        end,
        finish = finish,
    })
end
