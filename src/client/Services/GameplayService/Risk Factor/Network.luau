local StarterPlayer = game:GetService("StarterPlayer")
local Game = require("./Game")

local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
local DeckAnimator = require(script.Parent.DeckAnimator)
local CameraService = require("../../CameraService")
local ScreenRiskFactor = require("../../UIService/Screens/RiskFactor")

local Network = {}

function Network.Init()
	print("<Risk Factor C> Initialize network")
	NetRiskFactor.GameStarted.OnClientEvent:Connect(function(gameState, players)
		Game.Init(gameState, players)
	end)

	NetRiskFactor.UpdateHand.OnClientEvent:Connect(function(cards)
		Game.UpdatePlayerCards(cards)
	end)

	NetRiskFactor.UpdateTrumps.OnClientEvent:Connect(function(t)
		print("my trumps", t)
	end)
	NetRiskFactor.UpdateHandAbilities.OnClientEvent:Connect(function(abilities)
		ScreenRiskFactor.CanDiscard:set(abilities.CanPerformDiscard)
	end)
	NetRiskFactor.UpdateDeck.OnClientEvent:Connect(function(cards)
		DeckAnimator.SetCards(cards)
	end)
	NetRiskFactor.UpdateOpponentHand.OnClientEvent:Connect(function(payload)
        Game.UpdateOpponentCards(payload)
    end)
	NetRiskFactor.UpdateCountdown.OnClientEvent:Connect(function(t)
		print(t .. "s left before penalty")
	end)
	NetRiskFactor.Scored.OnClientEvent:Connect(function(s)
		print("scored ", s)
	end)
	NetRiskFactor.RoundResults.OnClientEvent:Connect(function(r)
		print("risk after round: ", r)
		ScreenRiskFactor.CanSubmit:set(true)
		ScreenRiskFactor.CanDiscard:set(true)
		ScreenRiskFactor.IsSubmitted:set(false)
		CameraService.SetFOV(55)
	end)
end

return Network
