-- Script: סבבים עם אסון אקראי. מי ששורד מקבל מטבעות
local ROUND_SECONDS = 30
local BREAK_SECONDS = 10
local REWARD = 25
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local status = game:GetService("ReplicatedStorage"):WaitForChild("Status")
local random = Random.new()

local function kill(hit)
	local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.Health = 0 end
end
local function sky() return Vector3.new(random:NextNumber(-55, 55), 90, random:NextNumber(-55, 55)) end

local disasters = {
	{ "גשם קוביות", function()
		local block = Instance.new("Part")
		block.Size = Vector3.new(6, 6, 6)
		block.Position = sky()
		block.Color = Color3.fromRGB(200, 60, 60)
		block.Touched:Connect(function(hit)
			if block.AssemblyLinearVelocity.Magnitude > 20 then kill(hit) end
		end)
		block.Parent = workspace
		Debris:AddItem(block, 8)
	end },
	{ "פצצות", function()
		local position = sky() * Vector3.new(1, 0, 1) + Vector3.new(0, 2, 0)
		local mark = Instance.new("Part")
		mark.Shape = Enum.PartType.Ball
		mark.Size = Vector3.new(4, 4, 4)
		mark.Position = position
		mark.Anchored = true
		mark.Material = Enum.Material.Neon
		mark.Color = Color3.fromRGB(255, 80, 0)
		mark.Parent = workspace
		task.delay(1.5, function()
			mark:Destroy()
			local explosion = Instance.new("Explosion")
			explosion.Position = position
			explosion.BlastRadius = 10
			explosion.Parent = workspace
		end)
	end },
	{ "הלבה עולה! טפסו למעלה", nil },
}

local function lava()
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide = true, false
	part.Size = Vector3.new(130, 2, 130)
	part.Position = Vector3.new(0, -4, 0)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 90, 0)
	part.Touched:Connect(kill)
	part.Parent = workspace
	game:GetService("TweenService"):Create(part, TweenInfo.new(ROUND_SECONDS - 5), { Position = Vector3.new(0, 11, 0) }):Play()
	Debris:AddItem(part, ROUND_SECONDS)
end

while true do
	for left = BREAK_SECONDS, 1, -1 do
		status.Value = "הסבב מתחיל בעוד " .. left
		task.wait(1)
	end
	local alive = {}
	for _, player in Players:GetPlayers() do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then alive[player] = humanoid end
	end
	local disaster = disasters[random:NextInteger(1, #disasters)]
	if not disaster[2] then lava() end
	for left = ROUND_SECONDS, 1, -1 do
		status.Value = disaster[1] .. " | " .. left
		if disaster[2] then for _ = 1, 3 do disaster[2]() end end
		task.wait(1)
	end
	local winners = 0
	for player, humanoid in alive do
		local stats = player:FindFirstChild("leaderstats")
		if player.Parent and humanoid.Parent and humanoid.Health > 0 and stats then
			stats.Coins.Value += REWARD
			winners += 1
		end
	end
	status.Value = "שרדו: " .. winners
	task.wait(4)
end
