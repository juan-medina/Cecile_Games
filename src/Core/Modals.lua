-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Modals: Modal overlays (tutorial offer, tutorial complete, settings, result summary).

local _, ns = ...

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
    local page = self:CreateModalPage(parent, 440, 295)

    self.tutOfferIcon = page:CreateTexture(nil, "ARTWORK")
    self.tutOfferIcon:SetSize(56, 56)
    self.tutOfferIcon:SetPoint("TOP", 0, -22)

    self.tutOfferHeading = MakeText(page, 20, COLORS.teal)
    self.tutOfferHeading:SetPoint("TOP", self.tutOfferIcon, "BOTTOM", 0, -10)

    self.tutOfferBody = MakeText(page, 12, COLORS.text)
    self.tutOfferBody:SetPoint("TOP", self.tutOfferHeading, "BOTTOM", 0, -10)
    self.tutOfferBody:SetWidth(380)
    self.tutOfferBody:SetJustifyH("CENTER")
    self.tutOfferBody:SetWordWrap(true)

    local playTutBtn = MakeButton(page, 160, 30, "Play Tutorial", function()
        self:StartTutorial(1)
    end, "primary")
    playTutBtn:SetPoint("BOTTOMLEFT", 48, 44)

    local skipBtn = MakeButton(page, 140, 30, "Skip to Game", function()
        local gdb = self:GetGameDB()
        if gdb then gdb.seenTutorial = true end
        self:StartGame(true)
    end)
    skipBtn:SetPoint("BOTTOMRIGHT", -48, 44)

    local note = MakeText(page, 10, COLORS.muted)
    note:SetPoint("BOTTOM", 0, 16)
    note:SetText("You can replay the tutorial anytime from the top bar.")

    self.tutOfferPage = page
end

function Addon:ShowTutorialOffer()
    local g = self.activeGame
    if not g then return end
    self:HideOverlays()
    self.tutorialBanner:Hide()
    self.tutOfferIcon:SetTexture(g.icon or self.DEFAULT_ICON)
    self.tutOfferHeading:SetText(("Welcome to %s!"):format(g.name))
    self.tutOfferBody:SetText(g.tutorialOfferBody or ((g.shortDesc or "") .. "\n\nWould you like a quick interactive tutorial?"))
    self.overlayFrame:Show()
    self.tutOfferPage:Show()
end

---@param parent any
function Addon:CreateTutorialCompleteModal(parent)
    local page = self:CreateModalPage(parent, 440, 270)

    self.tutCompleteIcon = page:CreateTexture(nil, "ARTWORK")
    self.tutCompleteIcon:SetSize(56, 56)
    self.tutCompleteIcon:SetPoint("TOP", 0, -24)

    local heading = MakeText(page, 22, COLORS.green)
    heading:SetPoint("TOP", self.tutCompleteIcon, "BOTTOM", 0, -10)
    heading:SetText("Tutorial Complete!")

    self.tutCompleteBody = MakeText(page, 13, COLORS.text)
    self.tutCompleteBody:SetPoint("TOP", heading, "BOTTOM", 0, -12)
    self.tutCompleteBody:SetWidth(380)
    self.tutCompleteBody:SetJustifyH("CENTER")
    self.tutCompleteBody:SetWordWrap(true)

    local startBtn = MakeButton(page, 180, 32, "Start Playing >>", function()
        self:HideOverlays()
        self:ReturnToGame()
    end, "primary")
    startBtn:SetPoint("BOTTOM", 0, 64)

    local replayBtn = MakeButton(page, 150, 26, "Replay Tutorial", function()
        self:StartTutorial(1)
    end)
    replayBtn:SetPoint("BOTTOM", 0, 24)

    self.tutCompletePage = page
end

function Addon:ShowTutorialCompleteModal()
    local g = self.activeGame
    if not g then return end
    self:HideOverlays()
    self.tutorialBanner:Hide()
    self.tutCompleteIcon:SetTexture(g.tutorialCompleteIcon or g.icon or self.DEFAULT_ICON)
    self.tutCompleteBody:SetText(g.tutorialCompleteBody or ("You've mastered " .. g.name .. "!\n\nReady to play?"))
    self.overlayFrame:Show()
    self.tutCompletePage:Show()
end

---@param parent any
function Addon:CreateSettingsModal(parent)
    local page = self:CreateModalPage(parent, 450, 310)

    local heading = MakeText(page, 22, COLORS.teal)
    heading:SetPoint("TOP", 0, -20)
    heading:SetText("Settings")

    local function MakeToggleRow(y, label, subtext, onToggle)
        local rowLabel = MakeText(page, 13, 0.94, 0.95, 0.98)
        rowLabel:SetPoint("TOPLEFT", 26, y)
        rowLabel:SetText(label)
        if subtext then
            local sub = MakeText(page, 10, COLORS.muted)
            sub:SetPoint("TOPLEFT", rowLabel, "BOTTOMLEFT", 0, -3)
            sub:SetText(subtext)
        end
        local btn = MakeButton(page, 96, 26, "", onToggle)
        btn:SetPoint("TOPRIGHT", -26, y + 4)
        return btn
    end

    self.setFlightBtn = MakeToggleRow(-68, "Open on Flight Paths", "Auto-open when boarding, save & close on landing", function()
        self.db.flightAutoOpen = not self.db.flightAutoOpen
        self:RefreshSettings()
    end)

    self.setSoundBtn = MakeToggleRow(-124, "Sound Effects", "Play chimes and fanfare in mini-games", function()
        self.db.sound = not self.db.sound
        self:RefreshSettings()
    end)

    self.setMinimapBtn = MakeToggleRow(-180, "Minimap Button", "Show Games button on the minimap", function()
        ns.Minimap:SetVisible(not self.db.minimap)
        self:RefreshSettings()
    end)

    self.settingsToggleRows = {
        { btn = self.setFlightBtn, key = "flightAutoOpen" },
        { btn = self.setSoundBtn, key = "sound" },
        { btn = self.setMinimapBtn, key = "minimap" },
    }

    self.resetConfirm = false
    self.setResetBtn = MakeButton(page, 180, 26, "Reset Progress", function()
        if not self.resetConfirm then
            self.resetConfirm = true
            self.setResetBtn:SetText("Click Again to Reset")
        else
            self:ResetAllProgress()
        end
    end, "danger")
    self.setResetBtn:SetPoint("BOTTOMLEFT", 26, 22)

    local closeBtn = MakeButton(page, 140, 28, "Done", function()
        self.resetConfirm = false
        if self.settingsReturnTo == "offer" and self.activeGame then
            local gdb = self:GetGameDB(self.activeGame)
            if gdb and not gdb.seenTutorial then
                self:ShowTutorialOffer()
                return
            end
        elseif self.settingsReturnTo == "picker" then
            self:ShowGamePicker()
            return
        end
        self:HideOverlays()
    end, "primary")
    closeBtn:SetPoint("BOTTOMRIGHT", -26, 21)

    self.settingsPage = page
end

function Addon:RefreshSettings()
    if not self.settingsPage then return end
    for _, row in ipairs(self.settingsToggleRows or {}) do
        local on = self.db[row.key] and true or false
        row.btn:SetText(on and "ON" or "OFF")
        row.btn:SetStyle(on and "toggle_on" or "toggle_off")
    end
    self.resetConfirm = false
    self.setResetBtn:SetText("Reset Progress")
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

    self.resultTitle = MakeText(page, 24, COLORS.gold)
    self.resultTitle:SetPoint("TOP", 0, -28)

    self.resultDetail = MakeText(page, 14, COLORS.white)
    self.resultDetail:SetPoint("TOP", 0, -78)
    self.resultDetail:SetWidth(360)
    self.resultDetail:SetJustifyH("CENTER")

    local playAgainBtn = MakeButton(page, 180, 30, "Play Again", function()
        self:StartGame(true)
    end, "primary")
    playAgainBtn:SetPoint("BOTTOM", 0, 74)
    self.resultPlayAgainBtn = playAgainBtn

    local switchBtn = MakeButton(page, 120, 26, "Switch Game", function()
        self:ShowGamePicker()
    end)
    switchBtn:SetPoint("BOTTOMLEFT", 76, 28)

    local settingsBtn = MakeButton(page, 120, 26, "Settings", function()
        self:ShowSettings()
    end)
    settingsBtn:SetPoint("BOTTOMRIGHT", -76, 28)

    self.resultPage = page
end

---@param opts? GamesResultOpts
function Addon:ShowResult(opts)
    opts = opts or {}
    self:RefreshChrome()
    self:HideOverlays()
    self.resultTitle:SetText(opts.title or "Game Over")
    UI.SetTextColor(self.resultTitle, opts.titleColor or COLORS.gold)

    local detail = opts.detail or ""
    if opts.showXP ~= false and not detail:find("XP Earned:", 1, true) then
        local xpLine = ("XP Earned: +%d (Lv. %d)"):format(self:GetRunXP(), self:GetPlayerLevel())
        detail = (detail ~= "" and (detail .. "\n") or "") .. xpLine
    end
    if self.runLeveledUp then
        detail = detail .. ("\n|cffffd100LEVEL UP! Reached Level %d (%s)!|r"):format(self.runLeveledUp, self:GetPlayerRank(self.runLeveledUp))
        self.runLeveledUp = nil
    end

    self.resultDetail:SetText(detail)
    if self.resultPlayAgainBtn then self.resultPlayAgainBtn:SetText(opts.playAgainLabel or "Play Again") end
    self.overlayFrame:Show()
    self.resultPage:Show()
end
