-- Tilecraft: Catalog of full-brightness WoW loading screens using verified FileDataIDs.
-- Version-gated by client TOC version so only assets shipped in the running client are shown.

local _, ns = ...

ns.Tilecraft = ns.Tilecraft or {}
local ArtCatalog = {}
ns.Tilecraft.ArtCatalog = ArtCatalog

local LOADING_SCREENS = {
    -- Classic (4:3)
    { file = 131839, title = "Eastern Kingdoms",        category = "Classic",              kind = "Continent",    minToc = 0,      wide = false },
    { file = 131848, title = "Kalimdor",                category = "Classic",              kind = "Continent",    minToc = 0,      wide = false },
    { file = 131833, title = "The Deadmines",           category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131851, title = "Molten Core",             category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131827, title = "Blackwing Lair",          category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131818, title = "Ruins of Ahn'Qiraj",      category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131819, title = "Temple of Ahn'Qiraj",     category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131854, title = "Naxxramas",               category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131886, title = "Zul'Gurub",               category = "Classic",              kind = "Raid",         minToc = 0,      wide = false },
    { file = 131852, title = "Scarlet Monastery",       category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131869, title = "Shadowfang Keep",         category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131885, title = "Zul'Farrak",              category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131835, title = "Dire Maul",               category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131850, title = "Maraudon",                category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131876, title = "Uldaman",                 category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131882, title = "Wailing Caverns",         category = "Classic",              kind = "Dungeon",      minToc = 0,      wide = false },
    { file = 131883, title = "Warsong Gulch",           category = "Classic",              kind = "Battleground", minToc = 0,      wide = false },
    { file = 131820, title = "Arathi Basin",            category = "Classic",              kind = "Battleground", minToc = 0,      wide = false },

    -- Burning Crusade (4:3)
    { file = 131860, title = "Outland",                 category = "Burning Crusade",      kind = "Continent",    minToc = 20000,  wide = false },
    { file = 131849, title = "Karazhan",                category = "Burning Crusade",      kind = "Raid",         minToc = 20000,  wide = false },
    { file = 131826, title = "Black Temple",            category = "Burning Crusade",      kind = "Raid",         minToc = 20000,  wide = false },
    { file = 131873, title = "Sunwell Plateau",         category = "Burning Crusade",      kind = "Raid",         minToc = 20000,  wide = false },
    { file = 131875, title = "Tempest Keep",            category = "Burning Crusade",      kind = "Raid",         minToc = 20000,  wide = false },
    { file = 131830, title = "Caverns of Time",         category = "Burning Crusade",      kind = "Dungeon",      minToc = 20000,  wide = false },
    { file = 131847, title = "Mount Hyjal",             category = "Burning Crusade",      kind = "Raid",         minToc = 20000,  wide = false },

    -- Wrath of the Lich King (4:3)
    { file = 131858, title = "Northrend",               category = "Wrath of the Lich King", kind = "Continent",  minToc = 30000,  wide = false },
    { file = 318964, title = "Icecrown Citadel",        category = "Wrath of the Lich King", kind = "Raid",       minToc = 30000,  wide = false },
    { file = 131879, title = "Ulduar",                  category = "Wrath of the Lich King", kind = "Raid",       minToc = 30000,  wide = false },
    { file = 236062, title = "The Eye of Eternity",     category = "Wrath of the Lich King", kind = "Raid",       minToc = 30000,  wide = false },
    { file = 236065, title = "Wintergrasp",             category = "Wrath of the Lich King", kind = "Zone",       minToc = 30000,  wide = false },
    { file = 310729, title = "Trial of the Crusader",   category = "Wrath of the Lich King", kind = "Raid",       minToc = 30000,  wide = false },
    { file = 365622, title = "The Ruby Sanctum",        category = "Wrath of the Lich King", kind = "Raid",       minToc = 30000,  wide = false },

    -- Cataclysm (4:3)
    { file = 514270, title = "Firelands",               category = "Cataclysm",            kind = "Raid",         minToc = 40000,  wide = false },
    { file = 402550, title = "The Vortex Pinnacle",     category = "Cataclysm",            kind = "Dungeon",      minToc = 40000,  wide = false },
    { file = 400719, title = "Halls of Origination",    category = "Cataclysm",            kind = "Dungeon",      minToc = 40000,  wide = false },
    { file = 512032, title = "The Maelstrom",           category = "Cataclysm",            kind = "Zone",         minToc = 40000,  wide = false },
    { file = 534166, title = "Darkmoon Island",         category = "Cataclysm",            kind = "Zone",         minToc = 40000,  wide = false },
    { file = 534812, title = "Dragon Soul",             category = "Cataclysm",            kind = "Raid",         minToc = 40000,  wide = false },
    { file = 535281, title = "Well of Eternity",        category = "Cataclysm",            kind = "Dungeon",      minToc = 40000,  wide = false },

    -- Mists of Pandaria (4:3)
    { file = 651944, title = "Pandaria",                category = "Mists of Pandaria",    kind = "Continent",    minToc = 50000,  wide = false },
    { file = 574578, title = "The Wandering Isle",      category = "Mists of Pandaria",    kind = "Zone",         minToc = 50000,  wide = false },
    { file = 613546, title = "The Jade Forest",         category = "Mists of Pandaria",    kind = "Zone",         minToc = 50000,  wide = false },
    { file = 633149, title = "Temple of the Jade Serpent", category = "Mists of Pandaria", kind = "Dungeon",      minToc = 50000,  wide = false },
    { file = 633156, title = "Stormstout Brewery",      category = "Mists of Pandaria",    kind = "Dungeon",      minToc = 50000,  wide = false },
    { file = 643909, title = "Terrace of Endless Spring", category = "Mists of Pandaria",  kind = "Raid",         minToc = 50000,  wide = false },
    { file = 903869, title = "Siege of Orgrimmar",      category = "Mists of Pandaria",    kind = "Raid",         minToc = 50000,  wide = false },

    -- Warlords of Draenor (4:3)
    { file = 1035008, title = "Draenor",                category = "Warlords of Draenor",  kind = "Continent",    minToc = 60000,  wide = false },
    { file = 1033900, title = "Skyreach",               category = "Warlords of Draenor",  kind = "Dungeon",      minToc = 60000,  wide = false },
    { file = 1060205, title = "The Everbloom",          category = "Warlords of Draenor",  kind = "Dungeon",      minToc = 60000,  wide = false },
    { file = 1099378, title = "Alliance Garrison",      category = "Warlords of Draenor",  kind = "Zone",         minToc = 60000,  wide = false },
    { file = 1086951, title = "Horde Garrison",         category = "Warlords of Draenor",  kind = "Zone",         minToc = 60000,  wide = false },

    -- Legion (16:9)
    { file = 1446595, title = "Broken Isles",           category = "Legion",               kind = "Continent",    minToc = 70000,  wide = true },
    { file = 1454826, title = "Halls of Valor",         category = "Legion",               kind = "Dungeon",      minToc = 70000,  wide = true },
    { file = 1476725, title = "Emerald Dreamway",       category = "Legion",               kind = "Zone",         minToc = 70000,  wide = true },
    { file = 1448532, title = "The Nighthold",          category = "Legion",               kind = "Raid",         minToc = 70000,  wide = true },
    { file = 1537272, title = "Return to Karazhan",     category = "Legion",               kind = "Dungeon",      minToc = 70000,  wide = true },
    { file = 1615560, title = "Tomb of Sargeras",       category = "Legion",               kind = "Raid",         minToc = 70000,  wide = true },
    { file = 1719502, title = "Eredath",                category = "Legion",               kind = "Zone",         minToc = 70000,  wide = true },

    -- Battle for Azeroth (16:9)
    { file = 2143605, title = "Kul Tiras",              category = "Battle for Azeroth",   kind = "Continent",    minToc = 80000,  wide = true },
    { file = 2143606, title = "Zandalar",               category = "Battle for Azeroth",   kind = "Continent",    minToc = 80000,  wide = true },
    { file = 2125650, title = "Freehold",               category = "Battle for Azeroth",   kind = "Dungeon",      minToc = 80000,  wide = true },
    { file = 2103733, title = "Shrine of the Storm",    category = "Battle for Azeroth",   kind = "Dungeon",      minToc = 80000,  wide = true },
    { file = 2068775, title = "Siege of Boralus",       category = "Battle for Azeroth",   kind = "Dungeon",      minToc = 80000,  wide = true },
    { file = 3005251, title = "Mechagon",               category = "Battle for Azeroth",   kind = "Zone",         minToc = 80000,  wide = true },
    { file = 3008537, title = "Nazjatar",               category = "Battle for Azeroth",   kind = "Zone",         minToc = 80000,  wide = true },

    -- Shadowlands (16:9)
    { file = 3807424, title = "Shadowlands",            category = "Shadowlands",          kind = "Continent",    minToc = 90000,  wide = true },
    { file = 3621966, title = "Spires of Ascension",    category = "Shadowlands",          kind = "Dungeon",      minToc = 90000,  wide = true },
    { file = 3642564, title = "Mists of Tirna Scithe",  category = "Shadowlands",          kind = "Dungeon",      minToc = 90000,  wide = true },
    { file = 3582016, title = "Castle Nathria",         category = "Shadowlands",          kind = "Raid",         minToc = 90000,  wide = true },
    { file = 4179243, title = "Tazavesh",               category = "Shadowlands",          kind = "Dungeon",      minToc = 90000,  wide = true },
    { file = 4370748, title = "Zereth Mortis",          category = "Shadowlands",          kind = "Zone",         minToc = 90000,  wide = true },

    -- Dragonflight (16:9)
    { file = 4669853, title = "Dragon Isles",           category = "Dragonflight",         kind = "Continent",    minToc = 100000, wide = true },
    { file = 4550300, title = "Ruby Life Pools",        category = "Dragonflight",         kind = "Dungeon",      minToc = 100000, wide = true },
    { file = 4550301, title = "Algeth'ar Academy",      category = "Dragonflight",         kind = "Dungeon",      minToc = 100000, wide = true },
    { file = 4566643, title = "The Azure Vault",        category = "Dragonflight",         kind = "Dungeon",      minToc = 100000, wide = true },
    { file = 5344997, title = "Emerald Dream",          category = "Dragonflight",         kind = "Zone",         minToc = 100000, wide = true },
    { file = 5409944, title = "Amirdrassil",            category = "Dragonflight",         kind = "Raid",         minToc = 100000, wide = true },
    { file = 5211661, title = "Dawn of the Infinite",   category = "Dragonflight",         kind = "Dungeon",      minToc = 100000, wide = true },

    -- The War Within (16:9)
    { file = 5899485, title = "Khaz Algar",             category = "The War Within",       kind = "Continent",    minToc = 110000, wide = true },
    { file = 5932344, title = "Hallowfall",             category = "The War Within",       kind = "Zone",         minToc = 110000, wide = true },
    { file = 5779652, title = "The Dawnbreaker",        category = "The War Within",       kind = "Dungeon",      minToc = 110000, wide = true },
    { file = 5874076, title = "Priory of the Sacred Flame", category = "The War Within",   kind = "Dungeon",      minToc = 110000, wide = true },
    { file = 5863045, title = "Cinderbrew Meadery",     category = "The War Within",       kind = "Dungeon",      minToc = 110000, wide = true },
    { file = 6392587, title = "Undermine",              category = "The War Within",       kind = "Zone",         minToc = 110000, wide = true },

    -- Midnight (16:9)
    { file = 7377860, title = "Elwynn Forest",          category = "Midnight",             kind = "Zone",         minToc = 120000, wide = true },
    { file = 7490877, title = "Orgrimmar",              category = "Midnight",             kind = "Zone",         minToc = 120000, wide = true },
    { file = 7266211, title = "Windrunner Spire",       category = "Midnight",             kind = "Dungeon",      minToc = 120000, wide = true },
    { file = 7354407, title = "Lightbloom",             category = "Midnight",             kind = "Dungeon",      minToc = 120000, wide = true },
    { file = 7385003, title = "Harandar",               category = "Midnight",             kind = "Zone",         minToc = 120000, wide = true },
    { file = 7439363, title = "Magisters' Terrace",     category = "Midnight",             kind = "Dungeon",      minToc = 120000, wide = true },
}

local catalog = {}
local byKey = {}
local categories = { "All" }
local categorySet = { ["All"] = true }
local loaded = false

local function AddCategory(cat)
    if cat and cat ~= "" and not categorySet[cat] then
        categorySet[cat] = true
        categories[#categories + 1] = cat
    end
end

function ArtCatalog.EnsureLoaded()
    if loaded then
        return catalog
    end
    loaded = true

    local tocVersion = (GetBuildInfo and select(4, GetBuildInfo())) or 0
    for _, item in ipairs(LOADING_SCREENS) do
        if tocVersion >= (item.minToc or 0) then
            local key = "ls:" .. tostring(item.file)
            if not byKey[key] then
                -- Crop center 1:1 square: 4:3 keeps middle 0.75 width (0.125..0.875);
                -- 16:9 keeps middle 9/16 = 0.5625 width (0.21875..0.78125).
                local u0 = item.wide and 0.21875 or 0.125
                local u1 = item.wide and 0.78125 or 0.875
                local entry = {
                    key = key,
                    title = item.title,
                    category = item.category,
                    kind = item.kind,
                    file = item.file,
                    u0 = u0,
                    u1 = u1,
                    v0 = 0,
                    v1 = 1,
                }
                byKey[key] = entry
                catalog[#catalog + 1] = entry
                AddCategory(item.category)
            end
        end
    end

    return catalog
end

function ArtCatalog.GetCategories()
    ArtCatalog.EnsureLoaded()
    return categories
end

function ArtCatalog.GetFiltered(category)
    ArtCatalog.EnsureLoaded()
    if not category or category == "" or category == "All" then
        return catalog
    end
    local out = {}
    for _, entry in ipairs(catalog) do
        if entry.category == category then
            out[#out + 1] = entry
        end
    end
    -- Fall back to full catalog if a category yields no matches on this client version.
    if #out == 0 then
        return catalog
    end
    return out
end

function ArtCatalog.GetByKey(key)
    ArtCatalog.EnsureLoaded()
    if not key then return nil end
    return byKey[key]
end

function ArtCatalog.GetRandom(category, excludeKey)
    local list = ArtCatalog.GetFiltered(category)
    if #list == 0 then return nil end
    if #list == 1 then return list[1] end
    for _ = 1, 8 do
        local pick = list[math.random(1, #list)]
        if pick.key ~= excludeKey then
            return pick
        end
    end
    for _, pick in ipairs(list) do
        if pick.key ~= excludeKey then
            return pick
        end
    end
    return list[1]
end

function ArtCatalog.GetAdjacent(category, currentKey, delta)
    local list = ArtCatalog.GetFiltered(category)
    if #list == 0 then return nil end
    local curIdx = 1
    for i, entry in ipairs(list) do
        if entry.key == currentKey then
            curIdx = i
            break
        end
    end
    local nextIdx = ((curIdx - 1 + (delta or 1)) % #list) + 1
    return list[nextIdx]
end

function ArtCatalog.GetTutorialArt()
    ArtCatalog.EnsureLoaded()
    return byKey["ls:4669853"] or byKey["ls:131839"] or catalog[1]
end
