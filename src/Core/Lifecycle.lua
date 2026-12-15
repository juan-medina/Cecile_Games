-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Lifecycle: Common game selection, mount, session restore, tutorial flow, and window open/toggle actions.

local _, ns = ...

local L = ns.L
local Locale = ns.Locale
local Registry = ns.Registry
---@type GamesAddon
local Addon = ns.Addon

function Addon:ClearTutorialState()
    self.inTutorial = false
    self.activeTutorialStep = nil
    self.activeTutorialStepInfo = nil
end

---@param game? GamesGameDef
---@return boolean
function Addon:HasTutorial(game)
    return (game and game.GetTutorialStepCount and game:GetTutorialStepCount() or 0) > 0
end

---@return boolean
function Addon:GuardCombat()
    if InCombatLockdown() then
        self:Print(L.MSG_IN_COMBAT)
        return true
    end
    return false
end

function Addon:ShowAndResume()
    if not self.frame then return end
    self.frame:Show()
    if self.activeGame and ((self.activeGame.IsPlaying and self.activeGame:IsPlaying()) or self.inTutorial) then
        self:RefreshChrome()
        return
    end
    self:RestoreLastSession()
end

---@param game GamesGameDef
---@return { stage: any, sidebar: any }
function Addon:EnsureGameMounted(game)
    if self.mounted[game.id] then return self.mounted[game.id] end
    local stageContainer = CreateFrame("Frame", nil, self.stageHost)
    stageContainer:SetAllPoints(self.stageHost)
    stageContainer:Hide()

    local sidebarContainer = CreateFrame("Frame", nil, self.sidebar)
    sidebarContainer:SetAllPoints(self.sidebar)
    sidebarContainer:Hide()

    local entry = { stage = stageContainer, sidebar = sidebarContainer }
    self.mounted[game.id] = entry

    if game.Mount then game:Mount(self, stageContainer, sidebarContainer) end
    return entry
end

---@param gameId string|nil
---@param opts? { startTutorial?: boolean }
function Addon:SelectGame(gameId, opts)
    local game = Registry:GetGame(gameId) or Registry:GetGame(Registry:GetDefaultGameId())
    if not game then return end

    if self.activeGame and self.activeGame ~= game then
        if self.activeGame.OnDeactivate then
            self.activeGame:OnDeactivate()
        elseif self.activeGame.SaveSession then
            self.activeGame:SaveSession()
        end
        local oldMount = self.mounted[self.activeGame.id]
        if oldMount then
            oldMount.stage:Hide()
            oldMount.sidebar:Hide()
        end
        self:ClearTutorialState()
        self.tutorialBanner:Hide()
        self.tutSidebar:Hide()
    end

    local mount = self:EnsureGameMounted(game)
    self.activeGame = game
    if self.db then self.db.activeGameId = game.id end

    mount.stage:Show()
    self.headerIcon:SetTexture(game.icon or self.DEFAULT_ICON)
    self.headerTitle:SetText(game.name)

    local hasTut = self:HasTutorial(game)
    if self.tutorialBtn then self.tutorialBtn:SetShown(hasTut) end

    if opts and opts.startTutorial and hasTut then
        self:StartTutorial(1)
    else
        self:RestoreLastSession()
    end
end

function Addon:RestoreLastSession()
    local g = self.activeGame
    if not g then
        self:ShowGamePicker()
        return
    end
    local gdb = self:GetGameDB(g)

    if g.HasSavedSession and g:HasSavedSession() then
        self:StartGame(false)
        return
    end

    if gdb and not gdb.seenTutorial and self:HasTutorial(g) then
        self:StartGame(true, true)
        self:ShowTutorialOffer()
        return
    end

    self:StartGame(true)
end

---@param forceNew? boolean
---@param keepOverlayOpen? boolean
function Addon:StartGame(forceNew, keepOverlayOpen)
    local g = self.activeGame
    if not g then return end

    if self.inTutorial then
        self:ClearTutorialState()
        if g.StopTutorial then g:StopTutorial() end
    end

    self.tutorialBanner:Hide()
    self.tutSidebar:Hide()
    local mount = self:EnsureGameMounted(g)
    mount.sidebar:Show()

    if g.StartGame then g:StartGame(forceNew and true or false) end

    self:UpdateLayout()
    self:RefreshChrome()
    if not keepOverlayOpen then self:HideOverlays() end
end

function Addon:ReturnToGame()
    self:StartGame(false)
end

---@param stepIdx? integer
function Addon:StartTutorial(stepIdx)
    local g = self.activeGame
    if not g then return end

    if not self.inTutorial and g.SaveSession then g:SaveSession() end

    local total = (g.GetTutorialStepCount and g:GetTutorialStepCount()) or 0
    if total <= 0 or not g.StartTutorialStep then return self:ReturnToGame() end

    stepIdx = stepIdx or 1
    local stepInfo = g:StartTutorialStep(stepIdx)
    if not stepInfo then return self:ReturnToGame() end

    self.inTutorial = true
    self.activeTutorialStep = stepIdx
    self.activeTutorialStepInfo = stepInfo

    local mount = self:EnsureGameMounted(g)
    mount.sidebar:Hide()

    local iconTex = stepInfo.icon or g.icon or self.DEFAULT_ICON
    local stepTitle = stepInfo.title or g.name

    self.tutorialBanner.icon:SetTexture(iconTex)
    self.tutorialBanner.title:SetText(L.TUTORIAL_BANNER_TITLE_FMT:format(stepIdx, total, Locale.Upper(stepTitle)))
    self.tutorialBanner.prompt:SetText(stepInfo.prompt or "")
    self.tutorialBanner:Show()

    self.tutSideIcon:SetTexture(iconTex)
    self.tutSideTitle:SetText(stepTitle)
    self.tutSideStep:SetText(L.TUTORIAL_STEP_FMT:format(stepIdx, total))
    self.tutSideGuide:SetText(stepInfo.guideText or g.tutorialGuideText or L.TUTORIAL_DEFAULT_GUIDE)
    self.tutSidebar:Show()

    self:UpdateLayout()
    self:RefreshChrome()
    self:HideOverlays()
end

function Addon:SkipTutorial()
    local g = self.activeGame
    if not g then return end
    local gdb = self:GetGameDB(g)
    if gdb then gdb.seenTutorial = true end
    self:ClearTutorialState()
    self.tutorialBanner:Hide()
    if g.StopTutorial then g:StopTutorial() end
    self:ReturnToGame()
end

function Addon:OnTutorialStepDone()
    local g = self.activeGame
    if not g then return end
    local total = (g.GetTutorialStepCount and g:GetTutorialStepCount()) or 0
    local nextStep = (self.activeTutorialStep or 1) + 1
    if nextStep <= total then
        self:StartTutorial(nextStep)
    else
        local gdb = self:GetGameDB(g)
        if gdb then gdb.seenTutorial = true end
        self:ClearTutorialState()
        if g.StopTutorial then g:StopTutorial() end
        self:ShowTutorialCompleteModal()
    end
end

function Addon:ResetAllProgress()
    if self:GuardCombat() then return end
    if self.inTutorial and self.activeGame and self.activeGame.StopTutorial then self.activeGame:StopTutorial() end
    self:ClearTutorialState()
    if self.tutorialBanner then self.tutorialBanner:Hide() end
    if self.tutSidebar then self.tutSidebar:Hide() end

    CecileGamesDB = {}
    self:InitDB()
    self:ResetRunXP()
    self:RefreshPlayerBar()
    ns.Minimap:SetVisible(self.db.minimap)

    for id, mount in pairs(self.mounted or {}) do
        if mount.stage then mount.stage:Hide() end
        if mount.sidebar then mount.sidebar:Hide() end
        local g = Registry:GetGame(id)
        if g and g.ResetProgress then g:ResetProgress() end
    end

    self.activeGame = nil
    self:RefreshAllLocale()
    if self.frame and self.frame:IsShown() then
        self:ShowGamePicker()
    else
        self:HideOverlays()
    end
    self:Print(L.MSG_PROGRESS_RESET)
end

function Addon:Toggle()
    if self:GuardCombat() or not self.frame then return end
    if self.frame:IsShown() then
        self.frame:Hide()
        return
    end
    self:ShowAndResume()
end

function Addon:OpenGamePicker()
    if self:GuardCombat() or not self.frame then return end
    self:ShowGamePicker()
end

---@param gameId string
function Addon:OpenGame(gameId)
    if self:GuardCombat() or not self.frame then return end
    if not self.frame:IsShown() then self.frame:Show() end
    self:SelectGame(gameId)
end

function Addon:OpenSettings()
    if self:GuardCombat() or not self.frame then return end
    self:ShowSettings()
end

function Addon:OpenAndStartTutorial()
    if self:GuardCombat() or not self.frame then return end
    if not self.frame:IsShown() then self.frame:Show() end
    if not self.activeGame then
        self:ShowGamePicker()
        return
    end
    self:StartTutorial(1)
end
