-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Modals: Modal overlays (tutorial offer, tutorial complete, settings, result summary).

local _, ns = ...

local L = ns.L
local Locale = ns.Locale
local UI = ns.UI
local COLORS = UI.COLORS
---@type GamesAddon
local Addon = ns.Addon

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

---@class GamesResultOpts
---@field title? string
---@field titleColor? number[]
---@field detail? string
---@field icon? any
---@field showXP? boolean
---@field playAgainLabel? string

---@param parent any
---@param w number
---@param h number
---@return any
function Addon:CreateModalPage(parent, w, h)
    local page = UI.MakePanel(parent, COLORS.modalBg, COLORS.modalRim)
    page:SetSize(w, h)
    page:SetPoint("CENTER")
    return page
end

---@param parent any
function Addon:CreateOverlays(parent)
    local base = CreateFrame("Frame", nil, parent)
    base:SetPoint("TOPLEFT", parent, "TOPLEFT", 2, -(self.HEADER_H + 2))
    base:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, self.XP_BAR_H + 2)
    base:SetFrameLevel(parent:GetFrameLevel() + 30)
    base:EnableMouse(true)
    base:Hide()

    local shade = base:CreateTexture(nil, "BACKGROUND")
    shade:SetAllPoints()
    shade:SetColorTexture(0.05, 0.06, 0.09, 0.94)
    self.overlayFrame = base

    self:CreateGamePickerModal(base)
    self:CreateTutorialOfferModal(base)
    self:CreateTutorialCompleteModal(base)
    self:CreateSettingsModal(base)
    self:CreateResultModal(base)
end

function Addon:HideOverlays()
    self.overlayFrame:Hide()
    if self.gamePickerPage then self.gamePickerPage:Hide() end
    if self.tutOfferPage then self.tutOfferPage:Hide() end
    if self.tutCompletePage then self.tutCompletePage:Hide() end
    if self.settingsPage then self.settingsPage:Hide() end
    if self.resultPage then self.resultPage:Hide() end
    if self.gamesBtn then self.gamesBtn:SetStyle("default") end
end

---@param parent any
function Addon:CreateTutorialOfferModal(parent)
    local page = self:CreateModalPage(parent, 540, 345)

    self.tutOfferIcon = page:CreateTexture(nil, "ARTWORK")
    self.tutOfferIcon:SetSize(56, 56)
    self.tutOfferIcon:SetPoint("TOP", 0, -22)

    self.tutOfferHeading = MakeText(page, 20, COLORS.teal)
    self.tutOfferHeading:SetPoint("TOP", self.tutOfferIcon, "BOTTOM", 0, -10)
    self.tutOfferHeading:SetPoint("LEFT", 24, 0)
    self.tutOfferHeading:SetPoint("RIGHT", -24, 0)
    self.tutOfferHeading:SetJustifyH("CENTER")

    self.tutOfferBody = MakeText(page, 12, COLORS.text)
    self.tutOfferBody:SetPoint("TOP", self.tutOfferHeading, "BOTTOM", 0, -12)
    self.tutOfferBody:SetWidth(472)
    self.tutOfferBody:SetJustifyH("CENTER")
    self.tutOfferBody:SetJustifyV("TOP")
    self.tutOfferBody:SetWordWrap(true)

    local playTutBtn = MakeButton(page, 176, 30, L.BTN_PLAY_TUTORIAL, function()
        self:StartTutorial(1)
    end, "primary")
    playTutBtn:SetPoint("BOTTOMLEFT", 68, 48)
    self.tutOfferPlayBtn = playTutBtn

    local skipBtn = MakeButton(page, 156, 30, L.BTN_SKIP_TO_GAME, function()
        local gdb = self:GetGameDB()
        if gdb then gdb.seenTutorial = true end
        self:StartGame(true)
    end)
    skipBtn:SetPoint("BOTTOMRIGHT", -68, 48)
    self.tutOfferSkipBtn = skipBtn

    local note = MakeText(page, 10, COLORS.muted)
    note:SetPoint("BOTTOM", 0, 16)
    note:SetPoint("LEFT", 24, 0)
    note:SetPoint("RIGHT", -24, 0)
    note:SetJustifyH("CENTER")
    note:SetText(L.TUTORIAL_OFFER_NOTE)
    self.tutOfferNote = note

    self.tutOfferPage = page
end

function Addon:ShowTutorialOffer()
    local g = self.activeGame
    if not g then return end
    self:HideOverlays()
    self.tutorialBanner:Hide()
    self.tutOfferIcon:SetTexture(g.icon or self.DEFAULT_ICON)
    self.tutOfferHeading:SetText(L.TUTORIAL_WELCOME_FMT:format(g.name))
    self.tutOfferBody:SetText(g.tutorialOfferBody or L.TUTORIAL_OFFER_DEFAULT_FMT:format(g.shortDesc or ""))
    self.overlayFrame:Show()
    self.tutOfferPage:Show()
end

---@param parent any
function Addon:CreateTutorialCompleteModal(parent)
    local page = self:CreateModalPage(parent, 540, 330)

    self.tutCompleteIcon = page:CreateTexture(nil, "ARTWORK")
    self.tutCompleteIcon:SetSize(56, 56)
    self.tutCompleteIcon:SetPoint("TOP", 0, -24)

    local heading = MakeText(page, 22, COLORS.green)
    heading:SetPoint("TOP", self.tutCompleteIcon, "BOTTOM", 0, -10)
    heading:SetText(L.TUTORIAL_COMPLETE_TITLE)
    self.tutCompleteHeading = heading

    self.tutCompleteBody = MakeText(page, 13, COLORS.text)
    self.tutCompleteBody:SetPoint("TOP", heading, "BOTTOM", 0, -12)
    self.tutCompleteBody:SetWidth(472)
    self.tutCompleteBody:SetJustifyH("CENTER")
    self.tutCompleteBody:SetJustifyV("TOP")
    self.tutCompleteBody:SetWordWrap(true)

    local startBtn = MakeButton(page, 180, 32, L.BTN_START_PLAYING, function()
        self:HideOverlays()
        self:ReturnToGame()
    end, "primary")
    startBtn:SetPoint("BOTTOM", 0, 68)
    self.tutCompleteStartBtn = startBtn

    local replayBtn = MakeButton(page, 150, 26, L.BTN_REPLAY_TUTORIAL, function()
        self:StartTutorial(1)
    end)
    replayBtn:SetPoint("BOTTOM", 0, 26)
    self.tutCompleteReplayBtn = replayBtn

    self.tutCompletePage = page
end

function Addon:ShowTutorialCompleteModal()
    local g = self.activeGame
    if not g then return end
    self:HideOverlays()
    self.tutorialBanner:Hide()
    self.tutCompleteIcon:SetTexture(g.tutorialCompleteIcon or g.icon or self.DEFAULT_ICON)
    self.tutCompleteBody:SetText(g.tutorialCompleteBody or L.TUTORIAL_COMPLETE_DEFAULT_FMT:format(g.name))
    self.overlayFrame:Show()
    self.tutCompletePage:Show()
end

---@param parent any
function Addon:CreateSettingsModal(parent)
    local page = self:CreateModalPage(parent, 480, 366)

    local heading = MakeText(page, 22, COLORS.teal)
    heading:SetPoint("TOP", 0, -20)
    heading:SetText(L.SETTINGS_TITLE)
    self.settingsHeading = heading

    local function MakeRowText(y, label, subtext)
        local rowLabel = MakeText(page, 13, 0.94, 0.95, 0.98)
        rowLabel:SetPoint("TOPLEFT", 26, y)
        rowLabel:SetText(label)
        local sub = nil
        if subtext then
            sub = MakeText(page, 10, COLORS.muted)
            sub:SetPoint("TOPLEFT", rowLabel, "BOTTOMLEFT", 0, -3)
            sub:SetText(subtext)
        end
        return rowLabel, sub
    end

    local function MakeToggleRow(y, label, subtext, onToggle)
        local rowLabel, sub = MakeRowText(y, label, subtext)
        local btn = MakeButton(page, 96, 26, "", onToggle)
        btn:SetPoint("TOPRIGHT", -26, y + 4)
        return btn, rowLabel, sub
    end

    local flightLbl, flightSub
    self.setFlightBtn, flightLbl, flightSub = MakeToggleRow(-68, L.SETTING_FLIGHT_LABEL, L.SETTING_FLIGHT_SUB, function()
        self.db.flightAutoOpen = not self.db.flightAutoOpen
        self:RefreshSettings()
    end)

    local soundLbl, soundSub
    self.setSoundBtn, soundLbl, soundSub = MakeToggleRow(-124, L.SETTING_SOUND_LABEL, L.SETTING_SOUND_SUB, function()
        self.db.sound = not self.db.sound
        self:RefreshSettings()
    end)

    local minimapLbl, minimapSub
    self.setMinimapBtn, minimapLbl, minimapSub = MakeToggleRow(-180, L.SETTING_MINIMAP_LABEL, L.SETTING_MINIMAP_SUB, function()
        ns.Minimap:SetVisible(not self.db.minimap)
        self:RefreshSettings()
    end)

    local langLbl, langSub = MakeRowText(-236, L.SETTING_LANG_LABEL, L.SETTING_LANG_SUB)
    local langs = Locale.LANGUAGES
    local langBtns = {}
    local btnW, btnGap = 68, 4
    for i = #langs, 1, -1 do
        local lang = langs[i]
        local text = lang.labelKey and L[lang.labelKey] or lang.label
        local offsetFromRight = -26 - (#langs - i) * (btnW + btnGap)
        local btn = MakeButton(page, btnW, 26, text, function()
            self:SetLanguage(lang.key)
        end, "default", 11)
        btn:SetPoint("TOPRIGHT", offsetFromRight, -232)
        langBtns[#langBtns + 1] = { key = lang.key, labelKey = lang.labelKey, label = lang.label, btn = btn }
    end
    self.settingsLangBtns = langBtns

    self.settingsToggleRows = {
        {
            btn = self.setFlightBtn,
            key = "flightAutoOpen",
            label = flightLbl,
            sub = flightSub,
            labelKey = "SETTING_FLIGHT_LABEL",
            subKey = "SETTING_FLIGHT_SUB",
        },
        { btn = self.setSoundBtn, key = "sound", label = soundLbl, sub = soundSub, labelKey = "SETTING_SOUND_LABEL", subKey = "SETTING_SOUND_SUB" },
        {
            btn = self.setMinimapBtn,
            key = "minimap",
            label = minimapLbl,
            sub = minimapSub,
            labelKey = "SETTING_MINIMAP_LABEL",
            subKey = "SETTING_MINIMAP_SUB",
        },
    }
    self.settingsLangRow = { label = langLbl, sub = langSub, labelKey = "SETTING_LANG_LABEL", subKey = "SETTING_LANG_SUB" }

    self.resetConfirm = false
    self.setResetBtn = MakeButton(page, 180, 26, L.BTN_RESET_PROGRESS, function()
        if not self.resetConfirm then
            self.resetConfirm = true
            self.setResetBtn:SetText(L.BTN_RESET_CONFIRM)
        else
            self:ResetAllProgress()
        end
    end, "danger")
    self.setResetBtn:SetPoint("BOTTOMLEFT", 26, 22)

    local closeBtn = MakeButton(page, 140, 28, L.BTN_DONE, function()
        self.resetConfirm = false
        if self.settingsReturnTo == "offer" and self.activeGame then
            local gdb = self:GetGameDB(self.activeGame)
            if gdb and not gdb.seenTutorial then
                self:ShowTutorialOffer()
                return
            end
        elseif self.settingsReturnTo == "picker" or not self.activeGame then
            self:ShowGamePicker()
            return
        end
        self:HideOverlays()
    end, "primary")
    closeBtn:SetPoint("BOTTOMRIGHT", -26, 21)
    self.settingsCloseBtn = closeBtn

    self.settingsPage = page
end

function Addon:RefreshSettings()
    if not self.settingsPage then return end
    for _, row in ipairs(self.settingsToggleRows or {}) do
        local on = self.db[row.key] and true or false
        row.btn:SetText(on and L.TOGGLE_ON or L.TOGGLE_OFF)
        row.btn:SetStyle(on and "toggle_on" or "toggle_off")
    end
    local activeLang = Locale.ClampLanguage(self.db and self.db.language)
    for _, item in ipairs(self.settingsLangBtns or {}) do
        if item.labelKey then item.btn:SetText(L[item.labelKey]) end
        item.btn:SetStyle(item.key == activeLang and "active" or "default")
    end
    self.resetConfirm = false
    self.setResetBtn:SetText(L.BTN_RESET_PROGRESS)
end

function Addon:ShowSettings()
    if not self.frame:IsShown() then self.frame:Show() end
    if self.tutOfferPage and self.tutOfferPage:IsShown() then
        self.settingsReturnTo = "offer"
    elseif self.gamePickerPage and self.gamePickerPage:IsShown() then
        self.settingsReturnTo = "picker"
    else
        self.settingsReturnTo = nil
    end
    self:HideOverlays()
    self:RefreshSettings()
    self.overlayFrame:Show()
    self.settingsPage:Show()
end

---@param parent any
function Addon:CreateResultModal(parent)
    local page = self:CreateModalPage(parent, 420, 285)

    local iconFrame = CreateFrame("Frame", nil, page)
    iconFrame:SetSize(58, 58)
    iconFrame:SetPoint("TOP", 0, -22)
    UI.AddRim(iconFrame, 0.94, 0.76, 0.28, 0.95, 0)
    local iconTex = iconFrame:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", 2, -2)
    iconTex:SetPoint("BOTTOMRIGHT", -2, 2)
    iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    iconFrame:Hide()
    self.resultIconFrame = iconFrame
    self.resultIcon = iconTex

    self.resultTitle = MakeText(page, 24, COLORS.gold)
    self.resultTitle:SetPoint("TOP", 0, -28)

    self.resultDetail = MakeText(page, 14, COLORS.white)
    self.resultDetail:SetPoint("TOP", 0, -78)
    self.resultDetail:SetWidth(360)
    self.resultDetail:SetJustifyH("CENTER")

    local playAgainBtn = MakeButton(page, 180, 30, L.BTN_PLAY_AGAIN, function()
        self:StartGame(true)
    end, "primary")
    playAgainBtn:SetPoint("BOTTOM", 0, 74)
    self.resultPlayAgainBtn = playAgainBtn

    local switchBtn = MakeButton(page, 120, 26, L.BTN_SWITCH_GAME, function()
        self:ShowGamePicker()
    end)
    switchBtn:SetPoint("BOTTOMLEFT", 76, 28)
    self.resultSwitchBtn = switchBtn

    local settingsBtn = MakeButton(page, 120, 26, L.BTN_SETTINGS, function()
        self:ShowSettings()
    end)
    settingsBtn:SetPoint("BOTTOMRIGHT", -76, 28)
    self.resultSettingsBtn = settingsBtn

    self.resultPage = page
end

function Addon:RefreshModalsLocale()
    if self.tutOfferPlayBtn then self.tutOfferPlayBtn:SetText(L.BTN_PLAY_TUTORIAL) end
    if self.tutOfferSkipBtn then self.tutOfferSkipBtn:SetText(L.BTN_SKIP_TO_GAME) end
    if self.tutOfferNote then self.tutOfferNote:SetText(L.TUTORIAL_OFFER_NOTE) end
    local g = self.activeGame
    if self.tutOfferPage and self.tutOfferPage:IsShown() and g then
        self.tutOfferHeading:SetText(L.TUTORIAL_WELCOME_FMT:format(g.name))
        self.tutOfferBody:SetText(g.tutorialOfferBody or L.TUTORIAL_OFFER_DEFAULT_FMT:format(g.shortDesc or ""))
    end

    if self.tutCompleteHeading then self.tutCompleteHeading:SetText(L.TUTORIAL_COMPLETE_TITLE) end
    if self.tutCompleteStartBtn then self.tutCompleteStartBtn:SetText(L.BTN_START_PLAYING) end
    if self.tutCompleteReplayBtn then self.tutCompleteReplayBtn:SetText(L.BTN_REPLAY_TUTORIAL) end
    if self.tutCompletePage and self.tutCompletePage:IsShown() and g then
        self.tutCompleteBody:SetText(g.tutorialCompleteBody or L.TUTORIAL_COMPLETE_DEFAULT_FMT:format(g.name))
    end

    if self.settingsHeading then self.settingsHeading:SetText(L.SETTINGS_TITLE) end
    for _, row in ipairs(self.settingsToggleRows or {}) do
        if row.label then row.label:SetText(L[row.labelKey]) end
        if row.sub then row.sub:SetText(L[row.subKey]) end
    end
    if self.settingsLangRow then
        if self.settingsLangRow.label then self.settingsLangRow.label:SetText(L[self.settingsLangRow.labelKey]) end
        if self.settingsLangRow.sub then self.settingsLangRow.sub:SetText(L[self.settingsLangRow.subKey]) end
    end
    if self.settingsCloseBtn then self.settingsCloseBtn:SetText(L.BTN_DONE) end
    self:RefreshSettings()

    if self.resultPlayAgainBtn then self.resultPlayAgainBtn:SetText(L.BTN_PLAY_AGAIN) end
    if self.resultSwitchBtn then self.resultSwitchBtn:SetText(L.BTN_SWITCH_GAME) end
    if self.resultSettingsBtn then self.resultSettingsBtn:SetText(L.BTN_SETTINGS) end
end

---@param opts? GamesResultOpts
function Addon:ShowResult(opts)
    opts = opts or {}
    self:RefreshChrome()
    self:HideOverlays()
    self.resultTitle:SetText(opts.title or L.RESULT_DEFAULT_TITLE)
    UI.SetTextColor(self.resultTitle, opts.titleColor or COLORS.gold)

    local detail = opts.detail or ""
    if opts.showXP ~= false and not detail:find(L.RESULT_XP_LABEL, 1, true) then
        local xpLine = L.RESULT_XP_LINE_FMT:format(self:GetRunXP(), self:GetPlayerLevel())
        detail = (detail ~= "" and (detail .. "\n") or "") .. xpLine
    end
    if self.runLeveledUp then
        detail = detail .. L.RESULT_LEVEL_UP_FMT:format(self.runLeveledUp, self:GetPlayerRank(self.runLeveledUp))
        self.runLeveledUp = nil
    end

    self.resultDetail:SetText(detail)
    if self.resultIconFrame and self.resultIcon then
        self.resultTitle:ClearAllPoints()
        self.resultDetail:ClearAllPoints()
        if opts.icon then
            self.resultPage:SetSize(420, 344)
            self.resultIcon:SetTexture(opts.icon)
            self.resultIconFrame:Show()
            self.resultTitle:SetPoint("TOP", self.resultIconFrame, "BOTTOM", 0, -10)
            self.resultDetail:SetPoint("TOP", self.resultTitle, "BOTTOM", 0, -10)
        else
            self.resultPage:SetSize(420, 285)
            self.resultIconFrame:Hide()
            self.resultTitle:SetPoint("TOP", 0, -28)
            self.resultDetail:SetPoint("TOP", 0, -78)
        end
    end
    if self.resultPlayAgainBtn then self.resultPlayAgainBtn:SetText(opts.playAgainLabel or L.BTN_PLAY_AGAIN) end
    self.overlayFrame:Show()
    self.resultPage:Show()
end
