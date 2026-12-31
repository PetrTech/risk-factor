local HttpService = game:GetService("HttpService")
--[=[
    Creates a new ScreenGui with the given children and returns it along with a Fusion scope.
]=]

local Fusion = require("@game/ReplicatedStorage/Vendor/fusion")

local Children = Fusion.Children

return function(scope, children)
    local gui = scope:New "ScreenGui" {
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Name = HttpService:GenerateGUID(true),
        [Children] = children,
    }

    return gui, scope
end
