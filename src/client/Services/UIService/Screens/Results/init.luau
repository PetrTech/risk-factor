local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children

local Canvas = require(script.Parent.Parent.Components.Canvas)
local Button = require(script.Parent.Parent.Components.Button)

local Results = {}

function Results.Init(state)
	local scope = state.Scope:deriveScope()
	Results.Data = scope:Value({})
	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Results"
	end)

	local isWinner = scope:Computed(function(use)
		return use(Results.Data.winner) == true
	end)

	local buttonText = scope:Computed(function(use)
		if use(isWinner) then
			return "winner winner chicken dinner"
		else
			return "LOOOSERRR, menu?"
		end
	end)

	local gui = Canvas(scope, {
		scope:New "Frame" {
			Name = "Root",
			Visible = isOpen,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			[Children] = {
				scope:New "UIListLayout" {
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
				},
				Button({
					Scope = scope,
					Text = buttonText,
					LayoutOrder = 1,
					OnClick = function()
						state.Open("Main")
					end,
				}),
			},
		},
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Results
