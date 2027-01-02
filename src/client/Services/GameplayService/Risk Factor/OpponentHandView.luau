local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CardAnimator = require("./CardAnimator")

local Storage = ReplicatedStorage:WaitForChild("Game"):WaitForChild("Risk Factor")

local OpponentHandView = {}

export type Context = {
	StaticRoot: Instance,
	Folder: Instance,
}

local function getOpponentOrigin(staticRoot: Instance): Vector3
	local oppHand = staticRoot:FindFirstChild("OpponentHand")
	local firstCard = oppHand and oppHand:FindFirstChild("FirstCard")
	if firstCard and firstCard:IsA("Attachment") then
		return firstCard.WorldPosition
	end

	local playerHand = staticRoot:FindFirstChild("PlayerHand")
	local playerFirst = playerHand and playerHand:FindFirstChild("FirstCard")
	local base = if playerFirst and playerFirst:IsA("Attachment") then playerFirst.WorldPosition else Vector3.zero
	return base + Vector3.new(0, 0, -4)
end

local function getDeckPos(staticRoot: Instance): Vector3
	local oppHand = staticRoot:FindFirstChild("OpponentHand") or staticRoot:FindFirstChild("PlayerHand")
	local firstCard = oppHand and oppHand:FindFirstChild("FirstCard")
	local fallback = if firstCard and firstCard:IsA("Attachment") then firstCard else nil
	return CardAnimator.GetDeckPosition(staticRoot, fallback)
end

local function createOpponentCard(ctx: Context, cardId: string, index: number, slotIndex: number): BasePart
	local card = Storage:WaitForChild("OpponentCard"):Clone() :: BasePart
	card:SetAttribute("CardId", cardId)
	card:SetAttribute("Index", index)
	card:AddTag("OpponentCard")

	local deckPos = getDeckPos(ctx.StaticRoot)
	card.CFrame = CFrame.new(deckPos) * card.CFrame.Rotation
	card.Parent = ctx.Folder

	local targetPos = CardAnimator.GetSlotPosition(getOpponentOrigin(ctx.StaticRoot), slotIndex)
	CardAnimator.EnableTilt(card, deckPos)
	CardAnimator.MoveTo(card, targetPos, CardAnimator.MOVE_TWEEN_INFO)
	return card
end

function OpponentHandView.Update(ctx: Context, payload: { string } | { Ids: { string } })
	local folder = ctx.Folder
	if not folder then
		return
	end

	local orderedIds: { string } = if typeof(payload) == "table" and typeof((payload :: any).Ids) == "table"
		then (payload :: any).Ids
		else (payload :: { string })

	local existingById: { [string]: BasePart } = {}
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("BasePart") and child:HasTag("OpponentCard") then
			local id = child:GetAttribute("CardId")
			if typeof(id) == "string" then
				existingById[id] = child
			end
		end
	end

	local keptIds: { [string]: boolean } = {}
	local origin = getOpponentOrigin(ctx.StaticRoot)

	for i, cardId in ipairs(orderedIds) do
		keptIds[cardId] = true
		local targetPos = CardAnimator.GetSlotPosition(origin, i - 1)
		local card = existingById[cardId]

		if card then
			card:SetAttribute("Index", i)
			CardAnimator.MoveTo(card, targetPos, CardAnimator.MOVE_TWEEN_INFO)
		else
			createOpponentCard(ctx, cardId, i, i - 1)
		end
	end

	local deckPos = getDeckPos(ctx.StaticRoot)
	for id, card in pairs(existingById) do
		if not keptIds[id] then
			CardAnimator.SendToDeckAndDestroy(card, deckPos, "OpponentCard", nil)
		end
	end
end

return OpponentHandView
