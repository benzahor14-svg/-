-- Script: לחיצות, שדרוגים ו-Rebirth. כל החישובים בשרת כדי למנוע רמאות
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local lastClick = {}

remotes:WaitForChild("Click").OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastClick[player] or 0) < 0.08 then return end
	lastClick[player] = now
	local stats = player:FindFirstChild("leaderstats")
	if stats then stats.Coins.Value += stats.Power.Value * (stats.Rebirths.Value + 1) end
end)

remotes:WaitForChild("Upgrade").OnServerEvent:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then return end
	local cost = 25 * stats.Power.Value ^ 2
	if stats.Coins.Value >= cost then
		stats.Coins.Value -= cost
		stats.Power.Value += 1
	end
end)

remotes:WaitForChild("Rebirth").OnServerEvent:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then return end
	if stats.Coins.Value >= 5000 * (stats.Rebirths.Value + 1) then
		stats.Coins.Value = 0
		stats.Power.Value = 1
		stats.Rebirths.Value += 1
	end
end)

game:GetService("Players").PlayerRemoving:Connect(function(player) lastClick[player] = nil end)
