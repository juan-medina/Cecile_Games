-- Games: Game picker modal and scrollable grid of game cards.

local _, ns = ...

local UI = ns.UI
local Registry = ns.Registry
local Addon = ns.Addon

local MakeText = UI.MakeText
local AddRim = UI.AddRim
local MakeButton = UI.MakeButton

local function ScrollMetrics(scroll, content)
    local viewH = scroll:GetHeight()
    if not viewH or viewH <= 0 then viewH = 310 end
    local contentH = content:GetHeight() or 1
    local maxScroll = math.max(0, contentH - viewH)
    return viewH, contentH, maxScroll
end

function Addon:CreateGamePickerModal(parent)
    local page = self:CreateModalPage(parent, 760, 420)

    local heading = MakeText(page, 20, UI.COLORS.teal)
    heading:SetPoint("TOP", 0, -18)
    heading:SetText("Choose a Game")

    local sub = MakeText(page, 11, 0.72, 0.78, 0.88)
    sub:SetPoint("TOP", heading, "BOTTOM", 0, -4)
    sub:SetText("Select a mini-game to play or replay its interactive tutorial.")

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

    thumb:SetScript("OnEnter", function() SetThumbColor(true) end)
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
        thumb:SetScript("OnUpdate", function()
            if not IsMouseButtonDown("LeftButton") then
                thumb._dragging = false
                thumb:SetScript("OnUpdate", nil)
                SetThumbColor(thumb:IsMouseOver())
                return
            end
            local viewH, _, maxScroll = ScrollMetrics(scroll, content)
            if maxScroll <= 0 then return end
            local thumbH = thumb:GetHeight() or 28
            local travel = math.max(1, viewH - thumbH)
            local _, curY = GetCursorPosition()
            local deltaY = thumb._dragStartY - (curY / track:GetEffectiveScale())
            self:SetGamePickerScroll(thumb._startScroll + (deltaY / travel) * maxScroll)
        end)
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
        local travel = math.max(1, viewH - thumbH)
        local ratio = math.max(0, math.min(1, (clickY - thumbH * 0.5) / travel))
        self:SetGamePickerScroll(ratio * maxScroll)
    end)

    scroll:SetScript("OnMouseWheel", function(sf, delta)
        local _, _, maxScroll = ScrollMetrics(sf, content)
        local cur = sf:GetVerticalScroll() or 0
        self:SetGamePickerScroll(math.max(0, math.min(maxScroll, cur - delta * 42)))
    end)
    scroll:SetScript("OnSizeChanged", function()
        self:UpdateGamePickerScrollBar()
    end)

    local hint = MakeText(page, 10, UI.COLORS.muted)
    hint:SetPoint("BOTTOMLEFT", 20, 18)
    hint:SetText("Tip: /games <name> opens a game directly.")

    local closeBtn = MakeButton(page, 120, 28, "Close", function()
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

    self.gamePickerScroll = scroll
    self.gamePickerContent = content
    self.gamePickerScrollTrack = track
    self.gamePickerScrollThumb = thumb
    self.gamePickerCards = {}
    self.gamePickerPage = page
end

function Addon:SetGamePickerScroll(offset)
    if not self.gamePickerScroll or not self.gamePickerContent then return end
    local _, _, maxScroll = ScrollMetrics(self.gamePickerScroll, self.gamePickerContent)
    self.gamePickerScroll:SetVerticalScroll(math.max(0, math.min(maxScroll, offset or 0)))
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
    local curScroll = math.max(0, math.min(maxScroll, scroll:GetVerticalScroll() or 0))
    local thumbH = math.max(28, math.floor(viewH * (viewH / contentH)))
    local travel = math.max(0, viewH - thumbH)
    local thumbY = math.floor((curScroll / maxScroll) * travel)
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
        overlayW = math.max(676, fw - 4)
    end
    local pageW = math.max(648, math.min(760, math.floor(overlayW - 24)))
    local pageH = 420
    local viewW = pageW - 42

    self.gamePickerPage:SetSize(pageW, pageH)
    self.gamePickerContent:SetWidth(viewW)

    local games = Registry:GetGames()
    local cols = 3
    local gapX = 8
    local gapY = 10
    local cardH = 148
    local cardW = math.floor((viewW - 4 - gapX * (cols - 1)) / cols)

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
            card.badge:SetText("ACTIVE")

            card.title = MakeText(card, 13, 0.96, 0.98, 1.0)
            card.title:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 8, -1)
            card.title:SetPoint("RIGHT", card, "RIGHT", -50, 0)
            card.title:SetJustifyH("LEFT")
            card.title:SetWordWrap(false)

            card.stats = MakeText(card, 9, UI.COLORS.gold)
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

            card.playBtn = MakeButton(card, 78, 24, "Play", nil, "primary", 11)
            card.playBtn:SetPoint("BOTTOMRIGHT", -10, 10)

            card.tutBtn = MakeButton(card, 68, 24, "Tutorial", nil, "default", 11)
            card.tutBtn:SetPoint("RIGHT", card.playBtn, "LEFT", -6, 0)

            self.gamePickerCards[idx] = card
        end

        card:SetSize(cardW, cardH)

        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local x = 2 + col * (cardW + gapX)
        local y = 2 + row * (cardH + gapY)

        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", self.gamePickerContent, "TOPLEFT", x, -y)

        local isActive = self.activeGame and self.activeGame.id == g.id
        local hasSaved = g.HasSavedSession and g:HasSavedSession()
        local hasTut = self:HasTutorial(g)

        card.bg:SetColorTexture(isActive and 0.10 or 0.13, isActive and 0.16 or 0.14, isActive and 0.20 or 0.19, 0.96)
        UI.SetRimColor(card.rim, isActive and { 0.16, 0.84, 0.78, 0.95 } or { 0.26, 0.30, 0.38, 0.90 })

        card.icon:SetTexture(g.icon or self.DEFAULT_ICON)
        card.title:SetText(g.name)
        card.badge:SetShown(isActive)
        card.desc:SetText(g.shortDesc or "")
        card.stats:SetText((g.GetPickerStats and g:GetPickerStats()) or "")

        card.playBtn:SetText(hasSaved and "Resume" or "Play")
        card.playBtn:SetScript("OnClick", function()
            self:SelectGame(g.id)
        end)

        card.tutBtn:SetShown(hasTut)
        if hasTut then
            card.tutBtn:SetScript("OnClick", function()
                self:SelectGame(g.id, { startTutorial = true })
            end)
        end

        card:Show()
    end

    local totalRows = math.ceil(#games / cols)
    local totalH = (#games > 0) and (4 + totalRows * cardH + (totalRows - 1) * gapY) or 1
    self.gamePickerContent:SetHeight(totalH)
    self:SetGamePickerScroll(0)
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
