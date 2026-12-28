-- LocalScript ב-StarterPlayerScripts: קפיצה כפולה
local player = game:GetService("Players").LocalPlayer

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid")
	local jumps, lastJump = 0, 0
	humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Landed then jumps = 0 end
	end)
	local connection
	connection = game:GetService("UserInputService").JumpRequest:Connect(function()
		if not character.Parent then connection:Disconnect() return end
		if os.clock() - lastJump < 0.25 then return end
		lastJump = os.clock()
		if humanoid:GetState() == Enum.HumanoidStateType.Freefall and jumps < 1 then
			jumps += 1
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
end
player.CharacterAdded:Connect(setup)
if player.Character then setup(player.Character) end
