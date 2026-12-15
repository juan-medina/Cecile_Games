-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Sidebar: Reusable sidebar widgets (section header, segmented option row, stat pairs, top-N list, bottom action button).

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min
local remove = table.remove

local L = ns.L
local UI = ns.UI
local COLORS = UI.COLORS
local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

---@class GamesSidebar
local Sidebar = {}
ns.Sidebar = Sidebar

---@class GamesSidebarOptionItem
---@field key any
---@field label string

---@class GamesSidebarOptionRow
---@field buttons table<any, any>
---@field SetActive fun(self: GamesSidebarOptionRow, activeKey: any)
---@field Rebuild fun(self: GamesSidebarOptionRow, newItems: GamesSidebarOptionItem[])

---@class GamesSidebarStatPair
---@field label any
---@field value any
---@field SetLabel fun(self: GamesSidebarStatPair, txt?: string)
---@field SetValue fun(self: GamesSidebarStatPair, txt?: any)

---@class GamesSidebarTopList
---@field frame any
---@field title any
---@field rightHeader any
---@field rows any[]
---@field SetTitle fun(self: GamesSidebarTopList, txt?: string)
---@field SetRightHeader fun(self: GamesSidebarTopList, txt?: string)
---@field SetEmptyText fun(self: GamesSidebarTopList, txt?: string)
---@field Refresh fun(self: GamesSidebarTopList, entries: any[]|nil, formatFn: fun(rank: integer, entry: any): string, string)

---@param parent any
---@param text string
---@param y number
---@param color? number[]
---@return any
function Sidebar.Header(parent, text, y, color)
    local fs = MakeText(parent, 11, color or COLORS.headerTeal)
    fs:SetPoint("TOP", 0, y)
    fs:SetText(text)
    return fs
end

-- items: array of { key = ..., label = ... }
-- opts: { btnW, btnH=22, gap=6, totalW=216, fontSize=11, onSelect=fn(key) }
---@param parent any
---@param items GamesSidebarOptionItem[]
---@param y number
---@param opts? table
---@return GamesSidebarOptionRow
function Sidebar.OptionRow(parent, items, y, opts)
    opts = opts or {}
    local btnH = opts.btnH or 22
    local gap = opts.gap or 6
    local fontSize = opts.fontSize or 11
    local onSelect = opts.onSelect
    local row = { buttons = {} }
    local btnPool = {}

    local function OnButtonClick(btn)
        if onSelect and btn._optionKey ~= nil then onSelect(btn._optionKey) end
    end

    local function Build(list)
        for key, btn in pairs(row.buttons) do
            btn:Hide()
            btnPool[#btnPool + 1] = btn
            row.buttons[key] = nil
        end
        local count = max(1, #list)
        local btnW = opts.btnW or floor(((opts.totalW or 216) - (count - 1) * gap) / count)
        local totalW = btnW * count + gap * (count - 1)
        local startX = -totalW / 2 + btnW / 2
        for idx, item in ipairs(list) do
            local key = item.key
            local b = remove(btnPool)
            if not b then
                b = MakeButton(parent, btnW, btnH, item.label, OnButtonClick, "default", fontSize)
            else
                b:SetSize(btnW, btnH)
                b:SetText(item.label)
                b:SetStyle("default")
                b:SetFontSize(fontSize)
            end
            b._optionKey = key
            b:ClearAllPoints()
            b:SetPoint("TOP", parent, "TOP", startX + (idx - 1) * (btnW + gap), y)
            b:Show()
            row.buttons[key] = b
        end
    end

    function row:SetActive(activeKey)
        for k, btn in pairs(self.buttons) do
            btn:SetStyle(k == activeKey and "active" or "default")
        end
    end

    function row:Rebuild(newItems)
        Build(newItems)
    end

    Build(items)
    return row
end

-- opts: { point="TOPLEFT", x=14, y=-100, valOffsetY=-13, labelSize=10, valueSize=17, labelColor, valueColor }
---@param parent any
---@param labelText? string
---@param opts? table
---@return GamesSidebarStatPair
function Sidebar.StatPair(parent, labelText, opts)
    opts = opts or {}
    local point = opts.point or "TOPLEFT"
    local x = opts.x or 14
    local y = opts.y or 0
    local dy = opts.valOffsetY or -13

    local lbl = MakeText(parent, opts.labelSize or 10, opts.labelColor or COLORS.muted)
    lbl:SetPoint(point, x, y)
    lbl:SetText(labelText or "")

    local val = MakeText(parent, opts.valueSize or 17, opts.valueColor or COLORS.white)
    val:SetPoint(point, x, y + dy)

    return {
        label = lbl,
        value = val,
        SetLabel = function(_, txt)
            lbl:SetText(txt or "")
        end,
        SetValue = function(_, txt)
            val:SetText(tostring(txt or ""))
        end,
    }
end

-- opts: { top=-216, bottom=48, sidePad=14, maxRows=5, rowHeight=18, rowPitch=19, headerHeight=28, emptyText="No finished runs yet" }
---@param parent any
---@param opts? table
---@return GamesSidebarTopList
function Sidebar.TopList(parent, opts)
    opts = opts or {}
    local sidePad = opts.sidePad or 14
    local maxRows = opts.maxRows or 5
    local rowH = opts.rowHeight or 18
    local rowPitch = opts.rowPitch or 19
    local headerH = opts.headerHeight or 28
    local emptyText = opts.emptyText or L.TOP_LIST_EMPTY

    local box = UI.MakePanel(parent)
    box:SetPoint("TOPLEFT", sidePad, opts.top or -216)
    box:SetPoint("TOPRIGHT", -sidePad, opts.top or -216)
    if opts.height then
        box:SetHeight(opts.height)
    else
        box:SetPoint("BOTTOM", parent, "BOTTOM", 0, opts.bottom or 48)
    end

    local title = MakeText(box, 11, COLORS.labelTeal)
    title:SetPoint("TOPLEFT", 10, -8)

    local rightHeader = MakeText(box, 10, COLORS.gold)
    rightHeader:SetPoint("TOPRIGHT", -10, -8)

    local rows = {}
    for i = 1, maxRows do
        local row = CreateFrame("Frame", nil, box)
        row:SetHeight(rowH)
        row:SetPoint("TOPLEFT", 10, -headerH + 2 - (i - 1) * rowPitch)
        row:SetPoint("TOPRIGHT", -10, -headerH + 2 - (i - 1) * rowPitch)
        row.left = MakeText(row, 11, COLORS.text)
        row.left:SetPoint("LEFT", 0, 0)
        row.right = MakeText(row, 10, 0.68, 0.72, 0.80)
        row.right:SetPoint("RIGHT", 0, 0)
        rows[i] = row
    end

    local widget = {
        frame = box,
        title = title,
        rightHeader = rightHeader,
        rows = rows,
    }

    function widget:SetTitle(txt)
        title:SetText(txt or "")
    end

    function widget:SetRightHeader(txt)
        rightHeader:SetText(txt or "")
    end

    function widget:SetEmptyText(txt)
        emptyText = txt or L.TOP_LIST_EMPTY
    end

    function widget:Refresh(entries, formatFn)
        local boxH = box:GetHeight() or 120
        local visible = max(1, min(maxRows, floor((boxH - headerH) / rowPitch)))
        for i = 1, maxRows do
            local row = rows[i]
            if i > visible then
                row:Hide()
            else
                local entry = entries and entries[i]
                if entry then
                    local lText, rText = formatFn(i, entry)
                    row.left:SetText(lText or "")
                    UI.SetTextColor(row.left, i == 1 and COLORS.gold or COLORS.text)
                    row.right:SetText(rText or "")
                    row:Show()
                elseif i == 1 and (not entries or #entries == 0) then
                    row.left:SetText(emptyText)
                    UI.SetTextColor(row.left, COLORS.dim)
                    row.right:SetText("")
                    row:Show()
                else
                    row:Hide()
                end
            end
        end
    end

    return widget
end

---@param parent any
---@param label string
---@param onClick? fun()
---@param opts? table
---@return any
function Sidebar.BottomButton(parent, label, onClick, opts)
    opts = opts or {}
    local pad = opts.pad or 14
    local bottom = opts.bottom or 12
    local width = opts.width or 140
    local btn = MakeButton(parent, width, opts.height or 26, label, onClick, opts.variant or "primary", opts.fontSize)
    if opts.align == "LEFT" then
        btn:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", pad, bottom)
    elseif opts.align == "RIGHT" then
        btn:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -pad, bottom)
    else
        btn:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", pad, bottom)
        btn:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -pad, bottom)
    end
    return btn
end
