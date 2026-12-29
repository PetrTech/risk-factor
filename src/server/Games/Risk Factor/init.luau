local Game = require("../Classes/Game")
local Hand = require("@self/Hand")
local Evaluator = require("@self/Evaluator")
local Deck = require("@self/Deck")
local Card = require("@self/Card")

local RiskFactor = {}
RiskFactor.__index = RiskFactor

--[=[
    Game constructor
]=]
function RiskFactor.new(dto: Game.GameCreationDTO)
	local self = setmetatable(Game.new(dto, 2), RiskFactor)

	self.playerData = {}
	self.gameData = {
		MaxRiskBeforeLoss = 25,
		MaximumRoundTime = 30,
	}

	self.deck = nil

	self._playerOrder = {}
	self._playersCommitted = 0
	self._roundThread = nil
	self._gameShouldEnd = false

	return self
end

--[=[
    Creates and shuffles a fresh deck.
]=]
function RiskFactor:CreateDeck()
	self.deck = Deck.new(1)
	self.deck:Shuffle()
end

--[=[
    Draws cards into a player's hand.
]=]
function RiskFactor:DrawCards(player: Player, amount: number): boolean
	local data = self.playerData[player]

	if not data or not self.deck then
		return false
	end

	local availableSpace = data.Hand.Size - #data.Hand.Cards
	local amountToDraw = math.min(amount, availableSpace)

	if amountToDraw <= 0 then
		return true
	end

	local drawnCards = self.deck:Draw(amountToDraw)

	for _, card in ipairs(drawnCards) do
		table.insert(data.Hand.Cards, card)
	end

	return #drawnCards == amountToDraw
end

--[=[
    Handles a player's card submission.
]=]
local function handleCardPlay(self, player: Player, cards: { Card.CardObject }, idx: { number }): boolean
	local data = self.playerData[player]

	if not data or data.Committed or self._gameShouldEnd then
		return false
	end

	local evaluation = Evaluator.Evaluate(cards)

	if not evaluation then
		return false
	end

	data.QueuedScore += evaluation.Score
	data.Committed = true

	self._playersCommitted += 1

	return true
end

--[=[
    Initializes player data and starts the game.
]=]
function RiskFactor:Run()
	self:CreateDeck()

	for _, player in ipairs(self.Players) do
		table.insert(self._playerOrder, player)

		local hand

		hand = Hand.new(8, function(cardsToDraw: number): boolean
			return self:DrawCards(player, cardsToDraw)
		end, function(cards, idx): boolean
			return handleCardPlay(self, player, cards, idx)
		end)

		self.playerData[player] = {
			Risk = 0,
			QueuedScore = 0,
			Committed = false,
			Hand = hand,
			Trumps = {},
		}

		-- Deal the initial hand.
		self:DrawCards(player, hand.Size)

		hand.CanPerformActions = true
	end

	self._roundThread = task.spawn(function()
		self:StartRounds()
	end)
end

--[=[
    Waits for submissions and resolves rounds.
]=]
function RiskFactor:StartRounds()
	while not self._gameShouldEnd and not self._destroying do
		-- Wait indefinitely for the first player to submit
		while self._playersCommitted == 0 and not self._gameShouldEnd and not self._destroying do
			task.wait(0.25)
		end

		if self._gameShouldEnd or self._destroying then
			break
		end

		-- Start the countdown after the first submission
		for remainingTime = self.gameData.MaximumRoundTime, 1, -1 do
			if self._playersCommitted >= #self._playerOrder then
				break
			end

			if self._gameShouldEnd or self._destroying then
				break
			end

			task.wait(1)
		end

		if self._gameShouldEnd or self._destroying then
			break
		end

		-- Penalize players who did not submit
		for _, player in ipairs(self._playerOrder) do
			local data = self.playerData[player]

			if data and not data.Committed then
				data.Hand:Clear()
				data.QueuedScore = 0
			end
		end

		-- Calculate risk transfer
		local player1 = self._playerOrder[1]
		local player2 = self._playerOrder[2]

		local data1 = self.playerData[player1]
		local data2 = self.playerData[player2]

		if not data1 or not data2 then
			self._gameShouldEnd = true
			break
		end

		local scoreDifference = math.abs(data1.QueuedScore - data2.QueuedScore)

		if data1.QueuedScore > data2.QueuedScore then
			-- Player 1 wins the round
			data1.Risk -= scoreDifference
			data2.Risk += scoreDifference
		elseif data2.QueuedScore > data1.QueuedScore then
			-- Player 2 wins the round
			data2.Risk -= scoreDifference
			data1.Risk += scoreDifference
		end

		-- Check for a winner/loser
		for _, player in ipairs(self._playerOrder) do
			local data = self.playerData[player]

			if data and data.Risk >= self.gameData.MaxRiskBeforeLoss then
				self._gameShouldEnd = true
				break
			end
		end

		if self._gameShouldEnd then
			break
		end

		-- Prepare the next round
		self:CreateDeck()

		for _, player in ipairs(self._playerOrder) do
			local data = self.playerData[player]

			if data then
				data.QueuedScore = 0
				data.Committed = false

				-- Reset discard restrictions.
				data.Hand.DiscardDisabled = false
				data.Hand.CanPerformActions = true

				-- Refill the hand to its maximum size.
				self:DrawCards(player, data.Hand.Size - #data.Hand.Cards)
			end
		end

		self._playersCommitted = 0
	end

	-- Assign winner
	for _, player in ipairs(self._playerOrder) do
		local data = self.playerData[player]

		if data and data.Risk >= self.gameData.MaxRiskBeforeLoss then
			-- Send win data
        else
            -- Send loss data
        end
	end

	self:End()
end

--[=[
    Called when a player leaves.
]=]
function RiskFactor:PlayerLeft(player: Player)
	self.playerData[player] = nil
	self._gameShouldEnd = true
end

--[=[
    Cleanup.

]=]
function RiskFactor:Cleanup()
	self._gameShouldEnd = true

	if self._roundThread and coroutine.status(self._roundThread) ~= "dead" then
		task.cancel(self._roundThread)
	end

	self._roundThread = nil
end

return RiskFactor
