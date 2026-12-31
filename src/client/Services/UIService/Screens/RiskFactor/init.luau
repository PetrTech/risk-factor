local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
local CameraService = require("../../CameraService")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children
local peek = Fusion.peek

local Canvas = require(script.Parent.Parent.Components.Canvas)
local Button = require(script.Parent.Parent.Components.Button)

local RiskFactor = {}

RiskFactor.Scope = nil

function RiskFactor.Init(state)
	local scope = state.Scope:deriveScope()
    RiskFactor.Scope = scope
    RiskFactor.SelectedCardAmount = scope:Value(0)
    RiskFactor.SelectedCards = scope:Value({})
    RiskFactor.SelectingCards = scope:Value(false)
    RiskFactor.CardsSubmittedCallback = nil
    RiskFactor.CanDiscard = scope:Value(true)

	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Risk Factor" and use(RiskFactor.SelectingCards) == true
	end)

    local canSubmit = scope:Computed(function(use)
        return use(RiskFactor.SelectedCardAmount) == 5
    end)

    local discardText = scope:Computed(function(use)
        if use(RiskFactor.CanDiscard) then
            return "Discard"
        else
            return "You may discard only once per round."
        end
    end)

    local submitText = scope:Computed(function(use)
        if use(canSubmit) then
            return "Submit"
        else
            return "Select 5 cards."
        end
    end)

	local gui = Canvas(scope, {
		scope:New "Frame" {
			Name = "Root",
			Visible = isOpen,
            Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
 
			[Children] = {
                scope:New "UIListLayout" {
                    FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                },
				Button({
					Scope = scope,
					Text = discardText,
					LayoutOrder = 2,
					OnClick = function()
                        if not peek(RiskFactor.CanDiscard) then
                            print("Can't continue, discard is disabled.")
                            return
                        end
                        NetRiskFactor.DiscardCards.packet:Fire(peek(RiskFactor.SelectedCards))
					end,
				}),
                Button({
					Scope = scope,
					Text = submitText,
					LayoutOrder = 1,
					OnClick = function()
                        if not peek(canSubmit) then
                            print("Can't continue, not enough cards.", peek(RiskFactor.SelectedCardAmount))
                            return
                        end

                        NetRiskFactor.CommitCards.packet:Fire(peek(RiskFactor.SelectedCards))
                        CameraService.SetFOV(60)
                        if RiskFactor.CardsSubmittedCallback then
                            RiskFactor.CardsSubmittedCallback()
                        end
					end,
				}),
			},
		},
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return RiskFactor
