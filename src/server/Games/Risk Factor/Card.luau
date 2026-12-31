local HttpService = game:GetService("HttpService")

local Card = {}
Card.__index = Card

export type Suit = "Spades" | "Hearts" | "Diamonds" | "Clubs"
export type Rank = "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" | "10" | "J" | "Q" | "K" | "A"

export type CardObject = {
	Id: string,
	Suit: Suit,
	Rank: Rank,
}

--[=[
    Constructor, nothing special
]=]
function Card.new(suit: Suit, rank: Rank, id: string?): CardObject
	local self = setmetatable({}, Card)

	self.Id = id or HttpService:GenerateGUID(false)
	self.Suit = suit
	self.Rank = rank

	return self
end

return Card
