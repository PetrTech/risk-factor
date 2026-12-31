local NetCommon = require("@game/ReplicatedStorage/Shared/Net/Common")
local UIService = require(script.Parent.UIService)
local CameraService = require(script.Parent.CameraService)

local GameplayService = {}

function GameplayService.Init()
    print("<GameplayService> INIT")
    print("<GameplayService> Initialize games")
    for _, g in script:GetChildren() do
        if g:IsA("ModuleScript") then
            local gameModule = require(g)
            gameModule.Init()
        end
    end

    NetCommon.Results.OnClientEvent:Connect(function(results)
        local gameModule = require(script:FindFirstChild(results.gameType))
        gameModule.Cleanup()
        CameraService.SetCameraPosition(CFrame.new(0, 0, 0))
        UIService.State.Open("Results")
        require(script.Parent.UIService.Screens.Results).Data:set(results)
        print(results)
    end)
    print("<GameplayService> Bind game result event")
end

return GameplayService
