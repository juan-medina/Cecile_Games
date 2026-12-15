-- Games: Game registration and lookup registry.

local _, ns = ...

local Registry = {}
ns.Registry = Registry

local ordered = {}
local byId = {}

function Registry:RegisterGame(gameDef)
    if type(gameDef) ~= "table" then
        error("Games.Registry:RegisterGame expected a table")
    end
    if type(gameDef.id) ~= "string" or gameDef.id == "" then
        error("Games.Registry:RegisterGame requires a non-empty string 'id'")
    end
    if type(gameDef.name) ~= "string" or gameDef.name == "" then
        error("Games.Registry:RegisterGame requires a non-empty string 'name'")
    end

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

function Registry:GetGame(id)
    if type(id) ~= "string" or id == "" then
        return nil
    end
    return byId[id:lower()]
end

function Registry:GetGames()
    return ordered
end

function Registry:GetDefaultGameId()
    return ordered[1] and ordered[1].id or nil
end

function Registry:Count()
    return #ordered
end
