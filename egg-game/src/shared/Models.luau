-- Builds eggs, pets and monsters out of plain parts (no uploaded assets needed).
-- Every model faces -Z, stands on y = 0 of the CFrame it is given, and has PrimaryPart "Root".
local Config = require(script.Parent.Config)

local Models = {}

local BLACK = Color3.fromRGB(25, 25, 30)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 200, 40)
local RAINBOW = {
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 220, 110),
	Color3.fromRGB(70, 160, 255), Color3.fromRGB(190, 100, 255),
}

local function newModel(name: string, at: CFrame)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CFrame = at
	root.Parent = model
	model.PrimaryPart = root

	-- shape: "Sphere" | "Block" | "Cylinder" | "Wedge"
	local function add(shape: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
		local p: BasePart
		if shape == "Wedge" then
			p = Instance.new("WedgePart")
		else
			local part = Instance.new("Part")
			if shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
			end
			p = part
		end
		p.Name = shape
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = at * offset
		if shape == "Sphere" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = model
		return p
	end
	return model, add
end

local function pos(x: number, y: number, z: number)
	return CFrame.new(x, y, z)
end
local function rot(x: number, y: number, z: number)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

function Models.egg(stage: number, variant: string, at: CFrame, scale: number?): Model
	local s = scale or 1
	local info = Config.Stages[stage]
	local a, b = info.EggA, info.EggB
	local mat = Enum.Material.SmoothPlastic
	if variant == "Gold" then
		a, b, mat = GOLD, info.EggA, Enum.Material.Metal
	end
	local model, add = newModel("Egg", at)
	add("Sphere", Vector3.new(3, 4, 3) * s, pos(0, 2 * s, 0), a, mat)
	-- bands are flat ellipsoids that poke slightly through the shell
	for i, y in { 1.1, 2, 2.9 } do
		local r = 1.5 * math.sqrt(1 - ((y - 2) / 2) ^ 2)
		local color = if variant == "Rainbow" then RAINBOW[i * 2 - 1] else b
		add("Sphere", Vector3.new(r * 2 + 0.16, 0.55, r * 2 + 0.16) * s, pos(0, y * s, 0), color, mat)
	end
	if variant == "Rainbow" then
		add("Sphere", Vector3.new(1.4, 0.7, 1.4) * s, pos(0, 3.72 * s, 0), RAINBOW[2], Enum.Material.Neon)
	end
	return model
end

local function face(add, y: number, z: number, s: number, gap: number, angry: boolean)
	for _, side in { -1, 1 } do
		add("Sphere", Vector3.new(1, 1.2, 0.5) * s, pos(side * gap * s, y, z), WHITE)
		add("Sphere", Vector3.new(0.5, 0.65, 0.3) * s, pos(side * gap * s * 0.92, y - 0.05 * s, z - 0.2 * s), BLACK)
		if angry then
			add("Block", Vector3.new(1.2, 0.28, 0.35) * s, pos(side * gap * s, y + 0.75 * s, z - 0.05 * s) * rot(0, 0, side * 22), BLACK)
		end
	end
end

-- The small friendly animal that hatches. Same silhouette as the stage's monster, cuter.
-- The big version (angry = true) is the chaser itself.
function Models.creature(stage: number, variant: string, at: CFrame, s: number, angry: boolean): Model
	local info = Config.Stages[stage]
	local body, accent = info.Body, info.Accent
	local mat = Enum.Material.SmoothPlastic
	if variant == "Gold" then
		body, mat = GOLD, Enum.Material.Metal
	elseif variant == "Rainbow" then
		body, accent = RAINBOW[5], RAINBOW[2]
	end
	local model, add = newModel("Creature", at)
	local glow = if info.Name == "לבה" or info.Name == "חלל" then Enum.Material.Neon else mat
	local function v(x, y, z)
		return Vector3.new(x, y, z) * s
	end
	local function p(x, y, z)
		return pos(x * s, y * s, z * s)
	end
	local shape = info.Shape

	if shape == "Crab" then
		add("Sphere", v(4.6, 2.6, 3.4), p(0, 2, 0), body, mat)
		for _, side in { -1, 1 } do
			for i = -1, 1 do
				add("Block", v(1.8, 0.4, 0.4), p(side * 2.5, 1, i * 0.9) * rot(0, 0, side * -35), body, mat).Name = "Leg"
			end
			add("Block", v(0.5, 0.5, 1.8), p(side * 2.3, 2.2, -1.6) * rot(0, side * 25, 0), body, mat)
			add("Sphere", v(1.6, 1.3, 1.9), p(side * 2.5, 2.4, -2.8), accent, mat)
			add("Block", v(0.3, 1, 0.3), p(side * 0.8, 3.3, -1), body, mat)
		end
		face(add, 4 * s, -1.1 * s, s, 0.8, angry)
		if angry then
			add("Block", v(1.6, 0.3, 0.3), p(0, 2.2, -1.65), BLACK)
		end
		return model
	end

	local tall = shape == "Dino" or shape == "Alien" or shape == "Dragon"
	local headY = if tall then 5 else 4.6
	-- legs
	for _, side in { -1, 1 } do
		add("Block", v(0.9, 1.3, 1), p(side * 0.8, 0.65, 0), if shape == "Bird" then Color3.fromRGB(255, 170, 40) else body, mat).Name = "Leg"
	end
	add("Sphere", v(3.4, 3.6, 3), p(0, 2.6, 0), body, mat)
	add("Sphere", v(2.2, 2.4, 0.8), p(0, 2.5, -1.25), if shape == "Bird" then body else accent, glow)
	add("Sphere", v(3, 2.8, 2.8), p(0, headY, -0.2), body, mat)
	face(add, (headY + 0.25) * s, -1.5 * s, s, 0.65, angry)

	if shape == "Bird" then
		add("Wedge", v(0.8, 0.6, 1), p(0, headY - 0.35, -2) , Color3.fromRGB(255, 170, 40))
		for i = -1, 1 do
			add("Sphere", v(0.5, 1, 0.9), p(0, headY + 1.5 - math.abs(i) * 0.15, i * 0.65 - 0.2), accent)
		end
		add("Sphere", v(0.5, 0.9, 0.4), p(0, headY - 1, -1.6), accent)
		for _, side in { -1, 1 } do
			add("Sphere", v(0.6, 1.9, 2.2), p(side * 1.75, 2.8, 0.1) * rot(0, 0, side * 15), body, mat)
		end
		add("Sphere", v(1.2, 2, 1), p(0, 3.4, 1.6) * rot(35, 0, 0), body, mat)
	else
		for _, side in { -1, 1 } do
			add("Sphere", v(0.9, 2.2, 0.9), p(side * 1.8, 3, -0.5) * rot(-35, 0, side * 20), body, mat).Name = "Arm"
		end
		-- mouth
		add("Block", v(1.3, if angry then 0.5 else 0.2, 0.3), p(0, headY - 0.75, -1.45), BLACK)
		if angry then
			for _, side in { -1, 1 } do
				add("Block", v(0.25, 0.3, 0.2), p(side * 0.35, headY - 0.65, -1.58), WHITE)
			end
		end
	end
	if shape == "Bear" then
		for _, side in { -1, 1 } do
			add("Sphere", v(1.1, 1.1, 0.7), p(side * 1.1, headY + 1.2, -0.1), body, mat)
			add("Sphere", v(0.6, 0.6, 0.4), p(side * 1.1, headY + 1.2, -0.4), accent, mat)
		end
	elseif shape == "Horned" then
		for _, side in { -1, 1 } do
			add("Block", v(0.45, 1.3, 0.45), p(side * 1.2, headY + 1.4, -0.2) * rot(0, 0, side * -25), accent, glow)
		end
	elseif shape == "Alien" then
		for _, side in { -1, 1 } do
			add("Block", v(0.18, 1.3, 0.18), p(side * 0.7, headY + 1.7, -0.2) * rot(0, 0, side * -15), accent)
			add("Sphere", v(0.6, 0.6, 0.6), p(side * 0.88, headY + 2.4, -0.2), Color3.fromRGB(255, 240, 90), Enum.Material.Neon)
		end
	elseif shape == "Dino" or shape == "Dragon" then
		add("Sphere", v(1.2, 1.2, 3.4), p(0, 1.6, 2) * rot(20, 0, 0), body, mat)
		for i = 0, 3 do
			add("Block", v(0.35, 0.9, 0.9), p(0, headY + 1.15 - i * 1.25, 0.5 + i * 0.42) * rot(45, 0, 0), accent, mat)
		end
	end
	if shape == "Dragon" then
		for _, side in { -1, 1 } do
			add("Block", v(3, 0.25, 1.8), p(side * 2.7, 4.1, 0.8) * rot(0, side * -20, side * 30), accent, mat).Name = "Wing"
			add("Block", v(0.35, 1.2, 0.35), p(side * 0.9, headY + 1.6, 0) * rot(25, 0, side * -15), accent, mat)
		end
	end
	return model
end

-- Turns an anchored model into something that can be carried by a character.
function Models.unanchor(model: Model)
	local root = model.PrimaryPart :: BasePart
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = d
			weld.Parent = d
			d.Anchored = false
		end
	end
	root.Massless = true
	root.Anchored = false
end

return Models
