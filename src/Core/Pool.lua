-- Games: Generic object/frame pool.

local _, ns = ...

function ns.CreatePool(createFn, resetFn)
    local free = {}
    return {
        Acquire = function()
            local obj = table.remove(free)
            if not obj then
                obj = createFn()
            end
            return obj
        end,
        Release = function(obj)
            if resetFn then
                resetFn(obj)
            end
            free[#free + 1] = obj
        end,
    }
end
