local Packet = require("@game/ReplicatedStorage/Vendor/packet")

local Common = {}

export type ValidatedPacket = {
    packet: any,
    schema: any
}

-- SERVER TO CLIENT (for hydration)
Common.Results = Packet("GameResults", Packet.Any)

--[=[
    Server packet handler
]=]
function Common.onServer(entry: ValidatedPacket, callback: (Player, ...any) -> ())
    entry.packet.OnServerEvent:Connect(function(player: Player, ...: any)
        local ok, err = entry.schema(...)
        if not ok then
			warn(`<NET> @{player.Name} sent invalid {entry.packet.Name}: {err}`)
            return
        end
        callback(player, ...)
    end)
end

return Common
