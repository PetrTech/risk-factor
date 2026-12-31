local State = require("@self/State")

local UIService = {}

UIService.State = State

function UIService.Init()
    print("<UIService> INIT")
    
    print("<UIService> Create screens")
    for _, screen in ipairs(script.Screens:GetChildren()) do
		if screen:IsA("ModuleScript") then
			local screenModule = require(screen)
			if screenModule.Init then
				screenModule.Init(UIService.State)
			end
		end
	end

    print("<UIService> Created screens")
end

return UIService
