local Players = game:GetService("Players")

local Static = workspace:WaitForChild("Static"):WaitForChild("Risk Factor")
local playerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
local servicesFolder = playerScripts:WaitForChild("Client"):WaitForChild("Services")

local DeckAnimator = require(script.Parent.DeckAnimator)
local ScreenRiskFactor = require("../../UIService/Screens/RiskFactor")
local UIService = require(servicesFolder:WaitForChild("UIService"))
local CameraService = require(servicesFolder:WaitForChild("CameraService"))

local CardInput = require("./CardInput")
local HandView = require("./HandView")
local OpponentHandView = require("./OpponentHandView")

local Game = {}

Game.CardsFolder = nil
Game.MyCardsFolder = nil
Game.OpponentCardsFolder = nil

Game.SelectedPlayOrDiscardHand = {}
Game._inputHandle = nil

local function getHandContext(): HandView.Context
	return {
		StaticRoot = Static,
		Folder = Game.MyCardsFolder,
		GetSelectedMap = function()
			return Game.SelectedPlayOrDiscardHand
		end,
		SetSelectedMap = function(nextMap)
			Game.SelectedPlayOrDiscardHand = nextMap
		end,
		ClearSelectedMap = function()
			table.clear(Game.SelectedPlayOrDiscardHand)
		end,
		ScreenRiskFactor = ScreenRiskFactor,
		ClearInputTarget = function(card)
			if Game._inputHandle then
				Game._inputHandle.ClearTarget(card)
			end
		end,
	}
end

local function getOpponentContext(): OpponentHandView.Context
	return {
		StaticRoot = Static,
		Folder = Game.OpponentCardsFolder,
	}
end

function Game.UpdatePlayerCards(cardData: { HandView.CardObject })
	if not Game.MyCardsFolder then
		return
	end
	HandView.Update(getHandContext(), cardData)
end

function Game.UpdateOpponentCards(payload: { string } | { Ids: { string } })
	if not Game.OpponentCardsFolder then
		return
	end
	OpponentHandView.Update(getOpponentContext(), payload)
end

function Game.Init(gameState, players)
	print("<Risk Factor> Initialize game")

	Game.Cleanup()
	
	ScreenRiskFactor.Reset()

	DeckAnimator.SetCards(13 * 4)

	local cameraPart: BasePart = Static:WaitForChild("CameraView")
	CameraService.SetCameraPosition(cameraPart.CFrame)

	ScreenRiskFactor.SelectingCards:set(false)
	ScreenRiskFactor.SelectedCardAmount:set(0)
	ScreenRiskFactor.SelectedCards:set({})
	UIService.State.Open("Risk Factor")

	local cardsFolder = Instance.new("Folder")
	cardsFolder.Name = "RF_Cards"
	cardsFolder.Parent = workspace

	local myCardsFolder = Instance.new("Folder")
	myCardsFolder.Name = "Mine"
	myCardsFolder.Parent = cardsFolder

	local oppCardsFolder = Instance.new("Folder")
	oppCardsFolder.Name = "Theirs"
	oppCardsFolder.Parent = cardsFolder

	Game.CardsFolder = cardsFolder
	Game.MyCardsFolder = myCardsFolder
	Game.OpponentCardsFolder = oppCardsFolder
	table.clear(Game.SelectedPlayOrDiscardHand)

	CameraService.SetFOV(55)

	Game._inputHandle = CardInput.Start({
		GetFolder = function()
			return Game.MyCardsFolder
		end,
		GetSelectedMap = function()
			return Game.SelectedPlayOrDiscardHand
		end,
		SetSelected = function(idx, value)
			Game.SelectedPlayOrDiscardHand[idx] = value
		end,
		ScreenRiskFactor = ScreenRiskFactor,
	})

	ScreenRiskFactor.CardsSubmittedCallback = function()
		if Game.MyCardsFolder then
			HandView.SubmitSelected(getHandContext())
		end
	end

	print("<Risk Factor> Game initialized")
end

function Game.Cleanup()
	if Game._inputHandle then
		Game._inputHandle.Disconnect()
		Game._inputHandle = nil
	end

	if Game.CardsFolder then
		Game.CardsFolder:Destroy()
		Game.CardsFolder = nil
	end

	Game.MyCardsFolder = nil
	Game.OpponentCardsFolder = nil
	table.clear(Game.SelectedPlayOrDiscardHand)
end

return Game
