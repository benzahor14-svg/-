-- LocalScript ב-StarterPlayerScripts: ריצה כשמחזיקים Shift
local MULTIPLIER = 1.6
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")

local function setSpeed(running)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local base = player:GetAttribute("BaseSpeed") or 16
	if humanoid then humanoid.WalkSpeed = running and base * MULTIPLIER or base end
end
input.InputBegan:Connect(function(key, typing)
	if not typing and key.KeyCode == Enum.KeyCode.LeftShift then setSpeed(true) end
end)
input.InputEnded:Connect(function(key)
	if key.KeyCode == Enum.KeyCode.LeftShift then setSpeed(false) end
end)
