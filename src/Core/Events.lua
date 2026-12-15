-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Events: Blizzard AddOn options launcher, flight-path auto-open, WoW events, and slash commands.

local ADDON, ns = ...

local L = ns.L
local UI = ns.UI
local COLORS = UI.COLORS
local Registry = ns.Registry
---@type GamesAddon
local Addon = ns.Addon

local MakeText = UI.MakeText
local MakeButton = UI.MakeButton

function Addon:RegisterBlizzardOptions()
    if self.optionsRegistered then return end
    self.optionsRegistered = true

    local panel = CreateFrame("Frame")
    local title = MakeText(panel, 20, COLORS.teal)
    title:SetPoint("TOPLEFT", 20, -20)
    title:SetText(L.ADDON_NAME)
    self.optionsTitle = title

    local desc = MakeText(panel, 12, 0.82, 0.86, 0.92)
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetText(L.OPTIONS_DESC)
    self.optionsDesc = desc

    local openBtn = MakeButton(panel, 210, 32, L.BTN_OPEN_SETTINGS, function()
        if Addon:GuardCombat() then return end
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() and HideUIPanel then HideUIPanel(InterfaceOptionsFrame) end
        C_Timer.After(0, function()
            Addon:OpenSettings()
        end)
    end, "primary")
    openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -20)
    self.optionsOpenBtn = openBtn

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, L.ADDON_NAME)
        Settings.RegisterAddOnCategory(category)
        self.settingsCategory = category
    elseif InterfaceOptions_AddCategory then
        panel.name = L.ADDON_NAME
        InterfaceOptions_AddCategory(panel)
    end
end

function Addon:RefreshBlizzardOptionsLocale()
    if self.optionsTitle then self.optionsTitle:SetText(L.ADDON_NAME) end
    if self.optionsDesc then self.optionsDesc:SetText(L.OPTIONS_DESC) end
    if self.optionsOpenBtn then self.optionsOpenBtn:SetText(L.BTN_OPEN_SETTINGS) end
end

function Addon:CheckTaxi()
    local nowOnTaxi = UnitOnTaxi("player") and true or false
    if nowOnTaxi and not self.onTaxi then
        self.onTaxi = true
        if self.db and self.db.flightAutoOpen and not InCombatLockdown() then
            if self.frame and not self.frame:IsShown() then
                self.openedByFlight = true
                self:ShowAndResume()
            end
        end
    elseif not nowOnTaxi and self.onTaxi then
        self.onTaxi = false
        if self.openedByFlight and self.frame and self.frame:IsShown() then
            self.openedByFlight = false
            self.frame:Hide()
            self:Print(L.MSG_LANDED)
        else
            self.openedByFlight = false
        end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_CONTROL_LOST")
events:RegisterEvent("PLAYER_CONTROL_GAINED")
events:RegisterEvent("DISPLAY_SIZE_CHANGED")
events:RegisterEvent("UI_SCALE_CHANGED")

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        Addon:InitDB()
        Addon:CreateUI()
        Addon:RegisterBlizzardOptions()
        events:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        ns.Minimap:Create()
        Addon:Print(L.MSG_LOADED)
        Addon:CheckTaxi()
    elseif event == "PLAYER_LOGOUT" then
        if Addon.activeGame and Addon.activeGame.SaveSession then Addon.activeGame:SaveSession() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if Addon.frame and Addon.frame:IsShown() then
            Addon.frame:Hide()
            Addon:Print(L.MSG_COMBAT_HIDDEN)
        end
    elseif event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED" then
        C_Timer.After(0.5, function()
            Addon:CheckTaxi()
        end)
    elseif event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
        if not InCombatLockdown() and Addon.frame and Addon.frame:IsShown() then Addon:UpdateLayout() end
    end
end)

SLASH_CECILEGAMES1 = "/cg"
SLASH_CECILEGAMES2 = "/cgames"
SLASH_CECILEGAMES3 = "/cecilegames"
SlashCmdList.CECILEGAMES = function(input)
    local cmd = strtrim(input or ""):lower()
    if cmd == "" then
        Addon:Toggle()
    elseif cmd == "list" or cmd == "hub" or cmd == "games" then
        Addon:OpenGamePicker()
    elseif cmd == "tutorial" then
        Addon:OpenAndStartTutorial()
    elseif cmd == "settings" then
        Addon:OpenSettings()
    elseif cmd == "reset" then
        Addon:ResetAllProgress()
    elseif Registry:GetGame(cmd) then
        Addon:OpenGame(cmd)
    else
        Addon:Print(L.MSG_USAGE)
    end
end
