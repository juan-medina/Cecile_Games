-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Util: Shared pure-Lua utilities, state constants, easing curves, and media path helpers.

local ADDON, ns = ...

local floor = math.floor
local max = math.max
local random = math.random
local sin = math.sin
local sort = table.sort
local remove = table.remove

---@enum GamesState
ns.STATE = {
    IDLE = "IDLE",
    PLAYING = "PLAYING",
    WON = "WON",
    LOST = "LOST",
    FINISHED = "FINISHED",
    TUTORIAL_DONE = "TUTORIAL_DONE",
    TUTORIAL_RETRY = "TUTORIAL_RETRY",
}

---@class GamesEase
---@field OutQuad fun(t: number): number
---@field OutCubic fun(t: number): number
---@field InQuad fun(t: number): number
---@field Smooth fun(t: number): number
---@field Pulse fun(t: number, speed?: number, base?: number, amp?: number): number
---@field FadeTail fun(p: number, holdFrac?: number): number

---@class GamesUtil
---@field Ease GamesEase
local Util = {}
ns.Util = Util

Util.Ease = {
    OutQuad = function(t)
        local inv = 1 - t
        return 1 - inv * inv
    end,
    OutCubic = function(t)
        local inv = 1 - t
        return 1 - inv * inv * inv
    end,
    InQuad = function(t)
        return t * t
    end,
    Smooth = function(t)
        return t * t * (3 - 2 * t)
    end,
    Pulse = function(t, speed, base, amp)
        return (base or 0.5) + (amp or 0.35) * sin(t * (speed or 6))
    end,
    FadeTail = function(p, holdFrac)
        holdFrac = holdFrac or 0.60
        if p <= holdFrac then return 1 end
        return max(0, 1 - (p - holdFrac) / max(0.001, 1 - holdFrac))
    end,
}

---@param v number
---@param lo number
---@param hi number
---@return number
function Util.Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

---@param v any
---@param default? number
---@param lo? number
---@param hi? number
---@return number
function Util.ClampInt(v, default, lo, hi)
    local n = floor(tonumber(v) or default or 0)
    if lo ~= nil and n < lo then return lo end
    if hi ~= nil and n > hi then return hi end
    return n
end

---@generic T
---@param v any
---@param validMap table<any, boolean>
---@param default T
---@return T
function Util.ClampEnum(v, validMap, default)
    if v ~= nil and validMap[v] then return v end
    return default
end

---@generic T
---@param list T[]
---@param rng? fun(lo: integer, hi: integer): integer
---@return T[]
function Util.Shuffle(list, rng)
    local rand = rng or random
    for i = #list, 2, -1 do
        local j = rand(1, i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

---@param seconds? number
---@return string
function Util.FormatTime(seconds)
    local total = max(0, floor(seconds or 0))
    local mins = floor(total / 60)
    local secs = total % 60
    return ("%02d:%02d"):format(mins, secs)
end

---@generic T
---@param list T[]
---@param entry T
---@param cmp? fun(a: T, b: T): boolean
---@param maxN? integer
---@return T[]
function Util.InsertTopN(list, entry, cmp, maxN)
    maxN = maxN or 5
    list[#list + 1] = entry
    sort(list, cmp)
    while #list > maxN do
        remove(list)
    end
    return list
end

---@param gameFolder string
---@return fun(name: string): string
function Util.MediaPath(gameFolder)
    local prefix = "Interface\\AddOns\\" .. ADDON .. "\\Games\\" .. gameFolder .. "\\media\\"
    return function(name)
        return prefix .. name .. ".tga"
    end
end
