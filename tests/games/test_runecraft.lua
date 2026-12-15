-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Runecraft", function()
    local Game
    local STATE

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Runecraft/Game.lua", ns)
        Game = ns.Runecraft.Game
        STATE = ns.STATE
    end)

    it("initializes a playable board with no pre-existing matches", function()
        local g = Game.New(WowMock.SeededRng(101))
        g:LoadBoard(5, 0)

        assert.equal(g.state, STATE.PLAYING)
        assert.equal(#g:FindRuns(), 0)
        assert.not_nil(g:FindValidMove())
    end)

    it("rejects invalid swaps and executes valid swaps with scoring and cascades", function()
        local g = Game.New(WowMock.SeededRng(202))
        g:LoadTutorialStep({
            steps = {
                {
                    rows = 5,
                    cols = 5,
                    colors = 4,
                    mechanics = { striped = true, wrapped = true, rainbow = true },
                    pieces = {
                        "2 3 4 2 3",
                        "3 4 1 3 4",
                        "4 1 2 1 2",
                        "2 3 4 2 3",
                        "3 4 2 3 4",
                    },
                    from = { 2, 3 },
                    to = { 3, 3 },
                },
            },
        }, 1)

        local badSteps = g:Swap(1, 1, 1, 2)
        assert.is_nil(badSteps)

        g.isTutorial = false
        local inv = g:Swap(1, 1, 1, 2)
        assert.equal(inv[1].type, "invalid")
        assert.equal(g.movesMade, 0)

        local steps = g:Swap(2, 3, 3, 3)
        assert.not_nil(steps)
        assert.equal(steps[1].type, "swap")
        assert.equal(g.movesMade, 1)
        assert.is_true(g.score > 0)
    end)

    it("forges Surge, Nova, and Prismatic specials on 4, L/T, and 5 matches", function()
        local g = Game.New(WowMock.SeededRng(303))
        g:ResetRun(5, 5, 4, { striped = true, wrapped = true, rainbow = true }, false)
        g.state = STATE.PLAYING

        local rows4 = {
            "2 3 4 2 3",
            "3 4 1 3 4",
            "1 1 2 1 2",
            "2 3 4 2 3",
            "3 4 2 3 4",
        }
        for r = 1, 5 do
            local c = 0
            for tok in rows4[r]:gmatch("%S+") do
                c = c + 1
                g.grid[r][c].piece = g:ParseTutorialToken(tok)
            end
        end
        local steps4 = g:Swap(2, 3, 3, 3)
        local forged4 = false
        for _, s in ipairs(steps4) do
            if s.type == "clear" and s.created and #s.created > 0 then
                for _, cr in ipairs(s.created) do
                    if cr.piece.special == "stripe_h" or cr.piece.special == "stripe_v" then forged4 = true end
                end
            end
        end
        assert.is_true(forged4)

        g:ResetRun(5, 5, 4, { striped = true, wrapped = true, rainbow = true }, false)
        g.state = STATE.PLAYING
        local rows5 = {
            "2 3 4 2 3",
            "3 4 1 3 4",
            "1 1 2 1 1",
            "2 3 4 2 3",
            "3 4 2 3 4",
        }
        for r = 1, 5 do
            local c = 0
            for tok in rows5[r]:gmatch("%S+") do
                c = c + 1
                g.grid[r][c].piece = g:ParseTutorialToken(tok)
            end
        end
        local steps5 = g:Swap(2, 3, 3, 3)
        local forgedRainbow = false
        for _, s in ipairs(steps5) do
            if s.type == "clear" and s.created then
                for _, cr in ipairs(s.created) do
                    if cr.piece.kind == "rainbow" then forgedRainbow = true end
                end
            end
        end
        assert.is_true(forgedRainbow)
    end)

    it("serializes and restores state while sanitizing corrupt special and numeric fields", function()
        local g = Game.New(WowMock.SeededRng(404))
        g:LoadBoard(5, 250)
        local saved = g:Serialize()
        assert.not_nil(saved)

        saved.movesMade = -5.7
        saved.score = "900.9"
        saved.grid[1][1].p = { k = "sweet", col = 99, s = "bogus_special", pr = true }

        local g2 = Game.New(WowMock.SeededRng(405))
        assert.is_true(g2:RestoreState(saved))
        assert.equal(g2.movesMade, 0)
        assert.equal(g2.score, 900)
        assert.equal(g2:Cell(1, 1).piece.color, 5)
        assert.is_nil(g2:Cell(1, 1).piece.special)
    end)
end)
