-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Minimap: Draggable minimap button and AddOn Compartment integration.

local ADDON, ns = ...

local rad = math.rad
local cos = math.cos
local sin = math.sin
local sqrt = math.sqrt
local max = math.max
local min = math.min
local deg = math.deg
local atan2 = math.atan2

local L = ns.L
local UI = ns.UI

local ICON_TEX = "Interface\\AddOns\\" .. ADDON .. "\\media\\icon"
local RADIUS_PADDING = 5
local CORNER_INSET = 10

---@class GamesMinimap
---@field button? any
local MinimapBtn = {}
ns.Minimap = MinimapBtn

local function Place(button, angle)
    if button:GetParent() ~= Minimap then return end
    local r = rad(angle or 155)
    local x, y = cos(r), sin(r)
    local halfW = Minimap:GetWidth() / 2 + RADIUS_PADDING
    local halfH = Minimap:GetHeight() / 2 + RADIUS_PADDING
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local reachX = sqrt(2 * halfW * halfW) - CORNER_INSET
        local reachY = sqrt(2 * halfH * halfH) - CORNER_INSET
        x = max(-halfW, min(x * reachX, halfW))
        y = max(-halfH, min(y * reachY, halfH))
    else
        x, y = x * halfW, y * halfH
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function FollowCursor(button)
    if button:GetParent() ~= Minimap then return end
    local cx, cy = Minimap:GetCenter()
    if not cx then return end
    local scale = Minimap:GetEffectiveScale()
    local mx, my = GetCursorPosition()
    ns.Addon.db.minimapAngle = deg(atan2(my / scale - cy, mx / scale - cx)) % 360
    Place(button, ns.Addon.db.minimapAngle)
end

local function OnClick(mouseButton)
    if mouseButton == "RightButton" then
        ns.Addon:OpenSettings()
    else
        ns.Addon:Toggle()
    end
end

local function ShowTooltip(owner, canDrag)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(L.ADDON_NAME, 0.14, 0.85, 0.80)
    GameTooltip:AddLine(L.MINIMAP_LEFT_CLICK, 1, 1, 1)
    GameTooltip:AddLine(L.MINIMAP_RIGHT_CLICK, 1, 1, 1)
    if canDrag then GameTooltip:AddLine(L.MINIMAP_DRAG, 0.65, 0.65, 0.65) end
    GameTooltip:Show()
end

function MinimapBtn:Create()
    local b = CreateFrame("Button", "CecileGamesMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER")

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON_TEX)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    b.icon = icon

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(btn, mouseButton)
        if btn:GetAlpha() < 0.05 then return end
        OnClick(mouseButton)
    end)
    b:SetScript("OnEnter", function(btn)
        if btn:GetAlpha() < 0.05 then return end
        if not btn.dragging then ShowTooltip(btn, btn:GetParent() == Minimap) end
    end)
    b:SetScript("OnLeave", UI.HideTooltip)
    b:SetScript("OnDragStart", function(btn)
        if btn:GetParent() ~= Minimap then return end
        btn.dragging = true
        UI.HideTooltip()
        btn:SetScript("OnUpdate", FollowCursor)
    end)
    b:SetScript("OnDragStop", function(btn)
        btn:SetScript("OnUpdate", nil)
        btn.dragging = false
    end)

    self.button = b
    Place(b, ns.Addon.db.minimapAngle)
    b:SetShown(ns.Addon.db.minimap)
end

function MinimapBtn:Update()
    local b = self.button
    if not b then return end
    if b:GetParent() == Minimap then Place(b, ns.Addon.db.minimapAngle) end
end

---@param shown boolean
function MinimapBtn:SetVisible(shown)
    ns.Addon.db.minimap = shown and true or false
    local b = self.button
    if not b then return end
    b:SetShown(ns.Addon.db.minimap)
    if ns.Addon.db.minimap and b:GetParent() == Minimap then
        b:SetAlpha(1)
        Place(b, ns.Addon.db.minimapAngle)
    end
end

function CecileGames_OnAddonCompartmentClick(_, mouseButton)
    OnClick(mouseButton)
end

function CecileGames_OnAddonCompartmentEnter(_, menuButton)
    ShowTooltip(menuButton, false)
end

function CecileGames_OnAddonCompartmentLeave()
    UI.HideTooltip()
end
