local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CardAnimator = {}

-- Spawn & move
CardAnimator.CARD_WIDTH = 0.592
CardAnimator.OVERLAP_LIFT_Y = 0
CardAnimator.LIFT_SMOOTHING = 14
CardAnimator.LIFT_SPEED_THRESHOLD = 0
CardAnimator.CARD_GAP = 0.145
CardAnimator.MOVE_TWEEN_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
CardAnimator.DECK_TWEEN_INFO = TweenInfo.new(0.25, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)

-- Tilt animation
CardAnimator.MAX_ROLL_DEG = 5
CardAnimator.MAX_PITCH_DEG = 0.25
CardAnimator.VELOCITY_SCALE = 4.5
CardAnimator.VELOCITY_DEADZONE = 0.1 -- micro-jitter avoidance
CardAnimator.TILT_SMOOTHING = 20

type TiltState = {
	lastPos: Vector3,
	rollDeg: number,
	pitchDeg: number,
	liftY: number,
	baseRotation: CFrame,
}

local trackedCards: { [BasePart]: TiltState } = {}
local heartbeatConn: RBXScriptConnection? = nil

--[=[
	Animates tilt and lift (card avoidance)
]=]
local function ensureLoop()
	if heartbeatConn then
		return
	end
	heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		local cards = {}
		local index = 0
		for card, state in trackedCards do
			if not card.Parent then
				trackedCards[card] = nil
				continue
			end

			index += 1
			local truePos = card.Position - Vector3.new(0, state.liftY, 0)
			local velocity = if dt > 1e-4 then (truePos - state.lastPos) / dt else Vector3.zero
			state.lastPos = truePos

			if velocity.Magnitude < CardAnimator.VELOCITY_DEADZONE then
				velocity = Vector3.zero
			end

			table.insert(cards, {
				order = index,
				card = card,
				state = state,
				truePos = truePos,
				velocity = velocity,
			})
		end

		local overlapRadius = CardAnimator.CARD_WIDTH + CardAnimator.CARD_GAP * 0.8
		local liftAlpha = 1 - math.exp(-CardAnimator.LIFT_SMOOTHING * dt)
		local tiltAlpha = 1 - math.exp(-CardAnimator.TILT_SMOOTHING * dt)

		for i, entry in cards do
			local card, state, truePos, velocity = entry.card, entry.state, entry.truePos, entry.velocity

			local targetRoll = math.clamp(
				-velocity.X * CardAnimator.VELOCITY_SCALE,
				-CardAnimator.MAX_ROLL_DEG,
				CardAnimator.MAX_ROLL_DEG
			)
			local targetPitch = math.clamp(
				velocity.Z * CardAnimator.VELOCITY_SCALE,
				-CardAnimator.MAX_PITCH_DEG,
				CardAnimator.MAX_PITCH_DEG
			)

			state.rollDeg += (targetRoll - state.rollDeg) * tiltAlpha
			state.pitchDeg += (targetPitch - state.pitchDeg) * tiltAlpha

			local targetLift = 0
			local mySpeed = velocity.Magnitude
			if mySpeed > CardAnimator.LIFT_SPEED_THRESHOLD then
				for j, other in cards do
					if i == j then
						continue
					end
					local dx = math.abs(truePos.X - other.truePos.X)
					local dz = math.abs(truePos.Z - other.truePos.Z)
					if dx < overlapRadius and dz < CardAnimator.CARD_WIDTH then
						local otherSpeed = other.velocity.Magnitude
						if mySpeed > otherSpeed or (math.abs(mySpeed - otherSpeed) < 0.05 and tostring(card) > tostring(other.card)) then
							targetLift = CardAnimator.OVERLAP_LIFT_Y
							break
						end
					end
				end
			end

			state.liftY += (targetLift - state.liftY) * liftAlpha

			local tiltOffset = CFrame.Angles(math.rad(state.pitchDeg), 0, math.rad(state.rollDeg))
			local finalPos = truePos + Vector3.new(0, state.liftY, 0)
			card.CFrame = CFrame.new(finalPos) * state.baseRotation * tiltOffset
		end

		if next(trackedCards) == nil and heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
	end)
end

--[=[
	Allows a card to tilt
]=]
function CardAnimator.EnableTilt(card: BasePart)
	if trackedCards[card] then
		return
	end
	trackedCards[card] = {
		lastPos = card.Position,
		rollDeg = 0,
		pitchDeg = 0,
		liftY = 0,
		baseRotation = card.CFrame.Rotation,
	}
	card.Destroying:Once(function()
		trackedCards[card] = nil
	end)
	ensureLoop()
end

function CardAnimator.DisableTilt(card: BasePart)
	local state = trackedCards[card]
	trackedCards[card] = nil
	if state and card.Parent then
		card.CFrame = CFrame.new(card.Position) * state.baseRotation
	end
end

--[=[
	Gets the player's deck position
]=]
function CardAnimator.GetDeckPosition(staticRoot: Instance, fallbackAttachment: Attachment?): Vector3
	local deck = staticRoot:FindFirstChild("Deck")
	if deck then
		if deck:IsA("BasePart") then
			return deck.Position
		elseif deck:IsA("Attachment") then
			return deck.WorldPosition
		elseif deck:IsA("Model") then
			return deck:GetPivot().Position
		end
	end
	return if fallbackAttachment then fallbackAttachment.WorldPosition else Vector3.zero
end

--[=[
	Gets the base slot position
]=]
function CardAnimator.GetSlotPosition(origin: Vector3, slotIndex: number): Vector3
	return origin + Vector3.new(slotIndex * (CardAnimator.CARD_WIDTH + CardAnimator.CARD_GAP), 0, 0)
end

--[=[
	Moves a card to another position
]=]
function CardAnimator.MoveTo(card: BasePart, targetPosition: Vector3, tweenInfo: TweenInfo?)
	if (card.Position - targetPosition).Magnitude < 0.001 then
		return
	end
	TweenService:Create(card, tweenInfo or CardAnimator.MOVE_TWEEN_INFO, { Position = targetPosition }):Play()
end

--[=[
	Sends the card to the deck
]=]
function CardAnimator.SendToDeckAndDestroy(
	card: BasePart,
	deckPos: Vector3,
	tagToRemove: string?,
	onBeforeTween: ((BasePart) -> ())?
)
	if not card or not card.Parent then
		return
	end

	if tagToRemove then
		card:RemoveTag(tagToRemove)
	end
	card:SetAttribute("Selected", false)
	card:SetAttribute("Hovered", false)

	local highlight = card:FindFirstChildOfClass("Highlight")
	if highlight then
		highlight:Destroy()
	end

	if onBeforeTween then
		onBeforeTween(card)
	end

	CardAnimator.DisableTilt(card)

	if (card.Position - deckPos).Magnitude < 0.001 then
		card:Destroy()
		return
	end

	local tween = TweenService:Create(card, CardAnimator.DECK_TWEEN_INFO, { Position = deckPos })
	tween.Completed:Once(function()
		if card and card.Parent then
			card:Destroy()
		end
	end)
	tween:Play()
end

return CardAnimator
