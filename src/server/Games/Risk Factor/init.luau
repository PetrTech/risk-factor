local Game = require("../Classes/Game")
local Hand = require("@self/Hand")
local Hooks = require("@self/Hooks")
local Evaluator = require("@self/Evaluator")
local Deck = require("@self/Deck")
local Bot = require("@self/Bot")
local Card = require("@self/Card")

local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
local NetCommon = require("@game/ReplicatedStorage/Shared/Net/Common")

local RiskFactor = {}
RiskFactor.__index = RiskFactor
setmetatable(RiskFactor, { __index = Game })

--[=[
    Game constructor
]=]
function RiskFactor.new(dto: Game.GameCreationDTO)
	local self = setmetatable(Game.new(dto, 2), RiskFactor)

	self.playerData = {}
	self.gameData = {
		MaxRiskBeforeLoss = dto.Config.MaxRiskBeforeLoss or 20,
		MaximumRoundTime = dto.Config.MaximumRoundTime or 20,
	}
	self.activeTrumps = {} -- format { player:Player|string; name:string; uuid:string; action:()->nil }

	self.deck = nil

	self._playerOrder = {}
	self._botThreads = {}
	self._playersCommitted = 0
	self._roundThread = nil
	self._gameShouldEnd = false

	return self
end

--[=[
	Clears all trumps
]=]
function RiskFactor:ClearTrumps()
	for _, trump in ipairs(self.activeTrumps) do
		local callback = trump.callbacks and trump.callbacks.onDestroy

		if typeof(callback) == "function" then
			local success, err = pcall(callback, self, trump)

			if not success then
				warn("Failed to destroy trump:", trump.name, err)
			end
		end
	end

	table.clear(self.activeTrumps)

	for _, player in ipairs(self._playerOrder) do
		if Bot.IsBot(player) then
			continue
		end

		NetRiskFactor.UpdateActiveTrumps:FireClient(player, {})
	end
end

--[=[
    Creates and shuffles a fresh deck.
]=]
function RiskFactor:CreateDeck()
	self.deck = Deck.new(1)
	self.deck:RegisterTrumps(self)
	self.deck:Shuffle()
end

--[=[
    Draws cards into a player's hand.f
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

	-- Force a new deck if this one somehow runs out (a really impossible edge case but whatever)
	if #self.deck.Cards < amountToDraw then
		self:CreateDeck()
	end

	local drawnCards = self.deck:Draw(amountToDraw)

	-- Prevents the player from getting trumps on the first round or punishment
	if amountToDraw < 8 then
		local drawnTrumps = self.deck:DrawTrumps(player, amountToDraw)

		for _, trump in ipairs(drawnTrumps) do
			table.insert(data.Trumps, trump)
		end
	end

	for _, plr in ipairs(self._playerOrder) do
		if typeof(plr) == "string" then
			continue
		end
		NetRiskFactor.UpdateDeck:FireClient(plr, #self.deck.Cards)
	end

	for _, card in ipairs(drawnCards) do
		table.insert(data.Hand.Cards, card)
	end

	self:SyncPlayerState(player)

	Hooks.OnCardsDrawn(self, player, drawnCards)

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

	Hooks.OnCardsSubmitted(self, player, cards)

	if typeof(player) ~= "string" then -- Bots don't need to know the game state
		NetRiskFactor.Scored:FireClient(player, evaluation)
	end

	return true
end

--[=[
    Initializes player data and starts the game.
]=]
function RiskFactor:Run()
	self:CreateDeck()

	for _, player in ipairs(self.Players) do
		table.insert(self._playerOrder, player)

		if not Bot.IsBot(player) then
			NetRiskFactor.GameStarted:FireClient(player, self.gameData, self.Players)
		end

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
			HandIds = {},
			Trumps = {},
		}

		-- Deal the initial hand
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
		for _, player in ipairs(self._playerOrder) do
			self:SyncPlayerState(player)
		end

		-- Hide countdown by setting it to 0
		for _, player in ipairs(self._playerOrder) do
			if typeof(player) == "string" then
				continue
			end
			NetRiskFactor.UpdateCountdown:FireClient(player, 0)
		end

		-- Clear leftover bot threads from the previous round
		for _, thread in ipairs(self._botThreads) do
			if coroutine.status(thread) ~= "dead" then
				task.cancel(thread)
			end
		end
		table.clear(self._botThreads)

		for _, entity in ipairs(self._playerOrder) do
			if Bot.IsBot(entity) then
				local thread = task.spawn(function()
					Bot.TakeTurn(self, entity, {
						ThinkDelayMin = 1.5,
						ThinkDelayMax = 3.5,
						DiscardThreshold = 5,
					})
				end)
				table.insert(self._botThreads, thread)
			end
		end

		-- Players should submit here!!!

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

			for _, player in ipairs(self._playerOrder) do
				if typeof(player) == "string" then
					continue
				end
				NetRiskFactor.UpdateCountdown:FireClient(player, remainingTime)
			end

			task.wait(1)
		end

		-- Hide countdown by setting it to 0
		for _, player in ipairs(self._playerOrder) do
			if typeof(player) == "string" then
				continue
			end
			NetRiskFactor.UpdateCountdown:FireClient(player, 0)
		end

		if self._gameShouldEnd or self._destroying then
			break
		end

		Hooks.OnRoundEnd(self)
		self:ClearTrumps()

		-- Players should no longer submit here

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

		-- Notify the client
		for _, player in self.Players do
			if typeof(player) == "string" then -- Bots don't need to know the game state
				continue
			end

			NetRiskFactor.RoundResults:FireClient(player, self.playerData[player].Risk)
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
		if typeof(player) == "string" then -- Bots don't need to know the game state
			continue
		end
		local data = self.playerData[player]

		if data and data.Risk >= self.gameData.MaxRiskBeforeLoss then
			-- Loss
			NetCommon.Results:FireClient(player, {
				gameType = self.GameType,
				players = self.Players,
				nthPlace = 2,
				winner = false,
			})
		else
			-- Win
			NetCommon.Results:FireClient(player, {
				gameType = self.GameType,
				players = self.Players,
				nthPlace = 1,
				winner = true,
			})
		end
	end

	self:End()
end

--[=[
	Hydrates a player's client with the current hand, abilities, deck count and opponent cards
]=]
function RiskFactor:SyncPlayerState(player: Player | string)
	local data = self.playerData[player]
	if not data or not self.deck then
		return
	end

	data.Hand:SyncIds()

	if not Bot.IsBot(player) then
		NetRiskFactor.UpdateHand:FireClient(player, data.Hand.Cards)

		local trumpList = {}
		for _, trump in ipairs(data.Trumps) do
			table.insert(trumpList, {
				name = trump.name,
				description = trump.description,
				uuid = trump.uuid,
			})
		end

		NetRiskFactor.UpdateTrumps:FireClient(player, trumpList)
		NetRiskFactor.UpdateDeck:FireClient(player, #self.deck.Cards)
		NetRiskFactor.UpdateHandAbilities:FireClient(player, {
			CanPerformActions = data.Hand.CanPerformActions,
			CanPerformDiscard = not data.Hand.DiscardDisabled,
		})
	end

	for _, otherPlayer in ipairs(self._playerOrder) do
		if otherPlayer ~= player and not Bot.IsBot(otherPlayer) then
			NetRiskFactor.UpdateOpponentHand:FireClient(otherPlayer, data.Hand.CardIds)
		end
	end
end

--[=[
	Player or bot event
	Called on card commit
]=]
function RiskFactor:OnPlayerSubmitCard(player: Player | string, cardIndices: { number })
	local data = self.playerData[player]
	if not data or data.Committed or not data.Hand.CanPerformActions or self._gameShouldEnd then
		return
	end

	local result = data.Hand:Play(cardIndices)
	if result then
		self:SyncPlayerState(player)
	end
end

--[=[
	Player or bot event
	Called on card discard
]=]
function RiskFactor:OnPlayerDiscardCard(player: Player | string, cardIndices: { number })
	local data = self.playerData[player]
	if
		not data
		or data.Committed
		or not data.Hand.CanPerformActions
		or data.Hand.DiscardDisabled
		or self._gameShouldEnd
	then
		return
	end

	data.Hand:Discard(cardIndices)
end

--[=[
	Sends active trump card information to all clients.
]=]
function RiskFactor:SyncActiveTrumps()
	for _, player in ipairs(self._playerOrder) do
		if Bot.IsBot(player) then
			continue
		end

		local activeTrumps = {}

		for _, trump in ipairs(self.activeTrumps) do
			table.insert(activeTrumps, {
				name = trump.name,
				description = trump.description,
				uuid = trump.uuid,
				isMine = trump.playedBy == player,
			})
		end

		NetRiskFactor.UpdateActiveTrumps:FireClient(player, activeTrumps)
	end
end

--[=[
	Player or bot event
	Called on trump card play
]=]
function RiskFactor:OnPlayerPlayTrump(player: Player | string, trumpIndex: number)
	local data = self.playerData[player]

	-- Validate game state
	if not data or data.Committed or not data.Hand.CanPerformActions or self._gameShouldEnd then
		return
	end

	-- Validate index
	if typeof(trumpIndex) ~= "number" or trumpIndex % 1 ~= 0 or trumpIndex < 1 then
		return
	end

	local trump = data.Trumps[trumpIndex]
	if not trump then
		return
	end

	-- Validate callback
	local callbacks = trump.callbacks
	if not callbacks or typeof(callbacks.onPlay) ~= "function" then
		warn("Trump has no valid onPlay callback:", trump.name)
		return
	end

	-- Remove before execution to prevent duplicate activation
	table.remove(data.Trumps, trumpIndex)

	-- Execute effect
	local success, err = pcall(callbacks.onPlay, self, player)
	if not success then
		warn("Failed to play trump:", trump.name, err)
		table.insert(data.Trumps, trump)
		self:SyncPlayerState(player)
		return
	end

	table.insert(self.activeTrumps, {
		name = trump.name,
		description = trump.description,
		uuid = trump.uuid,
		playedBy = player,
		callbacks = trump.callbacks,
	})
	Hooks.OnTrumpPlayed(self, player, trump)

	self:SyncActiveTrumps()
	self:SyncPlayerState(player)
end

--[=[
    Called when a player leaves.
]=]
function RiskFactor:PlayerLeft(player: Player)
	Game.PlayerLeft(self, player)
	self.playerData[player] = nil
	self._gameShouldEnd = true
end

--[=[
    Cleanup.

]=]
function RiskFactor:Cleanup()
	self._gameShouldEnd = true

	local currentThread = coroutine.running()

	if self._roundThread and self._roundThread ~= currentThread and coroutine.status(self._roundThread) ~= "dead" then
		task.cancel(self._roundThread)
	end
	self._roundThread = nil

	for _, thread in ipairs(self._botThreads) do
		if thread ~= currentThread and coroutine.status(thread) ~= "dead" then
			task.cancel(thread)
		end
	end
	table.clear(self._botThreads)
end

return RiskFactor
