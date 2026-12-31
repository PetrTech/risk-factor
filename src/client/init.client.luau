local Services = {}

local function RegisterServices()
    print("<BaseClient> Register Services")

    for _, s in script.Services:GetChildren() do
        local service = require(s)
        Services[s.Name] = service
        service.Init()
    end

    print("<BaseClient> Registered Services")
end

local function Init()
    task.wait()
    print("<BaseClient> TICK 1")

    print("<BaseClient> INIT")
    RegisterServices()
end

Init()
