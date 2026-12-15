-- Games: Reusable sidebar widgets (section header, segmented option row, stat pairs, top-N list, bottom action button).

local _, ns = ...

local UI = ns.UI
local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

local Sidebar = {}
ns.Sidebar = Sidebar

function Sidebar.Header(parent, text, y, color)
    local fs = MakeText(parent, 11, color or UI.COLORS.headerTeal)
    fs:SetPoint("TOP", 0, y)
    fs:SetText(text)
    return fs
end

-- items: array of { key = ..., label = ... }
-- opts: { btnW, btnH=22, gap=6, totalW=216, fontSize=11, onSelect=fn(key) }
function Sidebar.OptionRow(parent, items, y, opts)
    opts = opts or {}
    local btnH = opts.btnH or 22
    local gap = opts.gap or 6
    local fontSize = opts.fontSize or 11
    local onSelect = opts.onSelect
    local row = { buttons = {} }

    local function build(list)
        for _, btn in pairs(row.buttons) do
            btn:Hide()
        end
        wipe(row.buttons)
        local count = math.max(1, #list)
        local btnW = opts.btnW or math.floor(((opts.totalW or 216) - (count - 1) * gap) / count)
        local totalW = btnW * count + gap * (count - 1)
        local startX = -totalW / 2 + btnW / 2
        for idx, item in ipairs(list) do
            local key = item.key
            local b = MakeButton(parent, btnW, btnH, item.label, function()
                if onSelect then onSelect(key) end
            end, "default", fontSize)
            b:SetPoint("TOP", parent, "TOP", startX + (idx - 1) * (btnW + gap), y)
            row.buttons[key] = b
        end
    end

    function row:SetActive(activeKey)
        for k, btn in pairs(self.buttons) do
            btn:SetStyle(k == activeKey and "active" or "default")
        end
    end

    function row:Rebuild(newItems)
        build(newItems)
    end

    build(items)
    return row
end

-- opts: { point="TOPLEFT", x=14, y=-100, valOffsetY=-13, labelSize=10, valueSize=17, labelColor, valueColor }
function Sidebar.StatPair(parent, labelText, opts)
    opts = opts or {}
    local point = opts.point or "TOPLEFT"
    local x = opts.x or 14
    local y = opts.y or 0
    local dy = opts.valOffsetY or -13

    local lbl = MakeText(parent, opts.labelSize or 10, opts.labelColor or UI.COLORS.muted)
    lbl:SetPoint(point, x, y)
    lbl:SetText(labelText or "")

    local val = MakeText(parent, opts.valueSize or 17, opts.valueColor or UI.COLORS.white)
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
function Sidebar.TopList(parent, opts)
    opts = opts or {}
    local sidePad = opts.sidePad or 14
    local maxRows = opts.maxRows or 5
    local rowH = opts.rowHeight or 18
    local rowPitch = opts.rowPitch or 19
    local headerH = opts.headerHeight or 28
    local emptyText = opts.emptyText or "No finished runs yet"

    local box = UI.MakePanel(parent)
    box:SetPoint("TOPLEFT", sidePad, opts.top or -216)
    box:SetPoint("TOPRIGHT", -sidePad, opts.top or -216)
    if opts.height then
        box:SetHeight(opts.height)
    else
        box:SetPoint("BOTTOM", parent, "BOTTOM", 0, opts.bottom or 48)
    end

    local title = MakeText(box, 11, UI.COLORS.labelTeal)
    title:SetPoint("TOPLEFT", 10, -8)

    local rightHeader = MakeText(box, 10, UI.COLORS.gold)
    rightHeader:SetPoint("TOPRIGHT", -10, -8)

    local rows = {}
    for i = 1, maxRows do
        local row = CreateFrame("Frame", nil, box)
        row:SetHeight(rowH)
        row:SetPoint("TOPLEFT", 10, -headerH + 2 - (i - 1) * rowPitch)
        row:SetPoint("TOPRIGHT", -10, -headerH + 2 - (i - 1) * rowPitch)
        row.left = MakeText(row, 11, UI.COLORS.text)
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

    function widget:Refresh(entries, formatFn)
        local boxH = box:GetHeight() or 120
        local visible = math.max(1, math.min(maxRows, math.floor((boxH - headerH) / rowPitch)))
        for i = 1, maxRows do
            local row = rows[i]
            if i > visible then
                row:Hide()
            else
                local entry = entries and entries[i]
                if entry then
                    local lText, rText = formatFn(i, entry)
                    row.left:SetText(lText or "")
                    UI.SetTextColor(row.left, i == 1 and UI.COLORS.gold or UI.COLORS.text)
                    row.right:SetText(rText or "")
                    row:Show()
                elseif i == 1 and (not entries or #entries == 0) then
                    row.left:SetText(emptyText)
                    UI.SetTextColor(row.left, UI.COLORS.dim)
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

function Sidebar.BottomButton(parent, label, onClick, opts)
    opts = opts or {}
    local pad = opts.pad or 14
    local bottom = opts.bottom or 12
    local btn = MakeButton(parent, 140, opts.height or 26, label, onClick, opts.variant or "primary", opts.fontSize)
    btn:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", pad, bottom)
    btn:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -pad, bottom)
    return btn
end
