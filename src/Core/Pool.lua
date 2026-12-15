-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Pool: Generic object and frame pool.

local _, ns = ...

local remove = table.remove

---@class GamesPool
---@field Acquire fun(): any
---@field Release fun(obj: any)

---@param createFn fun(): any
---@param resetFn? fun(obj: any)
---@return GamesPool
function ns.CreatePool(createFn, resetFn)
    if type(createFn) ~= "function" then error("Games.CreatePool: createFn must be a function", 2) end
    if resetFn ~= nil and type(resetFn) ~= "function" then error("Games.CreatePool: resetFn must be a function or nil", 2) end

    local free = {}
    return {
        Acquire = function()
            local obj = remove(free)
            if not obj then obj = createFn() end
            return obj
        end,
        Release = function(obj)
            if resetFn then resetFn(obj) end
            free[#free + 1] = obj
        end,
    }
end
