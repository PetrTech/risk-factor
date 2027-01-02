local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
local CameraService = require("../../CameraService")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children
local peek = Fusion.peek

local Canvas = require(script.Parent.Parent.Components.Canvas)
local IngameButton = require(script.Parent.Parent.Components.IngameButton)

local RiskFactor = {}

RiskFactor.Scope = nil

function RiskFactor.Init(state)
	local scope = state.Scope:deriveScope()
	local isSubmitted = scope:Value(false)
	RiskFactor.Scope = scope
	RiskFactor.SelectedCardAmount = scope:Value(0)
	RiskFactor.SelectedCards = scope:Value({})
	RiskFactor.SelectingCards = scope:Value(false)
	RiskFactor.CardsSubmittedCallback = nil
	RiskFactor.CanDiscard = scope:Value(true)
	RiskFactor.CanSubmit = scope:Value(true)
	RiskFactor.IsSubmitted = isSubmitted

	-- State
	local isOpen = scope:Computed(function(use)
		return use(state.ActiveMenu) == "Risk Factor"
	end)
	local canSubmit = scope:Computed(function(use)
		return use(RiskFactor.SelectingCards) and use(RiskFactor.SelectedCardAmount) == 5 and use(RiskFactor.CanSubmit)
	end)
	local discardDisabled = scope:Computed(function(use)
		return not use(RiskFactor.SelectingCards) or not use(RiskFactor.CanDiscard)
	end)
	local submitDisabled = scope:Computed(function(use)
		return not use(RiskFactor.SelectingCards) or not use(canSubmit)
	end)

	-- Transparency and visibility
	-- Group (whole menu)
	local groupTransparency = scope:Computed(function(use)
		if use(isOpen) then
			return 0
		end

		return 1
	end)
	local animatedGroupTransparency = scope:Spring(groupTransparency, 10, 1)
	local isVisible = scope:Computed(function(use)
		return use(isOpen) or use(animatedGroupTransparency) < 0.99
	end)

	-- Card buttons (discard, submit)
	local discardButtonTextTransparency = scope:Computed(function(use)
		if use(RiskFactor.SelectedCardAmount) == 0 then
			return 1
		end
		
		if not use(discardDisabled) then
			return 0
		end

		return 0.5
	end)
	local animatedDiscardButtonTextTransparency = scope:Spring(discardButtonTextTransparency, 12, 1)
	local submitButtonTextTransparency = scope:Computed(function(use)
		if use(RiskFactor.SelectedCardAmount) == 0 then
			return 1
		end
		
		if not use(submitDisabled) then
			return 0
		end

		return 0.5
	end)
	local animatedSubmitButtonTextTransparency = scope:Spring(submitButtonTextTransparency, 12, 1)

	-- Other animated properties
	-- Trump card button
	local trumpCardButtonWidth = scope:Computed(function(use)
		if use(RiskFactor.SelectedCardAmount) > 0 then
			return 1/3
		end

		return 1
	end)
	local animatedTrumpCardButtonWidth = scope:Spring(trumpCardButtonWidth, 17.5, 0.875)
	local trumpCardButtonSize = scope:Computed(function(use)
		return UDim2.new(use(animatedTrumpCardButtonWidth), 0, 0.06, 0)
	end)

	-- Texts
	local discardText = scope:Computed(function(use)
		if use(RiskFactor.CanDiscard) then
			return "Discard"
		elseif use(RiskFactor.IsSubmitted) then
			return "Already submitted"
		else
			return "May not discard at this time."
		end
	end)
	local submitText = scope:Computed(function(use)
		if use(RiskFactor.CanSubmit) then
			if use(RiskFactor.SelectedCardAmount) == 5 then
				return "Submit"
			else
				return "Select 5 cards to submit."
			end
		elseif use(isSubmitted) then
			return "Submit"
		else
			return "May not submit at this time."
		end
	end)

	-- Gui
	local gui = Canvas(scope, {
		scope:New("CanvasGroup")({
			Name = "Root",
			Visible = isVisible,
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			GroupTransparency = animatedGroupTransparency,

			[Children] = {
				scope:New("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Bottom,
				}),
				IngameButton({
					Scope = scope,
					Text = discardText,
					LayoutOrder = 1,
					Disabled = discardDisabled,
					TextTransparency = animatedDiscardButtonTextTransparency,
					OnClick = function()
						if not peek(RiskFactor.CanDiscard) then
							print("Can't continue, discard is disabled.")
							return
						end
						RiskFactor.CanDiscard:set(false)
						NetRiskFactor.DiscardCards.packet:Fire(peek(RiskFactor.SelectedCards))
					end,
					Size = UDim2.new(1/3, 0, 0.06, 0),
					DefaultColor = Color3.new(0, 0, 0),
					HoverColor = Color3.new(0.44, 0.15, 0.15),
					PressedColor = Color3.new(0.57, 0.23, 0.23),
				}),
				IngameButton({
					Scope = scope,
					Text = "Trump Cards",
					LayoutOrder = 2,
					Disabled = false,
					OnClick = function()
						-- TODO: FINISH CLIENT-SIDE TRUMP MENU
					end,
					Size = trumpCardButtonSize,
					DefaultColor = Color3.new(0, 0, 0),
					HoverColor = Color3.new(0.11, 0.37, 0.58),
					PressedColor = Color3.new(0.13, 0.5, 0.8),
				}),
				IngameButton({
					Scope = scope,
					Text = submitText,
					Disabled = submitDisabled,
					TextTransparency = animatedSubmitButtonTextTransparency,
					LayoutOrder = 3,
					OnClick = function()
						if not peek(canSubmit) then
							print("Can't continue, not enough cards.", peek(RiskFactor.SelectedCardAmount))
							return
						end

						isSubmitted:set(true)
						RiskFactor.CanSubmit:set(false)
						RiskFactor.CanDiscard:set(false)
						NetRiskFactor.CommitCards.packet:Fire(peek(RiskFactor.SelectedCards))
						CameraService.SetFOV(60)
						if RiskFactor.CardsSubmittedCallback then
							RiskFactor.CardsSubmittedCallback()
						end
					end,
					Size = UDim2.new(1/3, 0, 0.06, 0),
					DefaultColor = Color3.new(0, 0, 0),
					HoverColor = Color3.new(0.09, 0.36, 0.2),
					PressedColor = Color3.new(0.08, 0.55, 0.28),
				}),
			},
		}),
	})

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function RiskFactor.Reset()
	RiskFactor.IsSubmitted:set(false)
	RiskFactor.CanDiscard:set(true)
	RiskFactor.CanSubmit:set(true)
end

return RiskFactor
