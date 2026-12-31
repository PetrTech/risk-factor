local t = require("@game/ReplicatedStorage/Vendor/t")

local Helpers = {}

function Helpers.strLen(min: number, max: number)
    return t.intersection(t.string, function(value: string)
        local len = #value
        if len < min or len > max then
            return false, `string length must be inbetween {min} and {max} characters long.`
        end

        return true
    end)
end

function Helpers.fixedArray(itemCheck: (any) -> (boolean, string?), exactLength: number)
    return t.intersection(t.array(itemCheck), function(value: { any })
        if #value ~= exactLength then
            return false, `Array must be exactly {exactLength} elements long.`
        end

        return true
    end)
end

function Helpers.arrayMaxLen(itemCheck: (any) -> (boolean, string?), maxLength: number)
    return t.intersection(t.array(itemCheck), function(value: { any })
        if #value > maxLength then
            return false, "Array is too long."
        end

        return true
    end)
end

return Helpers