-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Triadcraft", function()
    local Game
    local CARDS
    local STATE

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Triadcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Triadcraft/Game.lua", ns)
        Game = ns.Triadcraft.Game
        CARDS = ns.Triadcraft.CARDS
        STATE = ns.STATE
    end)

    it("deals deterministic hands and respects Standard, Reverse, and Fallen Ace rules", function()
        local g1 = Game.New(WowMock.SeededRng(88))
        local g2 = Game.New(WowMock.SeededRng(88))
        g1:StartMatch("adept", "standard", false)
        g2:StartMatch("adept", "standard", false)

        assert.equal(#g1.playerHand, 5)
        assert.equal(#g1.aiHand, 5)
        assert.same(g1.playerHand, g2.playerHand)
        assert.equal(g1.turn, g2.turn)

        assert.is_true(Game.Beats(7, 4, Game.MakeRules("standard", false)))
        assert.is_true(Game.Beats(4, 7, Game.MakeRules("reverse", false)))
        assert.is_true(Game.Beats(1, 10, Game.MakeRules("standard", true)))
        assert.is_false(Game.Beats(10, 1, Game.MakeRules("standard", true)))
    end)

    it("resolves Plus and Combo chain captures accurately", function()
        local g = Game.New(WowMock.SeededRng(99))
        g:LoadTutorialStep({
            ruleKey = "plus",
            fallenAce = false,
            targetCell = { 2, 2 },
            goalType = "plus_combo",
            board = {
                { r = 1, c = 2, card = { id = 101, name = "Flameguard", stars = 3, ranks = { 5, 5, 7, 5 }, icon = 1 }, owner = "AI" },
                { r = 2, c = 3, card = { id = 102, name = "Frostweaver", stars = 3, ranks = { 4, 4, 8, 6 }, icon = 1 }, owner = "AI" },
                { r = 3, c = 3, card = { id = 103, name = "Murloc", stars = 1, ranks = { 4, 5, 5, 5 }, icon = 1 }, owner = "AI" },
            },
            playerHand = {
                { id = 104, name = "Arcane Tactician", stars = 3, ranks = { 3, 4, 5, 5 }, icon = 1 },
            },
            aiHand = {},
        })

        local res = g:PlaceCard("PLAYER", 1, 2, 2)
        assert.not_nil(res)
        assert.equal(#res.plusFlips, 2)
        assert.equal(res.comboTotal, 1)
        assert.is_true(res.tutorialComplete)
        assert.equal(g.state, STATE.TUTORIAL_DONE)
    end)

    it("plays a full AI vs player match to completion", function()
        local g = Game.New(WowMock.SeededRng(123))
        g:StartMatch("master", "standard", false)
        g.turn = "PLAYER"

        local steps = 0
        while g.state == STATE.PLAYING and steps < 20 do
            steps = steps + 1
            if g.turn == "PLAYER" then
                local placed = false
                for r = 1, 3 do
                    for c = 1, 3 do
                        if not g.board[r][c] then
                            assert.not_nil(g:PlaceCard("PLAYER", 1, r, c))
                            placed = true
                            break
                        end
                    end
                    if placed then break end
                end
            else
                local hIdx, r, c = g:ChooseAIMove()
                assert.not_nil(hIdx)
                assert.not_nil(g:PlaceCard("AI", hIdx, r, c))
            end
        end

        assert.equal(g.state, STATE.FINISHED)
        local pScore, aScore = g:GetScores()
        assert.equal(pScore + aScore, 10)
    end)

    it("validates RestoreState against non-table hands, oversized hands, and empty active-turn hands", function()
        local g = Game.New(WowMock.SeededRng(7))
        g:StartMatch("novice", "standard", false)
        local saved = g:Serialize()
        assert.not_nil(saved)

        local g2 = Game.New(WowMock.SeededRng(8))
        assert.is_true(g2:RestoreState(saved))

        saved.playerHand = "corrupt"
        assert.is_false(g2:RestoreState(saved))

        saved.playerHand = { CARDS[1].id, CARDS[2].id, CARDS[3].id, CARDS[4].id, CARDS[5].id, CARDS[6].id }
        assert.is_false(g2:RestoreState(saved))

        saved.playerHand = {}
        saved.turn = "PLAYER"
        assert.is_false(g2:RestoreState(saved))
    end)
end)
