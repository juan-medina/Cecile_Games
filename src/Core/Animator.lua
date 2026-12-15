-- Games: Per-board effect list and one-shot delayed callback queue.
-- Replaces ad-hoc countdown fields and disparate tween loops across boards.

local _, ns = ...

local Animator = {}
Animator.__index = Animator
ns.Animator = Animator

function Animator.New()
    return setmetatable({
        effects = {},
        timers = {},
    }, Animator)
end

-- effect: { update = function(dt) -> doneBool, finish = function() end }
function Animator:Add(effect)
    self.effects[#self.effects + 1] = effect
    return effect
end

-- Schedules fn to run after delay seconds. Optional tag allows cancellation.
function Animator:After(delay, fn, tag)
    if (delay or 0) <= 0 then
        self.timers[#self.timers + 1] = { t = 0, fn = fn, tag = tag }
    else
        self.timers[#self.timers + 1] = { t = delay, fn = fn, tag = tag }
    end
end

function Animator:CancelTag(tag)
    for i = #self.timers, 1, -1 do
        if self.timers[i].tag == tag then
            table.remove(self.timers, i)
        end
    end
end

function Animator:HasTag(tag)
    for i = 1, #self.timers do
        if self.timers[i].tag == tag then
            return true
        end
    end
    return false
end

function Animator:HasTimers()
    return #self.timers > 0
end

function Animator:HasEffects()
    return #self.effects > 0
end

function Animator:Busy()
    return #self.effects > 0 or #self.timers > 0
end

function Animator:Update(dt)
    if #self.timers > 0 then
        local ready = {}
        for i = #self.timers, 1, -1 do
            local entry = self.timers[i]
            entry.t = entry.t - dt
            if entry.t <= 0 then
                table.remove(self.timers, i)
                ready[#ready + 1] = entry
            end
        end
        -- Fire in reverse removal order (roughly insertion/chronological order)
        for i = #ready, 1, -1 do
            ready[i].fn()
        end
    end

    for i = #self.effects, 1, -1 do
        if self.effects[i].update(dt) then
            table.remove(self.effects, i)
        end
    end
end

-- Fast-forwards every active effect (calling finish) and drains timers in chronological order.
function Animator:FinishAll()
    for _ = 1, 64 do
        if #self.effects == 0 and #self.timers == 0 then
            break
        end
        if #self.effects > 0 then
            local batch = self.effects
            self.effects = {}
            for i = #batch, 1, -1 do
                if batch[i].finish then
                    batch[i].finish()
                end
            end
        end
        if #self.timers > 0 then
            local batch = self.timers
            self.timers = {}
            table.sort(batch, function(a, b) return a.t < b.t end)
            for _, entry in ipairs(batch) do
                entry.fn()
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
            if batch[i].finish then
                batch[i].finish()
            end
        end
    end
    wipe(self.timers)
end
