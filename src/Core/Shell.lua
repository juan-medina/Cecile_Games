-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Shell: Shared 3/4-screen addon shell, frame layout, chrome, sound, and DB initialization.

local ADDON, ns = ...

local floor = math.floor
local max = math.max
local min = math.min

local L = ns.L
local Locale = ns.Locale
local UI = ns.UI
local COLORS = UI.COLORS
local Util = ns.Util
local Registry = ns.Registry

local MakeText = UI.MakeText
local AddRim = UI.AddRim
local MakeButton = UI.MakeButton

local DEFAULT_ICON = "Interface\\AddOns\\" .. ADDON .. "\\media\\icon.tga"

local HEADER_H = 44
local XP_BAR_H = 28
local MIN_W, MIN_H = 680, 520
local TUTORIAL_BANNER_OFFSET = 94

---@class CecileGamesDB
---@field language string
---@field sound boolean
---@field minimap boolean
---@field minimapAngle number
---@field flightAutoOpen boolean
---@field playerLevel integer
---@field playerXP integer
---@field totalXP integer
---@field activeGameId? string
---@field games table<string, table>

---@class GamesAddon
---@field db? CecileGamesDB
---@field frame? any
---@field mounted? table<string, { stage: any, sidebar: any }>
---@field activeGame? GamesGameDef
---@field inTutorial? boolean
---@field activeTutorialStep? integer
---@field activeTutorialStepInfo? GamesTutorialStep
---@field runXpEarned? integer
---@field runLeveledUp? integer
---@field openedByFlight? boolean
---@field onTaxi? boolean
---@field overlayFrame? any
---@field gamePickerPage? any
---@field tutOfferPage? any
---@field tutCompletePage? any
---@field settingsPage? any
---@field resultPage? any
---@field [string] any
local Addon = {}
ns.Addon = Addon
Addon.DEFAULT_ICON = DEFAULT_ICON
Addon.HEADER_H = HEADER_H
Addon.XP_BAR_H = XP_BAR_H

---@param msg any
function Addon:Print(msg)
    print(L.CHAT_PREFIX .. tostring(msg))
end

---@return boolean
function Addon:IsSoundEnabled()
    return not self.db or self.db.sound ~= false
end

---@param kitName string
---@param ... string
function Addon:PlaySound(kitName, ...)
    if not self:IsSoundEnabled() or not SOUNDKIT or not PlaySound then return end
    local kit = SOUNDKIT[kitName]
    if not kit then
        for i = 1, select("#", ...) do
            local alt = select(i, ...)
            if alt and SOUNDKIT[alt] then
                kit = SOUNDKIT[alt]
                break
            end
        end
    end
    if kit then PlaySound(kit) end
end

---@return boolean
function Addon:IsOverlayShown()
    return self.overlayFrame and self.overlayFrame:IsShown() and true or false
end

function Addon:InitDB()
    local db = type(CecileGamesDB) == "table" and CecileGamesDB or {}
    CecileGamesDB = db
    db.language = Locale.ClampLanguage(db.language)
    Locale.Apply(db.language)
    db.sound = db.sound ~= false
    db.minimap = db.minimap ~= false
    local angle = tonumber(db.minimapAngle)
    db.minimapAngle = angle and (angle % 360) or 155
    db.flightAutoOpen = db.flightAutoOpen ~= false
    db.playerLevel = Util.ClampInt(db.playerLevel, 1, 1)
    db.playerXP = Util.ClampInt(db.playerXP, 0, 0)
    db.totalXP = Util.ClampInt(db.totalXP, 0, 0)

    if type(db.games) ~= "table" then db.games = {} end
    for _, g in ipairs(Registry:GetGames()) do
        if type(db.games[g.id]) ~= "table" then db.games[g.id] = {} end
        local gdb = db.games[g.id]
        if gdb.seenTutorial == nil then
            gdb.seenTutorial = false
        else
            gdb.seenTutorial = gdb.seenTutorial and true or false
        end
        if g.InitDB then g:InitDB(gdb) end
    end

    if type(db.activeGameId) ~= "string" or not Registry:GetGame(db.activeGameId) then db.activeGameId = nil end

    self.db = db
end

---@param game? GamesGameDef
---@return table|nil
function Addon:GetGameDB(game)
    local g = game or self.activeGame
    if not g or not self.db then return nil end
    if type(self.db.games[g.id]) ~= "table" then self.db.games[g.id] = {} end
    return self.db.games[g.id]
end

---@return integer, integer
function Addon:FrameSize()
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    if not sw or sw <= 0 then sw = 1280 end
    if not sh or sh <= 0 then sh = 720 end
    local w = max(MIN_W, floor(sw * 0.75))
    local h = max(MIN_H, floor(sh * 0.75))
    return w, h
end

---@return integer, integer, integer, integer, integer
function Addon:GetStageSize()
    local w, h = self:FrameSize()
    local sideW = max(240, min(315, floor(w * 0.28)))
    local pad = 12
    local stageAvailW = w - sideW - pad * 3
    local stageAvailH = h - HEADER_H - XP_BAR_H - pad * 2
    return stageAvailW, stageAvailH, w, h, sideW
end

function Addon:UpdateLayout()
    if not self.frame then return end
    local stageAvailW, stageAvailH, w, h, sideW = self:GetStageSize()
    local stageH = self.inTutorial and (stageAvailH - TUTORIAL_BANNER_OFFSET) or stageAvailH

    self.frame:SetSize(w, h)
    self.sidebar:SetWidth(sideW)
    self.stageHost:SetSize(stageAvailW, stageAvailH)

    local mount = self.activeGame and self.mounted and self.mounted[self.activeGame.id]
    if mount and mount.stage then
        mount.stage:ClearAllPoints()
        mount.stage:SetPoint("TOPLEFT", self.stageHost, "TOPLEFT", 0, self.inTutorial and -TUTORIAL_BANNER_OFFSET or 0)
        mount.stage:SetPoint("BOTTOMRIGHT", self.stageHost, "BOTTOMRIGHT", 0, 0)
    end

    if self.activeGame and self.activeGame.OnResize then self.activeGame:OnResize(stageAvailW, stageH) end
    if self.gamePickerPage and self.gamePickerPage:IsShown() then self:RefreshGamePicker() end
    self:RefreshPlayerBar()
end

function Addon:CreateUI()
    self.mounted = {}
    self.activeGame = nil
    self.inTutorial = false
    self.activeTutorialStep = nil
    self.activeTutorialStepInfo = nil
    self.runXpEarned = 0
    self.runLeveledUp = nil

    local f = CreateFrame("Frame", "CecileGamesFrame", UIParent)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:Hide()
    tinsert(UISpecialFrames, "CecileGamesFrame")
    self.frame = f

    local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetAllPoints()
    bg:SetColorTexture(0.08, 0.09, 0.12, 0.97)
    AddRim(f, 0, 0, 0, 0.95, 0)
    AddRim(f, 0.26, 0.30, 0.38, 0.90, 1)

    -- Top Header Bar (draggable)
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    header:SetHeight(HEADER_H)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        f:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
    end)

    local hBg = header:CreateTexture(nil, "BACKGROUND")
    hBg:SetAllPoints()
    hBg:SetColorTexture(0.11, 0.12, 0.16, 0.99)

    local hLine = header:CreateTexture(nil, "ARTWORK")
    hLine:SetColorTexture(0.14, 0.78, 0.72, 0.55)
    hLine:SetPoint("BOTTOMLEFT", 0, 0)
    hLine:SetPoint("BOTTOMRIGHT", 0, 0)
    hLine:SetHeight(1)

    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(DEFAULT_ICON)
    icon:SetSize(28, 28)
    icon:SetPoint("LEFT", 12, 0)
    self.headerIcon = icon

    local title = MakeText(header, 16, COLORS.teal)
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetText(L.ADDON_NAME)
    self.headerTitle = title

    self.headerStatus = MakeText(header, 13, 0.88, 0.90, 0.95)
    self.headerStatus:SetPoint("LEFT", title, "RIGHT", 18, 0)

    local close = MakeButton(header, 26, 26, "X", function()
        f:Hide()
    end, "danger")
    close:SetPoint("RIGHT", -10, 0)

    local settingsBtn = MakeButton(header, 72, 26, L.BTN_SETTINGS, function()
        self:ShowSettings()
    end)
    settingsBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
    self.settingsBtn = settingsBtn

    local newRunBtn = MakeButton(header, 78, 26, L.BTN_NEW_RUN, function()
        self:StartGame(true)
    end)
    newRunBtn:SetPoint("RIGHT", settingsBtn, "LEFT", -6, 0)
    self.newRunBtn = newRunBtn

    local tutorialBtn = MakeButton(header, 72, 26, L.BTN_TUTORIAL, function()
        self:StartTutorial(1)
    end)
    tutorialBtn:SetPoint("RIGHT", newRunBtn, "LEFT", -6, 0)
    self.tutorialBtn = tutorialBtn

    local gamesBtn = MakeButton(header, 68, 26, L.BTN_GAMES, function()
        if self.gamePickerPage and self.gamePickerPage:IsShown() and self:IsOverlayShown() then
            if self.activeGame then self:HideOverlays() end
        else
            self:ShowGamePicker()
        end
    end)
    gamesBtn:SetPoint("RIGHT", tutorialBtn, "LEFT", -6, 0)
    self.gamesBtn = gamesBtn

    self.headerStatus:SetPoint("RIGHT", gamesBtn, "LEFT", -10, 0)
    self.headerStatus:SetJustifyH("LEFT")
    self.headerStatus:SetWordWrap(false)

    -- Left Stage Host
    local stageHost = CreateFrame("Frame", nil, f)
    stageHost:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -(HEADER_H + 12))
    self.stageHost = stageHost
    self:CreateTutorialBanner(stageHost)

    -- Right Sidebar
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -(HEADER_H + 12))
    sidebar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, XP_BAR_H + 12)
    self.sidebar = sidebar

    local sBg = sidebar:CreateTexture(nil, "BACKGROUND")
    sBg:SetAllPoints()
    sBg:SetColorTexture(0.06, 0.07, 0.10, 0.90)
    AddRim(sidebar, 0.24, 0.28, 0.36, 0.85, 0)

    self:CreateTutorialSidebar(sidebar)
    self:CreatePlayerBar(f)
    self:CreateOverlays(f)

    f:SetScript("OnUpdate", function(_, elapsed)
        if self.activeGame and self.activeGame.OnUpdate then self.activeGame:OnUpdate(min(elapsed, 0.05)) end
    end)
    f:SetScript("OnShow", function()
        self:UpdateLayout()
        self:RefreshPlayerBar()
        self:PlaySound("IG_CHARACTER_INFO_OPEN")
    end)
    f:SetScript("OnHide", function()
        self.openedByFlight = false
        if self.activeGame then
            if self.activeGame.OnHide then
                self.activeGame:OnHide()
            elseif self.activeGame.SaveSession then
                self.activeGame:SaveSession()
            end
        end
        self:PlaySound("IG_CHARACTER_INFO_CLOSE")
    end)

    self:UpdateLayout()
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)

    local startId = self.db and self.db.activeGameId
    if startId then
        self:SelectGame(startId)
    else
        self:RefreshChrome()
    end
end

---@param bar any
function Addon:CreateTutorialSidebar(bar)
    local tutSide = CreateFrame("Frame", nil, bar)
    tutSide:SetAllPoints()
    tutSide:Hide()
    self.tutSidebar = tutSide

    local tBadge = MakeText(tutSide, 16, COLORS.headerTeal)
    tBadge:SetPoint("TOP", 0, -24)
    tBadge:SetText(L.TUTORIAL_BADGE)
    self.tutSideBadge = tBadge

    local tSub = MakeText(tutSide, 11, COLORS.gold)
    tSub:SetPoint("TOP", tBadge, "BOTTOM", 0, -6)
    tSub:SetText(L.TUTORIAL_SUBTITLE)
    self.tutSideSub = tSub

    self.tutSideIcon = tutSide:CreateTexture(nil, "ARTWORK")
    self.tutSideIcon:SetSize(56, 56)
    self.tutSideIcon:SetPoint("TOP", tSub, "BOTTOM", 0, -20)

    self.tutSideTitle = MakeText(tutSide, 15, COLORS.white)
    self.tutSideTitle:SetPoint("TOP", self.tutSideIcon, "BOTTOM", 0, -10)
    self.tutSideTitle:SetPoint("LEFT", 16, 0)
    self.tutSideTitle:SetPoint("RIGHT", -16, 0)
    self.tutSideTitle:SetJustifyH("CENTER")
    self.tutSideTitle:SetWordWrap(true)

    self.tutSideStep = MakeText(tutSide, 12, 0.75, 0.86, 0.95)
    self.tutSideStep:SetPoint("TOP", self.tutSideTitle, "BOTTOM", 0, -6)

    self.tutSideGuide = MakeText(tutSide, 12, 0.90, 0.92, 0.96)
    self.tutSideGuide:SetPoint("TOP", self.tutSideStep, "BOTTOM", 0, -16)
    self.tutSideGuide:SetPoint("LEFT", 16, 0)
    self.tutSideGuide:SetPoint("RIGHT", -16, 0)
    self.tutSideGuide:SetJustifyH("CENTER")
    self.tutSideGuide:SetWordWrap(true)
    self.tutSideGuide:SetText(L.TUTORIAL_DEFAULT_GUIDE)

    local skipSideBtn = MakeButton(tutSide, 176, 30, L.BTN_SKIP_TUTORIAL, function()
        self:SkipTutorial()
    end, "primary")
    skipSideBtn:SetPoint("BOTTOM", tutSide, "BOTTOM", 0, 24)
    self.tutSideSkipBtn = skipSideBtn
end

---@param parent any
function Addon:CreateTutorialBanner(parent)
    local banner = CreateFrame("Frame", nil, parent)
    banner:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -2)
    banner:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -2)
    banner:SetHeight(88)
    banner:SetFrameLevel(parent:GetFrameLevel() + 15)
    banner:Hide()

    local bg = banner:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.09, 0.11, 0.16, 0.98)
    AddRim(banner, 0.16, 0.84, 0.78, 0.95, 0)

    banner.icon = banner:CreateTexture(nil, "ARTWORK")
    banner.icon:SetSize(44, 44)
    banner.icon:SetPoint("LEFT", 14, 0)

    banner.title = MakeText(banner, 13, COLORS.headerTeal)
    banner.title:SetPoint("TOPLEFT", banner.icon, "TOPRIGHT", 12, -4)
    banner.title:SetPoint("RIGHT", banner, "RIGHT", -164, 0)
    banner.title:SetJustifyH("LEFT")
    banner.title:SetWordWrap(false)

    banner.prompt = MakeText(banner, 12, 0.96, 0.96, 0.98)
    banner.prompt:SetPoint("TOPLEFT", banner.title, "BOTTOMLEFT", 0, -4)
    banner.prompt:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", -164, 8)
    banner.prompt:SetJustifyH("LEFT")
    banner.prompt:SetJustifyV("TOP")
    banner.prompt:SetWordWrap(true)

    local skip = MakeButton(banner, 144, 30, L.BTN_SKIP_TUTORIAL, function()
        self:SkipTutorial()
    end, "primary")
    skip:SetPoint("RIGHT", -12, 0)
    self.tutBannerSkipBtn = skip

    self.tutorialBanner = banner
end

function Addon:RefreshShellLocale()
    if not self.frame then return end
    if self.headerTitle then self.headerTitle:SetText((self.activeGame and self.activeGame.name) or L.ADDON_NAME) end
    if self.settingsBtn then self.settingsBtn:SetText(L.BTN_SETTINGS) end
    if self.newRunBtn then self.newRunBtn:SetText(L.BTN_NEW_RUN) end
    if self.tutorialBtn then self.tutorialBtn:SetText(L.BTN_TUTORIAL) end
    if self.gamesBtn then self.gamesBtn:SetText(L.BTN_GAMES) end
    if self.tutSideBadge then self.tutSideBadge:SetText(L.TUTORIAL_BADGE) end
    if self.tutSideSub then self.tutSideSub:SetText(L.TUTORIAL_SUBTITLE) end
    if self.tutSideSkipBtn then self.tutSideSkipBtn:SetText(L.BTN_SKIP_TUTORIAL) end
    if self.tutBannerSkipBtn then self.tutBannerSkipBtn:SetText(L.BTN_SKIP_TUTORIAL) end

    local activeGame = self.activeGame
    if self.inTutorial and activeGame and self.activeTutorialStep then
        local total = (activeGame.GetTutorialStepCount and activeGame:GetTutorialStepCount()) or 0
        local raw = activeGame.Tutorials and activeGame.Tutorials.Get and activeGame.Tutorials.Get(self.activeTutorialStep)
        local step = (raw and raw.steps and raw.steps[self.activeTutorialStep]) or raw
        local stepTitle = (step and step.title) or activeGame.name
        local stepPrompt = (step and step.prompt) or ""
        local stepGuide = (step and step.guideText) or activeGame.tutorialGuideText or L.TUTORIAL_DEFAULT_GUIDE
        self.activeTutorialStepInfo = {
            title = stepTitle,
            icon = self.activeTutorialStepInfo and self.activeTutorialStepInfo.icon,
            prompt = stepPrompt,
            guideText = stepGuide,
        }
        self.tutorialBanner.title:SetText(L.TUTORIAL_BANNER_TITLE_FMT:format(self.activeTutorialStep, total, Locale.Upper(stepTitle)))
        self.tutorialBanner.prompt:SetText(stepPrompt)
        self.tutSideTitle:SetText(stepTitle)
        self.tutSideStep:SetText(L.TUTORIAL_STEP_FMT:format(self.activeTutorialStep, total))
        self.tutSideGuide:SetText(stepGuide)
    elseif self.tutSideGuide then
        self.tutSideGuide:SetText(L.TUTORIAL_DEFAULT_GUIDE)
    end
end

function Addon:RefreshAllLocale()
    self:RefreshShellLocale()
    if self.RefreshPickerLocale then self:RefreshPickerLocale() end
    if self.RefreshModalsLocale then self:RefreshModalsLocale() end
    if self.RefreshBlizzardOptionsLocale then self:RefreshBlizzardOptionsLocale() end
    for id, _ in pairs(self.mounted or {}) do
        local g = Registry:GetGame(id)
        if g and g.RefreshLocale then g:RefreshLocale() end
    end
    self:RefreshPlayerBar()
    self:RefreshChrome()
end

---@param lang string
function Addon:SetLanguage(lang)
    local clamped = Locale.ClampLanguage(lang)
    if self.db then self.db.language = clamped end
    Locale.Apply(clamped)
    self:RefreshAllLocale()
end

function Addon:RefreshChrome()
    if self.gamesBtn then
        local pickerOpen = self.gamePickerPage and self.gamePickerPage:IsShown() and self:IsOverlayShown()
        self.gamesBtn:SetStyle(pickerOpen and "active" or "default")
    end

    local g = self.activeGame
    if not g then
        if self.headerIcon then self.headerIcon:SetTexture(self.DEFAULT_ICON) end
        if self.headerTitle then self.headerTitle:SetText(L.ADDON_NAME) end
        if self.headerStatus then self.headerStatus:SetText("") end
        if self.newRunBtn then self.newRunBtn:Hide() end
        if self.tutorialBtn then self.tutorialBtn:Hide() end
        if self.gamesBtn and self.settingsBtn then
            self.gamesBtn:ClearAllPoints()
            self.gamesBtn:SetPoint("RIGHT", self.settingsBtn, "LEFT", -6, 0)
        end
        return
    end

    if self.newRunBtn then self.newRunBtn:Show() end
    local hasTut = self:HasTutorial(g)
    if self.tutorialBtn then self.tutorialBtn:SetShown(hasTut) end
    if self.gamesBtn then
        local anchor = (hasTut and self.tutorialBtn) or self.newRunBtn or self.settingsBtn
        if anchor then
            self.gamesBtn:ClearAllPoints()
            self.gamesBtn:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
        end
    end

    if self.inTutorial then
        if self.tutorialBtn then self.tutorialBtn:SetStyle("active") end
        local stepInfo = self.activeTutorialStepInfo
        local stepTitle = (stepInfo and stepInfo.title) or g.name
        self.headerStatus:SetText(L.HEADER_TUTORIAL_FMT:format(stepTitle))
        return
    end

    if self.tutorialBtn then self.tutorialBtn:SetStyle("default") end
    local status = (g.GetHeaderStatus and g:GetHeaderStatus()) or ""
    self.headerStatus:SetText(status)
    if g.RefreshSidebar then g:RefreshSidebar() end
end
