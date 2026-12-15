-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftCreatures: Catalog of 3D NPCs, creatures, mounts, and bosses by DisplayID.

local _, ns = ...

local min = math.min

local Util = ns.Util

ns.Matchcraft = ns.Matchcraft or {}
local L = ns.Matchcraft.L or (ns.Locale and ns.Locale.IDENTITY)

local MAX_POOL_SIZE = 120
local MIN_EXTRA_DECK_SIZE = 10

local CLASSIC_CREATURES = {
    { displayID = 11121, name = L.CREATURE_11121, camDistance = 1.03, posZ = -5.00 },
    { displayID = 8570, name = L.CREATURE_8570 },
    { displayID = 384, name = L.CREATURE_384 },
    { displayID = 441, name = L.CREATURE_441 },
    { displayID = 169, name = L.CREATURE_169 },
    { displayID = 1132, name = L.CREATURE_1132 },
    { displayID = 4527, name = L.CREATURE_4527 },
    { displayID = 11657, name = L.CREATURE_11657 },
    { displayID = 15945, name = L.CREATURE_15945 },
    { displayID = 11380, name = L.CREATURE_11380, camDistance = 1.03, facing = 1.15, posY = -2.50, posZ = 2.05 },
    { displayID = 2029, name = L.CREATURE_2029 },
    { displayID = 12818, name = L.CREATURE_12818 },
    { displayID = 10913, name = L.CREATURE_10913 },
    { displayID = 525, name = L.CREATURE_525 },
    { displayID = 12168, name = L.CREATURE_12168 },
    { displayID = 416, name = L.CREATURE_416 },
    { displayID = 856, name = L.CREATURE_856 },
    { displayID = 304, name = L.CREATURE_304 },
    { displayID = 414, name = L.CREATURE_414 },
}

-- Remaps broken or changed creature DisplayIDs in legacy saved sessions to valid Classic IDs.
local DISPLAY_ID_FIXES = {
    [16634] = 1132,
    [15318] = 11657,
    [5369] = 304,
    [365] = 10913,
}

-- Mount Journal entries whose models render as missing-model placeholder cubes in-client.
local EXCLUDED_MOUNT_DISPLAY_IDS = {
    [146825] = true, -- Black Devilsaur Mount
    [146826] = true, -- Blue Devilsaur Mount
    [146827] = true, -- Green Devilsaur Mount
    [146828] = true, -- Purple Devilsaur Mount
    [146829] = true, -- White Devilsaur Mount
}

local MODEL_OPTS_BY_ID = {}
for _, entry in ipairs(CLASSIC_CREATURES) do
    if
        entry.camDistance ~= nil
        or entry.portraitZoom ~= nil
        or entry.facing ~= nil
        or entry.posX ~= nil
        or entry.posY ~= nil
        or entry.posZ ~= nil
    then
        MODEL_OPTS_BY_ID[entry.displayID] = {
            camDistance = entry.camDistance,
            portraitZoom = entry.portraitZoom,
            facing = entry.facing,
            posX = entry.posX,
            posY = entry.posY,
            posZ = entry.posZ,
        }
    end
end

---@class MatchcraftCreature
---@field displayID integer
---@field name string
---@field portraitZoom? number
---@field camDistance? number
---@field facing? number
---@field posX? number
---@field posY? number
---@field posZ? number

---@class MatchcraftDeckInfo
---@field key string
---@field label string
---@field shortLabel string
---@field desc string

---@class MatchcraftCreatures
local Creatures = {}
ns.Matchcraft.Creatures = Creatures

local decks = {}
local decksByKey = {}
local poolsByKey = {}
local mountsLoaded = false
local bossesLoaded = false
local baseLoaded = false

local DECK_KEYS = {
    classic = { label = "DECK_CLASSIC_LABEL", short = "DECK_CLASSIC_SHORT", desc = "DECK_CLASSIC_DESC" },
    mounts = { label = "DECK_MOUNTS_LABEL", short = "DECK_MOUNTS_SHORT", desc = "DECK_MOUNTS_DESC" },
    bosses = { label = "DECK_BOSSES_LABEL", short = "DECK_BOSSES_SHORT", desc = "DECK_BOSSES_DESC" },
}

local function RegisterDeck(key, label, shortLabel, desc, entries)
    if not entries or #entries == 0 then return end
    poolsByKey[key] = entries
    if not decksByKey[key] then
        local info = {
            key = key,
            label = label,
            shortLabel = shortLabel,
            desc = desc,
        }
        decksByKey[key] = info
        decks[#decks + 1] = info
    end
end

local function LoadMounts()
    if mountsLoaded then return end
    mountsLoaded = true
    if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID and C_MountJournal.GetMountInfoExtraByID) then
        return
    end

    local okIds, mountIDs = pcall(C_MountJournal.GetMountIDs)
    if not okIds or type(mountIDs) ~= "table" then return end

    local list, seen = {}, {}
    for _, mountID in ipairs(mountIDs) do
        local okInfo, name = pcall(C_MountJournal.GetMountInfoByID, mountID)
        local okExtra, displayID = pcall(C_MountJournal.GetMountInfoExtraByID, mountID)
        if
            okInfo
            and okExtra
            and type(name) == "string"
            and name ~= ""
            and type(displayID) == "number"
            and displayID > 0
            and not EXCLUDED_MOUNT_DISPLAY_IDS[displayID]
            and not name:lower():find("devilsaur mount", 1, true)
            and not seen[displayID]
        then
            seen[displayID] = true
            list[#list + 1] = { displayID = displayID, name = name }
            if #list >= MAX_POOL_SIZE then break end
        end
    end

    if #list >= MIN_EXTRA_DECK_SIZE then RegisterDeck("mounts", L.DECK_MOUNTS_LABEL, L.DECK_MOUNTS_SHORT, L.DECK_MOUNTS_DESC, list) end
end

local function CollectInstanceBosses(instanceID, list, seen)
    if not pcall(EJ_SelectInstance, instanceID) then return end
    local eIdx = 1
    while eIdx <= 20 and #list < MAX_POOL_SIZE do
        local okEnc, _, _, encounterID = pcall(EJ_GetEncounterInfoByIndex, eIdx, instanceID)
        if not okEnc or not encounterID then break end
        local okC, _, name, _, displayInfo = pcall(EJ_GetCreatureInfo, 1, encounterID)
        if okC and type(name) == "string" and name ~= "" and type(displayInfo) == "number" and displayInfo > 0 and not seen[displayInfo] then
            seen[displayInfo] = true
            list[#list + 1] = { displayID = displayInfo, name = name }
        end
        eIdx = eIdx + 1
    end
end

local function CollectTierBosses(tier, list, seen)
    if not pcall(EJ_SelectTier, tier) then return end
    for isRaid = 1, 0, -1 do
        if #list >= MAX_POOL_SIZE then break end
        local idx = 1
        while idx <= 100 and #list < MAX_POOL_SIZE do
            local okInst, instanceID = pcall(EJ_GetInstanceByIndex, idx, isRaid == 1)
            if not okInst or not instanceID then break end
            CollectInstanceBosses(instanceID, list, seen)
            idx = idx + 1
        end
    end
end

local function LoadBosses()
    if bossesLoaded then return end
    if
        not (EJ_GetNumTiers and EJ_SelectTier and EJ_GetInstanceByIndex and EJ_SelectInstance and EJ_GetEncounterInfoByIndex and EJ_GetCreatureInfo)
    then
        bossesLoaded = true
        return
    end
    -- Skip scanning while the player has Encounter Journal open to avoid clobbering their UI state.
    if EncounterJournal and EncounterJournal.IsShown and EncounterJournal:IsShown() then return end

    local okTiers, numTiers = pcall(EJ_GetNumTiers)
    if not okTiers or not numTiers or numTiers <= 0 then
        bossesLoaded = true
        return
    end
    local prevTier = EJ_GetCurrentTier and EJ_GetCurrentTier() or nil
    local prevInst = EJ_GetCurrentInstance and EJ_GetCurrentInstance() or nil

    local list, seen = {}, {}
    for tier = 1, numTiers do
        if #list >= MAX_POOL_SIZE then break end
        CollectTierBosses(tier, list, seen)
    end

    if prevTier and prevTier > 0 then pcall(EJ_SelectTier, prevTier) end
    if prevInst and prevInst > 0 then pcall(EJ_SelectInstance, prevInst) end
    bossesLoaded = true

    if #list >= MIN_EXTRA_DECK_SIZE then RegisterDeck("bosses", L.DECK_BOSSES_LABEL, L.DECK_BOSSES_SHORT, L.DECK_BOSSES_DESC, list) end
end

local function EnsureBase()
    if not baseLoaded then
        baseLoaded = true
        RegisterDeck("classic", L.DECK_CLASSIC_LABEL, L.DECK_CLASSIC_SHORT, L.DECK_CLASSIC_DESC, CLASSIC_CREATURES)
    end
end

function Creatures.EnsureLoaded()
    EnsureBase()
    LoadMounts()
    LoadBosses()
end

---@return MatchcraftDeckInfo[]
function Creatures.GetDecks()
    Creatures.EnsureLoaded()
    return decks
end

---@param deckKey? string
---@return MatchcraftDeckInfo
function Creatures.GetDeckInfo(deckKey)
    EnsureBase()
    return decksByKey[deckKey] or decksByKey.classic
end

---@param deckKey? string
---@return string
function Creatures.ClampDeck(deckKey)
    Creatures.EnsureLoaded()
    if deckKey and poolsByKey[deckKey] then return deckKey end
    return "classic"
end

---@param deckKey? string
---@return MatchcraftCreature[]
function Creatures.GetDeckEntries(deckKey)
    Creatures.EnsureLoaded()
    local key = Creatures.ClampDeck(deckKey)
    return poolsByKey[key] or {}
end

---@param deckKey? string
---@param numPairs integer
---@param rng? fun(lo: integer, hi: integer): integer
---@return MatchcraftCreature[]
function Creatures.BuildDeck(deckKey, numPairs, rng)
    deckKey = Creatures.ClampDeck(deckKey)
    local pool = poolsByKey[deckKey]

    local indices = {}
    for i = 1, #pool do
        indices[i] = i
    end
    Util.Shuffle(indices, rng)

    local out = {}
    local count = min(numPairs, #indices)
    for i = 1, count do
        local src = pool[indices[i]]
        out[i] = {
            displayID = src.displayID,
            name = src.name,
            portraitZoom = src.portraitZoom,
            camDistance = src.camDistance,
            facing = src.facing,
            posX = src.posX,
            posY = src.posY,
            posZ = src.posZ,
        }
    end
    return out
end

---@param id integer
---@return integer
function Creatures.NormalizeDisplayID(id)
    return DISPLAY_ID_FIXES[id] or id
end

---@param displayID integer|nil
---@return table|nil
function Creatures.GetModelOpts(displayID)
    return displayID and MODEL_OPTS_BY_ID[displayID] or nil
end

---@param displayID integer
---@return string|nil
function Creatures.GetLocalizedName(displayID)
    if not displayID then return nil end
    local key = "CREATURE_" .. tostring(displayID)
    local val = L[key]
    return (val ~= key) and val or nil
end

function Creatures.RefreshLocale()
    for _, entry in ipairs(CLASSIC_CREATURES) do
        entry.name = Creatures.GetLocalizedName(entry.displayID) or entry.name
    end
    for key, info in pairs(decksByKey) do
        local keys = DECK_KEYS[key]
        if keys then
            info.label = L[keys.label]
            info.shortLabel = L[keys.short]
            info.desc = L[keys.desc]
        end
    end
end

if ns.Locale and ns.Locale.OnChange then ns.Locale.OnChange(Creatures.RefreshLocale) end
