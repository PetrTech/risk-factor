local StarterPlayer = game:GetService("StarterPlayer")
local Game = require("./Game")

local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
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

	NetRiskFactor.UpdateTrumps.OnClientEvent:Connect(function() end)
	NetRiskFactor.UpdateHandAbilities.OnClientEvent:Connect(function(abilties)
		ScreenRiskFactor.CanDiscard:set(abilties.CanPerformDiscard)
	end)
	NetRiskFactor.UpdateDeck.OnClientEvent:Connect(function() end)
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
		CameraService.SetFOV(55)
	end)
end

return Network
