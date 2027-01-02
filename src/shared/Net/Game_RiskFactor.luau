local Packet = require("@game/ReplicatedStorage/Vendor/packet")
local t = require("@game/ReplicatedStorage/Vendor/t")

local ValidationHelpers = require("../Validation/Helpers")

local RiskFactor = {}

-- CLIENT TO SERVER
RiskFactor.CommitCards = {
    packet = Packet("RF_CommitCards", { Packet.NumberU16 }), -- 5 cards to commit
    schema = t.tuple(
        ValidationHelpers.fixedArray(t.integer, 5)
    )
}

RiskFactor.PlayTrump = {
    packet = Packet("RF_CommitTrump", Packet.NumberU16), -- trump index to play
    schema = t.tuple(
        t.integer
    )
}

RiskFactor.DiscardCards = {
    packet = Packet("RF_DiscardCards", { Packet.NumberU16 }), -- Cards to discard (max 5)
    schema = t.tuple(
        ValidationHelpers.arrayMaxLen(t.integer, 5)
    )
}

-- SERVER TO CLIENT (for hydration)
RiskFactor.GameStarted = Packet("RF_GameStarted", Packet.Any, { Packet.Instance }) -- Game state (settings, players)
RiskFactor.UpdateTrumps = Packet("RF_UpdateTrumps", { Packet.Any }) -- Trumps (contains icon, name, description)
RiskFactor.UpdateHand = Packet("RF_UpdateHand", { Packet.Any }) -- Cards (contains suit, rank and additional data)
RiskFactor.UpdateHandAbilities = Packet("RF_UpdateHandAbilities", Packet.Any) -- Inform the client of limitations on playing and/or discarding 
RiskFactor.UpdateDeck = Packet("RF_UpdateDeck", Packet.NumberU8) -- Remaining deck size, for client-side animation of the card deck
RiskFactor.UpdateOpponentHand = Packet("RF_UpdateOpponentHand", Packet.Any) -- Informs the client of the opponent's cards (excluding card data, only shows which cards are new and which ones should stay for animations)
RiskFactor.UpdateCountdown = Packet("RF_UpdateCountdown", Packet.NumberU8) -- Seconds before the round is forcibly ended (0 means the countdown is hidden)
RiskFactor.Scored = Packet("RF_Scored", Packet.Any) -- Server-side card hand evaluation to show on the client
RiskFactor.RoundResults = Packet("RF_RoundResults", Packet.NumberS8) -- How far you are from losing the game (negative = good)
RiskFactor.UpdateActiveTrumps = Packet("RF_UpdateActiveTrumps", Packet.Any) -- Updates the active trumps for both players (contains icon, name, description)

return RiskFactor
