-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GlyphcraftPuzzles: Pure-Lua 5.1 curated Azeroth Nonogram puzzle pack (5x5, 10x10, 15x15).

local _, ns = ...

ns.Glyphcraft = ns.Glyphcraft or {}
local L = ns.Glyphcraft.L

---@class GlyphcraftPuzzle
---@field id string
---@field size integer
---@field nameKey string
---@field icon any
---@field color number[]
---@field rows string[]

---@class GlyphcraftPuzzles
local Puzzles = {}
ns.Glyphcraft.Puzzles = Puzzles

Puzzles.SIZES = { 5, 10, 15 }
Puzzles.DEFAULT_SIZE = 5
Puzzles.LOCKED_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local VALID_SIZES = {
    [5] = true,
    [10] = true,
    [15] = true,
}

---@type GlyphcraftPuzzle[]
local ALL_PUZZLES = {
    -- 5x5 Pack ---------------------------------------------------------------------------
    {
        id = "5_hearthstone",
        size = 5,
        nameKey = "PUZ_5_HEARTHSTONE",
        icon = "Interface\\Icons\\INV_Misc_Rune_01",
        color = { 0.22, 0.90, 0.92 },
        rows = {
            "..#..",
            ".###.",
            "##.##",
            ".###.",
            "..#..",
        },
    },
    {
        id = "5_sword",
        size = 5,
        nameKey = "PUZ_5_SWORD",
        icon = "Interface\\Icons\\INV_Sword_04",
        color = { 0.68, 0.84, 0.98 },
        rows = {
            "..#..",
            ".###.",
            ".###.",
            "#####",
            "..#..",
        },
    },
    {
        id = "5_potion",
        size = 5,
        nameKey = "PUZ_5_POTION",
        icon = "Interface\\Icons\\INV_Potion_54",
        color = { 0.96, 0.34, 0.38 },
        rows = {
            "..#..",
            ".###.",
            "#####",
            "#####",
            ".###.",
        },
    },
    {
        id = "5_shield",
        size = 5,
        nameKey = "PUZ_5_SHIELD",
        icon = "Interface\\Icons\\INV_Shield_04",
        color = { 0.36, 0.68, 0.98 },
        rows = {
            "#####",
            "#####",
            "#####",
            ".###.",
            "..#..",
        },
    },
    {
        id = "5_crown",
        size = 5,
        nameKey = "PUZ_5_CROWN",
        icon = "Interface\\Icons\\INV_Crown_01",
        color = { 0.96, 0.78, 0.24 },
        rows = {
            "#.#.#",
            "#####",
            "#####",
            "#####",
            ".###.",
        },
    },
    {
        id = "5_candle",
        size = 5,
        nameKey = "PUZ_5_CANDLE",
        icon = "Interface\\Icons\\INV_Misc_Candle_02",
        color = { 1.00, 0.68, 0.28 },
        rows = {
            "..#..",
            ".....",
            ".###.",
            ".###.",
            "#####",
        },
    },
    {
        id = "5_gem",
        size = 5,
        nameKey = "PUZ_5_GEM",
        icon = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01",
        color = { 0.38, 0.72, 1.00 },
        rows = {
            "..#..",
            ".#.##",
            "##.##",
            ".###.",
            "..#..",
        },
    },
    {
        id = "5_key",
        size = 5,
        nameKey = "PUZ_5_KEY",
        icon = "Interface\\Icons\\INV_Misc_Key_03",
        color = { 0.96, 0.80, 0.30 },
        rows = {
            ".###.",
            ".#.#.",
            ".###.",
            "..#..",
            "..##.",
        },
    },
    {
        id = "5_axe",
        size = 5,
        nameKey = "PUZ_5_AXE",
        icon = "Interface\\Icons\\INV_Axe_04",
        color = { 0.88, 0.42, 0.34 },
        rows = {
            ".##..",
            "#####",
            ".###.",
            "..#..",
            "..#..",
        },
    },
    {
        id = "5_helm",
        size = 5,
        nameKey = "PUZ_5_HELM",
        icon = "Interface\\Icons\\INV_Helmet_03",
        color = { 0.72, 0.80, 0.90 },
        rows = {
            ".###.",
            "#####",
            "#.#.#",
            "#####",
            ".#.#.",
        },
    },

    -- 10x10 Pack -------------------------------------------------------------------------
    {
        id = "10_hearthstone",
        size = 10,
        nameKey = "PUZ_10_HEARTHSTONE",
        icon = "Interface\\Icons\\INV_Misc_Rune_01",
        color = { 0.22, 0.92, 0.94 },
        rows = {
            "...####...",
            "..######..",
            ".###..###.",
            "###.##.###",
            "##..##..##",
            "##.####.##",
            "###.##.###",
            ".###..###.",
            "..######..",
            "...####...",
        },
    },
    {
        id = "10_murloc",
        size = 10,
        nameKey = "PUZ_10_MURLOC",
        icon = 134170,
        color = { 0.30, 0.92, 0.56 },
        rows = {
            "....##....",
            "..######..",
            ".########.",
            "##..##..##",
            "##.#..#.##",
            "##########",
            ".#.####.#.",
            ".########.",
            "..##..##..",
            ".###..###.",
        },
    },
    {
        id = "10_frostmourne",
        size = 10,
        nameKey = "PUZ_10_FROSTMOURNE",
        icon = "Interface\\Icons\\INV_Sword_39",
        color = { 0.42, 0.84, 1.00 },
        rows = {
            "....##....",
            "...####...",
            "...####...",
            "...####...",
            "...####...",
            "...####...",
            ".########.",
            "##########",
            "....##....",
            "...####...",
        },
    },
    {
        id = "10_horde",
        size = 10,
        nameKey = "PUZ_10_HORDE",
        icon = "Interface\\Icons\\INV_BannerPVP_01",
        color = { 0.96, 0.32, 0.28 },
        rows = {
            "...####...",
            ".########.",
            "##..##..##",
            "##.####.##",
            "#.######.#",
            "#.######.#",
            "##.####.##",
            ".#..##..#.",
            "..######..",
            "...####...",
        },
    },
    {
        id = "10_alliance",
        size = 10,
        nameKey = "PUZ_10_ALLIANCE",
        icon = "Interface\\Icons\\INV_BannerPVP_02",
        color = { 0.34, 0.68, 1.00 },
        rows = {
            "##########",
            "##########",
            "##.####.##",
            "##......##",
            "##.####.##",
            "##.####.##",
            ".##....##.",
            ".########.",
            "..######..",
            "....##....",
        },
    },
    {
        id = "10_chest",
        size = 10,
        nameKey = "PUZ_10_CHEST",
        icon = "Interface\\Icons\\INV_Box_01",
        color = { 0.94, 0.76, 0.28 },
        rows = {
            "..######..",
            ".########.",
            "##########",
            "##########",
            "....##....",
            "##########",
            "##..##..##",
            "##########",
            "##########",
            ".########.",
        },
    },
    {
        id = "10_dragon",
        size = 10,
        nameKey = "PUZ_10_DRAGON",
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
        color = { 0.98, 0.44, 0.28 },
        rows = {
            "#........#",
            "##..##..##",
            ".########.",
            ".##.##.##.",
            "##########",
            "..######..",
            "..##..##..",
            ".########.",
            "..######..",
            "....##....",
        },
    },
    {
        id = "10_wolf",
        size = 10,
        nameKey = "PUZ_10_WOLF",
        icon = 132203,
        color = { 0.74, 0.80, 0.88 },
        rows = {
            ".#......#.",
            ".##....##.",
            ".########.",
            "##.####.##",
            "##########",
            ".########.",
            "..######..",
            "..##..##..",
            "...####...",
            "....##....",
        },
    },
    {
        id = "10_mug",
        size = 10,
        nameKey = "PUZ_10_MUG",
        icon = "Interface\\Icons\\INV_Drink_05",
        color = { 0.96, 0.74, 0.26 },
        rows = {
            "..######..",
            ".########.",
            ".#######..",
            ".#######.#",
            ".#########",
            ".########.",
            ".#######..",
            ".#######..",
            ".#######..",
            "..#####...",
        },
    },
    {
        id = "10_skull",
        size = 10,
        nameKey = "PUZ_10_SKULL",
        icon = "Interface\\Icons\\INV_Misc_Bone_Skull_01",
        color = { 0.84, 0.90, 0.86 },
        rows = {
            "..######..",
            ".########.",
            "##########",
            "##..##..##",
            "##..##..##",
            "##########",
            ".###..###.",
            "..######..",
            "..#.##.#..",
            "..######..",
        },
    },

    -- 15x15 Pack -------------------------------------------------------------------------
    {
        id = "15_hearthstone",
        size = 15,
        nameKey = "PUZ_15_HEARTHSTONE",
        icon = "Interface\\Icons\\INV_Misc_Rune_01",
        color = { 0.24, 0.94, 0.94 },
        rows = {
            ".....#####.....",
            "...#########...",
            "..###########..",
            ".#####...#####.",
            ".####.####.###.",
            "####.##..##.###",
            "###.##.##.#.###",
            "###.##.##.#.###",
            "###.##....#.###",
            "####.######.###",
            ".####......###.",
            ".#####...#####.",
            "..###########..",
            "...#########...",
            ".....#####.....",
        },
    },
    {
        id = "15_murloc",
        size = 15,
        nameKey = "PUZ_15_MURLOC",
        icon = 134170,
        color = { 0.30, 0.94, 0.58 },
        rows = {
            "......###......",
            "....#######....",
            "...#########...",
            "..###########..",
            ".###..###..###.",
            "###..#...#..###",
            "###..#####..###",
            "###############",
            ".#############.",
            "..#..#####..#..",
            "..###########..",
            "...#########...",
            "...###...###...",
            "..####...####..",
            ".####.....####.",
        },
    },
    {
        id = "15_frostmourne",
        size = 15,
        nameKey = "PUZ_15_FROSTMOURNE",
        icon = "Interface\\Icons\\INV_Sword_39",
        color = { 0.45, 0.86, 1.00 },
        rows = {
            ".......#.......",
            "......###......",
            ".....#####.....",
            ".....#####.....",
            ".....##.##.....",
            ".....#####.....",
            ".....##.##.....",
            ".....#####.....",
            ".....#####.....",
            "..###########..",
            ".#############.",
            "..###.###.###..",
            "......###......",
            "......###......",
            ".....#####.....",
        },
    },
    {
        id = "15_horde",
        size = 15,
        nameKey = "PUZ_15_HORDE",
        icon = "Interface\\Icons\\INV_BannerPVP_01",
        color = { 0.98, 0.32, 0.28 },
        rows = {
            "....#######....",
            "..###########..",
            ".#############.",
            ".###..###..###.",
            "###..#####..###",
            "###.#######.###",
            "##..#######..##",
            "##..###.###..##",
            "###.#######.###",
            "###..#####..###",
            ".###..###..###.",
            "..###.....###..",
            "...#########...",
            "....#######....",
            "......###......",
        },
    },
    {
        id = "15_alliance",
        size = 15,
        nameKey = "PUZ_15_ALLIANCE",
        icon = "Interface\\Icons\\INV_BannerPVP_02",
        color = { 0.36, 0.72, 1.00 },
        rows = {
            "###############",
            "###############",
            "###...###...###",
            "###..#####..###",
            "###.........###",
            "###..#####..###",
            "###..#####..###",
            "###...###...###",
            ".###.......###.",
            ".#############.",
            "..###########..",
            "...#########...",
            "....#######....",
            ".....#####.....",
            "......###......",
        },
    },
    {
        id = "15_sulfuras",
        size = 15,
        nameKey = "PUZ_15_SULFURAS",
        icon = 133067,
        color = { 1.00, 0.60, 0.14 },
        rows = {
            "....#######....",
            "...#########...",
            "..###########..",
            "..###.###.###..",
            "..###########..",
            "...#########...",
            "....#######....",
            "......###......",
            "......###......",
            "......###......",
            "......###......",
            "......###......",
            ".....#####.....",
            "......###......",
            ".....#####.....",
        },
    },
    {
        id = "15_onyxia",
        size = 15,
        nameKey = "PUZ_15_ONYXIA",
        icon = 134155,
        color = { 0.88, 0.34, 0.42 },
        rows = {
            "##...........##",
            "###.........###",
            ".###..###..###.",
            ".#############.",
            "..###.###.###..",
            "..##..###..##..",
            "..###########..",
            "###.#######.###",
            "###############",
            ".#############.",
            "..###.###.###..",
            "...#########...",
            "....##...##....",
            "....#######....",
            ".....#####.....",
        },
    },
    {
        id = "15_thunderfury",
        size = 15,
        nameKey = "PUZ_15_THUNDERFURY",
        icon = 135350,
        color = { 0.46, 0.86, 1.00 },
        rows = {
            ".......#.......",
            "......###......",
            ".....##.##.....",
            ".....##.##.....",
            "....#######....",
            ".....##.##.....",
            ".....##.##.....",
            "....#######....",
            ".....#####.....",
            "..###########..",
            ".###..###..###.",
            "......###......",
            "......###......",
            ".....#####.....",
            "......###......",
        },
    },
    {
        id = "15_portal",
        size = 15,
        nameKey = "PUZ_15_PORTAL",
        icon = "Interface\\Icons\\Spell_Shadow_Teleport",
        color = { 0.64, 0.44, 1.00 },
        rows = {
            "....#######....",
            "...#########...",
            "..###.....###..",
            ".###.#####.###.",
            ".##.##...##.##.",
            ".##.#.###.#.##.",
            ".##.#.###.#.##.",
            ".##.#.###.#.##.",
            ".##.##...##.##.",
            ".###.#####.###.",
            "..##.......##..",
            ".#############.",
            "###############",
            ".#############.",
            "###############",
        },
    },
    {
        id = "15_domination",
        size = 15,
        nameKey = "PUZ_15_DOMINATION",
        icon = "Interface\\Icons\\INV_Crown_02",
        color = { 0.42, 0.78, 1.00 },
        rows = {
            ".#.....#.....#.",
            ".##...###...##.",
            ".###..###..###.",
            ".#############.",
            "..###########..",
            "..###########..",
            "..###..#..###..",
            "..##..###..##..",
            "..###########..",
            "..#####.#####..",
            "..###.....###..",
            "..###.....###..",
            "...##.....##...",
            "...#########...",
            "....#######....",
        },
    },
}

local BY_ID = {}
local BY_SIZE = { [5] = {}, [10] = {}, [15] = {} }
for _, puzzle in ipairs(ALL_PUZZLES) do
    BY_ID[puzzle.id] = puzzle
    local list = BY_SIZE[puzzle.size]
    list[#list + 1] = puzzle
end

---@param size any
---@return integer
function Puzzles.ClampSize(size)
    if type(size) == "number" and VALID_SIZES[size] then return size end
    return Puzzles.DEFAULT_SIZE
end

---@param size any
---@return GlyphcraftPuzzle[]
function Puzzles.GetBySize(size)
    return BY_SIZE[Puzzles.ClampSize(size)]
end

---@param id any
---@return GlyphcraftPuzzle|nil
function Puzzles.GetById(id)
    if type(id) ~= "string" then return nil end
    return BY_ID[id]
end

---@param size any
---@return GlyphcraftPuzzle
function Puzzles.GetDefault(size)
    return BY_SIZE[Puzzles.ClampSize(size)][1]
end

---@param puzzle GlyphcraftPuzzle|nil
---@return integer, integer
function Puzzles.GetIndexInSize(puzzle)
    if not puzzle then return 1, 1 end
    local list = Puzzles.GetBySize(puzzle.size)
    for i, item in ipairs(list) do
        if item.id == puzzle.id then return i, #list end
    end
    return 1, #list
end

---@param puzzle GlyphcraftPuzzle|nil
---@return string
function Puzzles.GetName(puzzle)
    if not puzzle then return "" end
    return (L and L[puzzle.nameKey]) or puzzle.nameKey or puzzle.id
end
