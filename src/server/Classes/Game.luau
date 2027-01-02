local HttpService = game:GetService("HttpService")

local NetRooms = require("@game/ReplicatedStorage/Shared/Net/Rooms")

--[[
    This is the base class for all game types. On its own, it does nothing other than
    move players into a logical game.
]]

local Game = {}
Game.__index = Game

export type GameObject = {
	Id: string,
	GameType: string,
	PlayerCount: number,
	AutoFill: boolean,
	Owner: Player,
	Players: { Player },
	State: "waiting" | "game" | "ended",

	_destroying: boolean,

    OnEnded: ((GameObject) -> ())?,
}

export type GameCreationDTO = {
	GameType: string,
	AutoFill: boolean,
	Owner: Player, -- The player who's creating the game room
	Config: any, -- gameData
}

--[=[
    Creates a new Game object. The game must be created by a player who's not in another game (handled by RoomService).
]=]
function Game.new(dto: GameCreationDTO, playerCount: number): GameObject
	local self = setmetatable({}, Game)

	self.Id = HttpService:GenerateGUID(false)
	self.GameType = dto.GameType or "Game"
	self.PlayerCount = playerCount or 2 -- Set by game type
	self.AutoFill = dto.AutoFill or false
	self.State = "waiting"
	self.Owner = dto.Owner
	self.Players = {}
	self.gameData = dto.Config -- In implementations, double check all properties!!
	self._destroying = false

	self:Join(dto.Owner)

	return self
end

--[=[
    Handles players leaving (disconnects or room leaves).
    Cycle game ownership if the owner leaves. If everyone leaves, end the game.
]=]
function Game:PlayerRemoving(player: Player)
	if self._destroying then
		return
	end

	-- Remove the player from the Players array and notify the game
	local index = table.find(self.Players, player)
	if index then
		table.remove(self.Players, index)
		self:PlayerLeft(player)
	end

	-- End the game if there are no players
	if #self.Players == 0 then
		self:End()
		return
	end

	-- Cycle owners if the owner left
	if player == self.Owner then
		self.Owner = self.Players[math.random(#self.Players)]
	end

	-- Notify clients
	for _, p in self.Players do
		NetRooms.PlayerLeft:FireClient(p, player.Name, self.Owner)
	end
end

--[=[
    Adds a player to the game. The player must not be a part of another game (handled by RoomService).
    Returns the success status.
]=]
function Game:Join(player: Player): boolean
	if self._destroying then
		return false
	end

	if self.State ~= "waiting" then
		return false
	end

	if #self.Players >= self.PlayerCount then
		return false
	end

	if table.find(self.Players, player) then
		return false
	end

	table.insert(self.Players, player)
	self:PlayerJoined(player)

	-- Notify clients
	for _, p in self.Players do
		NetRooms.PlayerJoined:FireClient(p, player)
	end

	return true
end

--[=[
    Removes a player from the game. The player must be a part of this game.
]=]
function Game:Leave(player: Player)
	if self._destroying then
		return
	end

	self:PlayerRemoving(player)
end

--[=[
    Starts the game. If there's not enough players, fill the remaining spots with bots
    (chosen from the players' friends list).
    If auto-fill is disabled, this behavior only applies in solo play.
    Returns the start success status.
]=]
function Game:Start(): boolean
	if self._destroying then
		return false
	end
	if self.State ~= "waiting" then
		return false
	end

	-- Autofill logic
	if #self.Players < self.PlayerCount then
		if self.AutoFill then
			local i = 0
			repeat
				table.insert(self.Players, "BOT" .. i)
				i+=1
			until #self.Players == self.PlayerCount
		elseif not self.AutoFill and #self.Players == 1 then
			table.insert(self.Players, "BOT0")
		end
	end

	self.State = "game"
	self:Run()

	return true
end

--[=[
    Ends a full game and sends all players information about their stats
]=]
function Game:End()
	if self._destroying then
		return
	end
	self.State = "ended"
	self._destroying = true

	-- Base game class cleanup
    -- nothing here yet

    -- Attempt external cleanup
	local success, err = pcall(function()
		self:Cleanup()
	end)

	if not success then
		warn(`Failed to clean up {self.GameType}: {err}`)
	end

    -- Optional OnEnded event
	if self.OnEnded then
		self.OnEnded(self)
	end
end

--[=[
    Gets called by :Start. This is where the game's logic starts.
    This function must be overriden.
]=]
function Game:Run()
	warn(`:Run hasn't been overriden for {self.GameType}`)
end

--[=[
    Gets called by :End. This is where the game should perform cleanup, rewards, etc.
    This function must be overriden.
]=]
function Game:Cleanup()
	warn(`:Cleanup hasn't been overriden for {self.GameType}`)
end

--[=[
    Gets called when a player leaves. This function may be overriden for custom behavior.
]=]
function Game:PlayerLeft(player: Player)
	print(`{player.DisplayName} (@{player.Name}) left the game.`)
end

--[=[
    Gets called when a player joins. This function may be overriden for custom behavior.
]=]
function Game:PlayerJoined(player: Player)
	print(`{player.DisplayName} (@{player.Name}) joined the game.`)
end

return Game
