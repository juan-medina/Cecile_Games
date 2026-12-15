-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Progression: Shared player XP progression, ranks, level-up handling, and persistent bottom XP bar.

local _, ns = ...

local floor = math.floor
local max = math.max
local min = math.min

local L = ns.L
local UI = ns.UI
local COLORS = UI.COLORS
---@type GamesAddon
local Addon = ns.Addon
local MakeText = UI.MakeText
local AddRim = UI.AddRim

local PLAYER_RANKS = {
    { level = 1, titleKey = "RANK_1" },
    { level = 5, titleKey = "RANK_5" },
    { level = 10, titleKey = "RANK_10" },
    { level = 15, titleKey = "RANK_15" },
    { level = 25, titleKey = "RANK_25" },
    { level = 35, titleKey = "RANK_35" },
    { level = 45, titleKey = "RANK_45" },
    { level = 55, titleKey = "RANK_55" },
    { level = 60, titleKey = "RANK_60" },
}

---@return integer
function Addon:GetRunXP()
    return self.runXpEarned or 0
end

function Addon:ResetRunXP()
    self.runXpEarned = 0
    self.runLeveledUp = nil
end

---@return integer
function Addon:GetPlayerLevel()
    return max(1, (self.db and self.db.playerLevel) or 1)
end

---@param level? integer
---@return integer
function Addon:XPForLevel(level)
    return 100 + (max(1, level or 1) - 1) * 50
end

---@param level? integer
---@return string
function Addon:GetPlayerRank(level)
    local lvl = max(1, level or 1)
    local rankKey = PLAYER_RANKS[1].titleKey
    for _, r in ipairs(PLAYER_RANKS) do
        if lvl >= r.level then
            rankKey = r.titleKey
        else
            break
        end
    end
    return L[rankKey]
end

---@param amount? integer
---@return integer levelsGained
function Addon:AddPlayerXP(amount)
    if not self.db or not amount or amount <= 0 then return 0 end
    self.db.playerLevel = self:GetPlayerLevel()
    self.db.playerXP = max(0, self.db.playerXP or 0) + amount
    self.db.totalXP = max(0, self.db.totalXP or 0) + amount
    self.runXpEarned = (self.runXpEarned or 0) + amount

    local levelsGained = 0
    while true do
        local need = self:XPForLevel(self.db.playerLevel)
        if self.db.playerXP < need then break end
        self.db.playerXP = self.db.playerXP - need
        self.db.playerLevel = self.db.playerLevel + 1
        levelsGained = levelsGained + 1
    end

    self:RefreshPlayerBar()

    if levelsGained > 0 then
        local newLevel = self.db.playerLevel
        self:PlaySound("LEVELUP", "QUEST_COMPLETED")
        self.runLeveledUp = newLevel
        self:Print(L.MSG_LEVEL_UP_FMT:format(newLevel, self:GetPlayerRank(newLevel)))

        -- Defer board popup by one frame so end-of-run ShowResult modals aren't popped behind.
        C_Timer.After(0, function()
            if self.activeGame and self.activeGame.ShowLevelUpEffect and self.frame and self.frame:IsShown() and not self:IsOverlayShown() then
                self.activeGame:ShowLevelUpEffect(newLevel)
            end
        end)
    end

    return levelsGained
end

---@param parent any
function Addon:CreatePlayerBar(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 2, 2)
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, 2)
    bar:SetHeight(self.XP_BAR_H)
    bar:SetFrameLevel(parent:GetFrameLevel() + 40)
    bar:EnableMouse(true)

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.09, 0.10, 0.14, 0.99)

    local topLine = bar:CreateTexture(nil, "ARTWORK")
    topLine:SetColorTexture(0.14, 0.78, 0.72, 0.55)
    topLine:SetPoint("TOPLEFT", 0, 0)
    topLine:SetPoint("TOPRIGHT", 0, 0)
    topLine:SetHeight(1)

    self.playerLevelText = MakeText(bar, 12, COLORS.gold)
    self.playerLevelText:SetPoint("LEFT", 12, 0)

    local track = CreateFrame("Frame", nil, bar)
    track:SetHeight(14)
    track:SetPoint("LEFT", bar, "LEFT", 198, 0)
    track:SetPoint("RIGHT", bar, "RIGHT", -12, 0)
    local trackBg = track:CreateTexture(nil, "BACKGROUND")
    trackBg:SetAllPoints()
    trackBg:SetColorTexture(0.04, 0.05, 0.08, 0.95)
    AddRim(track, 0.24, 0.28, 0.36, 0.90, 0)

    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetColorTexture(0.54, 0.28, 0.92, 0.95)
    fill:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 1, 1)
    fill:SetWidth(1)
    fill:Hide()
    self.playerXpFill = fill

    local shine = track:CreateTexture(nil, "ARTWORK", nil, 1)
    shine:SetColorTexture(0.80, 0.65, 1.00, 0.25)
    shine:SetPoint("TOPLEFT", fill, "TOPLEFT")
    shine:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    shine:SetHeight(3)
    self.playerXpShine = shine
    shine:Hide()

    self.playerXpText = MakeText(track, 10, COLORS.white)
    self.playerXpText:SetPoint("CENTER", track, "CENTER", 0, 0)

    track:SetScript("OnSizeChanged", function()
        self:RefreshPlayerBar()
    end)

    bar:SetScript("OnEnter", function()
        if not self.db then return end
        local lvl = self:GetPlayerLevel()
        local xp = max(0, self.db.playerXP or 0)
        local need = self:XPForLevel(lvl)
        local pct = floor(min(100, (xp / max(1, need)) * 100))
        local rank = self:GetPlayerRank(lvl)
        GameTooltip:SetOwner(bar, "ANCHOR_TOP")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L.XP_TOOLTIP_TITLE_FMT:format(lvl, rank), 0.94, 0.76, 0.28)
        GameTooltip:AddDoubleLine(L.XP_TOOLTIP_PROGRESS, L.XP_BAR_FMT:format(xp, need, pct), 0.75, 0.86, 0.96, 1, 1, 1)
        GameTooltip:AddDoubleLine(L.XP_TOOLTIP_LIFETIME, tostring(self.db.totalXP or 0), 0.75, 0.86, 0.96, 0.30, 0.96, 0.65)
        GameTooltip:AddLine(L.XP_TOOLTIP_NOTE, 0.65, 0.72, 0.82, true)
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", UI.HideTooltip)

    self.playerXpTrack = track
    self.playerBar = bar
end

function Addon:RefreshPlayerBar()
    if not self.playerBar or not self.db then return end
    local lvl = self:GetPlayerLevel()
    local xp = max(0, self.db.playerXP or 0)
    local need = self:XPForLevel(lvl)
    local rank = self:GetPlayerRank(lvl)
    local ratio = min(1, xp / max(1, need))
    local pct = floor(ratio * 100)

    self.playerLevelText:SetText(L.XP_LEVEL_BAR_FMT:format(lvl, rank))
    self.playerXpText:SetText(L.XP_BAR_FMT:format(xp, need, pct))

    local trackW = self.playerXpTrack and self.playerXpTrack:GetWidth()
    if trackW and trackW > 2 then
        if xp <= 0 then
            self.playerXpFill:Hide()
            if self.playerXpShine then self.playerXpShine:Hide() end
        else
            local fillW = max(1, floor((trackW - 2) * ratio))
            self.playerXpFill:SetWidth(fillW)
            self.playerXpFill:Show()
            if self.playerXpShine then self.playerXpShine:Show() end
        end
    end
end
