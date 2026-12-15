-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

describe("Games.Glyphcraft", function()
    local Game
    local Puzzles
    local STATE

    local function IsLineSolvable(puzzle)
        local g = Game.New()
        g:NewGame(puzzle.id)
        local s = puzzle.size
        local board = {}
        for i = 1, s * s do
            board[i] = -1
        end

        local progress = true
        while progress do
            progress = false
            local line = {}
            for r = 1, s do
                for c = 1, s do
                    line[c] = board[(r - 1) * s + c]
                end
                local ok, deduced = Game.DeduceLine(s, g.rowClues[r], line)
                if not ok then return false end
                if deduced > 0 then
                    progress = true
                    for c = 1, s do
                        board[(r - 1) * s + c] = line[c]
                    end
                end
            end
            for c = 1, s do
                for r = 1, s do
                    line[r] = board[(r - 1) * s + c]
                end
                local ok, deduced = Game.DeduceLine(s, g.colClues[c], line)
                if not ok then return false end
                if deduced > 0 then
                    progress = true
                    for r = 1, s do
                        board[(r - 1) * s + c] = line[r]
                    end
                end
            end
        end

        for r = 1, s do
            for c = 1, s do
                local v = board[(r - 1) * s + c]
                if v == -1 then return false end
                local want = g:GetSolution(r, c) and 1 or 0
                if v ~= want then return false end
            end
        end
        return true
    end

    before_each(function()
        local ns = WowMock.LoadCorePure()
        WowMock.LoadAddonFile("Games/Glyphcraft/Locale.lua", ns)
        WowMock.LoadAddonFile("Games/Glyphcraft/Puzzles.lua", ns)
        WowMock.LoadAddonFile("Games/Glyphcraft/Game.lua", ns)
        Puzzles = ns.Glyphcraft.Puzzles
        Game = ns.Glyphcraft.Game
        STATE = ns.STATE
    end)

    it("computes Nonogram line clues accurately including empty lines", function()
        assert.same(Game.ComputeLineClues({ false, false, false, false, false }), { 0 })
        assert.same(Game.ComputeLineClues({ true, true, true, true, true }), { 5 })
        assert.same(Game.ComputeLineClues({ true, false, true, true, false }), { 1, 2 })
        assert.same(Game.ComputeLineClues({ false, true, false, true, false }), { 1, 1 })
    end)

    it("has 30 valid, localized, and 100% logically line-solvable puzzles across 5x5, 10x10, and 15x15", function()
        local total = 0
        local unsolvable = {}
        for _, size in ipairs(Puzzles.SIZES) do
            local list = Puzzles.GetBySize(size)
            assert.equal(#list, 10)
            for _, p in ipairs(list) do
                total = total + 1
                assert.equal(#p.rows, size, p.id .. " row count")
                for r = 1, size do
                    assert.equal(#p.rows[r], size, p.id .. " row length")
                end
                assert.is_true(#Puzzles.GetName(p) > 0, p.id .. " localized name")
                assert.not_nil(p.icon, p.id .. " icon")
                if not IsLineSolvable(p) then unsolvable[#unsolvable + 1] = p.id end
            end
        end
        assert.equal(#unsolvable, 0, "Unsolvable: " .. table.concat(unsolvable, ", "))
        assert.equal(total, 30)
    end)

    it("handles brush transitions, protects opposing marks, and detects win via clues", function()
        local g = Game.New()
        g:NewGame("5_candle")
        assert.equal(g.state, STATE.PLAYING)

        -- Right-click marks X; left-click cannot overwrite X directly
        local mRes, mMode = g:StartBrush(2, 1, "RightButton")
        assert.not_nil(mRes)
        assert.equal(mMode, Game.BRUSH.MARK)
        assert.equal(g:GetCell(2, 1), Game.CELL.MARKED)
        local blocked, bMode = g:StartBrush(2, 1, "LeftButton")
        assert.is_nil(blocked)
        assert.is_nil(bMode)

        -- Erase X with right-click, then fill with left-click
        local eRes = g:StartBrush(2, 1, "RightButton")
        assert.not_nil(eRes)
        assert.equal(g:GetCell(2, 1), Game.CELL.EMPTY)

        -- Solve 5_candle completely
        for r = 1, 5 do
            for c = 1, 5 do
                if g:GetSolution(r, c) then g:ApplyBrush(r, c, Game.BRUSH.FILL) end
            end
        end
        assert.equal(g.state, STATE.WON)
    end)

    it("highlights a deducible row or column on FindHint without mutating cells, and flags conflicts", function()
        local g = Game.New()
        g:NewGame("5_shield")

        local h1 = g:FindHint()
        assert.not_nil(h1)
        assert.equal(h1.kind, "deduce")
        assert.is_true(h1.axis == "row" or h1.axis == "col")
        assert.is_true(h1.index >= 1 and h1.index <= 5)
        assert.equal(g.moves, 0)
        assert.equal(g.filledCount, 0)
        assert.equal(g.hintsUsed, 1)

        -- Mark all 5 cells in row 1 as X even though row 1 clue is 5 -> conflict
        for c = 1, 5 do
            g:ApplyBrush(1, c, Game.BRUSH.MARK)
        end
        local h2 = g:FindHint()
        assert.not_nil(h2)
        assert.equal(h2.kind, "conflict")
        assert.equal(h2.axis, "row")
        assert.equal(h2.index, 1)
        assert.equal(g.hintsUsed, 2)
    end)

    it("serializes and restores mid-puzzle progress while rejecting solved or corrupt payloads atomically", function()
        local g = Game.New()
        g:NewGame("5_potion")
        g:ApplyBrush(1, 3, Game.BRUSH.FILL)
        g:ApplyBrush(1, 1, Game.BRUSH.MARK)
        g:Tick(14.5)
        g.milestoneAwarded[25] = true

        local saved = g:Serialize()
        assert.not_nil(saved)

        local g2 = Game.New()
        assert.is_true(g2:RestoreState(saved))
        assert.equal(g2.puzzleId, "5_potion")
        assert.equal(g2:GetCell(1, 3), Game.CELL.FILLED)
        assert.equal(g2:GetCell(1, 1), Game.CELL.MARKED)
        assert.equal(g2.elapsed, 14.5)
        assert.is_true(g2.milestoneAwarded[25])

        -- Corrupt cell value must reject without mutating g2
        local prevMoves = g2.moves
        local bad = g:Serialize()
        bad.cells[1] = 99
        assert.is_false(g2:RestoreState(bad))
        assert.equal(g2.moves, prevMoves)

        -- Already-solved grid must reject
        local solved = g:Serialize()
        for r = 1, 5 do
            for c = 1, 5 do
                solved.cells[(r - 1) * 5 + c] = g:GetSolution(r, c) and Game.CELL.FILLED or Game.CELL.EMPTY
            end
        end
        assert.is_false(g2:RestoreState(solved))
        assert.equal(g2.moves, prevMoves)
    end)

    it("enforces tutorial step rules and detects completion", function()
        local g = Game.New()
        g:LoadTutorialStep({
            size = 5,
            rows = {
                "..#..",
                "..#..",
                "#####",
                "..#..",
                "..#..",
            },
            prefilled = {
                { 1, 3 },
                { 2, 3 },
                { 4, 3 },
                { 5, 3 },
            },
            requireRow = 3,
            requireMode = Game.BRUSH.FILL,
            goalType = "row_filled",
        })

        -- Wrong row rejected
        assert.is_nil(g:ApplyBrush(1, 1, Game.BRUSH.FILL))
        -- Wrong mode rejected
        assert.is_nil(g:ApplyBrush(3, 1, Game.BRUSH.MARK))

        for c = 1, 5 do
            local res = g:ApplyBrush(3, c, Game.BRUSH.FILL)
            assert.not_nil(res)
            if c == 5 then assert.is_true(res.tutorialDone) end
        end
        assert.equal(g.state, STATE.TUTORIAL_DONE)
    end)
end)
