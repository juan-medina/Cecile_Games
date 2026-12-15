-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Picker: Game picker modal and scrollable grid of game cards.

local _, ns = ...

local ceil = math.ceil
local floor = math.floor
local max = math.max
local min = math.min

local L = ns.L
local UI = ns.UI
local COLORS = UI.COLORS
local Registry = ns.Registry
---@type GamesAddon
local Addon = ns.Addon

local MakeText = UI.MakeText
local AddRim = UI.AddRim
local MakeButton = UI.MakeButton

local CARD_RIM_ACTIVE = { 0.16, 0.84, 0.78, 0.95 }
local CARD_RIM_IDLE = { 0.26, 0.30, 0.38, 0.90 }

local function ScrollMetrics(scroll, content)
    local viewH = scroll:GetHeight()
    if not viewH or viewH <= 0 then viewH = 310 end
    local contentH = content:GetHeight() or 1
    local maxScroll = max(0, contentH - viewH)
    return viewH, contentH, maxScroll
end

---@param parent any
function Addon:CreateGamePickerModal(parent)
    local page = self:CreateModalPage(parent, 760, 420)

    local heading = MakeText(page, 20, COLORS.teal)
    heading:SetPoint("TOP", 0, -18)
    heading:SetText(L.PICKER_TITLE)
    self.pickerHeading = heading

    local sub = MakeText(page, 11, 0.72, 0.78, 0.88)
    sub:SetPoint("TOP", heading, "BOTTOM", 0, -4)
    sub:SetText(L.PICKER_SUBTITLE)
    self.pickerSub = sub

    local scroll = CreateFrame("ScrollFrame", nil, page)
    scroll:SetPoint("TOPLEFT", 16, -60)
    scroll:SetPoint("BOTTOMRIGHT", -26, 50)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(718, 1)
    scroll:SetScrollChild(content)

    local track = CreateFrame("Frame", nil, page)
    track:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, 0)
    track:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 0)
    track:SetWidth(8)
    track:EnableMouse(true)
    track:Hide()

    local trackBg = track:CreateTexture(nil, "BACKGROUND")
    trackBg:SetAllPoints()
    trackBg:SetColorTexture(0.06, 0.08, 0.12, 0.90)
    AddRim(track, 0.22, 0.28, 0.36, 0.70, 0)

    local thumb = CreateFrame("Button", nil, track)
    thumb:SetWidth(8)
    thumb:SetHeight(40)
    thumb:SetPoint("TOP", track, "TOP", 0, 0)
    local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
    thumbTex:SetAllPoints()
    thumbTex:SetColorTexture(0.16, 0.84, 0.78, 0.80)
    thumb._tex = thumbTex
    thumb._dragging = false

    local function SetThumbColor(bright)
        if bright then
            thumbTex:SetColorTexture(0.30, 0.96, 0.90, 0.95)
        else
            thumbTex:SetColorTexture(0.16, 0.84, 0.78, 0.80)
        end
    end

    local function OnThumbUpdate()
        if not IsMouseButtonDown("LeftButton") then
            thumb._dragging = false
            thumb:SetScript("OnUpdate", nil)
            SetThumbColor(thumb:IsMouseOver())
            return
        end
        local viewH, _, maxScroll = ScrollMetrics(scroll, content)
        if maxScroll <= 0 then return end
        local thumbH = thumb:GetHeight() or 28
        local travel = max(1, viewH - thumbH)
        local _, curY = GetCursorPosition()
        local deltaY = thumb._dragStartY - (curY / track:GetEffectiveScale())
        self:SetGamePickerScroll(thumb._startScroll + (deltaY / travel) * maxScroll)
    end

    thumb:SetScript("OnEnter", function()
        SetThumbColor(true)
    end)
    thumb:SetScript("OnLeave", function()
        if not thumb._dragging then SetThumbColor(false) end
    end)
    thumb:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local scale = track:GetEffectiveScale()
        local _, cy = GetCursorPosition()
        thumb._dragging = true
        thumb._dragStartY = cy / scale
        thumb._startScroll = scroll:GetVerticalScroll() or 0
        SetThumbColor(true)
        thumb:SetScript("OnUpdate", OnThumbUpdate)
    end)
    thumb:SetScript("OnMouseUp", function()
        thumb._dragging = false
        thumb:SetScript("OnUpdate", nil)
        SetThumbColor(thumb:IsMouseOver())
    end)

    track:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local top = track:GetTop()
        if not top then return end
        local viewH, _, maxScroll = ScrollMetrics(scroll, content)
        if maxScroll <= 0 then return end
        local _, cy = GetCursorPosition()
        local clickY = top - (cy / track:GetEffectiveScale())
        local thumbH = thumb:GetHeight() or 28
        local travel = max(1, viewH - thumbH)
        local ratio = max(0, min(1, (clickY - thumbH * 0.5) / travel))
        self:SetGamePickerScroll(ratio * maxScroll)
    end)

    scroll:SetScript("OnMouseWheel", function(sf, delta)
        local _, _, maxScroll = ScrollMetrics(sf, content)
        local cur = sf:GetVerticalScroll() or 0
        self:SetGamePickerScroll(max(0, min(maxScroll, cur - delta * 42)))
    end)
    scroll:SetScript("OnSizeChanged", function()
        self:UpdateGamePickerScrollBar()
    end)

    local hint = MakeText(page, 10, COLORS.muted)
    hint:SetPoint("BOTTOMLEFT", 20, 18)
    hint:SetText(L.PICKER_TIP)
    self.pickerTip = hint

    local closeBtn = MakeButton(page, 120, 28, L.BTN_CLOSE, function()
        if self.pickerReturnToOffer and self.activeGame then
            local gdb = self:GetGameDB(self.activeGame)
            if gdb and not gdb.seenTutorial and self:HasTutorial(self.activeGame) then
                self:ShowTutorialOffer()
                return
            end
        end
        self:HideOverlays()
    end)
    closeBtn:SetPoint("BOTTOMRIGHT", -20, 12)
    self.pickerCloseBtn = closeBtn

    self.gamePickerScroll = scroll
    self.gamePickerContent = content
    self.gamePickerScrollTrack = track
    self.gamePickerScrollThumb = thumb
    self.gamePickerCards = {}
    self.gamePickerPage = page
end

---@param offset number
function Addon:SetGamePickerScroll(offset)
    if not self.gamePickerScroll or not self.gamePickerContent then return end
    local _, _, maxScroll = ScrollMetrics(self.gamePickerScroll, self.gamePickerContent)
    self.gamePickerScroll:SetVerticalScroll(max(0, min(maxScroll, offset or 0)))
    self:UpdateGamePickerScrollBar()
end

function Addon:UpdateGamePickerScrollBar()
    local scroll = self.gamePickerScroll
    local content = self.gamePickerContent
    local track = self.gamePickerScrollTrack
    local thumb = self.gamePickerScrollThumb
    if not scroll or not content or not track or not thumb then return end

    local viewH, contentH, maxScroll = ScrollMetrics(scroll, content)
    if maxScroll <= 1 then
        track:Hide()
        return
    end

    track:Show()
    local curScroll = max(0, min(maxScroll, scroll:GetVerticalScroll() or 0))
    local thumbH = max(28, floor(viewH * (viewH / contentH)))
    local travel = max(0, viewH - thumbH)
    local thumbY = floor((curScroll / maxScroll) * travel)
    thumb:SetHeight(thumbH)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", track, "TOP", 0, -thumbY)
end

function Addon:RefreshGamePicker()
    if not self.gamePickerContent or not self.gamePickerPage then return end
    for _, card in ipairs(self.gamePickerCards) do
        card:Hide()
    end

    local overlayW = (self.overlayFrame and self.overlayFrame:GetWidth()) or 0
    if overlayW <= 0 then
        local fw = self:FrameSize()
        overlayW = max(676, fw - 4)
    end
    local pageW = max(648, min(760, floor(overlayW - 24)))
    local pageH = 420
    local viewW = pageW - 42

    self.gamePickerPage:SetSize(pageW, pageH)
    self.gamePickerContent:SetWidth(viewW)

    local games = Registry:GetGames()
    local cols = 3
    local gapX = 8
    local gapY = 10
    local cardH = 148
    local cardW = floor((viewW - 4 - gapX * (cols - 1)) / cols)

    for idx, g in ipairs(games) do
        local card = self.gamePickerCards[idx]
        if not card then
            card = CreateFrame("Frame", nil, self.gamePickerContent)
            card.bg = card:CreateTexture(nil, "BACKGROUND")
            card.bg:SetAllPoints()
            card.rim = AddRim(card, 0.24, 0.28, 0.36, 0.90, 0)

            card.icon = card:CreateTexture(nil, "ARTWORK")
            card.icon:SetSize(36, 36)
            card.icon:SetPoint("TOPLEFT", 10, -10)

            card.badge = MakeText(card, 9, 0.22, 0.94, 0.88)
            card.badge:SetPoint("TOPRIGHT", -10, -11)
            card.badge:SetText(L.PICKER_ACTIVE)

            card.title = MakeText(card, 13, 0.96, 0.98, 1.0)
            card.title:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 8, -1)
            card.title:SetPoint("RIGHT", card, "RIGHT", -50, 0)
            card.title:SetJustifyH("LEFT")
            card.title:SetWordWrap(false)

            card.stats = MakeText(card, 9, COLORS.gold)
            card.stats:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -3)
            card.stats:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            card.stats:SetJustifyH("LEFT")
            card.stats:SetWordWrap(false)

            card.desc = MakeText(card, 10, 0.78, 0.82, 0.90)
            card.desc:SetPoint("TOPLEFT", 10, -52)
            card.desc:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            card.desc:SetJustifyH("LEFT")
            card.desc:SetWordWrap(true)
            if card.desc.SetMaxLines then card.desc:SetMaxLines(3) end

            local boundCard = card
            card.playBtn = MakeButton(card, 78, 24, L.BTN_PLAY, function()
                if boundCard._gameId then self:SelectGame(boundCard._gameId) end
            end, "primary", 11)
            card.playBtn:SetPoint("BOTTOMRIGHT", -10, 10)

            card.tutBtn = MakeButton(card, 68, 24, L.BTN_TUTORIAL, function()
                if boundCard._gameId then self:SelectGame(boundCard._gameId, { startTutorial = true }) end
            end, "default", 11)
            card.tutBtn:SetPoint("RIGHT", card.playBtn, "LEFT", -6, 0)

            self.gamePickerCards[idx] = card
        end

        card:SetSize(cardW, cardH)
        card._gameId = g.id

        local col = (idx - 1) % cols
        local row = floor((idx - 1) / cols)
        local x = 2 + col * (cardW + gapX)
        local y = 2 + row * (cardH + gapY)

        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", self.gamePickerContent, "TOPLEFT", x, -y)

        local isActive = self.activeGame and self.activeGame.id == g.id
        local hasSaved = g.HasSavedSession and g:HasSavedSession()
        local hasTut = self:HasTutorial(g)

        card.bg:SetColorTexture(isActive and 0.10 or 0.13, isActive and 0.16 or 0.14, isActive and 0.20 or 0.19, 0.96)
        UI.SetRimColor(card.rim, isActive and CARD_RIM_ACTIVE or CARD_RIM_IDLE)

        card.icon:SetTexture(g.icon or self.DEFAULT_ICON)
        card.title:SetText(g.name)
        card.badge:SetText(L.PICKER_ACTIVE)
        card.badge:SetShown(isActive)
        card.desc:SetText(g.shortDesc or "")
        card.stats:SetText((g.GetPickerStats and g:GetPickerStats()) or "")

        card.playBtn:SetText(hasSaved and L.BTN_RESUME or L.BTN_PLAY)
        card.tutBtn:SetText(L.BTN_TUTORIAL)
        card.tutBtn:SetShown(hasTut)

        card:Show()
    end

    local totalRows = ceil(#games / cols)
    local totalH = (#games > 0) and (4 + totalRows * cardH + (totalRows - 1) * gapY) or 1
    self.gamePickerContent:SetHeight(totalH)
    self:SetGamePickerScroll(0)
end

function Addon:RefreshPickerLocale()
    if not self.gamePickerPage then return end
    if self.pickerHeading then self.pickerHeading:SetText(L.PICKER_TITLE) end
    if self.pickerSub then self.pickerSub:SetText(L.PICKER_SUBTITLE) end
    if self.pickerTip then self.pickerTip:SetText(L.PICKER_TIP) end
    if self.pickerCloseBtn then self.pickerCloseBtn:SetText(L.BTN_CLOSE) end
    if self.gamePickerPage:IsShown() then self:RefreshGamePicker() end
end

function Addon:ShowGamePicker()
    if not self.frame:IsShown() then self.frame:Show() end
    self.pickerReturnToOffer = (self.tutOfferPage and self.tutOfferPage:IsShown()) and true or false
    self:HideOverlays()
    self:RefreshGamePicker()
    self.overlayFrame:Show()
    self.gamePickerPage:Show()
    if self.gamesBtn then self.gamesBtn:SetStyle("active") end
end
