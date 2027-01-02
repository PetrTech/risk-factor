local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

--[=[
    Handles the camera in the menu and games
]=]

local CameraService = {}

CameraService.Camera = nil
CameraService.CameraPosition = CFrame.new(0, 0, 0)
CameraService.MaxLookAngle = Vector2.new(40, 30) -- pitch, yaw in deg
CameraService.FOV = 70
CameraService.FOVFrequency = 4 -- rad/s
CameraService.FOVDamping = 1.0 -- <1 overshoot, 1 critically damped

CameraService._yaw = 0
CameraService._pitch = 0
CameraService._fovVelocity = 0
CameraService._fovInitialized = false

--[=[
    Sets the camera to scriptable
]=]
function CameraService.SetScriptable()
    local camera = workspace.CurrentCamera
    camera.CameraType = Enum.CameraType.Scriptable
end

--[=[
    Sets the camera base cframe
]=]
function CameraService.SetCameraPosition(cframe)
    CameraService.CameraPosition = cframe
    print("<CameraService> Set camera position to", cframe)
end

--[=[
    Sets the camera's field of view
]=]
function CameraService.SetFOV(FOV: number)
	CameraService.FOV = FOV
	print("<CameraService> Set camera FOV to", FOV)
end

local function heartbeat(delta)
	local camera = CameraService.Camera or workspace.CurrentCamera
	if not camera then return end

	local viewport = camera.ViewportSize
	if viewport.X == 0 or viewport.Y == 0 then return end

	CameraService.SetScriptable()

	local mouse = UserInputService:GetMouseLocation()
	local normX = ((mouse.X / viewport.X) - 0.5) * 2
	local normY = ((mouse.Y / viewport.Y) - 0.5) * 2

	CameraService._yaw = math.rad(-normX * CameraService.MaxLookAngle.Y)
	CameraService._pitch = math.rad(-normY * CameraService.MaxLookAngle.X)

	local safeDelta = math.min(delta, 1 / 15)
	local cframeAlpha = 1 - math.exp(-7.5 * safeDelta)

	local targetCFrame = CameraService.CameraPosition * CFrame.fromOrientation(CameraService._pitch, CameraService._yaw, 0)
	camera.CFrame = camera.CFrame:Lerp(targetCFrame, cframeAlpha)

	local currentFov = camera.FieldOfView
	if not CameraService._fovInitialized then
		CameraService._fovInitialized = true
		CameraService._fovVelocity = 0
	end

	local omega = CameraService.FOVFrequency
	local damping = CameraService.FOVDamping
	local displacement = CameraService.FOV - currentFov
	local accel = (omega * omega * displacement) - (2 * damping * omega * CameraService._fovVelocity)

	CameraService._fovVelocity += accel * safeDelta
	camera.FieldOfView = currentFov + CameraService._fovVelocity * safeDelta
end

--[=[
    CameraService init
]=]
function CameraService.Init()
    print("<CameraService> INIT")
    CameraService.Camera = workspace.CurrentCamera
    CameraService.SetScriptable()
    RunService:BindToRenderStep("Camera", 201, heartbeat)
end

return CameraService
