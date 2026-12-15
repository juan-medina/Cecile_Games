-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Core.GameBase", function()
    local ns
    local GameBase
    local STATE

    local function MakeStubGame(savedOverride)
        local state = {
            bound = 0,
            newRuns = 0,
            restored = 0,
            refreshed = 0,
            saved = 0,
            cleared = 0,
            sidebarCreated = 0,
            resetCalled = false,
            tutLoaded = nil,
            centerPopups = {},
        }
        local gameDef = {
            id = "stub",
            name = "Stub Game",
            icon = 12345,
            db = { savedGame = savedOverride },
            Game = {
                New = function()
                    return {
                        state = "IDLE",
                        isTutorial = false,
                        Serialize = function(self)
                            return { score = 42, state = self.state }
                        end,
                        RestoreState = function(self, data)
                            if not data or data.invalid then return false end
                            self.state = STATE.PLAYING
                            self.isTutorial = false
                            return true
                        end,
                        LoadTutorialStep = function(self, step)
                            state.tutLoaded = step
                            self.state = STATE.PLAYING
                            self.isTutorial = true
                        end,
                        ResetToIdle = function(self)
                            self.state = STATE.IDLE
                            state.resetCalled = true
                        end,
                    }
                end,
            },
            Board = {
                New = function()
                    return {
                        BindGame = function()
                            state.bound = state.bound + 1
                        end,
                        Resize = function() end,
                        OnUpdate = function() end,
                        ClearAllAnimations = function()
                            state.cleared = state.cleared + 1
                        end,
                        FinishAndSnap = function() end,
                        SpawnCenterPopup = function(_, text)
                            state.centerPopups[#state.centerPopups + 1] = text
                        end,
                    }
                end,
            },
            Tutorials = {
                Count = function()
                    return 2
                end,
                Get = function(idx)
                    if idx == 1 then return { title = "Step 1", prompt = "Do thing" } end
                    return nil
                end,
            },
            CreateSidebar = function()
                state.sidebarCreated = state.sidebarCreated + 1
            end,
            RefreshSidebar = function()
                state.refreshed = state.refreshed + 1
            end,
            NewRun = function(self)
                state.newRuns = state.newRuns + 1
                self.game.state = STATE.PLAYING
                self.game.isTutorial = false
            end,
            OnRestored = function()
                state.restored = state.restored + 1
            end,
        }
        GameBase.Apply(gameDef)
        return gameDef, state
    end

    before_each(function()
        ns = WowMock.LoadAddonFile("Core/Locale.lua")
        WowMock.LoadAddonFile("Core/Util.lua", ns)
        ns.UI = { COLORS = { goldBright = { 1, 0.84, 0.25 } } }
        WowMock.LoadAddonFile("Core/GameBase.lua", ns)
        GameBase = ns.GameBase
        STATE = ns.STATE
    end)

    it("fails fast on invalid Apply or Mount targets", function()
        assert.throws(function()
            GameBase.Apply("bad")
        end, "expected a table")

        local broken = GameBase.Apply({ id = "broken" })
        assert.throws(function()
            broken:Mount({}, {}, {})
        end, "requires Game.New")
    end)

    it("applies defaults without overriding existing hooks and mounts cleanly", function()
        local g, state = MakeStubGame(nil)
        local shell = {
            resetCount = 0,
            ResetRunXP = function(self)
                self.resetCount = self.resetCount + 1
            end,
        }
        g:Mount(shell, {}, {})
        assert.equal(state.sidebarCreated, 1)
        assert.equal(g:GetTutorialStepCount(), 2)

        g:StartGame(false)
        assert.equal(shell.resetCount, 1)
        assert.equal(state.newRuns, 1)
        assert.equal(state.bound, 1)
        assert.is_true(g:IsPlaying())
        assert.is_true(g:HasSavedSession())

        g:ShowLevelUpEffect(3)
        assert.equal(state.centerPopups[1], "LEVEL UP! Lv. 3")
    end)

    it("restores saved session when valid and starts fresh when invalid", function()
        local g, state = MakeStubGame({ ok = true })
        g:Mount(nil, {}, {})
        g:StartGame(false)
        assert.equal(state.restored, 1)
        assert.equal(state.newRuns, 0)

        local g2, state2 = MakeStubGame({ invalid = true })
        g2:Mount(nil, {}, {})
        g2:StartGame(false)
        assert.equal(state2.restored, 0)
        assert.equal(state2.newRuns, 1)
    end)

    it("handles tutorial steps and ResetProgress", function()
        local g, state = MakeStubGame(nil)
        g:Mount(nil, {}, {})
        local info = g:StartTutorialStep(1)
        assert.not_nil(info)
        assert.equal(info.title, "Step 1")
        assert.is_false(g:IsPlaying())
        assert.is_nil(g:StartTutorialStep(99))

        g.runStartBest = 500
        g:ResetProgress()
        assert.equal(g.runStartBest, 0)
        assert.is_true(state.resetCalled)
        assert.equal(state.cleared, 1)
    end)
end)
