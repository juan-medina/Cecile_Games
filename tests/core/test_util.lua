-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

local ns = WowMock.LoadAddonFile("Core/Util.lua")
local Util = ns.Util

describe("Core.Util", function()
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
    end)

    describe("ClampEnum", function()
        local valid = { EASY = true, HARD = true }

        it("returns matching enum value", function()
            assert.equal(Util.ClampEnum("HARD", valid, "EASY"), "HARD")
        end)

        it("returns default for nil or invalid value", function()
            assert.equal(Util.ClampEnum(nil, valid, "EASY"), "EASY")
            assert.equal(Util.ClampEnum("NIGHTMARE", valid, "EASY"), "EASY")
        end)
    end)

    describe("Shuffle", function()
        it("shuffles deterministically with a seeded RNG", function()
            local a = { 1, 2, 3, 4, 5, 6 }
            local b = { 1, 2, 3, 4, 5, 6 }
            Util.Shuffle(a, WowMock.SeededRng(42))
            Util.Shuffle(b, WowMock.SeededRng(42))
            assert.same(a, b)
            assert.equal(#a, 6)
        end)
    end)

    describe("FormatTime", function()
        it("formats seconds as MM:SS and clamps negative input", function()
            assert.equal(Util.FormatTime(0), "00:00")
            assert.equal(Util.FormatTime(65.8), "01:05")
            assert.equal(Util.FormatTime(-10), "00:00")
        end)
    end)

    describe("InsertTopN", function()
        it("keeps only the top N sorted entries", function()
            local list = {}
            local cmp = function(a, b)
                return a > b
            end
            for _, v in ipairs({ 10, 50, 20, 40, 30 }) do
                Util.InsertTopN(list, v, cmp, 3)
            end
            assert.same(list, { 50, 40, 30 })
        end)
    end)

    describe("Ease", function()
        it("evaluates boundary values accurately", function()
            assert.near(Util.Ease.outQuad(0), 0)
            assert.near(Util.Ease.outQuad(1), 1)
            assert.near(Util.Ease.outCubic(0), 0)
            assert.near(Util.Ease.outCubic(1), 1)
            assert.near(Util.Ease.inQuad(0.5), 0.25)
            assert.near(Util.Ease.smooth(0), 0)
            assert.near(Util.Ease.smooth(0.5), 0.5)
            assert.near(Util.Ease.smooth(1), 1)
            assert.near(Util.Ease.fadeTail(0.5, 0.6), 1)
            assert.near(Util.Ease.fadeTail(1.0, 0.6), 0)
        end)
    end)

    describe("MediaPath", function()
        it("builds addon-relative TGA media paths", function()
            local media = Util.MediaPath("Runecraft")
            assert.equal(media("rune_1"), "Interface\\AddOns\\Games\\Games\\Runecraft\\media\\rune_1.tga")
        end)
    end)
end)
