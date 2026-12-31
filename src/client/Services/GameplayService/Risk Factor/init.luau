local RiskFactor = {}

function RiskFactor.Init()
    print("<Risk Factor C> INIT")
    local Network = require(script.Network)
    Network.Init()
end

function RiskFactor.Cleanup()
    local Game = require(script.Game)
    Game.Cleanup()
end

return RiskFactor
