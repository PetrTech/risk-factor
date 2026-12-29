local Card = require("./Card")

local Evaluator = {}

export type Evaluation = {
    HandType: string,
    Score: number,
    ScoringCards: { Card.CardObject },
}

local RANK_VALUES = {
    ["2"] = 2,
    ["3"] = 3,
    ["4"] = 4,
    ["5"] = 5,
    ["6"] = 6,
    ["7"] = 7,
    ["8"] = 8,
    ["9"] = 9,
    ["10"] = 10,
    J = 11,
    Q = 12,
    K = 13,
    A = 14,
}

--[=[
    Returns the highest-ranked card.
]=]
function Evaluator.GetHighestScoredCard(
    cards: { Card.CardObject }
): Card.CardObject
    local highestCard = cards[1]

    for _, card in ipairs(cards) do
        if RANK_VALUES[card.Rank] > RANK_VALUES[highestCard.Rank] then
            highestCard = card
        end
    end

    return highestCard
end

--[=[
    Counts how many times each rank appears.
]=]
local function GetRankCounts(cards: { Card.CardObject })
    local counts = {}

    for _, card in ipairs(cards) do
        counts[card.Rank] = (counts[card.Rank] or 0) + 1
    end

    return counts
end

--[=[
    Returns cards matching a specific rank frequency.
]=]
local function GetCardsByCount(
    cards: { Card.CardObject },
    rankCounts: { [string]: number },
    targetCount: number
): { Card.CardObject }

    local result = {}

    for _, card in ipairs(cards) do
        if rankCounts[card.Rank] == targetCount then
            table.insert(result, card)
        end
    end

    return result
end

--[=[
    Returns cards matching a specific rank.
]=]
local function GetCardsOfRank(
    cards: { Card.CardObject },
    rank: string
): { Card.CardObject }

    local result = {}

    for _, card in ipairs(cards) do
        if card.Rank == rank then
            table.insert(result, card)
        end
    end

    return result
end

--[=[
    Groups cards by rank frequency.
    Groups are sorted by descending frequency,
    then descending rank.
]=]
local function GetRankGroups(cards: { Card.CardObject })
    local counts = GetRankCounts(cards)
    local groups = {}

    for rank, count in pairs(counts) do
        table.insert(groups, {
            Rank = rank,
            Count = count,
        })
    end

    table.sort(groups, function(a, b)
        if a.Count == b.Count then
            return RANK_VALUES[a.Rank] > RANK_VALUES[b.Rank]
        end

        return a.Count > b.Count
    end)

    return groups
end

--[=[
    Checks whether five cards form a straight.
]=]
local function IsStraight(cards: { Card.CardObject }): boolean
    local sortedRanks = {}

    for _, card in ipairs(cards) do
        table.insert(sortedRanks, RANK_VALUES[card.Rank])
    end

    table.sort(sortedRanks)

    -- Normal straight
    local isStraight = true

    for i = 2, #sortedRanks do
        if sortedRanks[i] ~= sortedRanks[i - 1] + 1 then
            isStraight = false
            break
        end
    end

    if isStraight then
        return true
    end

    -- Ace-low straight (A, 2, 3, 4, 5)
    return sortedRanks[1] == 2
        and sortedRanks[2] == 3
        and sortedRanks[3] == 4
        and sortedRanks[4] == 5
        and sortedRanks[5] == 14
end

--[=[
    Evaluates a collection of five cards.
]=]
function Evaluator.Evaluate(
    cards: { Card.CardObject }
): Evaluation?

    if #cards ~= 5 then
        warn("Attempted to evaluate an invalid amount of cards.")
        return nil
    end

    -- Check suit and rank matches
    local allSuitMatch = true
    local allRankMatch = true

    local firstCard = cards[1]

    for _, card in ipairs(cards) do
        if card.Suit ~= firstCard.Suit then
            allSuitMatch = false
        end

        if card.Rank ~= firstCard.Rank then
            allRankMatch = false
        end
    end

    -- Rank groups
    local rankCounts = GetRankCounts(cards)
    local rankGroups = GetRankGroups(cards)

    -- Straight detection
    local isStraight = IsStraight(cards)

    -- Flush Five
    if allSuitMatch and allRankMatch then
        return {
            HandType = "Flush Five",
            Score = 15,
            ScoringCards = cards,
        }
    end

    -- Flush House
    if allSuitMatch
        and #rankGroups == 2
        and rankGroups[1].Count == 3
        and rankGroups[2].Count == 2
    then
        return {
            HandType = "Flush House",
            Score = 12,
            ScoringCards = cards,
        }
    end

    -- Five of a Kind
    if #rankGroups == 1 then
        return {
            HandType = "Five of a Kind",
            Score = 10,
            ScoringCards = cards,
        }
    end

    -- Straight Flush
    if isStraight and allSuitMatch then
        return {
            HandType = "Straight Flush",
            Score = 9,
            ScoringCards = cards,
        }
    end

    -- Four of a Kind
    if rankGroups[1].Count == 4 then
        return {
            HandType = "Four of a Kind",
            Score = 8,
            ScoringCards = GetCardsByCount(cards, rankCounts, 4),
        }
    end

    -- Full House
    if #rankGroups == 2
        and rankGroups[1].Count == 3
        and rankGroups[2].Count == 2
    then
        return {
            HandType = "Full House",
            Score = 7,
            ScoringCards = cards,
        }
    end

    -- Flush
    if allSuitMatch then
        return {
            HandType = "Flush",
            Score = 6,
            ScoringCards = cards,
        }
    end

    -- Straight
    if isStraight then
        return {
            HandType = "Straight",
            Score = 5,
            ScoringCards = cards,
        }
    end

    -- Three of a Kind
    if rankGroups[1].Count == 3 then
        return {
            HandType = "Three of a Kind",
            Score = 4,
            ScoringCards = GetCardsByCount(cards, rankCounts, 3),
        }
    end

    -- Two Pair
    if #rankGroups == 3
        and rankGroups[1].Count == 2
        and rankGroups[2].Count == 2
    then
        return {
            HandType = "Two Pair",
            Score = 3,
            ScoringCards = GetCardsByCount(cards, rankCounts, 2),
        }
    end

    -- Pair
    if rankGroups[1].Count == 2 then
        return {
            HandType = "Pair",
            Score = 2,
            ScoringCards = GetCardsByCount(cards, rankCounts, 2),
        }
    end

    -- High Card
    return {
        HandType = "High Card",
        Score = 1,
        ScoringCards = {
            Evaluator.GetHighestScoredCard(cards),
        },
    }
end

return Evaluator
