-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Bubblecraft", function()
    local Game
    local STATE

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Bubblecraft/Game.lua", ns)
        Game = ns.Bubblecraft.Game
        STATE = ns.STATE
    end)

    it("starts runs deterministically and enforces color/ceiling invariants", function()
        local g1 = Game.New(WowMock.SeededRng(33))
        local g2 = Game.New(WowMock.SeededRng(33))
        g1:StartRun(5)
        g2:StartRun(5)

        assert.equal(g1.state, STATE.PLAYING)
        assert.is_true(g1:CountBubbles() > 0)
        assert.equal(g1:GetMaxEffectiveRow(), 5)
        assert.equal(g1:CountBubbles(), g2:CountBubbles())
        assert.equal(g1.currentColor, g2.currentColor)
    end)

    it("simulates direct and bounced shots identically with or without reusable out buffer", function()
        local g = Game.New(WowMock.SeededRng(44))
        g:LoadTutorialStep({
            colors = 4,
            currentColor = 4,
            nextColor = 1,
            rowsData = {
                "1 2 2 2 4 4 2 1",
            },
        })

        local out = { waypoints = {} }
        local sim1 = g:SimulateShot(0.75, 26.0)
        local sim2 = g:SimulateShot(0.75, 26.0, out)

        assert.is_true(sim1.bounced)
        assert.equal(sim1.snapR, sim2.snapR)
        assert.equal(sim1.snapC, sim2.snapC)
        assert.equal(#sim1.waypoints, sim2.waypointCount)
        assert.is_true(g:HasAdjacentBubble(sim1.snapR, sim1.snapC))
    end)

    it("pops matching clusters, drops floating orphans, and handles ceiling drops/deadline loss", function()
        local g = Game.New(WowMock.SeededRng(55))
        g:ResetRun(4, false, nil)
        g:SetBubble(1, 4, g:NewBubble(3))
        g:SetBubble(1, 5, g:NewBubble(3))
        g:SetBubble(2, 5, g:NewBubble(1))
        g:SetBubble(3, 6, g:NewBubble(2))
        g.currentColor = 3
        g.nextColor = 1
        g.shotsUntilDrop = 1

        local res = g:Fire(0)
        assert.not_nil(res)
        assert.equal(#res.matched, 3)
        assert.equal(#res.dropped, 2)
        assert.is_true(res.waveCleared)
        assert.is_true(res.scoreDelta > 500)

        -- Verify deadline loss when ceiling drops to deadline row.
        g:ResetRun(4, false, nil)
        g:SetBubble(10, 1, g:NewBubble(1))
        g.currentColor = 2
        g.nextColor = 2
        g.shotsUntilDrop = 1
        local lossRes = g:Fire(0)
        assert.is_true(lossRes.gameOver)
        assert.equal(g.state, STATE.LOST)
    end)

    it("sanitizes RestoreState without mutating on invalid payloads", function()
        local g = Game.New(WowMock.SeededRng(66))
        g:StartRun(4)
        local beforeScore = g.score

        assert.is_false(g:RestoreState({ version = 1, numColors = 4, ceilingRows = 12, rows = { "111" } }))
        assert.equal(g.score, beforeScore)

        local saved = g:Serialize()
        saved.shotsUntilDrop = 999
        saved.rows[1] = "1611" -- color 6 invalid for 4-color run
        assert.is_true(g:RestoreState(saved))
        assert.equal(g.shotsUntilDrop, g:GetCeilingInterval())
        assert.is_nil(g:GetBubble(1, 2))
    end)
end)
