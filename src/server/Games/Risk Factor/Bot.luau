-- swarm it claude

local Evaluator = require("./Evaluator")
local Card = require("./Card")

local Bot = {}

export type BotConfig = {
	ThinkDelayMin: number?,
	ThinkDelayMax: number?,
	DiscardThreshold: number?,
	MaxPlayCards: number?,
}

local DEFAULT_CONFIG = {
	ThinkDelayMin = 1.0,
	ThinkDelayMax = 9,
	DiscardThreshold = 0,
	MaxPlayCards = 5,
}

function Bot.IsBot(entity: any): boolean
	return typeof(entity) == "string"
end

-- Generates all non-empty combinations up to `maxSize` (e.g. 5 cards).
local function getCombinations(count: number, size: number): { { number } }
	local results = {}

	local function backtrack(startIdx: number, current: { number })
		if #current == size then
			table.insert(results, table.clone(current))
			return
		end

		for i = startIdx, count do
			table.insert(current, i)
			backtrack(i + 1, current)
			table.remove(current)
		end
	end

	backtrack(1, {})
	return results
end

-- Picks the highest-scoring card indices from `cards`.
function Bot.ChoosePlay(cards: { Card.CardObject }, maxPlayCards: number?): { number }
	local targetSize = maxPlayCards or DEFAULT_CONFIG.MaxPlayCards
	if #cards < targetSize then
		return {}
	end

	local combos = getCombinations(#cards, targetSize)

	local bestIndices: { number }? = nil
	local bestScore = -math.huge

	for _, indices in ipairs(combos) do
		local subset = {}
		for _, idx in ipairs(indices) do
			table.insert(subset, cards[idx])
		end

		local eval = Evaluator.Evaluate(subset)
		if eval and typeof(eval.Score) == "number" and eval.Score > bestScore then
			bestScore = eval.Score
			bestIndices = indices
		end
	end

	return bestIndices or { 1, 2, 3, 4, 5 }
end

-- Picks up to 3 weakest-looking cards to discard if the best play is weak.
function Bot.ChooseDiscard(cards: { Card.CardObject }): { number }
	if #cards <= 1 then
		return {}
	end

	local rankOrder = {
		["2"] = 2, ["3"] = 3, ["4"] = 4, ["5"] = 5, ["6"] = 6,
		["7"] = 7, ["8"] = 8, ["9"] = 9, ["10"] = 10,
		["J"] = 11, ["Q"] = 12, ["K"] = 13, ["A"] = 14,
	}

	local indexed = {}
	for i, card in ipairs(cards) do
		table.insert(indexed, {
			index = i,
			value = rankOrder[card.Rank] or 0,
		})
	end

	table.sort(indexed, function(a, b)
		return a.value < b.value
	end)

	local discardCount = math.min(3, #indexed - 1)
	local result = {}
	for i = 1, discardCount do
		table.insert(result, indexed[i].index)
	end
	return result
end

-- Runs one turn for `botId` inside `riskFactor` (safe to call with task.spawn).
function Bot.TakeTurn(riskFactor: any, botId: string, config: BotConfig?)
	local cfg = {
		ThinkDelayMin = (config and config.ThinkDelayMin) or DEFAULT_CONFIG.ThinkDelayMin,
		ThinkDelayMax = (config and config.ThinkDelayMax) or DEFAULT_CONFIG.ThinkDelayMax,
		DiscardThreshold = (config and config.DiscardThreshold) or DEFAULT_CONFIG.DiscardThreshold,
		MaxPlayCards = (config and config.MaxPlayCards) or DEFAULT_CONFIG.MaxPlayCards,
	}

	local data = riskFactor.playerData[botId]
	if not data or riskFactor._gameShouldEnd or riskFactor._destroying then
		return
	end

	task.wait(math.random() * (cfg.ThinkDelayMax - cfg.ThinkDelayMin) + cfg.ThinkDelayMin)

	data = riskFactor.playerData[botId]
	if not data or data.Committed or not data.Hand.CanPerformActions or riskFactor._gameShouldEnd then
		return
	end

	-- Optional 1-time discard if no strong hand is available
	if not data.Hand.DiscardDisabled and #data.Hand.Cards >= 2 then
		local bestIndices = Bot.ChoosePlay(data.Hand.Cards, cfg.MaxPlayCards)
		local bestCards = {}
		for _, idx in ipairs(bestIndices) do
			table.insert(bestCards, data.Hand.Cards[idx])
		end
		local eval = Evaluator.Evaluate(bestCards)
		local score = (eval and eval.Score) or 0

		if score <= cfg.DiscardThreshold then
			local discardIndices = Bot.ChooseDiscard(data.Hand.Cards)
			if #discardIndices > 0 then
				riskFactor:OnPlayerDiscardCard(botId, discardIndices)
				task.wait(0.35)
			end
		end
	end

	data = riskFactor.playerData[botId]
	if not data or data.Committed or not data.Hand.CanPerformActions or riskFactor._gameShouldEnd then
		return
	end

	local playIndices = Bot.ChoosePlay(data.Hand.Cards, cfg.MaxPlayCards)
	if #playIndices > 0 then
		riskFactor:OnPlayerSubmitCard(botId, playIndices)
	end
end

return Bot
