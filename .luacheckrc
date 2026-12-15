-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

std = "lua51"
max_line_length = 150
unused_args = true
unused_secondaries = true
self = false

globals = {
    "CecileGamesDB",
    "SLASH_CECILEGAMES1",
    "SLASH_CECILEGAMES2",
    "SLASH_CECILEGAMES3",
    "SlashCmdList",
    "CecileGames_OnAddonCompartmentClick",
    "CecileGames_OnAddonCompartmentEnter",
    "CecileGames_OnAddonCompartmentLeave",
}

read_globals = {
    -- Core WoW UI & frame globals
    "CreateFrame",
    "UIParent",
    "Minimap",
    "GameTooltip",
    "GameTooltip_Hide",
    "UISpecialFrames",
    "Mixin",
    "CreateColor",
    "CreateVector3D",

    -- WoW timers, items, audio, state & input
    "C_Timer",
    "C_Item",
    "C_MountJournal",
    "SOUNDKIT",
    "PlaySound",
    "InCombatLockdown",
    "UnitOnTaxi",
    "GetBuildInfo",
    "GetLocale",
    "GetCursorPosition",
    "GetMinimapShape",
    "GetItemIcon",
    "GetTime",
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
    "InterfaceOptionsFrame",

    -- WoW Lua extensions
    "strtrim",
    "wipe",
    "tinsert",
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
