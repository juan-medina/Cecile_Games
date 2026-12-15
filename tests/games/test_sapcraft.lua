-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Sapcraft", function()
    local Game
    local STATE

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Sapcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Sapcraft/Game.lua", ns)
        Game = ns.Sapcraft.Game
        STATE = ns.STATE
    end)

    it("places exact mine counts deterministically with a safe 3x3 first-click zone", function()
        for _, size in ipairs(Game.SIZES) do
            local g1 = Game.New(WowMock.SeededRng(42 + size))
            local g2 = Game.New(WowMock.SeededRng(42 + size))
            g1:NewGame(size)
            g2:NewGame(size)

            local res1 = g1:Reveal(5, 5)
            local res2 = g2:Reveal(5, 5)
            assert.not_nil(res1)
            assert.not_nil(res2)
            assert.is_false(res1.exploded)
            assert.equal(res1.count, res2.count)

            local mineTotal = 0
            for r = 1, size do
                for c = 1, size do
                    local c1, c2 = g1:GetCell(r, c), g2:GetCell(r, c)
                    assert.equal(c1.mine, c2.mine)
                    assert.equal(c1.adj, c2.adj)
                    if math.abs(r - 5) <= 1 and math.abs(c - 5) <= 1 then assert.is_false(c1.mine) end
                    if c1.mine then mineTotal = mineTotal + 1 end
                end
            end
            assert.equal(mineTotal, Game.GetPreset(size).mines)
        end
    end)

    it("flood-reveals zero regions and auto-flags remaining mines on win", function()
        local g = Game.New(WowMock.SeededRng(10))
        g:LoadTutorialStep({
            size = 5,
            mines = {
                { 5, 5 },
            },
            revealed = {},
            flagged = {},
        })
        g.isTutorial = false

        local res = g:Reveal(1, 1)
        assert.not_nil(res)
        assert.is_false(res.exploded)
        assert.is_true(res.won)
        assert.equal(g.state, STATE.WON)
        assert.equal(g.revealedCount, 24)
        assert.is_true(g:GetCell(5, 5).flagged)
        assert.equal(g:RemainingMines(), 0)
    end)

    it("toggles flags and prevents revealing flagged tiles or flagging revealed tiles", function()
        local g = Game.New(WowMock.SeededRng(14))
        g:NewGame(9)

        local f1 = g:ToggleFlag(3, 3)
        assert.not_nil(f1)
        assert.is_true(f1.flagged)
        assert.equal(g:RemainingMines(), 9)
        assert.is_nil(g:Reveal(3, 3))

        local f2 = g:ToggleFlag(3, 3)
        assert.not_nil(f2)
        assert.is_false(f2.flagged)
        assert.equal(g:RemainingMines(), 10)

        local rev = g:Reveal(3, 3)
        assert.not_nil(rev)
        assert.is_nil(g:ToggleFlag(3, 3))
    end)

    it("supports valid chording, rejects incomplete flags, and loses on misflagged chord", function()
        local g = Game.New(WowMock.SeededRng(19))
        g:LoadTutorialStep({
            size = 4,
            mines = {
                { 1, 1 },
            },
            revealed = {
                { 2, 2 },
            },
            flagged = {},
        })
        g.isTutorial = false

        -- Not enough flags around (2,2)
        assert.is_nil(g:Chord(2, 2))

        -- Flag the real mine and chord open the remaining neighbors
        assert.not_nil(g:ToggleFlag(1, 1))
        local res = g:Chord(2, 2)
        assert.not_nil(res)
        assert.is_false(res.exploded)
        assert.is_true(res.won)
        assert.equal(g.state, STATE.WON)

        -- Misflagged chord detonates the unflagged mine
        g:LoadTutorialStep({
            size = 4,
            mines = {
                { 1, 1 },
            },
            revealed = {
                { 2, 2 },
            },
            flagged = {
                { 1, 2 },
            },
        })
        g.isTutorial = false

        local bad = g:Chord(2, 2)
        assert.not_nil(bad)
        assert.is_true(bad.exploded)
        assert.is_true(bad.lost)
        assert.equal(g.state, STATE.LOST)
    end)

    it("allows single-use Goblin Scanner to defuse mines or reveal safe tiles safely", function()
        local g = Game.New(WowMock.SeededRng(25))
        g:LoadTutorialStep({
            size = 4,
            mines = {
                { 1, 1 },
                { 4, 4 },
            },
            revealed = {
                { 1, 2 },
            },
            flagged = {},
        })
        g.isTutorial = false
        g.gadgetCharges = 1

        local scanMine = g:ScanCell(1, 1)
        assert.not_nil(scanMine)
        assert.is_true(scanMine.defused)
        assert.is_true(g:GetCell(1, 1).flagged)
        assert.is_false(g:GetCell(1, 1).exploded)
        assert.equal(g.state, STATE.PLAYING)
        assert.equal(g.gadgetCharges, 0)
        assert.is_true(g.gadgetUsed)

        -- Second scan is rejected
        assert.is_nil(g:ScanCell(2, 2))

        -- Scanning a safe cell on turn 1 places mines safely and reveals
        local gSafe = Game.New(WowMock.SeededRng(29))
        gSafe:NewGame(9)
        local scanSafe = gSafe:ScanCell(4, 4)
        assert.not_nil(scanSafe)
        assert.is_false(scanSafe.defused)
        assert.is_true(scanSafe.count >= 1)
        assert.equal(gSafe.gadgetCharges, 0)
    end)

    it("ticks elapsed timer only while actively playing after the first move", function()
        local g = Game.New(WowMock.SeededRng(31))
        g:NewGame(9)
        g:Tick(5)
        assert.equal(g.elapsed, 0)

        g:Reveal(5, 5)
        g:Tick(3.5)
        assert.equal(g.elapsed, 3.5)

        g.state = STATE.WON
        g:Tick(2)
        assert.equal(g.elapsed, 3.5)
    end)

    it("serializes and restores state while rejecting invalid or finished payloads atomically", function()
        local g = Game.New(WowMock.SeededRng(37))
        g:NewGame(9)
        g:Reveal(4, 4)
        g:ToggleFlag(1, 1)
        g:Tick(12)
        g.milestoneAwarded[25] = true

        local saved = g:Serialize()
        assert.not_nil(saved)

        local g2 = Game.New(WowMock.SeededRng(99))
        assert.is_true(g2:RestoreState(saved))
        assert.equal(g2.size, 9)
        assert.equal(g2.clicks, g.clicks)
        assert.equal(g2.elapsed, 12)
        assert.equal(g2.revealedCount, g.revealedCount)
        assert.equal(g2.flaggedCount, g.flaggedCount)
        assert.is_true(g2.milestoneAwarded[25])
        assert.equal(g2.state, STATE.PLAYING)

        -- Corrupt payload must fail without mutating g2
        local prevClicks = g2.clicks
        local bad = g:Serialize()
        bad.mines[1] = 1
        bad.revealed[1] = 1
        assert.is_false(g2:RestoreState(bad))
        assert.equal(g2.clicks, prevClicks)

        -- Wrong mine count must fail
        local wrongMines = g:Serialize()
        wrongMines.mines = {}
        for i = 1, 81 do
            wrongMines.mines[i] = 0
        end
        assert.is_false(g2:RestoreState(wrongMines))
        assert.equal(g2.clicks, prevClicks)
    end)

    it("enforces tutorial step requirements and transitions to TUTORIAL_DONE", function()
        local g = Game.New(WowMock.SeededRng(41))
        g:LoadTutorialStep({
            size = 5,
            mines = {
                { 4, 4 },
            },
            revealed = {},
            flagged = {},
            requireAction = "reveal",
            requireR = 2,
            requireC = 2,
            goalType = "reveal",
        })

        assert.is_nil(g:ToggleFlag(2, 2))
        assert.is_nil(g:Reveal(1, 1))
        local ok = g:Reveal(2, 2)
        assert.not_nil(ok)
        assert.is_true(ok.tutorialDone)
        assert.equal(g.state, STATE.TUTORIAL_DONE)
    end)
end)
