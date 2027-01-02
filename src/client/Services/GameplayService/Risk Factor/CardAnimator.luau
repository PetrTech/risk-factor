local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CardAnimator = {}

-- Spawn & move
CardAnimator.CARD_WIDTH = 0.592
CardAnimator.SELECTED_LIFT_Y = 0.12 -- tune to your table/hand scale
CardAnimator.LIFT_SMOOTHING = 10
CardAnimator.CARD_GAP = 0.145
CardAnimator.MOVE_TWEEN_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
CardAnimator.DECK_TWEEN_INFO = TweenInfo.new(0.32, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)

-- Tilt animation
CardAnimator.MAX_ROLL_DEG = 5
CardAnimator.MAX_PITCH_DEG = 0.25
CardAnimator.VELOCITY_SCALE = 4.5
CardAnimator.VELOCITY_DEADZONE = 0.1
CardAnimator.TILT_SMOOTHING = 12

type TiltState = {
    lastPos: Vector3,
    basePos: Vector3,
    targetPos: Vector3?,
    rollDeg: number,
    pitchDeg: number,
    liftY: number,
    baseRotation: CFrame,
    activeTween: Tween?,
    proxy: Vector3Value?,
    deckTweening: boolean,
}

local trackedCards: { [BasePart]: TiltState } = {}
local heartbeatConn: RBXScriptConnection? = nil

local function liftOffset(liftY: number): Vector3
	return Vector3.new(0, 0, -liftY)
end

local function clearTween(state: TiltState)
	if state.activeTween then
		state.activeTween:Cancel()
		state.activeTween = nil
	end
	if state.proxy then
		state.proxy:Destroy()
		state.proxy = nil
	end
end

local function ensureLoop()
	if heartbeatConn then
		return
	end
	heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		local clampedDt = math.min(dt, 0.05)
		local liftAlpha = 1 - math.exp(-CardAnimator.LIFT_SMOOTHING * clampedDt)
		local tiltAlpha = 1 - math.exp(-CardAnimator.TILT_SMOOTHING * clampedDt)

		for card, state in trackedCards do
			if not card.Parent then
				clearTween(state)
				trackedCards[card] = nil
				continue
			end

			if state.proxy then
				state.basePos = state.proxy.Value
			end

			local velocity = if clampedDt > 1e-4 then (state.basePos - state.lastPos) / clampedDt else Vector3.zero
			state.lastPos = state.basePos

			if velocity.Magnitude < CardAnimator.VELOCITY_DEADZONE then
				velocity = Vector3.zero
			end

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

			local targetLift = if (not state.deckTweening and card:GetAttribute("Selected") == true)
				then CardAnimator.SELECTED_LIFT_Y
				else 0
			state.liftY += (targetLift - state.liftY) * liftAlpha

			local tiltOffset = CFrame.Angles(math.rad(state.pitchDeg), 0, math.rad(state.rollDeg))
			local finalPos = state.basePos + liftOffset(state.liftY)
			card.CFrame = CFrame.new(finalPos) * state.baseRotation * tiltOffset
		end

		if next(trackedCards) == nil and heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
	end)
end

function CardAnimator.EnableTilt(card: BasePart, startPos: Vector3?)
	if trackedCards[card] then
		return
	end
	local baseRotation = card.CFrame.Rotation
	local originPos = startPos or card.Position
	if startPos then
		card.CFrame = CFrame.new(originPos) * baseRotation
	end

	trackedCards[card] = {
		lastPos = originPos,
		basePos = originPos,
		rollDeg = 0,
		pitchDeg = 0,
		liftY = 0,
		baseRotation = baseRotation,
		targetPos = nil,
		activeTween = nil,
		proxy = nil,
		deckTweening = false,
	}
	card.Destroying:Once(function()
		local state = trackedCards[card]
		if state then
			clearTween(state)
		end
		trackedCards[card] = nil
	end)
	ensureLoop()
end

function CardAnimator.DisableTilt(card: BasePart)
	local state = trackedCards[card]
	trackedCards[card] = nil
	if state then
		clearTween(state)
		if card.Parent then
			card.CFrame = CFrame.new(state.basePos + liftOffset(state.liftY)) * state.baseRotation
		end
	end
end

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

function CardAnimator.GetSlotPosition(origin: Vector3, slotIndex: number): Vector3
	return origin + Vector3.new(slotIndex * (CardAnimator.CARD_WIDTH + CardAnimator.CARD_GAP), 0, 0)
end

function CardAnimator.MoveTo(card: BasePart, targetPosition: Vector3, tweenInfo: TweenInfo?)
    local state = trackedCards[card]

    if state then
        if state.deckTweening then
            return
        end

        -- Already moving toward this exact position.
        if state.targetPos and (state.targetPos - targetPosition).Magnitude < 0.001 then
            return
        end

        if not state.proxy and (state.basePos - targetPosition).Magnitude < 0.001 then
            state.targetPos = targetPosition
            return
        end

        clearTween(state)

        state.targetPos = targetPosition

        local proxy = Instance.new("Vector3Value")
        proxy.Value = state.basePos
        state.proxy = proxy

        local tween = TweenService:Create(
            proxy,
            tweenInfo or CardAnimator.MOVE_TWEEN_INFO,
            { Value = targetPosition }
        )

        state.activeTween = tween

        tween.Completed:Once(function()
            if state.activeTween == tween then
                state.basePos = targetPosition
                state.targetPos = targetPosition
                state.activeTween = nil

                if state.proxy == proxy then
                    proxy:Destroy()
                    state.proxy = nil
                end
            end
        end)

        tween:Play()
        return
    end

    if (card.Position - targetPosition).Magnitude < 0.001 then
        return
    end

    TweenService:Create(
        card,
        tweenInfo or CardAnimator.MOVE_TWEEN_INFO,
        { Position = targetPosition }
    ):Play()
end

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

	local state = trackedCards[card]
	if state then
		clearTween(state)
		state.deckTweening = true

		if (state.basePos - deckPos).Magnitude < 0.001 then
			trackedCards[card] = nil
			card:Destroy()
			return
		end

		local proxy = Instance.new("Vector3Value")
		proxy.Value = state.basePos
		state.proxy = proxy

		local tween = TweenService:Create(proxy, CardAnimator.DECK_TWEEN_INFO, { Value = deckPos })
		state.activeTween = tween

		tween.Completed:Once(function()
			clearTween(state)
			trackedCards[card] = nil
			if card and card.Parent then
				card:Destroy()
			end
		end)
		tween:Play()
		return
	end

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
