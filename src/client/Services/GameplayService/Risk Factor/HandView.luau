local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CardAnimator = require("./CardAnimator")

local Storage = ReplicatedStorage:WaitForChild("Game"):WaitForChild("Risk Factor")

local HandView = {}

export type CardObject = {
	Id: string?,
	Suit: string,
	Rank: string,
}

export type Context = {
	StaticRoot: Instance,
	Folder: Instance,
	GetSelectedMap: () -> { [number]: any },
	SetSelectedMap: ({ [number]: any }) -> (),
	ClearSelectedMap: () -> (),
	ScreenRiskFactor: any,
	ClearInputTarget: ((BasePart) -> ())?,
}

local function getSuitRankKey(suit: any, rank: any): string
	return `{tostring(suit)}::{tostring(rank)}`
end

local function getHandOrigin(staticRoot: Instance): Vector3
	local playerHand = staticRoot:FindFirstChild("PlayerHand")
	local firstCard = playerHand and playerHand:FindFirstChild("FirstCard")
	return if firstCard and firstCard:IsA("Attachment") then firstCard.WorldPosition else Vector3.zero
end

local function getDeckPos(staticRoot: Instance): Vector3
	local playerHand = staticRoot:FindFirstChild("PlayerHand")
	local firstCard = playerHand and playerHand:FindFirstChild("FirstCard")
	local fallback = if firstCard and firstCard:IsA("Attachment") then firstCard else nil
	return CardAnimator.GetDeckPosition(staticRoot, fallback)
end

local function syncSelectionUI(ctx: Context, selectedMap: { [number]: any })
	local selectedIndices = {}
	local count = 0
	for idx, entry in pairs(selectedMap) do
		if entry ~= nil then
			count += 1
			table.insert(selectedIndices, tonumber(idx) or idx)
		end
	end
	table.sort(selectedIndices)

	ctx.ScreenRiskFactor.SelectedCards:set(selectedIndices)
	ctx.ScreenRiskFactor.SelectedCardAmount:set(count)
	ctx.ScreenRiskFactor.SelectingCards:set(count > 0)
end

local function sendCardToDeck(ctx: Context, card: BasePart)
	local deckPos = getDeckPos(ctx.StaticRoot)
	CardAnimator.SendToDeckAndDestroy(card, deckPos, "PlayerCard", function(part)
		if ctx.ClearInputTarget then
			ctx.ClearInputTarget(part)
		end
	end)
end

local function createCard(ctx: Context, cData: CardObject, index: number, slotIndex: number): BasePart
	local card = Storage:WaitForChild("Card"):Clone() :: BasePart
	local label = card:FindFirstChild("p") and card.p:FindFirstChild("l")
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		label.Text = `{cData.Suit} {cData.Rank}`
	end

	if typeof(cData.Id) == "string" then
		card:SetAttribute("CardId", cData.Id)
	end
	card:SetAttribute("Suit", cData.Suit)
	card:SetAttribute("Rank", cData.Rank)
	card:SetAttribute("Index", index)
	card:SetAttribute("Selected", false)
	card:SetAttribute("Hovered", false)
	card:AddTag("PlayerCard")

	local deckPos = getDeckPos(ctx.StaticRoot)
	card.CFrame = CFrame.new(deckPos) * card.CFrame.Rotation
	card.Parent = ctx.Folder

	local targetPos = CardAnimator.GetSlotPosition(getHandOrigin(ctx.StaticRoot), slotIndex)
	CardAnimator.EnableTilt(card, deckPos)
	CardAnimator.MoveTo(card, targetPos, CardAnimator.MOVE_TWEEN_INFO)
	return card
end

function HandView.Update(ctx: Context, cardData: { CardObject })
	local folder = ctx.Folder
	if not folder then
		return
	end

	local byId: { [string]: BasePart } = {}
	local buckets: { [string]: { BasePart } } = {}

	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("BasePart") and child:HasTag("PlayerCard") then
			local id = child:GetAttribute("CardId")
			if typeof(id) == "string" and id ~= "" then
				byId[id] = child
			else
				local key = getSuitRankKey(child:GetAttribute("Suit"), child:GetAttribute("Rank"))
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], child)
			end
		end
	end

	local currentSelection = ctx.GetSelectedMap()
	local keptCards: { [BasePart]: boolean } = {}
	local nextSelection: { [number]: any } = {}
	local origin = getHandOrigin(ctx.StaticRoot)

	for i, cData in ipairs(cardData) do
		local targetPos = CardAnimator.GetSlotPosition(origin, i - 1)
		local card: BasePart? = nil

		if typeof(cData.Id) == "string" and cData.Id ~= "" and byId[cData.Id] then
			card = byId[cData.Id]
			byId[cData.Id] = nil
		else
			local key = getSuitRankKey(cData.Suit, cData.Rank)
			local bucket = buckets[key]
			if bucket and #bucket > 0 then
				card = table.remove(bucket, 1) :: BasePart
			end
		end

		if card then
			keptCards[card] = true
			local oldIndex = card:GetAttribute("Index")
			if typeof(cData.Id) == "string" and cData.Id ~= "" then
				card:SetAttribute("CardId", cData.Id)
			end
			card:SetAttribute("Index", i)
			CardAnimator.MoveTo(card, targetPos, CardAnimator.MOVE_TWEEN_INFO)

			if oldIndex and currentSelection[oldIndex] then
				local entry = currentSelection[oldIndex]
				entry.Instance = card
				nextSelection[i] = entry
			end
		else
			card = createCard(ctx, cData, i, i - 1)
			keptCards[card :: any] = true
		end
	end

	for _, card in pairs(byId) do
		if not keptCards[card] then
			sendCardToDeck(ctx, card)
		end
	end

	for _, bucket in pairs(buckets) do
		for _, leftover in ipairs(bucket) do
			if not keptCards[leftover] then
				sendCardToDeck(ctx, leftover)
			end
		end
	end

	ctx.SetSelectedMap(nextSelection)
	syncSelectionUI(ctx, nextSelection)
end

function HandView.SubmitSelected(ctx: Context)
	local selectedMap = ctx.GetSelectedMap()
	for _, entry in pairs(selectedMap) do
		if entry and entry.Instance then
			sendCardToDeck(ctx, entry.Instance)
		end
	end

	ctx.ClearSelectedMap()
	ctx.ScreenRiskFactor.SelectingCards:set(false)
	ctx.ScreenRiskFactor.SelectedCardAmount:set(0)
	ctx.ScreenRiskFactor.SelectedCards:set({})
end

return HandView
