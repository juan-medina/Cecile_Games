-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- UI: Shared UI helpers (palette, typography, configurable rims, panels, styled buttons, tooltips, item icons).

local _, ns = ...

local RIM_SIDES = { "TOP", "BOTTOM", "LEFT", "RIGHT" }

---@class GamesButtonStyle
---@field bg number[]
---@field bgHover number[]
---@field border number[]
---@field borderHover number[]
---@field text number[]

---@class GamesUI
local UI = {}
ns.UI = UI

UI.FONT_FILE = "Fonts\\FRIZQT__.TTF"
UI.QUESTION_MARK_ICON = 134400

---@type table<string, number[]>
UI.COLORS = {
    teal = { 0.18, 0.90, 0.85, 1.00 },
    tealBright = { 0.30, 0.96, 0.92, 1.00 },
    tealAccent = { 0.16, 0.84, 0.78, 0.95 },
    tealDim = { 0.14, 0.78, 0.72, 0.55 },
    headerTeal = { 0.22, 0.92, 0.88, 1.00 },
    labelTeal = { 0.18, 0.88, 0.84, 1.00 },
    gold = { 0.94, 0.76, 0.28, 1.00 },
    goldBright = { 0.98, 0.84, 0.25, 1.00 },
    green = { 0.30, 0.96, 0.65, 1.00 },
    red = { 1.00, 0.42, 0.36, 1.00 },
    orange = { 1.00, 0.55, 0.25, 1.00 },
    blue = { 0.36, 0.78, 1.00, 1.00 },
    white = { 1.00, 1.00, 1.00, 1.00 },
    text = { 0.92, 0.94, 0.98, 1.00 },
    muted = { 0.65, 0.72, 0.82, 1.00 },
    dim = { 0.62, 0.66, 0.74, 1.00 },
    panelBg = { 0.10, 0.11, 0.16, 0.92 },
    panelRim = { 0.24, 0.28, 0.36, 0.85 },
    modalBg = { 0.10, 0.12, 0.17, 0.98 },
    modalRim = { 0.16, 0.84, 0.78, 0.95 },
}

---@type table<string, GamesButtonStyle>
UI.BTN_STYLES = {
    default = {
        bg = { 0.14, 0.16, 0.21, 0.96 },
        bgHover = { 0.20, 0.23, 0.30, 0.98 },
        border = { 0.30, 0.34, 0.42, 0.95 },
        borderHover = { 0.14, 0.82, 0.76, 1.00 },
        text = { 0.92, 0.94, 0.98 },
    },
    primary = {
        bg = { 0.09, 0.36, 0.36, 0.96 },
        bgHover = { 0.12, 0.48, 0.48, 0.98 },
        border = { 0.16, 0.86, 0.80, 0.95 },
        borderHover = { 0.45, 0.98, 0.95, 1.00 },
        text = { 0.95, 1.00, 1.00 },
    },
    active = {
        bg = { 0.10, 0.30, 0.34, 0.98 },
        bgHover = { 0.13, 0.38, 0.42, 0.98 },
        border = { 0.16, 0.86, 0.80, 1.00 },
        borderHover = { 0.45, 0.98, 0.95, 1.00 },
        text = { 0.30, 0.96, 0.92 },
    },
    toggle_on = {
        bg = { 0.08, 0.34, 0.28, 0.96 },
        bgHover = { 0.10, 0.44, 0.36, 0.98 },
        border = { 0.16, 0.85, 0.65, 0.95 },
        borderHover = { 0.35, 0.98, 0.78, 1.00 },
        text = { 0.45, 1.00, 0.80 },
    },
    toggle_off = {
        bg = { 0.14, 0.15, 0.20, 0.96 },
        bgHover = { 0.19, 0.21, 0.27, 0.98 },
        border = { 0.30, 0.33, 0.40, 0.95 },
        borderHover = { 0.50, 0.54, 0.64, 1.00 },
        text = { 0.72, 0.74, 0.80 },
    },
    danger = {
        bg = { 0.28, 0.10, 0.12, 0.96 },
        bgHover = { 0.40, 0.14, 0.16, 0.98 },
        border = { 0.75, 0.28, 0.30, 0.95 },
        borderHover = { 0.98, 0.42, 0.44, 1.00 },
        text = { 1.00, 0.85, 0.85 },
    },
}

local COLORS = UI.COLORS
local BTN_STYLES = UI.BTN_STYLES

local function ApplyButtonVisual(btn, hovered)
    local st = BTN_STYLES[btn._variant or "default"] or BTN_STYLES.default
    local bg = hovered and st.bgHover or st.bg
    local br = hovered and st.borderHover or st.border
    btn._bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4])
    UI.SetRimColor(btn._borders, br)
    btn._fs:SetTextColor(st.text[1], st.text[2], st.text[3])
end

---@param fs any
---@param color number[]
function UI.SetTextColor(fs, color)
    fs:SetTextColor(color[1] or 1, color[2] or 1, color[3] or 1, color[4])
end

---@param parent any
---@param size number
---@param rOrColor number|number[]
---@param g? number|string
---@param b? number
---@param flags? string
---@return any
function UI.MakeText(parent, size, rOrColor, g, b, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local r, colG, colB, f
    if type(rOrColor) == "table" then
        r, colG, colB = rOrColor[1] or 1, rOrColor[2] or 1, rOrColor[3] or 1
        f = type(g) == "string" and g or flags
    else
        r, colG, colB, f = rOrColor or 1, type(g) == "number" and g or 1, b or 1, flags
    end
    fs:SetFont(UI.FONT_FILE, size, f or "OUTLINE")
    fs:SetTextColor(r, colG, colB)
    return fs
end

-- insetOrOpts may be a numeric inset (negative = outset) or a table:
-- { inset = 0, thickness = 1, layer = "OVERLAY", sublevel = 4 }
---@param frame any
---@param r number
---@param g number
---@param b number
---@param a number
---@param insetOrOpts? number|table
---@return any[]
function UI.AddRim(frame, r, g, b, a, insetOrOpts)
    local inset, thick, layer, sublevel = 0, 1, "OVERLAY", 4
    if type(insetOrOpts) == "table" then
        inset = insetOrOpts.inset or 0
        thick = insetOrOpts.thickness or 1
        layer = insetOrOpts.layer or "OVERLAY"
        sublevel = insetOrOpts.sublevel ~= nil and insetOrOpts.sublevel or 4
    elseif type(insetOrOpts) == "number" then
        inset = insetOrOpts
    end

    local borders = {}
    for _, side in ipairs(RIM_SIDES) do
        local t = frame:CreateTexture(nil, layer, nil, sublevel)
        t:SetColorTexture(r, g, b, a)
        if side == "TOP" or side == "BOTTOM" then
            t:SetPoint(side .. "LEFT", frame, side .. "LEFT", inset, side == "TOP" and -inset or inset)
            t:SetPoint(side .. "RIGHT", frame, side .. "RIGHT", -inset, side == "TOP" and -inset or inset)
            t:SetHeight(thick)
        else
            t:SetPoint("TOP" .. side, frame, "TOP" .. side, side == "LEFT" and inset or -inset, -inset)
            t:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, side == "LEFT" and inset or -inset, inset)
            t:SetWidth(thick)
        end
        borders[#borders + 1] = t
    end
    return borders
end

---@param edges any[]|nil
---@param rOrColor number|number[]
---@param g? number
---@param b? number
---@param a? number
function UI.SetRimColor(edges, rOrColor, g, b, a)
    if not edges then return end
    local r, colG, colB, colA
    if type(rOrColor) == "table" then
        r = rOrColor[1] or 1
        colG = rOrColor[2] or 1
        colB = rOrColor[3] or 1
        colA = g ~= nil and g or (rOrColor[4] ~= nil and rOrColor[4] or 1)
    else
        r, colG, colB, colA = rOrColor, g, b, a ~= nil and a or 1
    end
    for _, edge in ipairs(edges) do
        if colA <= 0 then
            edge:Hide()
        else
            edge:SetColorTexture(r, colG, colB, colA)
            edge:Show()
        end
    end
end

---@param parent any
---@param bgColor? number[]
---@param rimColor? number[]
---@param rimOpts? number|table
---@return any
function UI.MakePanel(parent, bgColor, rimColor, rimOpts)
    local bg = bgColor or COLORS.panelBg
    local rim = rimColor or COLORS.panelRim
    local f = CreateFrame("Frame", nil, parent)
    local tex = f:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints()
    tex:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 0.92)
    f._bg = tex
    f._rim = UI.AddRim(f, rim[1], rim[2], rim[3], rim[4] or 0.85, rimOpts)
    return f
end

---@param parent any
---@param w number
---@param h number
---@param label? string
---@param onClick? fun(self: any, mouseButton?: string)
---@param variant? string
---@param fontSize? number
---@return any
function UI.MakeButton(parent, w, h, label, onClick, variant, fontSize)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b._variant = variant or "default"
    b._hovered = false
    b._fontSize = fontSize or 12

    b._bg = b:CreateTexture(nil, "BACKGROUND")
    b._bg:SetAllPoints()
    b._borders = UI.AddRim(b, 0.30, 0.34, 0.42, 0.95, 0)

    b._fs = b:CreateFontString(nil, "OVERLAY")
    b._fs:SetFont(UI.FONT_FILE, b._fontSize, "OUTLINE")
    b._fs:SetPoint("CENTER", 0, 0)
    b._fs:SetText(label or "")

    function b:SetText(txt)
        self._fs:SetText(txt or "")
    end

    function b:GetText()
        return self._fs:GetText()
    end

    function b:SetFontSize(sz)
        self._fontSize = sz or 12
        self._fs:SetFont(UI.FONT_FILE, self._fontSize, "OUTLINE")
    end

    function b:SetStyle(newVariant)
        self._variant = newVariant or "default"
        ApplyButtonVisual(self, self._hovered)
    end

    b:SetScript("OnEnter", function(self)
        self._hovered = true
        ApplyButtonVisual(self, true)
    end)
    b:SetScript("OnLeave", function(self)
        self._hovered = false
        self._fs:SetPoint("CENTER", 0, 0)
        ApplyButtonVisual(self, false)
    end)
    b:SetScript("OnMouseDown", function(self)
        self._fs:SetPoint("CENTER", 0, -1)
    end)
    b:SetScript("OnMouseUp", function(self)
        self._fs:SetPoint("CENTER", 0, 0)
    end)
    if onClick then b:SetScript("OnClick", onClick) end

    ApplyButtonVisual(b, false)
    return b
end

---@param owner any
---@param anchor? string
---@param title? string
---@param lines? (string|any[])[]
---@param titleColor? number[]
function UI.ShowTooltip(owner, anchor, title, lines, titleColor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    if title then
        local tc = titleColor or COLORS.tealBright
        GameTooltip:AddLine(title, tc[1], tc[2], tc[3])
    end
    if lines then
        for _, line in ipairs(lines) do
            if type(line) == "table" then
                GameTooltip:AddLine(line[1], line[2] or 0.85, line[3] or 0.88, line[4] or 0.95, line[5])
            else
                GameTooltip:AddLine(line, 0.85, 0.88, 0.95)
            end
        end
    end
    GameTooltip:Show()
end

function UI.HideTooltip()
    GameTooltip:Hide()
end

---@param itemID? integer
---@param fallback any
---@return any
function UI.GetItemIconSafe(itemID, fallback)
    if itemID then
        local tex = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
        if not tex and GetItemIcon then tex = GetItemIcon(itemID) end
        if tex and tex ~= UI.QUESTION_MARK_ICON then return tex end
    end
    return fallback
end
