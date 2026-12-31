local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children

local Canvas = require(script.Parent.Parent.Components.Canvas)
local Button = require(script.Parent.Parent.Components.Button)

local Main = {}

function Main.Init(state)
	local scope = state.Scope:deriveScope()
	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Main"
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
					Text = "67",
					LayoutOrder = 1,
					OnClick = function()
						state.Open("Play")
					end,
				}),
			},
		},
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Main
