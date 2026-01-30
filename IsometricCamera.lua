-- Author: EJ Raday
-- Used VSC AI for some math calculations (mostly for velocity smoothing)

-- Can be enabled/disabled using IsometricCamera.Enabled(true/false)
--		Optional param -  IsometricCamera.Enable(true/false, true/false)
--		Where second param is whether it tweens camera back. Defaults to false.

local module = {}

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local angle = 35
local cameraRotation = 45
local zoom = 28
local speedMult = 0.35
local speedFalloff  = 4.2
local speedToStopAt  = 5
local lerpSpeed  = 16

local flatRotationCFrame = CFrame.Angles(0, math.rad(cameraRotation), 0)
local elevationCFrame = CFrame.Angles(math.rad(-angle), 0, 0)
local cameraRotationCFrame = flatRotationCFrame * elevationCFrame

local targetFocus = Vector3.new(0, 0, 0)
local currentFocus = Vector3.new(0, 0, 0)
local velocity = Vector2.new(0, 0)
local isDragging = false
local dragInputCount = 0
local lastMousePos = Vector2.zero

local function updateCamera()
	local offset = cameraRotationCFrame.LookVector * -zoom
	camera.CFrame = CFrame.new(currentFocus + offset, currentFocus)
	camera.CameraType = Enum.CameraType.Scriptable
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragInputCount += 1
		if dragInputCount == 1 then
			isDragging = true
			lastMousePos = UserInputService:GetMouseLocation()
			velocity = Vector2.zero
		end
	end
end

local function onInputEnded(input: InputObject, gameProcessed: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragInputCount -= 1
		if dragInputCount <= 0 then
			dragInputCount = 0
			isDragging = false
		end
	end
end

RunService:BindToRenderStep("IsometricCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local currentMousePos = UserInputService:GetMouseLocation()

	if isDragging then
		local screenDelta = currentMousePos - lastMousePos
		local worldDelta = flatRotationCFrame:VectorToWorldSpace(
			Vector3.new(-screenDelta.X * speedMult, 0, -screenDelta.Y * speedMult)
		)
		targetFocus += worldDelta
		velocity = screenDelta / dt
		lastMousePos = currentMousePos
		
	else
		velocity *= math.exp(-speedFalloff * dt)
		
		if velocity.Magnitude < speedToStopAt then
			velocity = Vector2.zero
		end
		
		if velocity.Magnitude > 0 then
			local screenVelFrame = velocity * dt * speedMult
			local worldVel = flatRotationCFrame:VectorToWorldSpace(
				Vector3.new(-screenVelFrame.X, 0, -screenVelFrame.Y)
			)
			targetFocus += worldVel
		end
	end

	local lerpAlpha = 1 - math.exp(-lerpSpeed * dt)
	currentFocus = currentFocus:lerp(targetFocus, lerpAlpha)

	updateCamera()
end)

UserInputService.InputBegan:Connect(onInputBegan)
UserInputService.InputEnded:Connect(onInputEnded)

module.__init = function()
	updateCamera()
end

return module
