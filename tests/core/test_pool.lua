-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

local ns = WowMock.LoadAddonFile("Core/Pool.lua")

describe("Core.Pool", function()
    it("creates new objects when empty and reuses released objects", function()
        local created = 0
        local resets = 0
        local pool = ns.CreatePool(function()
            created = created + 1
            return { id = created, dirty = true }
        end, function(obj)
            resets = resets + 1
            obj.dirty = false
        end)

        local first = pool.Acquire()
        local second = pool.Acquire()
        assert.equal(created, 2)
        assert.not_equal(first, second)

        pool.Release(first)
        assert.equal(resets, 1)
        assert.is_false(first.dirty)

        local reused = pool.Acquire()
        assert.equal(created, 2)
        assert.equal(reused, first)
    end)

    it("supports pooling without a reset callback", function()
        local pool = ns.CreatePool(function()
            return { value = 1 }
        end)

        local item = pool.Acquire()
        item.value = 99
        pool.Release(item)

        local sameItem = pool.Acquire()
        assert.equal(sameItem, item)
        assert.equal(sameItem.value, 99)
    end)

    it("fails fast on invalid callbacks", function()
        assert.throws(function()
            ns.CreatePool("not a function")
        end, "createFn must be a function")

        assert.throws(function()
            ns.CreatePool(function()
                return {}
            end, 123)
        end, "resetFn must be a function")
    end)
end)
