-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Matchcraft", function()
    local Game
    local STATE

    local function MakeStubCreatures()
        local pool = {}
        for i = 1, 12 do
            pool[i] = { displayID = 1000 + i, name = "Creature " .. i }
        end
        return {
            ClampDeck = function(k)
                return k == "mounts" and "mounts" or "classic"
            end,
            BuildDeck = function(_, numPairs, rng)
                local out = {}
                for i = 1, numPairs do
                    local pick = rng and rng(1, #pool) or i
                    out[i] = pool[pick]
                end
                return out
            end,
            NormalizeDisplayID = function(id)
                return id
            end,
        }
    end

    before_each(function()
        local ns = WowMock.LoadCorePure()
        -- Load Game.lua WITHOUT loading Creatures.lua to prove zero load-time coupling.
        WowMock.LoadAddonFile("Games/Matchcraft/Game.lua", ns)
        Game = ns.Matchcraft.Game
        STATE = ns.STATE
    end)

    it("deals deterministic boards with injected randomFn and creaturesProvider", function()
        local g1 = Game.New(WowMock.SeededRng(55), MakeStubCreatures())
        local g2 = Game.New(WowMock.SeededRng(55), MakeStubCreatures())
        g1:NewGame("3x4", "classic")
        g2:NewGame("3x4", "classic")

        assert.equal(#g1.cards, 12)
        assert.same(g1.cards, g2.cards)
    end)

    it("handles flips, mismatches, early mismatch clearing, and win detection", function()
        local g = Game.New(WowMock.SeededRng(1), MakeStubCreatures())
        g:LoadTutorialStep({
            rows = 2,
            cols = 2,
            layout = { 1, 2, 2, 1 },
            pairs = {
                { displayID = 384, name = "Hogger" },
                { displayID = 441, name = "Murloc" },
            },
        })

        local r1 = g:FlipCard(1)
        assert.is_false(r1.secondFlip)
        local r2 = g:FlipCard(2)
        assert.is_true(r2.secondFlip)
        assert.is_false(r2.matched)
        assert.is_true(g.mismatchPending)

        -- Clicking a 3rd unflipped card auto-clears the pending mismatch.
        local r3 = g:FlipCard(3)
        assert.same(r3.clearedMismatch, { 1, 2 })
        assert.is_false(g.mismatchPending)

        local r4 = g:FlipCard(2)
        assert.is_true(r4.matched)
        assert.is_false(r4.won)

        g:FlipCard(1)
        local r6 = g:FlipCard(4)
        assert.is_true(r6.matched)
        assert.is_true(r6.won)
        assert.equal(g.state, STATE.WON)
    end)

    it("serializes and restores valid state while rejecting completed boards", function()
        local g = Game.New(WowMock.SeededRng(9), MakeStubCreatures())
        g:NewGame("3x4", "classic")
        local saved = g:Serialize()
        assert.not_nil(saved)

        local g2 = Game.New(WowMock.SeededRng(10), MakeStubCreatures())
        assert.is_true(g2:RestoreState(saved))
        assert.equal(#g2.cards, 12)

        for _, c in ipairs(saved.cards) do
            c.matched = true
        end
        assert.is_false(g2:RestoreState(saved))
    end)
end)
