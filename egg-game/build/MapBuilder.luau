-- Builds the whole map once, at build time, so it is visible and editable in Studio.
local Config = require(script.Parent.Config)
local Models = require(script.Parent.Models)

local WHITE = Color3.new(1, 1, 1)

return function(workspace: Instance, lighting: Instance)
	local rng = Random.new(7)
	local map = Instance.new("Folder")
	map.Name = "Map"

	local function folder(name: string, parent: Instance)
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
		return f
	end
	local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, collide: boolean?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = collide ~= false
		p.Parent = parent
		return p
	end
	local function ball(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(parent, "Ball", size, cf, color, material, false)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function board(p: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Gui"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = p
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = gui
		return label
	end

	-- ===== lobby (safe zone): z from -260 to 0 =====
	local lobby = folder("Lobby", map)
	part(lobby, "Grass", Vector3.new(260, 4, 270), CFrame.new(0, -2, -135), Color3.fromRGB(125, 205, 105), Enum.Material.Grass)
	part(lobby, "Path", Vector3.new(44, 0.4, 260), CFrame.new(0, 0, -130), Color3.fromRGB(240, 215, 165), Enum.Material.Sand)
	part(lobby, "SafeLine", Vector3.new(80, 0.5, 4), CFrame.new(0, 0.05, -2), Color3.fromRGB(90, 255, 130), Enum.Material.Neon)

	-- fence and invisible walls
	for _, side in { -1, 1 } do
		part(lobby, "Fence", Vector3.new(2, 7, 270), CFrame.new(side * 130, 3.5, -135), Color3.fromRGB(180, 120, 70), Enum.Material.WoodPlanks)
		part(lobby, "Fence", Vector3.new(90, 7, 2), CFrame.new(side * 85, 3.5, 0), Color3.fromRGB(180, 120, 70), Enum.Material.WoodPlanks)
		part(lobby, "Wall", Vector3.new(2, 80, 270), CFrame.new(side * 131, 40, -135), WHITE).Transparency = 1
		part(lobby, "Wall", Vector3.new(90, 80, 2), CFrame.new(side * 85, 40, 1), WHITE).Transparency = 1
	end
	part(lobby, "Fence", Vector3.new(260, 7, 2), CFrame.new(0, 3.5, -270), Color3.fromRGB(180, 120, 70), Enum.Material.WoodPlanks)
	part(lobby, "Wall", Vector3.new(260, 80, 2), CFrame.new(0, 40, -271), WHITE).Transparency = 1

	-- gate into the stages
	for _, side in { -1, 1 } do
		part(lobby, "GatePost", Vector3.new(5, 26, 5), CFrame.new(side * 38, 13, 0), Color3.fromRGB(255, 190, 60))
		ball(lobby, Vector3.new(8, 10, 8), CFrame.new(side * 38, 30, 0), Color3.fromRGB(255, 250, 235))
	end
	local gate = part(lobby, "GateSign", Vector3.new(74, 11, 2), CFrame.new(0, 21, 0), Color3.fromRGB(110, 70, 210))
	board(gate, Enum.NormalId.Front, "EGG EMPIRE 🥚", Color3.fromRGB(255, 225, 90))
	board(gate, Enum.NormalId.Back, "כאן בטוח! 🏠", WHITE)

	-- top money board
	local top = part(lobby, "TopBoard", Vector3.new(34, 24, 2), CFrame.new(0, 15, -262) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(45, 35, 85))
	for _, side in { -1, 1 } do
		part(lobby, "TopPost", Vector3.new(3, 27, 3), CFrame.new(side * 18.5, 13.5, -262), Color3.fromRGB(255, 200, 40))
	end
	local title = board(top, Enum.NormalId.Front, "🏆 טופ כסף", Color3.fromRGB(255, 215, 70))
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.16)
	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.Size = UDim2.fromScale(0.9, 0.075)
		row.Position = UDim2.fromScale(0.05, 0.17 + (i - 1) * 0.081)
		row.BackgroundTransparency = 1
		row.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		row.TextScaled = true
		row.TextColor3 = if i <= 3 then Color3.fromRGB(255, 235, 150) else WHITE
		row.Text = ""
		row.Parent = title.Parent
	end

	local function tree(parent: Instance, at: CFrame, s: number, color: Color3)
		part(parent, "Trunk", Vector3.new(2, 8, 2) * s, at * CFrame.new(0, 4 * s, 0), Color3.fromRGB(130, 85, 50), Enum.Material.Wood)
		ball(parent, Vector3.new(9, 8, 9) * s, at * CFrame.new(0, 10 * s, 0), color)
		ball(parent, Vector3.new(6, 6, 6) * s, at * CFrame.new(1.5 * s, 14 * s, 0), color)
	end

	-- ===== bases =====
	local bases = folder("Bases", map)
	for i = 1, Config.MaxPlayers do
		local side = if i % 2 == 1 then -1 else 1
		local z = -35 - math.floor((i - 1) / 2) * 60
		-- local -Z of the base looks at the central path
		local origin = CFrame.new(side * 78, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0)
		local base = Instance.new("Model")
		base.Name = "Base" .. i
		base.Parent = bases
		local hue = Color3.fromHSV((i - 1) / Config.MaxPlayers, 0.55, 1)
		local floor = part(base, "Floor", Vector3.new(50, 1, 64), origin * CFrame.new(0, 0, 0), hue)
		base.PrimaryPart = floor
		for _, s in { -1, 1 } do
			part(base, "Rim", Vector3.new(1.5, 3, 64), origin * CFrame.new(s * 24.5, 1.5, 0), WHITE)
		end
		part(base, "Rim", Vector3.new(50, 3, 1.5), origin * CFrame.new(0, 1.5, 32), WHITE)
		part(base, "SignPost", Vector3.new(1.5, 13.5, 1.5), origin * CFrame.new(-15, 6.75, 32), WHITE)
		part(base, "SignPost", Vector3.new(1.5, 13.5, 1.5), origin * CFrame.new(15, 6.75, 32), WHITE)
		local sign = part(base, "Sign", Vector3.new(34, 7, 1), origin * CFrame.new(0, 17, 32), Color3.fromRGB(60, 45, 110))
		board(sign, Enum.NormalId.Front, "בסיס פנוי", WHITE)

		local spawn = part(base, "SpawnPad", Vector3.new(8, 0.4, 8), origin * CFrame.new(0, 0.6, -24), WHITE, Enum.Material.Neon)
		spawn.Transparency = 0.4

		-- 12 egg pads: 4 columns x 3 rows on the right-hand side
		local slots = folder("Slots", base)
		for n = 1, Config.MaxSlots do
			local col, row = (n - 1) % 3, math.floor((n - 1) / 3)
			local pad = part(slots, "Slot" .. n, Vector3.new(7, 0.8, 7), origin * CFrame.new(-19 + col * 9.5, 0.9, 25 - row * 11), Color3.fromRGB(245, 245, 250))
			pad:SetAttribute("Index", n)
		end

		-- treadmill: the runner looks at the path
		local tread = Instance.new("Model")
		tread.Name = "Treadmill"
		tread.Parent = base
		local tf = origin * CFrame.new(15.5, 0, 8)
		tread.PrimaryPart = part(tread, "Belt", Vector3.new(7, 1, 16), tf * CFrame.new(0, 1, 0), Color3.fromRGB(50, 50, 60))
		for _, s in { -1, 1 } do
			part(tread, "Rail", Vector3.new(0.8, 1.6, 17), tf * CFrame.new(s * 3.9, 1.3, 0), Color3.fromRGB(255, 190, 60))
			part(tread, "Bar", Vector3.new(0.5, 5, 0.5), tf * CFrame.new(s * 3.9, 4, -8), Color3.fromRGB(255, 190, 60))
		end
		for k = 1, 4 do
			local stripe = part(tread, "Stripe", Vector3.new(6.8, 0.1, 0.6), tf * CFrame.new(0, 1.51, -10 + k * 4), Color3.fromRGB(150, 150, 165), nil, false)
			stripe:SetAttribute("K", k)
		end
		local screen = part(tread, "Screen", Vector3.new(8.3, 3, 0.5), tf * CFrame.new(0, 7.5, -8), Color3.fromRGB(35, 35, 50))
		board(screen, Enum.NormalId.Back, "🏃 הליכון", Color3.fromRGB(120, 255, 160))
		board(screen, Enum.NormalId.Front, "🏃 הליכון", Color3.fromRGB(120, 255, 160))
		local upgrade = part(tread, "Upgrade", Vector3.new(6, 0.6, 5), origin * CFrame.new(15.5, 0.8, 23), Color3.fromRGB(90, 220, 120), Enum.Material.Neon)
		upgrade.Transparency = 0.2
	end

	for _, side in { -1, 1 } do
		for k = 0, 4 do
			tree(lobby, CFrame.new(side * 118, 0, -5 - k * 60), 1.1, Color3.fromRGB(80, 175, 80))
		end
		for k = 0, 3 do
			tree(lobby, CFrame.new(side * 34, 0, -5 - k * 60 - 60), 0.55, Color3.fromRGB(255, 160, 200))
		end
	end

	-- ===== stages =====
	local stages = folder("Stages", map)
	local L, W = Config.StageLength, Config.LaneHalfWidth
	for i, info in Config.Stages do
		local stage = folder("Stage" .. i, stages)
		local z0 = (i - 1) * L
		local mid = z0 + L / 2
		part(stage, "Ground", Vector3.new(W * 2 + 40, 4, L), CFrame.new(0, -2, mid), info.Ground, if i == 1 or i == 5 then Enum.Material.Grass elseif i == 2 then Enum.Material.Sand elseif i == 4 then Enum.Material.Snow elseif i == 6 then Enum.Material.Basalt else Enum.Material.SmoothPlastic)
		part(stage, "Lane", Vector3.new(14, 0.3, L), CFrame.new(0, 0, mid), info.Ground:Lerp(WHITE, 0.35))
		part(stage, "Line", Vector3.new(W * 2, 0.35, 2), CFrame.new(0, 0.02, z0 + L - 1), info.Body, Enum.Material.Neon)
		for _, side in { -1, 1 } do
			part(stage, "Curb", Vector3.new(2, 4, L), CFrame.new(side * (W + 1), 2, mid), info.Accent)
			part(stage, "Wall", Vector3.new(2, 80, L), CFrame.new(side * (W + 2), 40, mid), WHITE).Transparency = 1

			-- stage sign, readable while running out
			part(stage, "SignPost", Vector3.new(1.4, 10, 1.4), CFrame.new(side * 32, 5, z0 + 14), WHITE)
			local sign = part(stage, "StageSign", Vector3.new(17, 8, 1), CFrame.new(side * 32, 14, z0 + 14), info.Body:Lerp(Color3.new(0, 0, 0), 0.55))
			board(sign, Enum.NormalId.Front, "שלב " .. i .. "\n" .. info.Name .. "\n⚡ צריך מהירות " .. (info.MonsterSpeed + 1), WHITE)

			-- scenery outside the lane
			for k = 0, 3 do
				local at = CFrame.new(side * (W + 11 + rng:NextNumber(-2, 2)), 0, z0 + 18 + k * 34 + rng:NextNumber(-5, 5))
				if info.Shape == "Bird" or info.Shape == "Dino" then
					tree(stage, at, if i == 5 then 1.7 else 1.1, info.Ground:Lerp(Color3.new(0, 0, 0), 0.2))
				elseif info.Shape == "Crab" then
					part(stage, "Trunk", Vector3.new(1.6, 14, 1.6), at * CFrame.new(0, 7, 0), Color3.fromRGB(165, 115, 70), Enum.Material.Wood)
					for a = 0, 4 do
						part(stage, "Leaf", Vector3.new(1.8, 0.4, 7), at * CFrame.new(0, 14, 0) * CFrame.Angles(0, a * math.pi * 0.4, 0) * CFrame.new(0, -0.8, -3) * CFrame.Angles(-0.35, 0, 0), Color3.fromRGB(70, 180, 90), nil, false)
					end
				elseif info.Shape == "Bear" then
					part(stage, "Stick", Vector3.new(1, 10, 1), at * CFrame.new(0, 5, 0), WHITE)
					ball(stage, Vector3.new(8, 8, 3), at * CFrame.new(0, 13, 0), Color3.fromHSV(rng:NextNumber(), 0.5, 1))
				elseif info.Name == "שלג" then
					for y = 0, 2 do
						ball(stage, Vector3.new(7 - y * 1.7, 6 - y * 1.4, 7 - y * 1.7), at * CFrame.new(0, 2.5 + y * 4, 0), WHITE)
					end
				elseif info.Name == "לבה" then
					local h = rng:NextNumber(8, 18)
					part(stage, "Rock", Vector3.new(7, h, 7), at * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color3.fromRGB(60, 45, 50), Enum.Material.Basalt)
					part(stage, "Lava", Vector3.new(4, 1, 4), at * CFrame.new(0, h + 0.3, 0), Color3.fromRGB(255, 120, 30), Enum.Material.Neon)
				elseif info.Name == "חלל" then
					ball(stage, Vector3.new(8, 8, 8), at * CFrame.new(0, rng:NextNumber(8, 24), 0), Color3.fromHSV(rng:NextNumber(), 0.6, 1))
				else
					local h = rng:NextNumber(14, 26)
					part(stage, "Tower", Vector3.new(7, h, 7), at * CFrame.new(0, h / 2, 0), Color3.fromRGB(95, 45, 100), Enum.Material.Brick)
					ball(stage, Vector3.new(8, 9, 8), at * CFrame.new(0, h + 2, 0), Color3.fromRGB(255, 205, 60))
				end
			end
		end

		-- obstacles; the middle lane always stays clear
		for k = 0, 4 do
			local side = if k % 2 == 0 then -1 else 1
			local at = CFrame.new(side * rng:NextNumber(13, 28), 0, z0 + 28 + k * 13)
			part(stage, "Obstacle", Vector3.new(7, 5, 3), at * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), info.Accent:Lerp(info.Ground, 0.3))
		end

		-- egg nests
		local nests = folder("Nests", stage)
		for n = 1, 5 do
			local x = (n - 3) * 13
			local nest = part(nests, "Nest" .. n, Vector3.new(1, 6, 6), CFrame.new(x, 0.5, z0 + 104 + (n % 2) * 8) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 105, 60), Enum.Material.Wood)
			nest.Shape = Enum.PartType.Cylinder
		end

		-- the sleeping guardian
		local guard = Models.creature(i, "Normal", CFrame.new(0, 0, z0 + 127), 2.6, true)
		guard.Name = "Guardian"
		guard.Parent = stage
	end
	local endZ = #Config.Stages * L
	part(stages, "EndWall", Vector3.new(W * 2 + 40, 30, 4), CFrame.new(0, 15, endZ + 2), Color3.fromRGB(130, 65, 130), Enum.Material.Brick)
	part(stages, "Wall", Vector3.new(W * 2 + 40, 80, 2), CFrame.new(0, 40, endZ), WHITE).Transparency = 1
	local fin = part(stages, "EndSign", Vector3.new(50, 12, 1), CFrame.new(0, 20, endZ - 1), Color3.fromRGB(200, 45, 65))
	board(fin, Enum.NormalId.Front, "הגעת לסוף! 👑", Color3.fromRGB(255, 225, 90))

	-- one spawn so nobody ever appears in the void before being sent to a base
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Size = Vector3.new(16, 0.6, 16)
	spawn.CFrame = CFrame.new(0, 0.2, -235)
	spawn.Color = Color3.fromRGB(255, 215, 90)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = lobby

	map.Parent = workspace

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.25
	atmosphere.Color = Color3.fromRGB(200, 225, 255)
	atmosphere.Decay = Color3.fromRGB(150, 180, 230)
	atmosphere.Haze = 1
	atmosphere.Parent = lighting
	local sky = Instance.new("Sky")
	sky.Parent = lighting
end
