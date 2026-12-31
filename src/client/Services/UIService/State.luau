local Fusion = require("@game/ReplicatedStorage/Vendor/fusion")

local scoped = Fusion.scoped
local peek = Fusion.peek

local State = {}

local rootScope = scoped(Fusion)
State.Scope = rootScope
State.ActiveMenu = rootScope:Value("Main")

function State.Open(menuName: string)
	if peek(State.ActiveMenu) == menuName then
		return
	end
	State.ActiveMenu:set(menuName)
end

function State.CloseAll()
	State.Open("None")
end

return State
