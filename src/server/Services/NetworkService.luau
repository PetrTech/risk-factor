local RoomService = require(script.Parent.RoomService)

local NetRiskFactor = require("@game/ReplicatedStorage/Shared/Net/Game_RiskFactor")
local NetCommon = require("@game/ReplicatedStorage/Shared/Net/Common")
local NetRooms = require("@game/ReplicatedStorage/Shared/Net/Rooms")

local NetworkService = {}

function NetworkService.Init()
    print("<NetworkService> INIT")

    -- [[ Rooms ]]
    do
        -- Create Room
        NetCommon.onServer(NetRooms.CreateRoom, function(player: Player, gameType: string, autoFill: boolean, config: any)
            RoomService.CreateGame(player, {
                AutoFill = autoFill,
                GameType = gameType,
                Owner = player,
                Config = config
            })
        end)
        -- Join Room
        NetCommon.onServer(NetRooms.JoinRoom, function(player: Player, roomId: string)
            RoomService.JoinGame(player, roomId)
        end)
        -- Leave Room
        NetCommon.onServer(NetRooms.LeaveRoom, function(player: Player)
            RoomService.LeaveGame(player)
        end)
        -- Fetch rooms
        NetCommon.onServer(NetRooms.GetRooms, function(player: Player)
            local rooms = RoomService.GetRooms({ WaitingOnly = true })
            local roomsData = {}

            for _, room in ipairs(rooms) do
                table.insert(roomsData, {
                    Id = room.Id,
                    AutoFill = room.AutoFill,
                    GameType = room.GameType,
                    Owner = room.Owner,
                    State = room.State,
                    Players = room.Players
                })
            end

            NetRooms.RoomsList:FireClient(player, roomsData)
        end)
        -- Start game
        NetCommon.onServer(NetRooms.StartGame, function(player: Player)
            local room = RoomService.GetPlayerGame(player)
            if room and room.Owner == player then
                room:Start()
            end
        end)
        print("<NetworkService> Rooms connected")
    end

    -- [[ GAMES/GAME TYPES ]]
    do
        -- Risk Factor
        do
            -- Card commit
            NetCommon.onServer(NetRiskFactor.CommitCards, function(player: Player, cardIndices: { number })
                local gameInstance = RoomService.GetPlayerGame(player)
                if gameInstance and gameInstance.GameType == "Risk Factor" then
                    (gameInstance :: any):OnPlayerSubmitCard(player, cardIndices)
                end
            end)
            -- Card discard
            NetCommon.onServer(NetRiskFactor.DiscardCards, function(player: Player, cardIndices: { number })
                local gameInstance = RoomService.GetPlayerGame(player)
                if gameInstance and gameInstance.GameType == "Risk Factor" then
                    (gameInstance :: any):OnPlayerDiscardCard(player, cardIndices)
                end
            end)
            -- Play trump card
            NetCommon.onServer(NetRiskFactor.PlayTrump, function(player: Player, trumpIndex: number)
                local gameInstance = RoomService.GetPlayerGame(player)
                if gameInstance and gameInstance.GameType == "Risk Factor" then
                    (gameInstance :: any):OnPlayerPlayTrump(player, trumpIndex)
                end
            end)
            print("<NetworkService> Risk Factor connected")
        end
        print("<NetworkService> Games connected")
    end
end

return NetworkService
