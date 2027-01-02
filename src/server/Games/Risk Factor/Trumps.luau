return function(g: any)
	return {
		{
			name = "Third Eye",
			description = "See your opponent's cards this round.",
			icon = "rbxassetid://",
			callbacks = {
				onPlay = nil,
				onDestroy = nil,
				onRoundEnd = nil,
			},
		},
		{
			name = "Lights Out",
			description = "Clears all active trump cards.",
			icon = "rbxassetid://",
			callbacks = {
				onPlay = function(game, player)
					game:ClearTrumps()
				end,
			},
		},
		{
			name = "Roll and Die, or Die Rolling",
			description = "Take a 50/50 chance. The winning and losing roles of this round will be flipped.",
			icon = "rbxassetid://",
			callbacks = {
				onPlay = nil,
				onDestroy = nil,
				onRoundEnd = nil,
			},
		},
		{
			name = "Expansion",
			description = "The total amount of playable cards on your hand increases from 8 to 10. You will automatically draw 2 cards. If this card gets removed, your hand size will go back to 8, and 2 random cards will be discarded.",
			icon = "rbxassetid://",
			callbacks = {
				onPlay = nil,
				onDestroy = nil,
			},
		},
		{
			name = "Insight",
			description = "You'll see cards your opponent draws and the score of their submitted hand.",
			icon = "rbxassetid://",
			callbacks = {
				onPlay = nil,
				onDraw = nil,
				onDestroy = nil,
				onSubmit = nil,
			},
		},
	}
end
