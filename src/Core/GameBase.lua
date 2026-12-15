-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- GameBase: Shared mixin and Shell <-> Game lifecycle contract.

local _, ns = ...

local STATE = ns.STATE
local L = ns.L or (ns.Locale and ns.Locale.IDENTITY)
local COLORS = ns.UI.COLORS

---@class GamesTutorialStep
---@field title string
---@field icon? any
---@field prompt? string
---@field guideText? string

---@class GamesGameModel
---@field isTutorial? boolean
---@field state string
---@field Serialize? fun(self: any): table|nil
---@field RestoreState? fun(self: any, data: table): boolean
---@field LoadTutorialStep? fun(self: any, step: table)
---@field ResetToIdle? fun(self: any)

---@class GamesGameBoard
---@field BindGame fun(self: any, game: any)
---@field Resize fun(self: any, w: number, h: number)
---@field OnUpdate fun(self: any, dt: number)
---@field ClearAllAnimations fun(self: any)
---@field FinishAndSnap fun(self: any)
---@field SpawnCenterPopup? fun(self: any, text: string, size?: number, color?: number[])

---@class GamesGameDef
---@field id string
---@field name string
---@field shortDesc? string
---@field icon? any
---@field tutorialOfferBody? string
---@field tutorialCompleteBody? string
---@field tutorialCompleteIcon? any
---@field tutorialGuideText? string
---@field Game? { New: fun(): GamesGameModel }
---@field Board? { New: fun(stageParent: any, owner: GamesGameDef): GamesGameBoard }
---@field Tutorials? { Count: fun(): integer, Get: fun(stepIdx?: integer): GamesTutorialStep|nil }
---@field shell? GamesAddon
---@field db? table
---@field game? GamesGameModel
---@field board? GamesGameBoard
---@field runStartBest? integer
---@field InitDB? fun(self: GamesGameDef, gameDB: table)
---@field GetHeaderStatus? fun(self: GamesGameDef): string
---@field GetPickerStats? fun(self: GamesGameDef): string
---@field RefreshSidebar? fun(self: GamesGameDef)
---@field CreateSidebar? fun(self: GamesGameDef, sidebarParent: any)
---@field NewRun? fun(self: GamesGameDef)
---@field OnRestored? fun(self: GamesGameDef)
---@field Mount? fun(self: GamesGameDef, shell: GamesAddon, stageParent: any, sidebarParent: any)
---@field GetTutorialStepCount? fun(self: GamesGameDef): integer
---@field StartTutorialStep? fun(self: GamesGameDef, stepIdx: integer): GamesTutorialStep|nil
---@field StopTutorial? fun(self: GamesGameDef)
---@field HasSavedSession? fun(self: GamesGameDef): boolean
---@field StartGame? fun(self: GamesGameDef, forceNew?: boolean)
---@field IsPlaying? fun(self: GamesGameDef): boolean
---@field SaveSession? fun(self: GamesGameDef)
---@field ClearSession? fun(self: GamesGameDef)
---@field OnResize? fun(self: GamesGameDef, availW: number, availH: number)
---@field OnUpdate? fun(self: GamesGameDef, dt: number)
---@field OnHide? fun(self: GamesGameDef)
---@field OnDeactivate? fun(self: GamesGameDef)
---@field ResetProgress? fun(self: GamesGameDef)
---@field ShowLevelUpEffect? fun(self: GamesGameDef, newLevel: integer)
---@field RefreshLocale? fun(self: GamesGameDef)
---@field OnTutorialStepDone? fun(self: GamesGameDef)
---@field [string] any

---@class GamesGameBase : GamesGameDef
local GameBase = {}
ns.GameBase = GameBase

---@generic T : table
---@param target T
---@return T
function GameBase.Apply(target)
    if type(target) ~= "table" then error("Games.GameBase.Apply expected a table", 2) end
    for k, v in pairs(GameBase) do
        if k ~= "Apply" and target[k] == nil then target[k] = v end
    end
    return target
end

---@param shell GamesAddon
---@param stageParent any
---@param sidebarParent any
function GameBase:Mount(shell, stageParent, sidebarParent)
    if type(self.Game) ~= "table" or type(self.Game.New) ~= "function" then
        error("Games.GameBase:Mount requires Game.New on " .. tostring(self.id or "game"), 2)
    end
    if type(self.Board) ~= "table" or type(self.Board.New) ~= "function" then
        error("Games.GameBase:Mount requires Board.New on " .. tostring(self.id or "game"), 2)
    end
    self.shell = shell
    self.game = self.Game.New()
    self.board = self.Board.New(stageParent, self)
    if self.CreateSidebar then self:CreateSidebar(sidebarParent) end
end

---@return integer
function GameBase:GetTutorialStepCount()
    return self.Tutorials and self.Tutorials.Count() or 0
end

---@param stepIdx integer
---@return GamesTutorialStep|nil
function GameBase:StartTutorialStep(stepIdx)
    if not self.Tutorials then return nil end
    local step = self.Tutorials.Get(stepIdx)
    if not step then return nil end

    self.game:LoadTutorialStep(step)
    self.board:BindGame(self.game)
    return {
        title = step.title,
        icon = step.icon or self.icon,
        prompt = step.prompt,
        guideText = step.guideText or self.tutorialGuideText,
    }
end

function GameBase:StopTutorial()
    if self.board then self.board:ClearAllAnimations() end
end

---@return boolean
function GameBase:HasSavedSession()
    return self.db and self.db.savedGame ~= nil and true or false
end

---@return boolean
function GameBase:IsPlaying()
    return self.game and not self.game.isTutorial and self.game.state == STATE.PLAYING and true or false
end

function GameBase:SaveSession()
    if not self.db or not self.game then return end
    if self:IsPlaying() and self.game.Serialize then
        local data = self.game:Serialize()
        if data then self.db.savedGame = data end
    end
end

function GameBase:ClearSession()
    if not self.db then return end
    self.db.savedGame = nil
end

---@param forceNew? boolean
function GameBase:StartGame(forceNew)
    if not forceNew and self:IsPlaying() then
        self.board:FinishAndSnap()
        self:SaveSession()
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    if not forceNew and self.db and self.db.savedGame and self.game.RestoreState and self.game:RestoreState(self.db.savedGame) then
        if self.OnRestored then self:OnRestored() end
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    if self.shell then self.shell:ResetRunXP() end
    self:ClearSession()
    if self.NewRun then self:NewRun() end
    self.board:BindGame(self.game)
    self:SaveSession()
    self:RefreshSidebar()
end

---@param availW number
---@param availH number
function GameBase:OnResize(availW, availH)
    if not self.board then return end
    self.board:Resize(availW, availH)
    self:RefreshSidebar()
end

---@param dt number
function GameBase:OnUpdate(dt)
    if self.board then self.board:OnUpdate(dt) end
end

function GameBase:OnHide()
    if self.board then self.board:FinishAndSnap() end
    self:SaveSession()
end

function GameBase:OnDeactivate()
    self:OnHide()
end

function GameBase:ResetProgress()
    self.runStartBest = 0
    if self.board then self.board:ClearAllAnimations() end
    if self.game and self.game.ResetToIdle then self.game:ResetToIdle() end
end

---@param newLevel integer
function GameBase:ShowLevelUpEffect(newLevel)
    local fmt = (L and L.LEVEL_UP_POPUP) or "LEVEL UP! Lv. %d"
    if self.board and self.board.SpawnCenterPopup then self.board:SpawnCenterPopup(fmt:format(newLevel), 24, COLORS.goldBright) end
end

function GameBase:OnTutorialStepDone()
    if self.shell then self.shell:OnTutorialStepDone() end
end
