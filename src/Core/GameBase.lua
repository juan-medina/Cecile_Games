--[[
Games: GameBase mixin and Shell <-> Game hook contract.

Every game registered with ns.Registry implements (or inherits from GameBase) the hooks below:

Required on game definition table:
  id, name, shortDesc, icon
  InitDB(self, gameDB)                -- Normalize SavedVariables subtable & store self.db = gameDB
  GetHeaderStatus(self) -> string     -- Short status displayed in top shell header
  GetPickerStats(self) -> string      -- 1-line summary on the Game Picker card
  RefreshSidebar(self)                -- Update sidebar widgets from live model/DB
  NewRun(self)                        -- Start a fresh non-tutorial run in self.game
  OnRestored(self)                    -- Sync DB/local state after self.game:RestoreState succeeds

Optional metadata:
  tutorialOfferBody, tutorialCompleteBody, tutorialCompleteIcon, tutorialGuideText

Defaulted by GameBase (override only when needed):
  Mount(self, shell, stageParent, sidebarParent)
  GetTutorialStepCount(self) -> number
  StartTutorialStep(self, stepIdx) -> { title, icon, prompt, guideText } | nil
  StopTutorial(self)
  HasSavedSession(self) -> bool
  StartGame(self, forceNew)
  IsPlaying(self) -> bool
  SaveSession(self)
  ClearSession(self)
  OnResize(self, availW, availH)
  OnUpdate(self, dt)
  OnHide(self)
  OnDeactivate(self)
  ResetProgress(self)
  ShowLevelUpEffect(self, newLevel)
  OnTutorialStepDone(self)

Expected model (self.game) & board (self.board) interface for defaults:
  self.game: isTutorial, state (ns.STATE.*), Serialize(), RestoreState(data), LoadTutorialStep(step), ResetToIdle()
  self.board: BindGame(game), Resize(w, h), OnUpdate(dt), ClearAllAnimations(), FinishAndSnap(), SpawnCenterPopup(text, size, color)
]]

local _, ns = ...

local STATE = ns.STATE
local UI = ns.UI

local GameBase = {}
ns.GameBase = GameBase

function GameBase.Apply(target)
    for k, v in pairs(GameBase) do
        if k ~= "Apply" and target[k] == nil then
            target[k] = v
        end
    end
    return target
end

function GameBase:Mount(shell, stageParent, sidebarParent)
    self.shell = shell
    self.game = self.Game.New()
    self.board = self.Board.New(stageParent, self)
    if self.CreateSidebar then
        self:CreateSidebar(sidebarParent)
    end
end

function GameBase:GetTutorialStepCount()
    return self.Tutorials and self.Tutorials.Count() or 0
end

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
    if self.board then
        self.board:ClearAllAnimations()
    end
end

function GameBase:HasSavedSession()
    return self.db and self.db.savedGame ~= nil
end

function GameBase:IsPlaying()
    return self.game and not self.game.isTutorial and self.game.state == STATE.PLAYING
end

function GameBase:SaveSession()
    if not self.db or not self.game then return end
    if self:IsPlaying() then
        local data = self.game:Serialize()
        if data then
            self.db.savedGame = data
        end
    end
end

function GameBase:ClearSession()
    if not self.db then return end
    self.db.savedGame = nil
end

function GameBase:StartGame(forceNew)
    if not forceNew and self:IsPlaying() then
        self.board:FinishAndSnap()
        self:SaveSession()
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    if not forceNew and self.db and self.db.savedGame and self.game:RestoreState(self.db.savedGame) then
        if self.OnRestored then
            self:OnRestored()
        end
        self.board:BindGame(self.game)
        self:RefreshSidebar()
        return
    end

    if self.shell then
        self.shell:ResetRunXP()
    end
    self:ClearSession()
    if self.NewRun then
        self:NewRun()
    end
    self.board:BindGame(self.game)
    self:SaveSession()
    self:RefreshSidebar()
end

function GameBase:OnResize(availW, availH)
    if not self.board then return end
    self.board:Resize(availW, availH)
    self:RefreshSidebar()
end

function GameBase:OnUpdate(dt)
    if self.board then
        self.board:OnUpdate(dt)
    end
end

function GameBase:OnHide()
    if self.board then
        self.board:FinishAndSnap()
    end
    self:SaveSession()
end

function GameBase:OnDeactivate()
    self:OnHide()
end

function GameBase:ResetProgress()
    self.runStartBest = 0
    if self.board then
        self.board:ClearAllAnimations()
    end
    if self.game and self.game.ResetToIdle then
        self.game:ResetToIdle()
    end
end

function GameBase:ShowLevelUpEffect(newLevel)
    if self.board and self.board.SpawnCenterPopup then
        self.board:SpawnCenterPopup(("LEVEL UP! Lv. %d"):format(newLevel), 24, UI.COLORS.goldBright)
    end
end

function GameBase:OnTutorialStepDone()
    if self.shell then
        self.shell:OnTutorialStepDone()
    end
end
