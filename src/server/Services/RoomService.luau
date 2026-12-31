local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require("../Classes/Game")

--[=[
    Basic room management (creating, deleting, joining)
]=]

local RoomService = {}
RoomService.Games = {}

export type RoomFilter = {
	WaitingOnly: boolean,
}

function RoomService.Init()
	print("<RoomService> INIT")
end

--[=[
    Looks up a game type's ModuleScript.
]=]
function RoomService.GetGameTypeScript(gameType: string): ModuleScript?
	local instance = ServerScriptService.Server.Games:FindFirstChild(gameType)

	if instance and instance:IsA("ModuleScript") then
		return instance
	end

	return nil
end

--[=[
    Checks if a player is in a room.
]=]
function RoomService.IsPlayerInRoom(player: Player): boolean
	for i, room in RoomService.Games do
		if table.find(room.Players, player) then
			return true
		end
	end

	return false
end

--[=[
    Gets the active game instance a player is currently in.
]=]
function RoomService.GetPlayerGame(player: Player): GameClass.GameObject?
	for _, room in ipairs(RoomService.Games) do
		if table.find(room.Players, player) then
			return room
		end
	end

	return nil
end

--[=[
    Creates a new room.
]=]
function RoomService.CreateGame(player: Player, dto: GameClass.GameCreationDTO): GameClass.GameObject?
	if RoomService.IsPlayerInRoom(player) then
		warn(
			`{player.DisplayName} (@{player.Name}) tried creating a {dto.GameType} game.\nRejection reason: Player is already in a room.`
		)
		return
	end

	-- Making sure the player isn't a silly billy and doesn't lie about the owner
	local newDTO = table.clone(dto)
	newDTO.Owner = player

	-- Get the game type's object
	local gameTypeScript = RoomService.GetGameTypeScript(dto.GameType)
	if not gameTypeScript then
		warn(`Invalid game type: {dto.GameType}`)
		return
	end
	local gameTypeClass = require(gameTypeScript)

	-- Creates a game and saves its record
	local newGame: GameClass.GameObject = gameTypeClass.new(newDTO)

	-- Add an OnEnded event
	newGame.OnEnded = function(game)
		local index = table.find(RoomService.Games, game)

		if index then
			table.remove(RoomService.Games, index)
		end
	end

	table.insert(RoomService.Games, newGame)

	print(`{newGame.Owner.DisplayName} (@{newGame.Owner.Name}) created a {newGame.GameType} game with ID {newGame.Id}`)
	return newGame
end

--[=[
    Assigns a player to a room. Returns join success result.
]=]
function RoomService.JoinGame(player: Player, id: string): boolean
	local room = RoomService.GetRoom(id)

	if not room then
		warn(`{player.Name} tried joining a nonexistent room ({id}).`)
		return false
	end

	if RoomService.IsPlayerInRoom(player) then
		warn(`{player.Name} tried joining a room while already in one.`)
		return false
	end

	return room:Join(player)
end

function RoomService.LeaveGame(player: Player)
    local room = RoomService.GetPlayerGame(player)
    if not room then
        warn(`{player.DisplayName} (@{player.Name}) tried leaving a game.\nRejection reason: Player is not in a room.`)
        return
    end

    if typeof(room.Leave) == "function" then
        room:Leave(player)
    else
        warn(`Room {room.Id} ({room.GameType}) is missing :Leave(); falling back to :PlayerRemoving()`)
        room:PlayerRemoving(player)
    end
end

--[=[
    Gets all rooms (allows use of a filter).
]=]
function RoomService.GetRooms(lookupFilter: RoomFilter): { GameClass.GameObject }
	local filteredRooms = {}

	for _, room in ipairs(RoomService.Games) do
		if room.State == "ended" then
			continue
		end

		if lookupFilter.WaitingOnly and room.State ~= "waiting" then
			continue
		end

		table.insert(filteredRooms, room)
	end

	return filteredRooms
end

--[=[
    Gets a room by its ID.
]=]
function RoomService.GetRoom(id: string): GameClass.GameObject?
	for i, room in RoomService.Games do
		if room.Id == id then
			return room
		end
	end

	return nil
end

-- Handle players leaving the game.
Players.PlayerRemoving:Connect(function(player)
	for _, room in ipairs(RoomService.Games) do
		if table.find(room.Players, player) then
			room:PlayerRemoving(player)
			break
		end
	end
end)

return RoomService
