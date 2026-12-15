-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Core.Locale", function()
    local GAME_LOCALE_FILES = {
        "Games/Runecraft/Locale.lua",
        "Games/Tilecraft/Locale.lua",
        "Games/Matchcraft/Locale.lua",
        "Games/Orbcraft/Locale.lua",
        "Games/Forgecraft/Locale.lua",
        "Games/Triadcraft/Locale.lua",
        "Games/Sapcraft/Locale.lua",
        "Games/Glyphcraft/Locale.lua",
        "Games/Peakcraft/Locale.lua",
        "Games/Rollcraft/Locale.lua",
    }

    local function ExtractFormatSpecs(str)
        local specs = {}
        local i = 1
        while i <= #str do
            if str:sub(i, i) == "%" then
                local nextChar = str:sub(i + 1, i + 1)
                if nextChar == "%" then
                    specs[#specs + 1] = "%%"
                    i = i + 2
                else
                    local spec = str:match("^%%[-+ #0]*%d*%.?%d*[cdiouxXeEfFgGqs]", i)
                    if spec then
                        specs[#specs + 1] = spec
                        i = i + #spec
                    else
                        i = i + 1
                    end
                end
            else
                i = i + 1
            end
        end
        return specs
    end

    local function LoadAllLocales(localeCode)
        local ns = { _localeOverride = localeCode }
        WowMock.LoadAddonFile("Core/Locale.lua", ns)
        for _, relPath in ipairs(GAME_LOCALE_FILES) do
            WowMock.LoadAddonFile(relPath, ns)
        end
        return ns
    end

    it("detects any Spanish client locale regardless of region", function()
        local ns = WowMock.LoadAddonFile("Core/Locale.lua")
        local Locale = ns.Locale

        assert.is_true(Locale.IsSpanish("esES"))
        assert.is_true(Locale.IsSpanish("esMX"))
        assert.is_true(Locale.IsSpanish("esAR"))
        assert.is_true(Locale.IsSpanish("es"))
        assert.is_true(Locale.IsSpanish("ESes"))

        assert.is_false(Locale.IsSpanish("enUS"))
        assert.is_false(Locale.IsSpanish("enGB"))
        assert.is_false(Locale.IsSpanish("frFR"))
        assert.is_false(Locale.IsSpanish(nil))
    end)

    it("uppercases ASCII and Spanish accented characters cleanly", function()
        local ns = WowMock.LoadAddonFile("Core/Locale.lua")
        local Locale = ns.Locale

        assert.equal(Locale.Upper("Clásico"), "CLÁSICO")
        assert.equal(Locale.Upper("áéíóúüñ"), "ÁÉÍÓÚÜÑ")
        assert.equal(Locale.Upper("Adepto"), "ADEPTO")
    end)

    it("resolves enUS, esES, esMX, unknown locales, and missing keys cleanly", function()
        local demoEntries = {
            HELLO = { enUS = "Hello", esES = "Hola" },
            ONLY_EN = { enUS = "Fallback" },
        }

        local enNs = { _localeOverride = "enUS" }
        WowMock.LoadAddonFile("Core/Locale.lua", enNs)
        local L_en = enNs.Locale.Register("Demo", demoEntries)
        assert.equal(L_en.HELLO, "Hello")
        assert.equal(L_en.ONLY_EN, "Fallback")
        assert.equal(L_en.UNKNOWN_KEY, "UNKNOWN_KEY")

        local mxNs = { _localeOverride = "esMX" }
        WowMock.LoadAddonFile("Core/Locale.lua", mxNs)
        local L_mx = mxNs.Locale.Register("Demo", demoEntries)
        assert.equal(L_mx.HELLO, "Hola")
        assert.equal(L_mx.ONLY_EN, "Fallback")
        assert.equal(L_mx.UNKNOWN_KEY, "UNKNOWN_KEY")

        local deNs = { _localeOverride = "deDE" }
        WowMock.LoadAddonFile("Core/Locale.lua", deNs)
        local L_de = deNs.Locale.Register("Demo", demoEntries)
        assert.equal(L_de.HELLO, "Hello")
    end)

    it("has 100% key and format-specifier parity between enUS and esES across all 11 bundles", function()
        local ns = LoadAllLocales("enUS")
        local count = 0
        for domain, bundle in pairs(ns.Locale.bundles) do
            count = count + 1
            local entries = bundle.entries
            assert.not_nil(entries, "missing entries table for " .. domain)

            for k, entry in pairs(entries) do
                assert.equal(type(entry), "table", domain .. "." .. k .. " must be a table")
                local enVal = entry.enUS
                local esVal = entry.esES
                assert.equal(type(enVal), "string", domain .. "." .. k .. " missing enUS string")
                assert.equal(type(esVal), "string", domain .. "." .. k .. " missing esES string")
                assert.is_true(#enVal > 0, domain .. "." .. k .. " enUS must be non-empty")
                assert.is_true(#esVal > 0, domain .. "." .. k .. " esES must be non-empty")
                assert.same(ExtractFormatSpecs(esVal), ExtractFormatSpecs(enVal), domain .. "." .. k .. " format specifier mismatch")

                for langKey, _ in pairs(entry) do
                    assert.is_true(
                        langKey == "enUS" or langKey == "esES",
                        "unexpected lang key " .. tostring(langKey) .. " on " .. domain .. "." .. k
                    )
                end
            end
        end
        assert.equal(count, 11)
    end)

    it("serves identical esES translations for esES and esMX across Core and all 10 games", function()
        local nsEs = LoadAllLocales("esES")
        local nsMx = LoadAllLocales("esMX")

        assert.same(nsMx.L, nsEs.L)
        assert.same(nsMx.Runecraft.L, nsEs.Runecraft.L)
        assert.same(nsMx.Tilecraft.L, nsEs.Tilecraft.L)
        assert.same(nsMx.Matchcraft.L, nsEs.Matchcraft.L)
        assert.same(nsMx.Orbcraft.L, nsEs.Orbcraft.L)
        assert.same(nsMx.Forgecraft.L, nsEs.Forgecraft.L)
        assert.same(nsMx.Triadcraft.L, nsEs.Triadcraft.L)
        assert.same(nsMx.Sapcraft.L, nsEs.Sapcraft.L)
        assert.same(nsMx.Glyphcraft.L, nsEs.Glyphcraft.L)
        assert.same(nsMx.Peakcraft.L, nsEs.Peakcraft.L)
        assert.same(nsMx.Rollcraft.L, nsEs.Rollcraft.L)
    end)

    it("clamps invalid language settings to auto and switches all 11 bundles in-place", function()
        local ns = LoadAllLocales("enUS")
        local Locale = ns.Locale
        local coreRef = ns.L
        local runeRef = ns.Runecraft.L

        assert.equal(Locale.ClampLanguage("auto"), "auto")
        assert.equal(Locale.ClampLanguage("enUS"), "enUS")
        assert.equal(Locale.ClampLanguage("esES"), "esES")
        assert.equal(Locale.ClampLanguage("frFR"), "auto")
        assert.equal(Locale.ClampLanguage(nil), "auto")

        assert.equal(Locale.GetLanguage(), "auto")
        assert.equal(Locale.GetCode(), "enUS")
        assert.equal(coreRef.BTN_SETTINGS, "Settings")
        assert.equal(runeRef.BTN_HINT, "Hint")

        -- Override an enUS client to Spanish in-place
        assert.equal(Locale.Apply("esES"), "esES")
        assert.equal(ns.L, coreRef)
        assert.equal(ns.Runecraft.L, runeRef)
        assert.equal(coreRef.BTN_SETTINGS, "Ajustes")
        assert.equal(runeRef.BTN_HINT, "Pista")
        assert.equal(ns.Tilecraft.L.BTN_SHUFFLE, "Mezclar")
        assert.equal(ns.Matchcraft.L.BTN_NEW_DEAL, "Nueva partida")
        assert.equal(ns.Orbcraft.L.BTN_SWAP_ORB, "Cambiar orbe")
        assert.equal(ns.Forgecraft.L.BTN_NEW_FORGE, "Nueva forja")
        assert.equal(ns.Triadcraft.L.BTN_NEW_MATCH, "Nueva partida")
        assert.equal(ns.Sapcraft.L.BTN_NEW_FIELD, "Nuevo campo")
        assert.equal(ns.Glyphcraft.L.BTN_RESET_PUZZLE, "Reiniciar")
        assert.equal(ns.Peakcraft.L.BTN_NEW_DEAL, "Nueva partida")
        assert.equal(ns.Rollcraft.L.BTN_NEW_RUN, "Nueva partida")

        -- Switch back to system ("auto" -> enUS)
        assert.equal(Locale.Apply("auto"), "enUS")
        assert.equal(coreRef.BTN_SETTINGS, "Settings")
        assert.equal(runeRef.BTN_HINT, "Hint")

        -- Override an esMX system client to English, then back to auto
        Locale.SetCode("esMX")
        assert.equal(Locale.GetCode(), "esMX")
        assert.equal(coreRef.BTN_SETTINGS, "Ajustes")

        assert.equal(Locale.Apply("enUS"), "enUS")
        assert.equal(coreRef.BTN_SETTINGS, "Settings")
        assert.equal(Locale.Apply("auto"), "esMX")
        assert.equal(coreRef.BTN_SETTINGS, "Ajustes")
    end)

    it("notifies pure-Lua game tables on live language change", function()
        local ns = { _localeOverride = "enUS" }
        WowMock.LoadCorePure(ns)
        WowMock.LoadAddonFile("Games/Forgecraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Forgecraft/Game.lua", ns)
        WowMock.LoadAddonFile("Games/Triadcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Triadcraft/Game.lua", ns)
        WowMock.LoadAddonFile("Games/Peakcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Peakcraft/Game.lua", ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Relics.lua", ns)
        WowMock.LoadAddonFile("Games/Rollcraft/Game.lua", ns)

        local FGame = ns.Forgecraft.Game
        local TGame = ns.Triadcraft.Game
        local PGame = ns.Peakcraft.Game
        local RRelics = ns.Rollcraft.Relics
        local RGame = ns.Rollcraft.Game

        assert.equal(FGame.GetTierInfo(1).name, "Rough Stone")
        assert.equal(FGame.GetTierInfo(1).rarity, "Poor")
        assert.equal(TGame.DIFF_LABELS.adept, "Adept")
        assert.equal(TGame.RULE_LABELS.reverse, "Reverse")
        assert.equal(ns.Triadcraft.CARDS[1].name, "Kobold")
        assert.equal(PGame.MODE_LABELS.classic, "Classic")
        assert.equal(RGame.DIFF_LABELS.tavern, "Tavern")
        assert.equal(RGame.HANDS[1].name, "Five of a Kind")
        assert.equal(RRelics.GetById("sixth_die").name, "Loaded Sixth Die")

        ns.Locale.Apply("esES")
        assert.equal(FGame.GetTierInfo(1).name, "Piedra basta")
        assert.equal(FGame.GetTierInfo(1).rarity, "Pobre")
        assert.equal(TGame.DIFF_LABELS.adept, "Adepto")
        assert.equal(TGame.RULE_LABELS.reverse, "Inverso")
        assert.equal(ns.Triadcraft.CARDS[1].name, "Kóbold")
        assert.equal(PGame.MODE_LABELS.classic, "Clásico")
        assert.equal(RGame.DIFF_LABELS.tavern, "Taberna")
        assert.equal(RGame.HANDS[1].name, "Repóker")
        assert.equal(RRelics.GetById("sixth_die").name, "Sexto dado cargado")

        ns.Locale.Apply("auto")
        assert.equal(FGame.GetTierInfo(1).name, "Rough Stone")
        assert.equal(TGame.DIFF_LABELS.adept, "Adept")
        assert.equal(PGame.MODE_LABELS.classic, "Classic")
        assert.equal(RGame.DIFF_LABELS.tavern, "Tavern")
    end)
end)
