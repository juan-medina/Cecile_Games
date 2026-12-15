-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Tilecraft", function()
    local Game
    local STATE

    local function CountInversions(tiles, total)
        local inv = 0
        for i = 1, total - 1 do
            local a = tiles[i]
            if a > 0 then
                for j = i + 1, total do
                    local b = tiles[j]
                    if b > 0 and a > b then inv = inv + 1 end
                end
            end
        end
        return inv
    end

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Tilecraft/Game.lua", ns)
        Game = ns.Tilecraft.Game
        STATE = ns.STATE
    end)

    it("shuffles deterministically with injected randomFn and always produces solvable boards", function()
        local art = { key = "ls:131839", file = 131839, u0 = 0.125, u1 = 0.875, v0 = 0, v1 = 1 }
        local g1 = Game.New(WowMock.SeededRng(77))
        local g2 = Game.New(WowMock.SeededRng(77))
        g1:NewPuzzle(3, art)
        g2:NewPuzzle(3, art)

        assert.same(g1.tiles, g2.tiles)
        assert.is_false(g1:IsSolved())
        assert.equal(CountInversions(g1.tiles, 9) % 2, 0)
    end)

    it("slides single tiles and full rows and detects puzzle win", function()
        local g = Game.New(WowMock.SeededRng(11))
        g:LoadTutorialStep({
            size = 3,
            tiles = { 1, 2, 3, 4, 5, 6, 0, 7, 8 },
        }, nil)

        assert.is_false(g:CanSlide(2, 2))
        assert.is_false(g:CanSlide(3, 1))

        local res = g:SlideAt(3, 3)
        assert.not_nil(res)
        assert.equal(#res.moved, 2)
        assert.is_true(res.won)
        assert.equal(g.state, STATE.WON)
        assert.is_true(g:IsSolved())
    end)

    it("serializes and restores valid states while rejecting solved or corrupt states", function()
        local art = { key = "ls:131839", file = 131839, u0 = 0.125, u1 = 0.875, v0 = 0, v1 = 1 }
        local g = Game.New(WowMock.SeededRng(22))
        g:NewPuzzle(3, art)
        local saved = g:Serialize()
        assert.not_nil(saved)

        local g2 = Game.New(WowMock.SeededRng(23))
        local catalog = {
            GetByKey = function(k)
                return k == art.key and art or nil
            end,
        }
        assert.is_true(g2:RestoreState(saved, catalog))
        assert.same(g2.tiles, g.tiles)

        saved.tiles = { 1, 2, 3, 4, 5, 6, 7, 8, 0 }
        assert.is_false(g2:RestoreState(saved, catalog))
    end)
end)
