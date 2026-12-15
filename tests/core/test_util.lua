-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

local ns = WowMock.LoadAddonFile("Core/Util.lua")
local Util = ns.Util

describe("Core.Util", function()
    describe("STATE", function()
        it("exposes expected lifecycle state constants", function()
            assert.equal(ns.STATE.IDLE, "IDLE")
            assert.equal(ns.STATE.PLAYING, "PLAYING")
            assert.equal(ns.STATE.WON, "WON")
            assert.equal(ns.STATE.LOST, "LOST")
            assert.equal(ns.STATE.FINISHED, "FINISHED")
            assert.equal(ns.STATE.TUTORIAL_DONE, "TUTORIAL_DONE")
            assert.equal(ns.STATE.TUTORIAL_RETRY, "TUTORIAL_RETRY")
        end)
    end)

    describe("Clamp", function()
        it("returns value inside range", function()
            assert.equal(Util.Clamp(5, 1, 10), 5)
        end)

        it("clamps values below minimum and above maximum", function()
            assert.equal(Util.Clamp(-3, 0, 10), 0)
            assert.equal(Util.Clamp(42, 0, 10), 10)
        end)
    end)

    describe("ClampInt", function()
        it("floors numeric strings and clamps to bounds", function()
            assert.equal(Util.ClampInt("7.9", 5, 1, 10), 7)
            assert.equal(Util.ClampInt(0, 5, 1, 10), 1)
            assert.equal(Util.ClampInt(99, 5, 1, 10), 10)
        end)

        it("falls back to default when value is not numeric", function()
            assert.equal(Util.ClampInt("invalid", 4, 1, 10), 4)
            assert.equal(Util.ClampInt(nil, 6, 1, 10), 6)
        end)

        it("supports nil bounds and nil default", function()
            assert.equal(Util.ClampInt(nil), 0)
            assert.equal(Util.ClampInt("12.7", 0, 5, nil), 12)
            assert.equal(Util.ClampInt(-5, 0, nil, 10), -5)
            assert.equal(Util.ClampInt(25, 0, nil, 10), 10)
        end)
    end)

    describe("ClampEnum", function()
        local valid = { EASY = true, HARD = true, DISABLED = false }

        it("returns matching enum value", function()
            assert.equal(Util.ClampEnum("HARD", valid, "EASY"), "HARD")
        end)

        it("returns default for nil, invalid, or false-mapped value", function()
            assert.equal(Util.ClampEnum(nil, valid, "EASY"), "EASY")
            assert.equal(Util.ClampEnum("NIGHTMARE", valid, "EASY"), "EASY")
            assert.equal(Util.ClampEnum("DISABLED", valid, "EASY"), "EASY")
        end)
    end)

    describe("Shuffle", function()
        it("shuffles deterministically and preserves all elements", function()
            local a = { 1, 2, 3, 4, 5, 6 }
            local b = { 1, 2, 3, 4, 5, 6 }
            Util.Shuffle(a, WowMock.SeededRng(42))
            Util.Shuffle(b, WowMock.SeededRng(42))
            assert.same(a, b)
            assert.equal(#a, 6)

            local seen = {}
            for _, v in ipairs(a) do
                seen[v] = (seen[v] or 0) + 1
            end
            for i = 1, 6 do
                assert.equal(seen[i], 1)
            end
        end)

        it("handles empty and single-element lists cleanly", function()
            assert.same(Util.Shuffle({}, WowMock.SeededRng(1)), {})
            assert.same(Util.Shuffle({ 99 }, WowMock.SeededRng(1)), { 99 })
        end)
    end)

    describe("FormatTime", function()
        it("formats seconds as MM:SS and clamps nil/negative input", function()
            assert.equal(Util.FormatTime(nil), "00:00")
            assert.equal(Util.FormatTime(0), "00:00")
            assert.equal(Util.FormatTime(65.8), "01:05")
            assert.equal(Util.FormatTime(3661), "61:01")
            assert.equal(Util.FormatTime(-10), "00:00")
        end)
    end)

    describe("InsertTopN", function()
        it("keeps only the top N sorted entries and defaults maxN to 5", function()
            local cmp = function(a, b)
                return a > b
            end
            local list = {}
            for _, v in ipairs({ 10, 50, 20, 40, 30 }) do
                Util.InsertTopN(list, v, cmp, 3)
            end
            assert.same(list, { 50, 40, 30 })

            local defList = {}
            for _, v in ipairs({ 1, 7, 3, 9, 2, 8, 5 }) do
                Util.InsertTopN(defList, v, cmp)
            end
            assert.same(defList, { 9, 8, 7, 5, 3 })
        end)
    end)

    describe("Ease", function()
        it("evaluates boundary values accurately", function()
            assert.near(Util.Ease.OutQuad(0), 0)
            assert.near(Util.Ease.OutQuad(1), 1)
            assert.near(Util.Ease.OutCubic(0), 0)
            assert.near(Util.Ease.OutCubic(1), 1)
            assert.near(Util.Ease.InQuad(0.5), 0.25)
            assert.near(Util.Ease.Smooth(0), 0)
            assert.near(Util.Ease.Smooth(0.5), 0.5)
            assert.near(Util.Ease.Smooth(1), 1)
            assert.near(Util.Ease.Pulse(0, 6, 0.5, 0.35), 0.5)
            assert.near(Util.Ease.Pulse(math.pi / 2, 1, 0.5, 0.25), 0.75)
            assert.near(Util.Ease.FadeTail(0.5, 0.6), 1)
            assert.near(Util.Ease.FadeTail(1.0, 0.6), 0)
        end)
    end)

    describe("MediaPath", function()
        it("builds addon-relative TGA media paths", function()
            local media = Util.MediaPath("Runecraft")
            assert.equal(media("rune_1"), "Interface\\AddOns\\Cecile_Games\\Games\\Runecraft\\media\\rune_1.tga")
        end)
    end)
end)
