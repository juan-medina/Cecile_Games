-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

local ns = WowMock.LoadAddonFile("Core/Animator.lua")
local Animator = ns.Animator

describe("Core.Animator", function()
    it("validates arguments fail-fast", function()
        local anim = Animator.New()
        assert.throws(function()
            anim:Add({})
        end, "update function")
        assert.throws(function()
            anim:After(0.5, "not a function")
        end, "callback function")
    end)

    it("tracks timers and effects, including tags on both", function()
        local anim = Animator.New()
        local log = {}
        local finished = false

        assert.is_false(anim:Busy())
        anim:After(0, function()
            log[#log + 1] = "zero"
        end, "t0")
        anim:After(0.5, function()
            log[#log + 1] = "half"
        end, "t1")
        anim:Add({
            tag = "ceiling",
            update = function()
                return false
            end,
            finish = function()
                finished = true
            end,
        })

        assert.is_true(anim:Busy())
        assert.is_true(anim:HasTimers())
        assert.is_true(anim:HasEffects())
        assert.is_true(anim:HasTag("t1"))
        assert.is_true(anim:HasTag("ceiling"))
        assert.is_false(anim:HasTag(nil))

        anim:Update(0.1)
        assert.same(log, { "zero" })
        assert.is_false(anim:HasTag("t0"))

        anim:CancelTag("ceiling")
        assert.is_false(anim:HasTag("ceiling"))
        assert.is_false(anim:HasEffects())
        assert.is_false(finished)

        anim:Update(0.5)
        assert.same(log, { "zero", "half" })
        assert.is_false(anim:Busy())
    end)

    it("supports FinishAll in chronological order and Clear without firing timers", function()
        local anim = Animator.New()
        local order = {}
        local effectFinished = 0

        anim:After(0.8, function()
            order[#order + 1] = "second"
        end)
        anim:After(0.2, function()
            order[#order + 1] = "first"
        end)
        anim:Add({
            update = function()
                return false
            end,
            finish = function()
                effectFinished = effectFinished + 1
            end,
        })

        anim:FinishAll()
        assert.same(order, { "first", "second" })
        assert.equal(effectFinished, 1)
        assert.is_false(anim:Busy())

        local timerFired = false
        anim:After(1.0, function()
            timerFired = true
        end)
        anim:Add({
            update = function()
                return false
            end,
            finish = function()
                effectFinished = effectFinished + 1
            end,
        })
        anim:Clear()
        assert.is_false(timerFired)
        assert.equal(effectFinished, 2)
        assert.is_false(anim:Busy())
    end)

    it("handles re-entrant Update calls inside timer callbacks", function()
        local anim = Animator.New()
        local ran = {}
        anim:After(0.1, function()
            ran[#ran + 1] = "outer"
            anim:After(0, function()
                ran[#ran + 1] = "inner"
            end)
            anim:Update(0.01)
        end)
        anim:Update(0.2)
        assert.same(ran, { "outer", "inner" })
    end)
end)
