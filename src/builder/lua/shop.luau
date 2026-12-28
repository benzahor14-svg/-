-- Script: חנות. המחיר והקנייה נבדקים בשרת
local Players = game:GetService("Players")
local buy = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Buy")
local ITEMS = {
	Speed = { cost = 50, attribute = "BaseSpeed", start = 16, add = 4, max = 48 },
	Jump = { cost = 50, attribute = "BaseJump", start = 50, add = 10, max = 120 },
}

local function apply(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid.WalkSpeed = player:GetAttribute("BaseSpeed") or 16
	humanoid.UseJumpPower = true
	humanoid.JumpPower = player:GetAttribute("BaseJump") or 50
end

buy.OnServerEvent:Connect(function(player, name)
	local item = type(name) == "string" and ITEMS[name]
	local stats = player:FindFirstChild("leaderstats")
	if not item or not stats or stats.Coins.Value < item.cost then return end
	local current = player:GetAttribute(item.attribute) or item.start
	if current >= item.max then return end
	stats.Coins.Value -= item.cost
	player:SetAttribute(item.attribute, current + item.add)
	apply(player)
end)

local function watch(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		apply(player)
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
