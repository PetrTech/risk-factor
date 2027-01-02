local Packet = require("@game/ReplicatedStorage/Vendor/packet")
local t = require("@game/ReplicatedStorage/Vendor/t")

local ValidationHelpers = require("../Validation/Helpers")

local Rooms = {}

Rooms.CreateRoom = {
    packet = Packet("CreateRoom", Packet.String, Packet.Boolean8, Packet.Any), -- Game type, auto-fill enabled
    schema = t.tuple(
        t.literal("Risk Factor"),
        t.boolean,
        t.table
    ),
}

Rooms.JoinRoom = {
    packet = Packet("JoinRoom", Packet.String), -- Room UUID
    schema = t.tuple(ValidationHelpers.strLen(36, 36)) -- GUID without braces {}
}

Rooms.LeaveRoom = {
    packet = Packet("LeaveRoom"),
    schema = t.tuple()
}

Rooms.GetRooms = {
    packet = Packet("GetRooms"),
    schema = t.tuple()
}

Rooms.StartGame = {
    packet = Packet("StartGame"),
    schema = t.tuple()
}

-- SERVER TO CLIENT
Rooms.RoomsList = Packet("RoomsList", { Packet.Any }) -- List of rooms + their information
Rooms.PlayerJoined = Packet("PlayerJoined", Packet.Instance) -- Player that joined
Rooms.PlayerLeft = Packet("PlayerLeft", Packet.String, Packet.Instance) -- Username of the player that left and the new owner (or the same if that didn't change)

return Rooms