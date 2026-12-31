local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CardInput = {}

export type Config = {
	GetFolder: () -> Instance?,
	GetSelectedMap: () -> { [number]: any },
	SetSelected: (number, any?) -> (),
	ScreenRiskFactor: any,
}

local function getCardAtScreenPos(folder: Instance?): (Vector2) -> BasePart?
	return function(screenPos: Vector2): BasePart?
		if not folder then
			return nil
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return nil
		end

		local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { folder }

		local result = workspace:Raycast(ray.Origin, ray.Direction * 100, params)
		if result and result.Instance and result.Instance:HasTag("PlayerCard") then
			return result.Instance :: BasePart
		end
		return nil
	end
end

function CardInput.Start(config: Config)
	local lastTarget: BasePart? = nil
	local hoveringOver: BasePart? = nil
	local raycastCard = getCardAtScreenPos(config.GetFolder())

	local function getSelectedCount(): number
		local count = 0
		for _, entry in pairs(config.GetSelectedMap()) do
			if entry ~= nil then
				count += 1
			end
		end
		return count
	end

	local function syncScreenSelection()
		local selCards = {}
		local map = config.GetSelectedMap()
		for i, c in pairs(map) do
			if c ~= nil then
				local num = tonumber(i)
				if num then
					table.insert(selCards, num)
				end
			end
		end
		table.sort(selCards)
		local count = #selCards
		config.ScreenRiskFactor.SelectedCards:set(selCards)
		config.ScreenRiskFactor.SelectedCardAmount:set(count)
		config.ScreenRiskFactor.SelectingCards:set(count > 0)
	end

	local hoverConn = RunService.RenderStepped:Connect(function()
		raycastCard = getCardAtScreenPos(config.GetFolder())
		local mousePos = UserInputService:GetMouseLocation()
		local inset = GuiService:GetGuiInset()
		local currentCard = raycastCard(mousePos - inset)

		if currentCard ~= lastTarget then
			if lastTarget then
				local highlight = lastTarget:FindFirstChildOfClass("Highlight")
				if highlight then
					if lastTarget:GetAttribute("Selected") then
						highlight.FillColor = Color3.new(0, 0.592157, 0.247059)
						highlight.FillTransparency = 0.85
					else
						highlight:Destroy()
					end
				end
				lastTarget:SetAttribute("Hovered", false)
			end

			hoveringOver = currentCard

			if currentCard then
				if not currentCard:GetAttribute("Selected") then
					local highlight = Instance.new("Highlight")
					highlight.FillTransparency = 1
					highlight.Parent = currentCard
				else
					local highlight = currentCard:FindFirstChildOfClass("Highlight")
					if highlight then
						highlight.FillColor = Color3.new(0.631373, 0, 0)
						highlight.FillTransparency = 0.65
					end
				end
				currentCard:SetAttribute("Hovered", true)
			end

			lastTarget = currentCard
		end
	end)

	local clickConn = UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe then
			return
		end
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end

		local card = raycastCard(Vector2.new(input.Position.X, input.Position.Y))
		if not card then
			return
		end

		local highlight = card:FindFirstChildOfClass("Highlight")
		if not highlight then
			highlight = Instance.new("Highlight")
			highlight.Parent = card
		end

		local idx = card:GetAttribute("Index")
		if card:GetAttribute("Selected") then
			config.SetSelected(idx, nil)
			card:SetAttribute("Selected", false)

			if input.UserInputType == Enum.UserInputType.Touch then
				highlight:Destroy()
			else
				highlight.FillTransparency = 1
			end
		else
			if getSelectedCount() >= 5 then
				return
			end

			config.SetSelected(idx, {
				Instance = card,
				Suit = card:GetAttribute("Suit"),
				Rank = card:GetAttribute("Rank"),
			})
			card:SetAttribute("Selected", true)
			highlight.FillColor = Color3.new(0, 0.592157, 0.247059)
			highlight.FillTransparency = 0.85
		end

		syncScreenSelection()
	end)

	return {
		ClearTarget = function(card: BasePart)
			if lastTarget == card then
				lastTarget = nil
			end
			if hoveringOver == card then
				hoveringOver = nil
			end
		end,
		Disconnect = function()
			hoverConn:Disconnect()
			clickConn:Disconnect()
		end,
	}
end

return CardInput
