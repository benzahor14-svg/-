-- הכרמל, הים ואורות העיר. נבנה בזמן ריצה ב-Terrain
local World = {}

function World.build()
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(18, 66, 92)
	terrain.WaterTransparency = 0.5
	terrain.WaterReflectance = 0.6
	-- ים במערב
	terrain:FillBlock(CFrame.new(-1100, -14, 0), Vector3.new(800, 20, 2400), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(-1100, -28, 0), Vector3.new(800, 8, 2400), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(-700, -6, 0), Vector3.new(60, 10, 1900), Enum.Material.Sand)
	-- רכס הכרמל
	local rng = Random.new(1913)
	local lights = Instance.new("Folder")
	lights.Name = "CityLights"
	lights.Parent = workspace
	for i = 0, 17 do
		local a = math.rad(-62 + i * 10.5)
		local dist = rng:NextNumber(980, 1120)
		local r = rng:NextNumber(230, 330)
		local c = Vector3.new(math.cos(a) * dist, -r * 0.5, math.sin(a) * dist)
		terrain:FillBall(c, r, Enum.Material.Grass)
		for _ = 1, 16 do
			local dir = Vector3.new(-math.cos(a) + rng:NextNumber(-0.8, 0.8), rng:NextNumber(0.58, 1.1), -math.sin(a) + rng:NextNumber(-0.8, 0.8)).Unit
			local pos = c + dir * (r + 5)
			if pos.Y > 4 then
				local house = Instance.new("Part")
				house.Name = "House"
				house.Anchored = true
				house.CanCollide = false
				house.CanQuery = false
				house.CanTouch = false
				house.CastShadow = false
				house.Size = Vector3.new(rng:NextNumber(12, 24), rng:NextNumber(14, 34), rng:NextNumber(12, 24))
				house.CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0)
				house.Color = Color3.fromRGB(214, 206, 190)
				house.Material = Enum.Material.Concrete
				house.Parent = lights
				local w = Instance.new("Part")
				w.Name = "Window"
				w.Anchored = true
				w.CanCollide = false
				w.CanQuery = false
				w.CanTouch = false
				w.CastShadow = false
				w.Size = house.Size * Vector3.new(1.02, 0.12, 1.02)
				w.CFrame = house.CFrame * CFrame.new(0, house.Size.Y * 0.2, 0)
				w.Color = Color3.fromRGB(255, 206, 130)
				w.Material = Enum.Material.Neon
				w:AddTag("NightGlow")
				w.Parent = lights
			end
		end
	end
end

return World
