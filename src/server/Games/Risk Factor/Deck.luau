local HttpService = game:GetService("HttpService")
local Trumps = require(script.Parent.Trumps)
local Card = require('./Card')

local Deck = {}
Deck.__index = Deck

const SUITS = {
    "Spades",
    "Hearts",
    "Diamonds",
    "Clubs",
}

const RANKS = {
    "2", "3", "4", "5", "6", "7",
    "8", "9", "10", "J", "Q", "K", "A",
}

const TRUMPS = {

}

export type DeckObject = {
	Cards: {Card.CardObject},
	Rng: Random
}

--[=[
    Constructor, nothing special.
]=]
function Deck.new(amountOfSets: number): DeckObject
    amountOfSets = math.max(1, math.floor(amountOfSets or 1))

    local self = setmetatable({}, Deck)
    self.Rng = Random.new()
    self.Cards = {}
    self.TrumpList = {}

    for set = 1, amountOfSets do
        for _, suit in ipairs(SUITS) do
            for _, rank in ipairs(RANKS) do
                table.insert(self.Cards, Card.new(suit, rank))
            end
        end
    end

    self:Shuffle()

    return self
end

--[=[
    Shuffles the deck.
]=]
function Deck:Shuffle()
    local cards = self.Cards

    for i = #cards, 2, -1 do
        local j = self.Rng:NextInteger(1, i)

        cards[i], cards[j] = cards[j], cards[i]
    end
end

--[=[
    Draws from the deck.
]=]
function Deck:Draw(amount: number)
    amount = amount or 1

    local drawnCards = {}

    for i = 1, amount do
        if #self.Cards == 0 then
            break
        end

        local card = table.remove(self.Cards)
        table.insert(drawnCards, card)
    end

    return drawnCards
end

--[=[
    Registers trumps.
]=]
function Deck:RegisterTrumps(game: any)
    local definitions = Trumps(game)

    for i, trump in ipairs(definitions) do
        print("<Risk Factor.Deck> Trump definition:", i, trump.name)
    end

    self.TrumpList = definitions
end

--[=[
    Unlike the regular deck, trumps are completely randomized
    15% chance of drop per card draw
]=]
function Deck:DrawTrumps(player: Player, cards: number)
    local ret = {}

    assert(#self.TrumpList > 0, "Trump list is empty")

    for i = 1, cards do
        if math.random(1, 100) > 15 then
            continue
        end

        local trump = table.clone(
            self.TrumpList[math.random(1, #self.TrumpList)]
        )

        trump.uuid = HttpService:GenerateGUID(false)

        table.insert(ret, trump)
    end

    return ret
end

return Deck