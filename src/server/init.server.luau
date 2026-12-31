local Services = {}

local function RegisterServices()
    print("<BaseServer> Register Services")

    for _, s in script.Services:GetChildren() do
        local service = require(s)
        Services[s.Name] = service
        service.Init()
    end

    print("<BaseServer> Registered Services")
end

local function Init()
    task.wait()
    print("<BaseServer> TICK 1")

    print("<BaseServer> INIT")
    RegisterServices()
end

Init()
