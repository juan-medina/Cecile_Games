-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

std = "lua51"
max_line_length = 150
unused_args = true
unused_secondaries = true
self = false

globals = {
    "GamesDB",
    "SLASH_GAMES1",
    "SLASH_GAMES2",
    "SlashCmdList",
    "Games_OnAddonCompartmentClick",
    "Games_OnAddonCompartmentEnter",
    "Games_OnAddonCompartmentLeave",
}

read_globals = {
    -- Core WoW UI & frame globals
    "CreateFrame",
    "UIParent",
    "Minimap",
    "GameTooltip",
    "GameTooltip_Hide",
    "UISpecialFrames",
    "GameFontNormal",
    "GameFontHighlight",
    "GameFontNormalSmall",
    "GameFontHighlightSmall",
    "BackdropTemplateMixin",
    "Mixin",
    "hooksecurefunc",
    "CreateColor",
    "CreateVector3D",

    -- WoW timers, items, audio, state & input
    "C_Timer",
    "C_Item",
    "C_Sound",
    "C_MountJournal",
    "SOUNDKIT",
    "PlaySound",
    "InCombatLockdown",
    "UnitOnTaxi",
    "GetBuildInfo",
    "GetCursorPosition",
    "GetMinimapShape",
    "GetItemIcon",
    "GetTime",
    "GetScreenWidth",
    "GetScreenHeight",
    "IsShiftKeyDown",
    "IsControlKeyDown",
    "IsAltKeyDown",
    "IsMouseButtonDown",
    "MouseIsOver",

    -- WoW Encounter Journal
    "EncounterJournal",
    "EJ_GetNumTiers",
    "EJ_SelectTier",
    "EJ_GetCurrentTier",
    "EJ_GetInstanceByIndex",
    "EJ_SelectInstance",
    "EJ_GetCurrentInstance",
    "EJ_GetEncounterInfoByIndex",
    "EJ_GetCreatureInfo",

    -- WoW settings & UI panels
    "Settings",
    "SettingsPanel",
    "HideUIPanel",
    "InterfaceOptions_AddCategory",

    -- WoW Lua extensions
    "bit",
    "strtrim",
    "strsplit",
    "wipe",
    "tinsert",
    "tremove",
}

files["tests/**"] = {
    globals = {
        "describe",
        "it",
        "before_each",
        "after_each",
        "assert",
        "WowMock",
    },
}
