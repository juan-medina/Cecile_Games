-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Peakcraft", function()
    local function LoadPeakcraft(seed)
        local ns = {}
        WowMock.LoadCorePure(ns)
        WowMock.LoadAddonFile("Games/Peakcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Peakcraft/Game.lua", ns)
        local Game = ns.Peakcraft.Game
        local g = Game.New(WowMock.SeededRng(seed or 42))
        return ns, Game, g
    end

    it("deals 52 unique cards deterministically with a guaranteed playable opening card", function()
        local _, Game, g1 = LoadPeakcraft(101)
        local _, _, g2 = LoadPeakcraft(101)
        g1:NewGame("classic")
        g2:NewGame("classic")

        assert.same(g1:Serialize(), g2:Serialize())
        assert.equal(#g1.stock, 23)
        assert.not_nil(g1.waste)
        assert.equal(g1.wildCharges, 1)
        assert.equal(g1.undosLeft, 2)
        assert.is_true(g1:HasPlayableCard())

        -- Verify all 52 unique suit/rank pairs across tableau + waste + stock
        local seen = {}
        local count = 0
        local function Record(c)
            local key = c.suit .. ":" .. c.rank
            assert.is_nil(seen[key], "duplicate card " .. key)
            seen[key] = true
            count = count + 1
        end
        for i = 1, Game.TABLEAU_COUNT do
            Record(g1.tableau[i])
            if Game.LAYOUT[i].row == 4 then
                assert.is_true(g1.tableau[i].faceUp)
                assert.is_true(g1:IsUncovered(i))
            else
                assert.is_false(g1.tableau[i].faceUp)
                assert.is_false(g1:IsUncovered(i))
            end
        end
        Record(g1.waste)
        for _, c in ipairs(g1.stock) do
            Record(c)
        end
        assert.equal(count, 52)
    end)

    it("enforces ±1 adjacency with Ace-King wrap and blocks covered cards", function()
        local _, Game, g = LoadPeakcraft(7)
        assert.is_true(Game.RanksAdjacent(1, 13))
        assert.is_true(Game.RanksAdjacent(13, 1))
        assert.is_true(Game.RanksAdjacent(1, 2))
        assert.is_false(Game.RanksAdjacent(1, 3))

        g:NewGame("classic")
        -- Row 3 index 10 is covered by 19 and 20
        assert.is_false(g:CanPlayCard(10))
        g.waste = { rank = 1, suit = 1, faceUp = true }
        g.tableau[19] = { rank = 13, suit = 2, faceUp = true, removed = false }
        g.tableau[20] = { rank = 5, suit = 3, faceUp = true, removed = false }
        assert.is_true(g:CanPlayCard(19))
        assert.is_false(g:CanPlayCard(20))
    end)

    it("flips newly uncovered parent cards, awards streaks & peak bonuses, and supports Undo", function()
        local ns, _, g = LoadPeakcraft(11)
        g:NewGame("master")
        assert.equal(g.wildCharges, 0)
        assert.equal(g.undosLeft, 1)

        -- Set up deterministic chain: 19 -> 20 -> 10 (Row 3)
        g.waste = { rank = 5, suit = 1, faceUp = true }
        g.tableau[19] = { rank = 6, suit = 1, faceUp = true, removed = false }
        g.tableau[20] = { rank = 7, suit = 2, faceUp = true, removed = false }
        g.tableau[10] = { rank = 8, suit = 3, faceUp = false, removed = false }

        local r1 = g:PlayCard(19)
        assert.is_true(r1.ok)
        assert.equal(r1.streak, 1)
        assert.equal(r1.points, 150) -- floor(100 * 1 * 1.5)
        assert.is_false(g.tableau[10].faceUp)

        local r2 = g:PlayCard(20)
        assert.is_true(r2.ok)
        assert.equal(r2.streak, 2)
        assert.equal(r2.points, 300)
        assert.is_true(g.tableau[10].faceUp)
        assert.same(r2.flippedIndices, { 10 })

        -- Undo last move
        assert.is_true(g:CanUndo())
        local u = g:Undo()
        assert.is_true(u.ok)
        assert.equal(g.undosLeft, 0)
        assert.is_false(g:CanUndo())
        assert.equal(g.streak, 1)
        assert.is_false(g.tableau[20].removed)
        assert.is_false(g.tableau[10].faceUp)

        -- Peak bonus check
        g.tableau[4].removed = true
        g.tableau[5].removed = true
        g.tableau[1] = { rank = 7, suit = 4, faceUp = true, removed = false }
        local rPeak = g:PlayCard(1)
        assert.is_true(rPeak.ok)
        assert.is_true(rPeak.peakCleared)
        assert.equal(rPeak.peakBonus, 500)
        assert.equal(g.peaksCleared, 1)
        assert.equal(g.state, ns.STATE.PLAYING)
    end)

    it("supports Hearthstone Wild without breaking streak and resets streak on Stock draw", function()
        local _, _, g = LoadPeakcraft(55)
        g:NewGame("relaxed")
        assert.equal(g.wildCharges, 2)
        g.streak = 4
        g.waste = { rank = 2, suit = 1, faceUp = true }
        g.tableau[19] = { rank = 9, suit = 3, faceUp = true, removed = false }
        assert.is_false(g:CanPlayCard(19))

        local wRes = g:UseWild()
        assert.is_true(wRes.ok)
        assert.equal(g.wildCharges, 1)
        assert.equal(g.streak, 4)
        assert.is_true(g.waste.isWild)
        assert.is_true(g:CanPlayCard(19))

        local pRes = g:PlayCard(19)
        assert.is_true(pRes.ok)
        assert.equal(pRes.streak, 5)

        local dRes = g:DrawStock()
        assert.is_true(dRes.ok)
        assert.equal(g.streak, 0)
        assert.equal(g.moves, 3)
    end)

    it("detects win with stock/wild bonuses and loss when completely stuck", function()
        local ns, Game, g = LoadPeakcraft(3)
        g:NewGame("classic")
        -- Leave only 1 card on peak #1
        for i = 2, Game.TABLEAU_COUNT do
            g.tableau[i].removed = true
        end
        g.cardsCleared = Game.TABLEAU_COUNT - 1
        g.peaksCleared = 2
        g.tableau[1] = { rank = 8, suit = 1, faceUp = true, removed = false }
        g.waste = { rank = 7, suit = 2, faceUp = true }
        g.stock = { { rank = 3, suit = 1 }, { rank = 4, suit = 1 } }
        g.wildCharges = 1

        local winRes = g:PlayCard(1)
        assert.is_true(winRes.won)
        assert.equal(g.state, ns.STATE.WON)
        assert.equal(winRes.winBonus, 2 * 250 + 1 * 300)

        -- Loss condition: 1 uncovered card remaining, 0 stock, 0 wilds, non-adjacent
        local _, _, gLoss = LoadPeakcraft(3)
        gLoss:NewGame("master")
        for i = 1, Game.TABLEAU_COUNT - 1 do
            gLoss.tableau[i].removed = true
        end
        gLoss.cardsCleared = Game.TABLEAU_COUNT - 1
        gLoss.tableau[28] = { rank = 2, suit = 1, faceUp = true, removed = false }
        gLoss.waste = { rank = 9, suit = 2, faceUp = true }
        gLoss.stock = {}
        gLoss.wildCharges = 0
        assert.is_true(gLoss:CheckLoss())
    end)

    it("serializes and restores cleanly while rejecting invalid or finished payloads atomically", function()
        local ns, _, g = LoadPeakcraft(22)
        g:NewGame("classic")
        local snap = g:Serialize()
        assert.not_nil(snap)

        local _, _, g2 = LoadPeakcraft(99)
        assert.is_true(g2:RestoreState(snap))
        assert.same(g2:Serialize(), snap)

        -- Corrupt payload must fail without mutating existing game
        local before = g2:Serialize()
        assert.is_false(g2:RestoreState({ mode = "classic", tableau = "bad" }))
        assert.same(g2:Serialize(), before)

        -- Reject already-cleared board
        local cleared = g2:Serialize()
        for i = 1, ns.Peakcraft.Game.TABLEAU_COUNT do
            cleared.tableau[i].removed = true
        end
        assert.is_false(g2:RestoreState(cleared))
        assert.same(g2:Serialize(), before)
    end)

    it("enforces tutorial step rules and transitions to TUTORIAL_DONE", function()
        local ns, _, g = LoadPeakcraft(1)
        g:LoadTutorialStep({
            title = "Wrap",
            prompt = "Click K",
            bannerText = "Click K",
            cards = { { idx = 2, rank = 13, suit = 3, faceUp = true } },
            waste = { rank = 1, suit = 4 },
            requireAction = "card",
            requireIdx = 2,
        })
        local res = g:PlayCard(2)
        assert.is_true(res.ok)
        assert.is_true(res.tutorialDone)
        assert.equal(g.state, ns.STATE.TUTORIAL_DONE)
    end)
end)
