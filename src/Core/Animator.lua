-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Animator: Pure-Lua per-board effect list and one-shot delayed callback queue.

local _, ns = ...

local remove = table.remove
local sort = table.sort

---@class GamesAnimatorEffect
---@field update fun(dt: number): boolean
---@field finish? fun()
---@field tag? any

---@class GamesAnimatorTimer
---@field t number
---@field fn fun()
---@field tag? any

---@class GamesAnimator
---@field effects GamesAnimatorEffect[]
---@field timers GamesAnimatorTimer[]
---@field ready GamesAnimatorTimer[]
---@field firing boolean
local Animator = {}
Animator.__index = Animator
ns.Animator = Animator

local function CompareTimer(a, b)
    return a.t < b.t
end

---@return GamesAnimator
function Animator.New()
    return setmetatable({
        effects = {},
        timers = {},
        ready = {},
        firing = false,
    }, Animator)
end

---@param effect GamesAnimatorEffect
---@return GamesAnimatorEffect
function Animator:Add(effect)
    if type(effect) ~= "table" or type(effect.update) ~= "function" then
        error("Games.Animator:Add expected an effect table with an update function", 2)
    end
    self.effects[#self.effects + 1] = effect
    return effect
end

-- Schedules fn to run after delay seconds. Optional tag allows cancellation.
---@param delay number|nil
---@param fn fun()
---@param tag? any
function Animator:After(delay, fn, tag)
    if type(fn) ~= "function" then error("Games.Animator:After expected a callback function", 2) end
    local d = (delay and delay > 0) and delay or 0
    self.timers[#self.timers + 1] = { t = d, fn = fn, tag = tag }
end

---@param tag any
function Animator:CancelTag(tag)
    if tag == nil then return end
    for i = #self.timers, 1, -1 do
        if self.timers[i].tag == tag then remove(self.timers, i) end
    end
    for i = #self.effects, 1, -1 do
        if self.effects[i].tag == tag then remove(self.effects, i) end
    end
end

---@param tag any
---@return boolean
function Animator:HasTag(tag)
    if tag == nil then return false end
    for i = 1, #self.timers do
        if self.timers[i].tag == tag then return true end
    end
    for i = 1, #self.effects do
        if self.effects[i].tag == tag then return true end
    end
    return false
end

---@return boolean
function Animator:HasTimers()
    return #self.timers > 0
end

---@return boolean
function Animator:HasEffects()
    return #self.effects > 0
end

---@return boolean
function Animator:Busy()
    return #self.effects > 0 or #self.timers > 0
end

---@param dt number
function Animator:Update(dt)
    if #self.timers > 0 then
        local ready = self.firing and {} or self.ready
        local count = 0
        for i = #self.timers, 1, -1 do
            local entry = self.timers[i]
            entry.t = entry.t - dt
            if entry.t <= 0 then
                remove(self.timers, i)
                count = count + 1
                ready[count] = entry
            end
        end
        if count > 0 then
            local prevFiring = self.firing
            self.firing = true
            -- Fire in reverse removal order (chronological insertion order).
            for i = count, 1, -1 do
                local entry = ready[i]
                ready[i] = nil
                entry.fn()
            end
            self.firing = prevFiring
        end
    end

    for i = #self.effects, 1, -1 do
        if self.effects[i].update(dt) then remove(self.effects, i) end
    end
end

-- Fast-forwards every active effect (calling finish) and drains timers in chronological order.
function Animator:FinishAll()
    for _ = 1, 64 do
        if #self.effects == 0 and #self.timers == 0 then break end
        if #self.effects > 0 then
            local batch = self.effects
            self.effects = {}
            for i = #batch, 1, -1 do
                if batch[i].finish then batch[i].finish() end
            end
        end
        if #self.timers > 0 then
            local batch = self.timers
            self.timers = {}
            sort(batch, CompareTimer)
            for i = 1, #batch do
                batch[i].fn()
            end
        end
    end
end

-- Releases all active effects cleanly and discards pending timers without firing callbacks.
function Animator:Clear()
    if #self.effects > 0 then
        local batch = self.effects
        self.effects = {}
        for i = #batch, 1, -1 do
            if batch[i].finish then batch[i].finish() end
        end
    end
    for i = #self.timers, 1, -1 do
        self.timers[i] = nil
    end
end
