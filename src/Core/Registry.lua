-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Registry: Game registration and lookup registry.

local _, ns = ...

---@class GamesRegistry
local Registry = {}
ns.Registry = Registry

---@type GamesGameDef[]
local ordered = {}
---@type table<string, GamesGameDef>
local byId = {}

---@param gameDef GamesGameDef
---@return GamesGameDef
function Registry:RegisterGame(gameDef)
    if type(gameDef) ~= "table" then error("Games.Registry:RegisterGame expected a table") end
    if type(gameDef.id) ~= "string" or gameDef.id == "" then error("Games.Registry:RegisterGame requires a non-empty string 'id'") end
    if type(gameDef.name) ~= "string" or gameDef.name == "" then error("Games.Registry:RegisterGame requires a non-empty string 'name'") end

    local id = gameDef.id:lower()
    gameDef.id = id

    if byId[id] then
        for i, existing in ipairs(ordered) do
            if existing.id == id then
                ordered[i] = gameDef
                break
            end
        end
    else
        ordered[#ordered + 1] = gameDef
    end
    byId[id] = gameDef
    return gameDef
end

---@param id string|nil
---@return GamesGameDef|nil
function Registry:GetGame(id)
    if type(id) ~= "string" or id == "" then return nil end
    return byId[id:lower()]
end

---@return GamesGameDef[]
function Registry:GetGames()
    return ordered
end

---@return string|nil
function Registry:GetDefaultGameId()
    return ordered[1] and ordered[1].id or nil
end

---@return integer
function Registry:Count()
    return #ordered
end
