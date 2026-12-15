-- Games: Shared 3/4-screen addon shell, frame layout, chrome, sound, and DB initialization.

local ADDON, ns = ...

local UI = ns.UI
local Registry = ns.Registry

local MakeText = UI.MakeText
local AddRim = UI.AddRim
local MakeButton = UI.MakeButton

local DEFAULT_ICON = "Interface\\AddOns\\" .. ADDON .. "\\media\\icon.tga"

local HEADER_H = 44
local XP_BAR_H = 28
local MIN_W, MIN_H = 680, 520
local TUTORIAL_BANNER_OFFSET = 78

local Addon = {}
ns.Addon = Addon
Addon.DEFAULT_ICON = DEFAULT_ICON
Addon.HEADER_H = HEADER_H
Addon.XP_BAR_H = XP_BAR_H

function Addon:Print(msg)
    print("|cff22d3ee[Games]|r " .. msg)
end

function Addon:IsSoundEnabled()
    return not self.db or self.db.sound ~= false
end

function Addon:PlaySound(kitName, ...)
    if not self:IsSoundEnabled() or not SOUNDKIT or not PlaySound then
        return
    end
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
    if kit then
        PlaySound(kit)
    end
end

function Addon:IsOverlayShown()
    return self.overlayFrame and self.overlayFrame:IsShown() and true or false
end

function Addon:InitDB()
    local db = GamesDB or {}
    GamesDB = db
    if db.sound == nil then db.sound = true end
    if db.minimap == nil then db.minimap = true end
    if db.minimapAngle == nil then db.minimapAngle = 155 end
    if db.flightAutoOpen == nil then db.flightAutoOpen = true end
    if db.playerLevel == nil then db.playerLevel = 1 end
    if db.playerXP == nil then db.playerXP = 0 end
    if db.totalXP == nil then db.totalXP = 0 end

    db.games = db.games or {}
    for _, g in ipairs(Registry:GetGames()) do
        db.games[g.id] = db.games[g.id] or {}
        local gdb = db.games[g.id]
        if gdb.seenTutorial == nil then
            gdb.seenTutorial = false
        else
            gdb.seenTutorial = gdb.seenTutorial and true or false
        end
        if g.InitDB then
            g:InitDB(gdb)
        end
    end

    if not db.activeGameId or not Registry:GetGame(db.activeGameId) then
        db.activeGameId = Registry:GetDefaultGameId()
    end

    self.db = db
end

function Addon:GetGameDB(game)
    local g = game or self.activeGame
    if not g or not self.db then return nil end
    self.db.games[g.id] = self.db.games[g.id] or {}
    return self.db.games[g.id]
end

function Addon:FrameSize()
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    if not sw or sw <= 0 then sw = 1280 end
    if not sh or sh <= 0 then sh = 720 end
    local w = math.max(MIN_W, math.floor(sw * 0.75))
    local h = math.max(MIN_H, math.floor(sh * 0.75))
    return w, h
end

function Addon:UpdateLayout()
    if not self.frame then return end
    local w, h = self:FrameSize()
    local sideW = math.max(240, math.min(315, math.floor(w * 0.28)))
    local pad = 12
    local stageAvailW = w - sideW - pad * 3
    local stageAvailH = h - HEADER_H - XP_BAR_H - pad * 2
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

    if self.activeGame and self.activeGame.OnResize then
        self.activeGame:OnResize(stageAvailW, stageH)
    end
    if self.gamePickerPage and self.gamePickerPage:IsShown() then
        self:RefreshGamePicker()
    end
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

    local f = CreateFrame("Frame", "GamesFrame", UIParent)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:Hide()
    tinsert(UISpecialFrames, "GamesFrame")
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
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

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

    local title = MakeText(header, 16, UI.COLORS.teal)
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetText("Games")
    self.headerTitle = title

    self.headerStatus = MakeText(header, 13, 0.88, 0.90, 0.95)
    self.headerStatus:SetPoint("LEFT", title, "RIGHT", 18, 0)

    local close = MakeButton(header, 26, 26, "X", function() f:Hide() end, "danger")
    close:SetPoint("RIGHT", -10, 0)

    local settingsBtn = MakeButton(header, 72, 26, "Settings", function()
        self:ShowSettings()
    end)
    settingsBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
    self.settingsBtn = settingsBtn

    local newRunBtn = MakeButton(header, 72, 26, "New Run", function()
        self:StartGame(true)
    end)
    newRunBtn:SetPoint("RIGHT", settingsBtn, "LEFT", -6, 0)
    self.newRunBtn = newRunBtn

    local tutorialBtn = MakeButton(header, 72, 26, "Tutorial", function()
        self:StartTutorial(1)
    end)
    tutorialBtn:SetPoint("RIGHT", newRunBtn, "LEFT", -6, 0)
    self.tutorialBtn = tutorialBtn

    local gamesBtn = MakeButton(header, 68, 26, "Games", function()
        if self.gamePickerPage and self.gamePickerPage:IsShown() and self:IsOverlayShown() then
            self:HideOverlays()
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
        if self.activeGame and self.activeGame.OnUpdate then
            self.activeGame:OnUpdate(math.min(elapsed, 0.05))
        end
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

    local startId = (self.db and self.db.activeGameId) or Registry:GetDefaultGameId()
    if startId then
        self:SelectGame(startId)
    end
end

function Addon:CreateTutorialSidebar(bar)
    local tutSide = CreateFrame("Frame", nil, bar)
    tutSide:SetAllPoints()
    tutSide:Hide()
    self.tutSidebar = tutSide

    local tBadge = MakeText(tutSide, 16, UI.COLORS.headerTeal)
    tBadge:SetPoint("TOP", 0, -24)
    tBadge:SetText("TUTORIAL")

    local tSub = MakeText(tutSide, 11, UI.COLORS.gold)
    tSub:SetPoint("TOP", tBadge, "BOTTOM", 0, -6)
    tSub:SetText("Learn the Mechanics")

    self.tutSideIcon = tutSide:CreateTexture(nil, "ARTWORK")
    self.tutSideIcon:SetSize(56, 56)
    self.tutSideIcon:SetPoint("TOP", tSub, "BOTTOM", 0, -20)

    self.tutSideTitle = MakeText(tutSide, 15, UI.COLORS.white)
    self.tutSideTitle:SetPoint("TOP", self.tutSideIcon, "BOTTOM", 0, -10)

    self.tutSideStep = MakeText(tutSide, 12, 0.75, 0.86, 0.95)
    self.tutSideStep:SetPoint("TOP", self.tutSideTitle, "BOTTOM", 0, -6)

    self.tutSideGuide = MakeText(tutSide, 12, 0.90, 0.92, 0.96)
    self.tutSideGuide:SetPoint("TOP", self.tutSideStep, "BOTTOM", 0, -18)
    self.tutSideGuide:SetWidth(205)
    self.tutSideGuide:SetJustifyH("CENTER")
    self.tutSideGuide:SetWordWrap(true)
    self.tutSideGuide:SetText("Follow the on-screen instructions to complete this step!")

    local skipSideBtn = MakeButton(tutSide, 176, 30, "Skip Tutorial >>", function()
        self:SkipTutorial()
    end, "primary")
    skipSideBtn:SetPoint("BOTTOM", tutSide, "BOTTOM", 0, 24)
end

function Addon:CreateTutorialBanner(parent)
    local banner = CreateFrame("Frame", nil, parent)
    banner:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -2)
    banner:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -2)
    banner:SetHeight(72)
    banner:SetFrameLevel(parent:GetFrameLevel() + 15)
    banner:Hide()

    local bg = banner:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.09, 0.11, 0.16, 0.98)
    AddRim(banner, 0.16, 0.84, 0.78, 0.95, 0)

    banner.icon = banner:CreateTexture(nil, "ARTWORK")
    banner.icon:SetSize(44, 44)
    banner.icon:SetPoint("LEFT", 14, 0)

    banner.title = MakeText(banner, 13, UI.COLORS.headerTeal)
    banner.title:SetPoint("TOPLEFT", banner.icon, "TOPRIGHT", 12, -4)

    banner.prompt = MakeText(banner, 12, 0.96, 0.96, 0.98)
    banner.prompt:SetPoint("TOPLEFT", banner.title, "BOTTOMLEFT", 0, -4)
    banner.prompt:SetPoint("RIGHT", banner, "RIGHT", -148, 0)
    banner.prompt:SetJustifyH("LEFT")
    banner.prompt:SetWordWrap(true)

    local skip = MakeButton(banner, 128, 30, "Skip Tutorial >>", function()
        self:SkipTutorial()
    end, "primary")
    skip:SetPoint("RIGHT", -12, 0)

    self.tutorialBanner = banner
end

function Addon:RefreshChrome()
    local g = self.activeGame
    if not g then return end

    if self.gamesBtn then
        local pickerOpen = self.gamePickerPage and self.gamePickerPage:IsShown() and self:IsOverlayShown()
        self.gamesBtn:SetStyle(pickerOpen and "active" or "default")
    end

    if self.inTutorial then
        if self.tutorialBtn then self.tutorialBtn:SetStyle("active") end
        local stepInfo = self.activeTutorialStepInfo
        local stepTitle = (stepInfo and stepInfo.title) or g.name
        self.headerStatus:SetText(("TUTORIAL · %s"):format(stepTitle))
        return
    end

    if self.tutorialBtn then self.tutorialBtn:SetStyle("default") end
    local status = (g.GetHeaderStatus and g:GetHeaderStatus()) or ""
    self.headerStatus:SetText(status)
    if g.RefreshSidebar then
        g:RefreshSidebar()
    end
end
