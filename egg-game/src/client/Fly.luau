-- Flying for admins and for players an admin allowed. Works on keyboard, phone and gamepad.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local player = Players.LocalPlayer
local Fly = { Active = false, Up = false, Down = false, Changed = nil :: (() -> ())? }

local mover: LinearVelocity? = nil
local attachment: Attachment? = nil

local function stop()
	if mover then
		mover:Destroy()
		mover = nil
	end
	if attachment then
		attachment:Destroy()
		attachment = nil
	end
	Fly.Active, Fly.Up, Fly.Down = false, false, false
	if Fly.Changed then
		Fly.Changed()
	end
end

local function start()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local a = Instance.new("Attachment")
	a.Name = "FlyAttachment"
	a.Parent = root
	local m = Instance.new("LinearVelocity")
	m.Attachment0 = a
	m.RelativeTo = Enum.ActuatorRelativeTo.World
	m.ForceLimitsEnabled = false
	m.VectorVelocity = Vector3.zero
	m.Parent = root
	attachment, mover = a, m
	Fly.Active = true
	if Fly.Changed then
		Fly.Changed()
	end
end

function Fly.toggle()
	if Fly.Active then
		stop()
	elseif player:GetAttribute("CanFly") then
		start()
	end
end

player:GetAttributeChangedSignal("CanFly"):Connect(function()
	if not player:GetAttribute("CanFly") and Fly.Active then
		stop()
	end
end)
player.CharacterAdded:Connect(stop)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.F then
		Fly.toggle()
	end
end)

RunService.Heartbeat:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not mover or not humanoid then
		return
	end
	local typing = UserInputService:GetFocusedTextBox() ~= nil
	local function key(code: Enum.KeyCode)
		return not typing and UserInputService:IsKeyDown(code)
	end
	local y = 0
	if Fly.Up or key(Enum.KeyCode.Space) or key(Enum.KeyCode.E) then
		y += 1
	end
	if Fly.Down or key(Enum.KeyCode.Q) or key(Enum.KeyCode.LeftControl) then
		y -= 1
	end
	mover.VectorVelocity = (humanoid.MoveDirection + Vector3.new(0, y * 0.7, 0)) * Config.FlySpeed
end)

return Fly
