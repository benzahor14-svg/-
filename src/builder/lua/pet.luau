-- Script ב-ServerScriptService: חיית מחמד קטנה שמרחפת ליד כל שחקן
local COLOR = Color3.fromRGB(255, 200, 60)
local Players = game:GetService("Players")

local function givePet(character)
	local root = character:WaitForChild("HumanoidRootPart")
	local pet = Instance.new("Part")
	pet.Name = "Pet"
	pet.Size = Vector3.new(1.6, 1.6, 1.6)
	pet.Color = COLOR
	pet.Material = Enum.Material.SmoothPlastic
	pet.CanCollide, pet.CanTouch, pet.CanQuery, pet.Massless = false, false, false, true
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = pet
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent = pet
	to.Position = Vector3.new(3, 1.5, 2)
	to.Parent = root
	local position, orientation = Instance.new("AlignPosition"), Instance.new("AlignOrientation")
	for _, align in { position, orientation } do
		align.Attachment0, align.Attachment1, align.Responsiveness = from, to, 12
		align.Parent = pet
	end
	pet.CFrame = root.CFrame * CFrame.new(3, 1.5, 2)
	pet.Parent = character
end
local function watch(player)
	player.CharacterAdded:Connect(givePet)
	if player.Character then task.spawn(givePet, player.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
