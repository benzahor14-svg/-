-- Script: נקודות שמירה, מלכודות ופרס על כל שלב
local REWARD = 10
local Players = game:GetService("Players")
local checkpoints = workspace:WaitForChild("Checkpoints")
local traps = workspace:WaitForChild("Traps")

for _, checkpoint in checkpoints:GetChildren() do
	local number = tonumber(checkpoint.Name)
	checkpoint.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local stats = player and player:FindFirstChild("leaderstats")
		if stats and stats.Stage.Value == number - 1 then
			stats.Stage.Value = number
			stats.Coins.Value += REWARD
			checkpoint.Material = Enum.Material.Neon
		end
	end)
end

for _, trap in traps:GetChildren() do
	trap.Touched:Connect(function(hit)
		local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.Health = 0 end
	end)
end

local function watch(player)
	local function spawnAtStage(character)
		local stage = player:WaitForChild("leaderstats"):WaitForChild("Stage").Value
		local checkpoint = checkpoints:FindFirstChild(tostring(stage))
		if checkpoint then
			character:WaitForChild("HumanoidRootPart")
			task.wait(0.1)
			character:PivotTo(checkpoint.CFrame + Vector3.new(0, 5, 0))
		end
	end
	player.CharacterAdded:Connect(spawnAtStage)
	if player.Character then task.spawn(spawnAtStage, player.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
