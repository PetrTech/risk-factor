local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetRooms = require("@game/ReplicatedStorage/Shared/Net/Rooms")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children

local Canvas = require(script.Parent.Parent.Components.Canvas)
local Button = require(script.Parent.Parent.Components.Button)

local Waiting = {}

function Waiting.Init(state)
	local scope = state.Scope:deriveScope()
	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Waiting"
	end)

	local gui = Canvas(scope, {
		scope:New "Frame" {
			Name = "Root",
			Visible = isOpen,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
 
			[Children] = {
				scope:New "UIListLayout" {
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
				},
				Button({
					Scope = scope,
					Text = "Leave",
					LayoutOrder = 1,
					OnClick = function()
						state.Open("Play")
						NetRooms.LeaveRoom.packet:Fire()
					end,
				}),
				Button({
					Scope = scope,
					Text = "Start",
					LayoutOrder = 1,
					OnClick = function()
						NetRooms.StartGame.packet:Fire()
					end,
				}),
			},
		},
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Waiting
