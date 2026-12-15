-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Rollcraft", function()
    local function LoadRollcraft(seed)
        local ns = {}
        WowMock.LoadCorePure(ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Relics.lua", ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Game.lua", ns)
        local Relics = ns.Rollcraft.Relics
        local Game = ns.Rollcraft.Game
        local g = Game.New(WowMock.SeededRng(seed or 42))
        return ns, Relics, Game, g
    end

    it("detects all 9 poker/Yahtzee hands accurately across 5 and 6 dice", function()
        local _, _, Game = LoadRollcraft(1)

        local h1, idx1 = Game.DetectHand({ 6, 6, 6, 6, 6 })
        assert.equal(h1, "five_kind")
        assert.same(idx1, { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true })

        local h2 = Game.DetectHand({ 2, 3, 4, 5, 6 })
        assert.equal(h2, "large_straight")

        local h3, idx3 = Game.DetectHand({ 4, 4, 4, 4, 2 })
        assert.equal(h3, "four_kind")
        assert.same(idx3, { [1] = true, [2] = true, [3] = true, [4] = true })

        local h4 = Game.DetectHand({ 3, 3, 3, 2, 2 })
        assert.equal(h4, "full_house")

        local h5 = Game.DetectHand({ 1, 2, 3, 4, 6 })
        assert.equal(h5, "small_straight")

        local h6 = Game.DetectHand({ 5, 5, 5, 1, 3 })
        assert.equal(h6, "three_kind")

        local h7 = Game.DetectHand({ 2, 2, 5, 5, 1 })
        assert.equal(h7, "two_pair")

        local h8 = Game.DetectHand({ 4, 4, 1, 3, 6 })
        assert.equal(h8, "one_pair")

        local h9 = Game.DetectHand({ 1, 2, 4, 5, 6 })
        assert.equal(h9, "high_die")

        -- 6-dice detection picks strongest hand
        local h6d = Game.DetectHand({ 1, 2, 3, 4, 5, 5 })
        assert.equal(h6d, "large_straight")
    end)

    it("has 18 valid localized Relics and applies passive scoring modifiers", function()
        local _, Relics, _, g = LoadRollcraft(7)
        assert.equal(#Relics.LIST, 18)
        for _, r in ipairs(Relics.LIST) do
            assert.not_nil(r.id)
            assert.not_nil(r.name)
            assert.not_nil(r.desc)
            assert.not_nil(Relics.RARITY_COLORS[r.rarity])
        end

        g:NewGame("tavern")
        g.dice = { 6, 6, 3, 3, 1 }
        g.locked = { true, true, false, false, false }
        g.rerollsUsed = 0
        g.rerollsLeft = 2
        -- Two Pair base: 40 + (6+6+3+3=18) = 58 chips, 2.0 mult => 116
        local baseEval = g:EvaluateCurrentHand()
        assert.equal(baseEval.handId, "two_pair")
        assert.equal(baseEval.total, 116)

        -- Equip Ironforge Anvil (+60 chips, +1.5 mult on Pairs/Two Pair) & Ambush Dagger (x1.75 mult when rerollsUsed==0)
        g.relics = { "ironforge_anvil", "ambush_dagger" }
        g.relicSet = { ironforge_anvil = true, ambush_dagger = true }
        local buffEval = g:EvaluateCurrentHand()
        -- (58 + 60) = 118 chips; (2.0 + 1.5) * 1.75 = 6.125 mult => floor(118 * 6.125 + 0.5) = 723
        assert.equal(buffEval.chips, 118)
        assert.near(buffEval.mult, 6.125, 1e-6)
        assert.equal(buffEval.total, 723)
        assert.is_true(buffEval.triggeredRelics.ironforge_anvil)
        assert.is_true(buffEval.triggeredRelics.ambush_dagger)
    end)

    it("supports locking, rerolling, round clearing, relic drafting, and full 8-round victory", function()
        local ns, Relics, Game, g = LoadRollcraft(12)
        g:NewGame("tavern")
        assert.equal(#g.dice, 5)
        assert.equal(g.round, 1)
        assert.equal(g.rerollsLeft, 2)

        local lockRes = g:ToggleLock(1)
        assert.is_true(lockRes.ok)
        assert.is_true(g.locked[1])

        local rerollRes = g:Reroll()
        assert.is_true(rerollRes.ok)
        assert.equal(g.rerollsLeft, 1)
        assert.equal(#rerollRes.rolledIndices, 4)

        -- Force a round clear in Round 1 -> enters RELIC_PICK with 3 unique offers
        g.dice = { 6, 6, 6, 6, 6 }
        local scoreRes = g:ScoreHand()
        assert.is_true(scoreRes.ok)
        assert.is_true(scoreRes.roundCleared)
        assert.equal(g.phase, "RELIC_PICK")
        assert.equal(#g.pendingOffers, 3)

        -- Pick Sixth Die to expand hand to 6 dice in Round 2
        g.pendingOffers = { "sixth_die", "lucky_coin", "extra_hand" }
        local pickRes = g:PickRelic("sixth_die")
        assert.is_true(pickRes.ok)
        assert.equal(g.round, 2)
        assert.equal(g.phase, "ROLLING")
        assert.equal(#g.dice, 6)
        assert.not_nil(Relics.GetById("sixth_die"))

        -- Jump to final round and win
        g.round = Game.TOTAL_ROUNDS
        g.roundTarget = Game.GetRoundTarget(Game.TOTAL_ROUNDS, "tavern")
        g.roundScore = g.roundTarget - 10
        g.dice = { 5, 5, 5, 5, 5, 5 }
        local winRes = g:ScoreHand()
        assert.is_true(winRes.won)
        assert.equal(g.state, ns.STATE.WON)
    end)

    it("ends in loss when all hands are spent below round target", function()
        local ns, _, _, g = LoadRollcraft(33)
        g:NewGame("mythic")
        g.handsLeft = 1
        g.roundScore = 0
        g.dice = { 1, 2, 3, 5, 6 }
        local res = g:ScoreHand()
        assert.is_true(res.ok)
        assert.is_true(res.lost)
        assert.equal(g.state, ns.STATE.LOST)
    end)

    it("serializes and restores mid-roll and mid-relic-pick while rejecting invalid payloads atomically", function()
        local _, _, _, g = LoadRollcraft(9)
        g:NewGame("heroic")
        g.dice = { 6, 6, 6, 6, 6 }
        g:ScoreHand()
        assert.equal(g.phase, "RELIC_PICK")
        local pickSnap = g:Serialize()

        local _, _, _, g2 = LoadRollcraft(1)
        assert.is_true(g2:RestoreState(pickSnap))
        assert.same(g2:Serialize(), pickSnap)

        -- Reject invalid phase or mismatched dice count without mutating
        local before = g2:Serialize()
        assert.is_false(g2:RestoreState({ phase = "WON", dice = { 1, 2, 3, 4, 5 }, locked = {}, relics = {} }))
        assert.is_false(g2:RestoreState({ phase = "ROLLING", dice = { 1, 2, 3 }, locked = {}, relics = {}, handsLeft = 1 }))
        assert.same(g2:Serialize(), before)
    end)

    it("enforces tutorial step rules and transitions to TUTORIAL_DONE", function()
        local ns, _, _, g = LoadRollcraft(5)
        g:LoadTutorialStep({
            title = "Lock & Reroll",
            prompt = "Lock 3 then reroll",
            bannerText = "Lock 3",
            phase = "ROLLING",
            dice = { 5, 5, 5, 2, 6 },
            locked = { true, true, false, false, false },
            rerollsLeft = 2,
            handsLeft = 2,
            requireAction = "lock_then_reroll",
            requireIdx = 3,
            stepPhase = "lock",
            scriptedReroll = { 5, 3 },
        })
        -- Cannot reroll before locking die 3
        assert.is_false(g:Reroll().ok)
        assert.is_true(g:ToggleLock(3).ok)
        local r = g:Reroll()
        assert.is_true(r.ok)
        assert.is_true(r.tutorialDone)
        assert.same(g.dice, { 5, 5, 5, 5, 3 })
        assert.equal(g.state, ns.STATE.TUTORIAL_DONE)
    end)
end)
