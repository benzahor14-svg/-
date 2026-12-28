-- Script ב-ServerScriptService: טבלת מובילים, ושמירה אם SAVE = true
local SAVE = false
local STATS = { { "Coins", 0 } }

local Players = game:GetService("Players")
local store
if SAVE then
	local ok, result = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore("PlayerData_v1")
	end)
	if ok then store = result else warn("השמירה לא פעילה:", result) end
end

local canSave = {}

local function addPlayer(player)
	local data = {}
	if store then
		local ok, result = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
		if ok then
			data = result or {}
			canSave[player] = true
		else
			warn("טעינה נכשלה, לא נשמור כדי לא לדרוס נתונים:", result)
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, stat in STATS do
		local value = Instance.new("IntValue")
		value.Name = stat[1]
		value.Value = data[stat[1]] or stat[2]
		value.Parent = folder
	end
	folder.Parent = player
end

local function savePlayer(player)
	local folder = player:FindFirstChild("leaderstats")
	if not (store and canSave[player] and folder) then return end
	local data = {}
	for _, value in folder:GetChildren() do data[value.Name] = value.Value end
	local ok, err = pcall(function() store:SetAsync(tostring(player.UserId), data) end)
	if not ok then warn("שמירה נכשלה:", err) end
end

Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do task.spawn(addPlayer, player) end
Players.PlayerRemoving:Connect(function(player)
	savePlayer(player)
	canSave[player] = nil
end)
game:BindToClose(function()
	for _, player in Players:GetPlayers() do task.spawn(savePlayer, player) end
	if store then task.wait(3) end
end)
while task.wait(120) do
	for _, player in Players:GetPlayers() do savePlayer(player) end
end
