-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Core.Registry", function()
    local Registry

    before_each(function()
        local ns = WowMock.LoadAddonFile("Core/Registry.lua")
        Registry = ns.Registry
    end)

    it("starts empty with nil default game id", function()
        assert.equal(Registry:Count(), 0)
        assert.is_nil(Registry:GetDefaultGameId())
        assert.is_nil(Registry:GetGame(nil))
        assert.is_nil(Registry:GetGame(123))
    end)

    it("validates game definitions strictly", function()
        assert.throws(function()
            Registry:RegisterGame("not a table")
        end, "expected a table")

        assert.throws(function()
            Registry:RegisterGame({ id = "", name = "Bad" })
        end, "non%-empty string 'id'")

        assert.throws(function()
            Registry:RegisterGame({ id = 123, name = "Bad" })
        end, "non%-empty string 'id'")

        assert.throws(function()
            Registry:RegisterGame({ id = "valid", name = "" })
        end, "non%-empty string 'name'")

        assert.throws(function()
            Registry:RegisterGame({ id = "valid", name = 42 })
        end, "non%-empty string 'name'")
    end)

    it("normalizes game ids and preserves registration order", function()
        Registry:RegisterGame({ id = "Runecraft", name = "Runecraft" })
        Registry:RegisterGame({ id = "Tilecraft", name = "Tilecraft" })

        assert.equal(Registry:Count(), 2)
        assert.equal(Registry:GetDefaultGameId(), "runecraft")
        assert.equal(Registry:GetGame("RUNECRAFT").name, "Runecraft")
        assert.is_nil(Registry:GetGame("unknown"))
        assert.is_nil(Registry:GetGame(""))

        local list = Registry:GetGames()
        assert.equal(list[1].id, "runecraft")
        assert.equal(list[2].id, "tilecraft")
    end)

    it("replaces an existing game definition in place without duplicating order", function()
        Registry:RegisterGame({ id = "runecraft", name = "Runecraft v1" })
        Registry:RegisterGame({ id = "tilecraft", name = "Tilecraft" })
        Registry:RegisterGame({ id = "Runecraft", name = "Runecraft v2" })

        assert.equal(Registry:Count(), 2)
        assert.equal(Registry:GetGames()[1].name, "Runecraft v2")
        assert.equal(Registry:GetGames()[2].name, "Tilecraft")
    end)
end)
