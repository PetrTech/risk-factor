local Card = require("./Card")

local Hand = {}
Hand.__index = Hand

export type HandObject = {
	Cards: { Card.CardObject },
	Size: number,
	DiscardDisabled: boolean,
	CanPerformActions: boolean,
	DrawCallback: (number) -> boolean,
	PlayCallback: ({ Card.CardObject }, { number }) -> boolean,
}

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
	self.Size = handSize
	self.DiscardDisabled = false
	self.CanPerformActions = false
	self.DrawCallback = drawCallback
	self.PlayCallback = playCallback

	return self
end

-- Changes the size of the hand.
function Hand:Resize(handSize: number)
	handSize = math.max(6, math.floor(handSize or 6))
	self.Size = handSize
end

-- Validates indices and returns them sorted in ascending order.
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
    Removes selected cards.
]=]
function Hand:RemoveCards(cardIdx: { number })
	local indices = self:ValidateIndices(cardIdx)

	if not indices then
		return nil
	end

	local removedCards = {}

	for _, index in ipairs(indices) do
		table.insert(removedCards, self.Cards[index])
	end

	for i = #indices, 1, -1 do
		table.remove(self.Cards, indices[i])
	end

	return removedCards
end

--[=[
    Clears the hand
]=]
function Hand:Clear()
    local removedCards = self.Cards
    self.Cards = {}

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

	if automaticallyDraw and #removedCards > 0 then
		self.DrawCallback(#removedCards)
	end

	if disableDiscard then
		self.DiscardDisabled = true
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

	-- Process first.
	local success = self.PlayCallback(cards, indices)

	if not success then
		return
	end

	-- Remove played cards after a successful play.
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
