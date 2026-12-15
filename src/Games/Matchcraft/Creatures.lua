-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- MatchcraftCreatures: Catalog of 3D NPCs, creatures, mounts, and bosses by DisplayID.

local _, ns = ...

local min = math.min

local Util = ns.Util

local MAX_POOL_SIZE = 120
local MIN_EXTRA_DECK_SIZE = 10

local CLASSIC_CREATURES = {
    { displayID = 11121, name = "Ragnaros" },
    { displayID = 8570, name = "Onyxia" },
    { displayID = 384, name = "Hogger" },
    { displayID = 441, name = "Murloc" },
    { displayID = 169, name = "Infernal" },
    { displayID = 1132, name = "Voidwalker" },
    { displayID = 4527, name = "Thrall" },
    { displayID = 11657, name = "Sylvanas" },
    { displayID = 15945, name = "Kel'Thuzad" },
    { displayID = 11380, name = "Nefarian" },
    { displayID = 2029, name = "VanCleef" },
    { displayID = 12818, name = "Abomination" },
    { displayID = 365, name = "Kobold" },
    { displayID = 525, name = "Water Elemental" },
    { displayID = 12168, name = "Core Hound" },
    { displayID = 416, name = "Imp" },
    { displayID = 856, name = "Sheep" },
    { displayID = 304, name = "Chicken" },
    { displayID = 414, name = "Ghoul" },
}

-- Remaps broken or changed creature DisplayIDs in legacy saved sessions to valid Classic IDs.
local DISPLAY_ID_FIXES = {
    [16634] = 1132,
    [15318] = 11657,
    [5369] = 304,
}

ns.Matchcraft = ns.Matchcraft or {}

---@class MatchcraftCreature
---@field displayID integer
---@field name string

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
        if okInfo and okExtra and type(name) == "string" and name ~= "" and type(displayID) == "number" and displayID > 0 and not seen[displayID] then
            seen[displayID] = true
            list[#list + 1] = { displayID = displayID, name = name }
            if #list >= MAX_POOL_SIZE then break end
        end
    end

    if #list >= MIN_EXTRA_DECK_SIZE then RegisterDeck("mounts", "Mounts", "Mounts", "3D mounts from the Azeroth Mount Journal.", list) end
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

    if #list >= MIN_EXTRA_DECK_SIZE then RegisterDeck("bosses", "Bosses", "Bosses", "3D dungeon and raid bosses across Azeroth.", list) end
end

local function EnsureBase()
    if not baseLoaded then
        baseLoaded = true
        RegisterDeck("classic", "Classic Cast", "Classic", "Iconic Classic bosses, monsters, and critters.", CLASSIC_CREATURES)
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
        }
    end
    return out
end

---@param id integer
---@return integer
function Creatures.NormalizeDisplayID(id)
    return DISPLAY_ID_FIXES[id] or id
end
