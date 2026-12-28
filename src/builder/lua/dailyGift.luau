-- Script ב-ServerScriptService: מתנה פעם ב-24 שעות (דורש משחק מפורסם ו-DataStore פעיל)
local REWARD = 100
local Players = game:GetService("Players")
local ok, store = pcall(function()
	return game:GetService("DataStoreService"):GetDataStore("DailyGift_v1")
end)

local function gift(player)
	local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins")
	local granted = false
	local saved = pcall(function()
		store:UpdateAsync(tostring(player.UserId), function(last)
			granted = os.time() - (last or 0) >= 86400
			return granted and os.time() or nil
		end)
	end)
	if saved and granted and player.Parent then coins.Value += REWARD end
end
if ok then
	Players.PlayerAdded:Connect(gift)
	for _, player in Players:GetPlayers() do task.spawn(gift, player) end
end
