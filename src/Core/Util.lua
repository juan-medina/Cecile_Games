-- Games: Shared pure-Lua utilities, state constants, easing curves, and safe WoW icon/media helpers.

local ADDON, ns = ...

ns.STATE = {
    IDLE = "IDLE",
    PLAYING = "PLAYING",
    WON = "WON",
    LOST = "LOST",
    FINISHED = "FINISHED",
    TUTORIAL_DONE = "TUTORIAL_DONE",
    TUTORIAL_RETRY = "TUTORIAL_RETRY",
}

local Util = {}
ns.Util = Util

Util.QUESTION_MARK_ICON = 134400

function Util.Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function Util.ClampInt(v, default, lo, hi)
    local n = math.floor(tonumber(v) or default or 0)
    if lo ~= nil and n < lo then return lo end
    if hi ~= nil and n > hi then return hi end
    return n
end

function Util.ClampEnum(v, validMap, default)
    if v ~= nil and validMap[v] ~= nil then
        return v
    end
    return default
end

function Util.Shuffle(list, rng)
    local rand = rng or math.random
    for i = #list, 2, -1 do
        local j = rand(1, i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

function Util.FormatTime(seconds)
    local total = math.max(0, math.floor(seconds or 0))
    local mins = math.floor(total / 60)
    local secs = total % 60
    return ("%02d:%02d"):format(mins, secs)
end

function Util.InsertTopN(list, entry, cmp, maxN)
    maxN = maxN or 5
    list[#list + 1] = entry
    table.sort(list, cmp)
    while #list > maxN do
        table.remove(list)
    end
    return list
end

Util.Ease = {
    outQuad = function(t)
        local inv = 1 - t
        return 1 - inv * inv
    end,
    outCubic = function(t)
        local inv = 1 - t
        return 1 - inv * inv * inv
    end,
    inQuad = function(t)
        return t * t
    end,
    smooth = function(t)
        return t * t * (3 - 2 * t)
    end,
    pulse = function(t, speed, base, amp)
        return (base or 0.5) + (amp or 0.35) * math.sin(t * (speed or 6))
    end,
    fadeTail = function(p, holdFrac)
        holdFrac = holdFrac or 0.60
        if p <= holdFrac then return 1 end
        return math.max(0, 1 - (p - holdFrac) / math.max(0.001, 1 - holdFrac))
    end,
}

function Util.GetItemIconSafe(itemID, fallback)
    if itemID then
        local tex = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
        if not tex and GetItemIcon then
            tex = GetItemIcon(itemID)
        end
        if tex and tex ~= Util.QUESTION_MARK_ICON then
            return tex
        end
    end
    return fallback
end

function Util.MediaPath(gameFolder)
    local prefix = "Interface\\AddOns\\" .. ADDON .. "\\Games\\" .. gameFolder .. "\\media\\"
    return function(name)
        return prefix .. name .. ".tga"
    end
end
