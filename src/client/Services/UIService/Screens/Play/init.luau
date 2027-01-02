local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetRooms = require("@game/ReplicatedStorage/Shared/Net/Rooms")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children

local Canvas = require(script.Parent.Parent.Components.Canvas)
local Button = require(script.Parent.Parent.Components.Button)

local Play = {}

function Play.Init(state)
	local scope = state.Scope:deriveScope()
	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Play"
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
				Button({
					Scope = scope,
					Text = "Back",
					LayoutOrder = 1,
					OnClick = function()
						state.Open("Main")
					end,
				}),
                Button({
					Scope = scope,
					Text = "New Room with default settings",
					LayoutOrder = 1,
					OnClick = function()
                        NetRooms.CreateRoom.packet:Fire("Risk Factor", true, {})
						print("creating room i think")
                        state.Open("Waiting")
					end,
				}),
			},
		},
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Play
