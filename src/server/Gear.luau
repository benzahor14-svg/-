--!strict
-- יצירת הציוד: דגל, אבוקה, מיקרופון, צעיף ומדים
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any

local Art = require(ReplicatedStorage:WaitForChild("Art")) :: any

local Gear = {}

local function piece(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart, c0: CFrame): Weld
	local w = Instance.new("Weld")
	w.Part0 = a
	w.Part1 = b
	w.C0 = c0
	w:SetAttribute("Base", c0)
	w.Parent = b
	return w
end

local function tool(id: string, tip: string): (Tool, Part)
	local t = Instance.new("Tool")
	t.Name = tip
	t.ToolTip = tip
	t.CanBeDropped = false
	t:SetAttribute("Item", id)
	local handle = piece(t, "Handle", Vector3.new(0.35, 1.2, 0.35), Color3.fromRGB(40, 40, 44))
	return t, handle
end

local function flag(club: any, id: string, tip: string, pole: number, width: number, height: number, cols: number, rows: number): Tool
	local t, handle = tool(id, tip)
	local stick = piece(t, "Pole", Vector3.new(0.25, pole, 0.25), Color3.fromRGB(225, 225, 225))
	weld(handle, stick, CFrame.new(0, pole / 2 - 1, 0))
	local w, h = width / cols, height / rows
	for c = 1, cols do
		for r = 1, rows do
			local even = if rows == 1 then c % 2 == 1 else r % 2 == 1
			local cloth = piece(t, "Cloth", Vector3.new(w + 0.04, h, 0.08), if even then club.Primary else club.Secondary, Enum.Material.Fabric)
			local joint = weld(stick, cloth, CFrame.new((c - 0.5) * w + 0.1, pole / 2 - (r - 0.5) * h - 0.1, 0))
			joint.Name = "ClothWeld"
			joint:SetAttribute("Along", c / cols)
		end
	end
	t:AddTag("WavingFlag")
	t.Activated:Connect(function()
		t:SetAttribute("Swing", not t:GetAttribute("Swing"))
	end)
	return t
end

function Gear.igniteFlare(t: Tool)
	if t:GetAttribute("Lit") then
		return
	end
	t:SetAttribute("Lit", true)
	local head = t:FindFirstChild("Head") :: Part?
	if not head then
		return
	end
	local function set(on: boolean)
		for _, d in head:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				(d :: any).Enabled = on
			end
		end
		head.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	set(true)
	task.delay(Config.FlareSeconds, function()
		if t.Parent then
			set(false)
			t:SetAttribute("Lit", false)
		end
	end)
end

local function flare(club: any): Tool
	local t, handle = tool("Flare", "אבוקה")
	handle.Size = Vector3.new(0.4, 1.5, 0.4)
	handle.Color = Color3.fromRGB(190, 40, 35)
	-- צבע שחור לא נראה כעשן, לכן תמיד הצבע הראשי
	local color = club.Primary
	local head = piece(t, "Head", Vector3.new(0.45, 0.35, 0.45), color)
	weld(handle, head, CFrame.new(0, 0.9, 0))

	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.2, 0)
	top.Parent = head

	local fire = Instance.new("ParticleEmitter")
	fire.Name = "Fire"
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 240, 200), color)
	fire.LightEmission = 0.9
	fire.Size = NumberSequence.new(1.4, 0.2)
	fire.Lifetime = NumberRange.new(0.25, 0.5)
	fire.Speed = NumberRange.new(5, 8)
	fire.SpreadAngle = Vector2.new(12, 12)
	fire.Rate = 40
	fire.Enabled = false
	fire.Parent = top

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(color)
	smoke.LightEmission = 0.25
	smoke.Size = NumberSequence.new(1.5, 11)
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.6, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(3, 5)
	smoke.Speed = NumberRange.new(4, 7)
	smoke.SpreadAngle = Vector2.new(18, 18)
	smoke.Acceleration = Vector3.new(1.5, 1, 0)
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.Rate = 12
	smoke.Enabled = false
	smoke.Parent = top

	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 4
	light.Range = 26
	light.Enabled = false
	light.Parent = head

	t.Activated:Connect(function()
		Gear.igniteFlare(t)
	end)
	return t
end

local function mic(club: any): Tool
	local t, handle = tool("Mic", "מיקרופון")
	handle.Color = Color3.fromRGB(28, 28, 32)
	local band = piece(t, "Band", Vector3.new(0.42, 0.18, 0.42), club.Primary)
	weld(handle, band, CFrame.new(0, 0.35, 0))
	local head = piece(t, "Head", Vector3.new(0.65, 0.65, 0.65), Color3.fromRGB(150, 152, 158), Enum.Material.Metal)
	head.Shape = Enum.PartType.Ball
	weld(handle, head, CFrame.new(0, 0.8, 0))
	return t
end

-- שלט גדול שמחזיקים מעל הראש, עם כיתוב אקראי של הקבוצה
local function sign(clubId: string): Tool
	local club = Config.Clubs[clubId]
	local phrases = club.Signs
	local t, handle = tool("Sign", "שלט")
	local stick = piece(t, "Pole", Vector3.new(0.2, 5, 0.2), Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
	weld(handle, stick, CFrame.new(0, 1.8, 0))
	local rim = piece(t, "Rim", Vector3.new(7.3, 3.3, 0.14), club.Secondary)
	weld(handle, rim, CFrame.new(0, 5.4, 0))
	local board = piece(t, "Board", Vector3.new(7, 3, 0.2), club.Primary)
	weld(handle, board, CFrame.new(0, 5.4, 0))
	local phrase = phrases[math.random(#phrases)]
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = Vector2.new(560, 240)
		g.Parent = board
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(0.9, 0.8)
		l.Position = UDim2.fromScale(0.05, 0.1)
		l.Text = phrase
		l.TextColor3 = club.OnPrimary
		l.TextScaled = true
		l.Font = Enum.Font.GothamBlack
		l.Parent = g
	end
	return t
end

-- דגל ענק קבוע על המעקה
function Gear.standingFlag(clubId: string, cf: CFrame, parent: Instance)
	local source = Gear.makeTool("BigFlag", clubId)
	local m = Instance.new("Model")
	m.Name = "StandingFlag"
	for _, child in source:GetChildren() do
		child.Parent = m
	end
	source:Destroy()
	local handle = m:FindFirstChild("Handle") :: BasePart
	handle.Anchored = true
	handle.CFrame = cf
	m:SetAttribute("Swing", true)
	m.Parent = parent
	m:AddTag("WavingFlag")
end

function Gear.makeTool(item: string, clubId: string): Tool
	local club = Config.Clubs[clubId]
	if item == "Flag" then
		return flag(club, "Flag", "דגל", 8, 5, 3.2, 5, if club.Pattern == "H" then 3 else 1)
	elseif item == "BigFlag" then
		return flag(club, "BigFlag", "דגל ענק", 16, 13, 8, 7, if club.Pattern == "H" then 3 else 1)
	elseif item == "Flare" then
		return flare(club)
	elseif item == "Sign" then
		return sign(clubId)
	end
	return mic(club)
end

-------------------------------------------------------------------- לבוש
local function fresh(character: Model, name: string): Model
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = character
	return m
end

local function text(part: Part, face: Enum.NormalId, value: string, color: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.CanvasSize = Vector2.new(200, 200)
	g.Parent = part
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(0.86, 0.6)
	l.Position = UDim2.fromScale(0.07, 0.24)
	l.Text = value
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.Parent = g
end

function Gear.scarf(character: Model, clubId: string)
	local club = Config.Clubs[clubId]
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local m = fresh(character, "TeamScarf")
	local s = torso.Size
	local top = s.Y / 2
	local front = -s.Z * 0.62
	local neck = piece(m, "Neck", Vector3.new(s.X * 0.72, 0.36, s.Z * 1.3), club.Primary, Enum.Material.Fabric)
	weld(torso, neck, CFrame.new(0, top + 0.05, 0))
	for i = 0, 4 do
		local bar = piece(m, "Tail", Vector3.new(0.42, 0.3, 0.12), if i % 2 == 0 then club.Secondary else club.Primary, Enum.Material.Fabric)
		weld(torso, bar, CFrame.new(-s.X * 0.22, top - 0.2 - i * 0.3, front))
	end
end

local LAYERED: { [Enum.AccessoryType]: boolean } = {
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Jacket] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.DressSkirt] = true,
}

function Gear.clothes(character: Model, clubId: string)
	local club = Config.Clubs[clubId]
	for _, d in character:GetChildren() do
		if d:IsA("Clothing") or d:IsA("ShirtGraphic") then
			d:Destroy()
		elseif d:IsA("Accessory") and LAYERED[d.AccessoryType] then
			d:Destroy()
		end
	end
	local kit = fresh(character, "TeamKit")
	if club.ShirtId ~= 0 then
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = "rbxassetid://" .. club.ShirtId
		shirt.Parent = character
	end
	if club.PantsId ~= 0 then
		local pants = Instance.new("Pants")
		pants.PantsTemplate = "rbxassetid://" .. club.PantsId
		pants.Parent = character
	end

	-- cover: החלק היחסי של הגפה שהבד מכסה, מלמעלה
	local function cover(limb: string, color: Color3, amount: number, grow: number): Part?
		local base = character:FindFirstChild(limb) :: BasePart?
		if not base then
			return nil
		end
		local s = base.Size
		local p = piece(kit, limb .. "Kit", Vector3.new(s.X * grow, s.Y * amount, s.Z * grow), color, Enum.Material.Fabric)
		weld(base, p, CFrame.new(0, s.Y * (1 - amount) / 2 + 0.01, 0))
		return p
	end
	if club.ShirtId == 0 then
		local body = cover("UpperTorso", club.Primary, 1, 1.08) or cover("Torso", club.Primary, 1, 1.05)
		if body then
			local logoId = Config.Logos[clubId]
			if logoId ~= 0 then
				local g = Instance.new("SurfaceGui")
				g.Face = Enum.NormalId.Front
				g.CanvasSize = Vector2.new(200, 200)
				g.Parent = body
				Art.emblem(g, club, logoId, 50, 30, 100, Config.LogoCrop[clubId])
			else
				text(body, Enum.NormalId.Front, club.Short, club.OnPrimary)
			end
			text(body, Enum.NormalId.Back, "12", club.OnPrimary)
		end
		for _, side in { "Left", "Right" } do
			local _ = cover(side .. "UpperArm", club.Primary, 0.75, 1.12) or cover(side .. " Arm", club.Primary, 0.45, 1.06)
			local cuff = character:FindFirstChild(side .. "UpperArm") :: BasePart?
			if cuff then
				local band = piece(kit, "Cuff", Vector3.new(cuff.Size.X * 1.14, 0.12, cuff.Size.Z * 1.14), club.Secondary, Enum.Material.Fabric)
				weld(cuff, band, CFrame.new(0, -cuff.Size.Y * 0.25, 0))
			end
		end
	end
	if club.PantsId == 0 then
		cover("LowerTorso", club.Shorts, 1, 1.09)
		for _, side in { "Left", "Right" } do
			local _ = cover(side .. "UpperLeg", club.Shorts, 0.8, 1.1) or cover(side .. " Leg", club.Shorts, 0.45, 1.06)
		end
	end
end

return Gear
