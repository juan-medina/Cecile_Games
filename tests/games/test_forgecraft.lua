-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Forgecraft", function()
    local Game
    local STATE

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Forgecraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Forgecraft/Game.lua", ns)
        Game = ns.Forgecraft.Game
        STATE = ns.STATE
    end)

    it("starts deterministically with two spawned tiles", function()
        local g1 = Game.New(WowMock.SeededRng(12))
        local g2 = Game.New(WowMock.SeededRng(12))
        g1:NewGame(4)
        g2:NewGame(4)

        local count = 0
        for r = 1, 4 do
            for c = 1, 4 do
                local t1, t2 = g1:GetTile(r, c), g2:GetTile(r, c)
                assert.equal(t1 and t1.tier, t2 and t2.tier)
                if t1 then count = count + 1 end
            end
        end
        assert.equal(count, 2)
    end)

    it("merges once per tile per slide and computes score deltas", function()
        local g = Game.New(WowMock.SeededRng(15))
        g:LoadTutorialStep({
            size = 4,
            spawnAfterMove = false,
            tiles = {
                1,
                1,
                1,
                1,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
            },
        })

        local res = g:Move("LEFT")
        assert.not_nil(res)
        assert.equal(g:GetTile(1, 1).tier, 2)
        assert.equal(g:GetTile(1, 2).tier, 2)
        assert.is_nil(g:GetTile(1, 3))
        assert.equal(res.scoreDelta, 8)
    end)

    it("detects game over when board is full with no adjacent equal tiers", function()
        local g = Game.New(WowMock.SeededRng(18))
        g:LoadTutorialStep({
            size = 3,
            spawnAfterMove = false,
            tiles = {
                1,
                2,
                3,
                4,
                5,
                6,
                7,
                8,
                9,
            },
        })
        g.isTutorial = false
        assert.is_false(g:HasAnyMove())

        -- Create one valid merge that ends in a full locked board.
        g:LoadTutorialStep({
            size = 3,
            spawnAfterMove = false,
            tiles = {
                1,
                1,
                2,
                3,
                4,
                5,
                6,
                7,
                8,
            },
        })
        g.isTutorial = false
        local res = g:Move("LEFT")
        assert.not_nil(res)
        assert.is_true(g:HasAnyMove()) -- Now cell (1,3) is empty
    end)

    it("serializes and restores state while capping huge tiers and rejecting locked boards without mutating", function()
        local g = Game.New(WowMock.SeededRng(21))
        g:NewGame(4)
        local prevScore = g.score

        local locked = {
            version = 1,
            size = 3,
            cells = { 1, 2, 3, 4, 5, 6, 7, 8, 9 },
        }
        assert.is_false(g:RestoreState(locked))
        assert.equal(g.score, prevScore)

        local saved = g:Serialize()
        saved.cells[1] = 999
        saved.milestoneAwarded = { [7] = true, bad = true }
        assert.is_true(g:RestoreState(saved))
        assert.equal(g:GetTile(1, 1).tier, Game.MAX_TIER)
        assert.is_true(g.milestoneAwarded[7])
        assert.is_nil(g.milestoneAwarded.bad)
        assert.equal(g.state, STATE.PLAYING)
    end)
end)
