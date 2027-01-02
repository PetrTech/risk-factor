local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Vendor.fusion)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

export type ButtonProps = {
	Scope: Fusion.Scope,
	Text: Fusion.UsedAs<string>?,
	OnClick: (() -> ())?,
	Disabled: Fusion.UsedAs<boolean>?,
	LayoutOrder: Fusion.UsedAs<number>?,
	Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    Visible: Fusion.UsedAs<boolean>?,
	HoverColor: Color3,
	PressedColor: Color3,
	DefaultColor: Color3,
	Transparency: Fusion.UsedAs<number>?,
	TextTransparency: Fusion.UsedAs<number>?,
}

return function (props: ButtonProps): GuiButton
	local scope = props.Scope:deriveScope()

	local isHovered = scope:Value(false)
	local isPressed = scope:Value(false)

	local isDisabled = scope:Computed(function(use)
		return if props.Disabled then use(props.Disabled) else false
	end)

	local backgroundColor = scope:Computed(function(use)
		if use(isDisabled) then
			return props.DefaultColor
		elseif use(isPressed) then
			return props.PressedColor
		elseif use(isHovered) then
			return props.HoverColor
		end
		return props.DefaultColor
	end)

	local animatedColor = scope:Spring(backgroundColor, 28, 0.85)

	local button = scope:New "ImageButton" {
		Name = "Button",
		AutoButtonColor = false,
		Active = scope:Computed(function(use)
			return not use(isDisabled)
		end),
		Size = props.Size or UDim2.fromOffset(160, 42),
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = Color3.new(0,0,0),
		Image = "rbxassetid://140356406793303",
		BackgroundTransparency = 1,
		ImageColor3 = animatedColor,
		ImageTransparency = props.Transparency or 0,
        Position = props.Position or UDim2.fromOffset(0, 0),
        Visible = props.Visible,

		[Children] = {
			scope:New "UISizeConstraint" {
				MinSize = Vector2.new(0, 50),
			},
			scope:New "TextLabel" {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Active = false,
				Text = props.Text or "Button",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextTransparency = props.TextTransparency or 0,
				FontFace = Font.fromId(12187376739, Enum.FontWeight.Medium, Enum.FontStyle.Normal),
				TextSize = 20,
			},
		},

		[OnEvent "MouseEnter"] = function()
			if peek(isDisabled) then
				return
			end
			isHovered:set(true)
		end,

		[OnEvent "MouseLeave"] = function()
			isHovered:set(false)
			isPressed:set(false)
		end,

		[OnEvent "MouseButton1Down"] = function()
			if peek(isDisabled) then
				return
			end
			isPressed:set(true)
		end,

		[OnEvent "MouseButton1Up"] = function()
			isPressed:set(false)
		end,

		[OnEvent "Activated"] = function()
			if peek(isDisabled) then
				return
			end
			if props.OnClick then
				props.OnClick()
			end
		end,
	}

	local inputEnded = Players.LocalPlayer and game:GetService("UserInputService").InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isPressed:set(false)
		end
	end)
	if inputEnded then
		table.insert(scope, inputEnded)
	end

	return button
end
