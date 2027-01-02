local HttpService = game:GetService("HttpService")
local Card = require("./Card")

local Hand = {}
Hand.__index = Hand

export type HandObject = {
	Cards: { Card.CardObject },
	CardIds: { string },
	Size: number,
	DiscardDisabled: boolean,
	CanPerformActions: boolean,
	DrawCallback: (number) -> boolean,
	PlayCallback: ({ Card.CardObject }, { number }) -> boolean,
}

local function ensureCardId(card: Card.CardObject): string
	if typeof(card.Id) ~= "string" or card.Id == "" then
		card.Id = HttpService:GenerateGUID(false)
	end
	return card.Id
end

function Hand.new(
	handSize: number,
	drawCallback: (number) -> boolean,
	playCallback: ({ Card.CardObject }, { number }) -> boolean
): HandObject
	handSize = math.max(6, math.floor(handSize or 6))

	assert(typeof(drawCallback) == "function", "Invalid draw callback.")
	assert(typeof(playCallback) == "function", "Invalid play callback.")

	local self = setmetatable({}, Hand)

	self.Cards = {}
	self.CardIds = {}
	self.Size = handSize
	self.DiscardDisabled = false
	self.CanPerformActions = false
	self.DrawCallback = drawCallback
	self.PlayCallback = playCallback

	return self
end

-- Keeps CardIds aligned with Cards if added externally
function Hand:SyncIds()
	local ids = {}
	for i, card in ipairs(self.Cards) do
		ids[i] = ensureCardId(card)
	end
	self.CardIds = ids
end

-- Changes the size of the hand
function Hand:Resize(handSize: number)
	handSize = math.max(6, math.floor(handSize or 6))
	self.Size = handSize
end

-- Validates indices and returns them sorted in ascending order
function Hand:ValidateIndices(cardIdx: { number }, maxAmount: number?)
	if #cardIdx == 0 then
		warn("Attempted to select zero cards.")
		return nil
	end

	if maxAmount and #cardIdx > maxAmount then
		warn("Attempted to select too many cards.")
		return nil
	end

	local indices = table.clone(cardIdx)
	table.sort(indices)

	local previousIndex = nil

	for _, index in ipairs(indices) do
		if typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #self.Cards then
			warn("Attempted to select a non-existent card.")
			return nil
		end

		if index == previousIndex then
			warn("Attempted to select the same card multiple times.")
			return nil
		end

		previousIndex = index
	end

	return indices
end

--[=[
    Removes selected cards and their matching GUIDs.
]=]
function Hand:RemoveCards(cardIdx: { number })
	local indices = self:ValidateIndices(cardIdx)

	if not indices then
		return nil
	end

	self:SyncIds()

	local removedCards = {}

	for _, index in ipairs(indices) do
		table.insert(removedCards, self.Cards[index])
	end

	for i = #indices, 1, -1 do
		local idx = indices[i]
		table.remove(self.Cards, idx)
		table.remove(self.CardIds, idx)
	end

	return removedCards
end

--[=[
    Clears the hand and its GUIDs.
]=]
function Hand:Clear()
	local removedCards = self.Cards
	self.Cards = {}
	self.CardIds = {}

	return removedCards
end

--[=[
    Discards the selected cards, optionally also automatically draws new cards.
]=]
function Hand:Discard(
	cardIdx: { number },
	bypassMaxDiscard: boolean?,
	disableDiscard: boolean?,
	automaticallyDraw: boolean?
)
	if not bypassMaxDiscard then
		if self.DiscardDisabled or not self.CanPerformActions then
			warn("Attempted to discard cards while discarding is disabled.")
			return
		end
	end

	bypassMaxDiscard = bypassMaxDiscard or false

	if disableDiscard == nil then
		disableDiscard = true
	end

	if automaticallyDraw == nil then
		automaticallyDraw = true
	end

	local indices = self:ValidateIndices(cardIdx, if bypassMaxDiscard then nil else 5)

	if not indices then
		return
	end

	local removedCards = self:RemoveCards(indices)

	if not removedCards then
		return
	end
	
	if disableDiscard then
		self.DiscardDisabled = true
	end

	if automaticallyDraw and #removedCards > 0 then
		self.DrawCallback(#removedCards)
	end

	return removedCards
end

--[=[
    Plays the selected cards.
]=]
function Hand:Play(cardIdx: { number })
	if not self.CanPerformActions then
		warn("Attempted to play cards while playing is disabled.")
		return
	end

	local indices = self:ValidateIndices(cardIdx, 5)

	if not indices then
		return
	end

	local cards = {}

	for _, index in ipairs(indices) do
		table.insert(cards, self.Cards[index])
	end

	-- Process
	local success = self.PlayCallback(cards, indices)

	if not success then
		return
	end

	-- Remove played cards after a successful play
	local removedCards = self:RemoveCards(indices)

	if not removedCards then
		warn("Failed to remove played cards.")
		return
	end

	return {
		cards = removedCards,
		idx = indices,
	}
end

return Hand
