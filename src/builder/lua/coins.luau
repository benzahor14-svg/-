-- Script: כל Part בתיקייה workspace.Coins הוא מטבע שאפשר לאסוף
local VALUE = 5
local RESPAWN_SECONDS = 10
local Players = game:GetService("Players")

for _, coin in workspace:WaitForChild("Coins"):GetChildren() do
	local ready = true
	coin.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local stats = player and player:FindFirstChild("leaderstats")
		if not (ready and stats) then return end
		ready = false
		stats.Coins.Value += VALUE
		coin.Transparency = 1
		task.wait(RESPAWN_SECONDS)
		coin.Transparency = 0
		ready = true
	end)
end
