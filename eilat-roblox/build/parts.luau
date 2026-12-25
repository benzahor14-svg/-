-- עזרי בנייה + דגמי הרכבים והכלים
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum, UDim2 =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum, roblox.UDim2
local PhysicalProperties = roblox.PhysicalProperties

local B = {}
local M = Enum.Material

function B.rgb(hex)
	return Color3.fromRGB(hex // 65536, hex // 256 % 256, hex % 256)
end
local rgb = B.rgb

function B.part(parent, name, size, cf, color, material, extra)
	extra = extra or {}
	local p = Instance.new(extra.wedge and "WedgePart" or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = type(color) == "number" and rgb(color) or color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra.shape then
		p.Shape = Enum.PartType[extra.shape]
	end
	p.Transparency = extra.t or 0
	p.CanCollide = extra.collide ~= false
	if extra.shadow == false then
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

function B.folder(parent, name, class)
	local f = Instance.new(class or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- שלט על פאה של חלק. ברירת מחדל: הפאה שפונה לים (+Z)
function B.sign(p, text, color, face, bg)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId[face or "Back"]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = bg and 0 or 1
	l.BackgroundColor3 = rgb(bg or 0)
	l.BorderSizePixel = 0
	l.Text = text
	l.TextColor3 = rgb(color or 0xffffff)
	l.FontFace = roblox.Font.fromEnum(Enum.Font.GothamBold)
	l.TextScaled = true
	l.Parent = gui
	return l
end

function B.priceTag(parent, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "PriceTag"
	gui.Size = UDim2.fromOffset(170, 52)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 45
	gui.Parent = parent
	local l = Instance.new("TextLabel")
	l.Name = "PriceLabel"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = ""
	l.TextColor3 = rgb(0xffffff)
	l.TextStrokeTransparency = 0.3
	l.FontFace = roblox.Font.fromEnum(Enum.Font.GothamBold)
	l.TextSize = 18
	l.Parent = gui
end

function B.prompt(parent, kind, id, action, hold)
	local p = Instance.new("ProximityPrompt")
	p.ObjectText = ""
	p.ActionText = action or "קנייה"
	p.HoldDuration = hold or 0.4
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p:SetAttribute("Kind", kind)
	if id then
		p:SetAttribute("Item", id)
	end
	p.Parent = parent
	return p
end

------------------------------------------------------------------ רכבים
-- כל דגם בנוי סביב הראשית: הקרקע ב-y=0 והחזית לכיוון -Z
local C, V = CFrame.new, Vector3.new
local function R(x, y, z)
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end
B.R = R

local function wheel(add, z, d, w, rim)
	add("Tire", V(w, d, d), C(0, d / 2, z), 0x17181b, M.Rubber, "Cylinder")
	add("Rim", V(w + 0.06, d * 0.62, d * 0.62), C(0, d / 2, z), rim, M.Metal, "Cylinder")
	add("Hub", V(w + 0.3, d * 0.2, d * 0.2), C(0, d / 2, z), 0x33363c, M.Metal, "Cylinder")
end

local function kick(add, o)
	local w = o.wheel
	wheel(add, -2.5, w, o.tire, o.rim)
	wheel(add, 2.4, w, o.tire, o.rim)
	add("Deck", V(o.width, 0.35, 3.5), C(0, 1, 0.1), o.body, M.Metal)
	add("Grip", V(o.width - 0.15, 0.06, 3.3), C(0, 1.2, 0.1), 0x202226, M.Fabric)
	add("Stripe", V(o.width + 0.05, 0.1, 3.3), C(0, 1, 0.1), o.accent, M.Neon)
	add("RearGuard", V(o.tire + 0.25, 0.12, 1.4), C(0, w + 0.12, 2.3) * R(8), o.body)
	add("FrontGuard", V(o.tire + 0.2, 0.12, 1.1), C(0, w + 0.12, -2.55), o.accent)
	add("Neck", V(0.4, 0.4, 1.1), C(0, 1.3, -1.9) * R(35), o.body, M.Metal)
	add("Stem", V(0.32, 3.6, 0.32), C(0, 2.95, -2.05) * R(10), o.stem, M.Metal)
	add("Bar", V(2.3, 0.18, 0.18), C(0, 4.75, -1.74), 0x202226, M.Metal)
	add("GripL", V(0.5, 0.26, 0.26), C(-1.05, 4.75, -1.74), o.accent, M.Rubber)
	add("GripR", V(0.5, 0.26, 0.26), C(1.05, 4.75, -1.74), o.accent, M.Rubber)
	add("Screen", V(0.6, 0.1, 0.4), C(0, 4.92, -1.76) * R(25), 0x6ff0ff, M.Neon)
	add("Lamp", V(0.45, 0.45, 0.2), C(0, 3.5, -2.4), 0xfff6d6, M.Neon)
	add("TailLamp", V(0.5, 0.15, 0.1), C(0, 1.05, 1.92), 0xff2b2b, M.Neon)
	if o.springs then
		for _, x in { -0.45, 0.45 } do
			add("SpringF", V(0.9, 0.24, 0.24), C(x, 1.5, -2.35) * R(0, 0, 90), o.accent, M.Metal, "Cylinder")
			add("ArmF", V(0.14, 0.2, 1.1), C(x, 1, -2.1) * R(-15), o.stem, M.Metal)
			add("ArmR", V(0.14, 0.2, 1.2), C(x, 1, 2) * R(8), o.stem, M.Metal)
		end
	end
end

local function dirt(add)
	wheel(add, -2.6, 2.4, 0.4, 0xd8a531)
	wheel(add, 2.5, 2.4, 0.45, 0xd8a531)
	add("Battery", V(0.75, 1.5, 1.5), C(0, 2.1, -0.2) * R(-12), 0x22252b, M.Metal)
	add("FrameTop", V(0.5, 0.25, 2.6), C(0, 2.95, -0.4) * R(-10), 0x1c8f6d, M.Metal)
	add("FrameL", V(0.12, 0.25, 2.4), C(-0.42, 2.1, -0.1) * R(-35), 0x1c8f6d, M.Metal)
	add("FrameR", V(0.12, 0.25, 2.4), C(0.42, 2.1, -0.1) * R(-35), 0x1c8f6d, M.Metal)
	add("Motor", V(0.8, 0.9, 0.9), C(0, 1.35, 0.7), 0x8b9096, M.Metal, "Cylinder")
	add("Swing", V(0.65, 0.22, 2.1), C(0, 1.3, 1.6), 0xb9bec4, M.Metal)
	add("Saddle", V(0.75, 0.35, 2.5), C(0, 3, 1.3) * R(5), 0x17181b, M.Fabric)
	add("Tail", V(0.6, 0.12, 1.5), C(0, 3.1, 2.7) * R(14), 0xe9ecef)
	add("ForkL", V(0.16, 2.8, 0.16), C(-0.34, 2.45, -2.2) * R(18), 0xd8a531, M.Metal)
	add("ForkR", V(0.16, 2.8, 0.16), C(0.34, 2.45, -2.2) * R(18), 0xd8a531, M.Metal)
	add("Fender", V(0.5, 0.1, 1.8), C(0, 2.65, -2.7) * R(-8), 0xe9ecef)
	add("Plate", V(0.8, 0.8, 0.12), C(0, 3.5, -2.1) * R(18), 0xe9ecef)
	add("Lamp", V(0.4, 0.35, 0.1), C(0, 3.5, -2.2) * R(18), 0xfff6d6, M.Neon)
	add("Bar", V(2.4, 0.16, 0.16), C(0, 4.05, -1.7), 0x202226, M.Metal)
	add("TailLamp", V(0.4, 0.12, 0.08), C(0, 3.2, 3.45), 0xff2b2b, M.Neon)
end

local function maxi(add, o)
	wheel(add, -3, 2, 0.6, 0x8b9096)
	wheel(add, 2.7, 2, 0.75, 0x8b9096)
	add("Floor", V(1.5, 0.5, 2.2), C(0, 1.15, -0.4), 0x26282d)
	add("Tunnel", V(0.6, 0.6, 1.8), C(0, 1.65, -0.5), o.body)
	add("Rear", V(1.5, 1.2, 3), C(0, 1.95, 1.9) * R(6), o.body, M.SmoothPlastic)
	add("RearAccent", V(1.56, 0.2, 2.8), C(0, 1.9, 1.9) * R(6), o.accent)
	add("Saddle", V(1.3, 0.4, 1.7), C(0, 2.75, 0.9), 0x17181b, M.Fabric)
	add("SaddleBack", V(1.25, 0.4, 1.5), C(0, 3, 2.4) * R(4), 0x17181b, M.Fabric)
	add("Shield", V(1.55, 2, 0.6), C(0, 2.3, -1.8) * R(18), o.body)
	add("Nose", V(1.3, 1.1, 1.2), C(0, 2.75, -2.4) * R(20), o.body)
	add("NoseAccent", V(1.34, 0.18, 1.2), C(0, 2.45, -2.5) * R(20), o.accent)
	add("LampL", V(0.45, 0.2, 0.12), C(-0.4, 2.75, -3.02) * R(20, 12), 0xfff6d6, M.Neon)
	add("LampR", V(0.45, 0.2, 0.12), C(0.4, 2.75, -3.02) * R(20, -12), 0xfff6d6, M.Neon)
	add("Fender", V(0.8, 0.15, 1.9), C(0, 2.1, -3), o.body)
	add("Forks", V(0.85, 1.3, 0.25), C(0, 1.5, -2.75) * R(18), 0x33363c, M.Metal)
	add("Windshield", V(1.3, 1.4, 0.08), C(0, 4, -2) * R(28), 0x9fd8e8, M.Glass, nil, 0.45)
	add("Bar", V(2.3, 0.18, 0.18), C(0, 3.65, -1.35), 0x202226, M.Metal)
	add("MirrorL", V(0.45, 0.3, 0.08), C(-1.1, 4.2, -1.6), 0x202226)
	add("MirrorR", V(0.45, 0.3, 0.08), C(1.1, 4.2, -1.6), 0x202226)
	add("Exhaust", V(1.7, 0.4, 0.4), C(0.85, 1.25, 2.6) * R(0, 90, 0), 0x6c7178, M.Metal, "Cylinder")
	add("TailLamp", V(1.1, 0.16, 0.1), C(0, 2.3, 3.45), 0xff2b2b, M.Neon)
	if o.police then
		add("Box", V(1.4, 1, 1), C(0, 3.6, 3.3), 0xf2f4f7)
		add("SirenBlue", V(0.6, 0.35, 0.4), C(-0.35, 4.28, 3.3), 0x2a6bff, M.Neon)
		add("SirenRed", V(0.6, 0.35, 0.4), C(0.35, 4.28, 3.3), 0xff2b2b, M.Neon)
	end
end

B.vehicles = {
	inoko = { seat = 2.7, draw = function(add)
		kick(add, { wheel = 1.3, tire = 0.4, width = 1.1, body = 0xe8eaed, accent = 0xff7a1a, stem = 0x33363c, rim = 0xff7a1a })
	end },
	nami = { seat = 2.7, draw = function(add)
		kick(add, { wheel = 1.7, tire = 0.6, width = 1.4, body = 0x1d1f24, accent = 0x22b8ff, stem = 0x3d4149, rim = 0x50555e, springs = true })
	end },
	soron = { seat = 3.1, draw = dirt },
	tmaxa = { seat = 2.9, passenger = C(0, 3.15, 2.4), draw = function(add)
		maxi(add, { body = 0x2b2f38, accent = 0xe0a63a })
	end },
	police = { seat = 2.9, passenger = C(0, 3.15, 2.2), draw = function(add)
		maxi(add, { body = 0xf2f4f7, accent = 0x1f4fd8, police = true })
	end },
}

-- תצוגה בחנות: רק צורה, מעוגן במקום
function B.displayVehicle(parent, id, cf)
	local model = B.folder(parent, "Display_" .. id, "Model")
	B.vehicles[id].draw(function(name, size, offset, color, material, shape, t)
		B.part(model, name, size, cf * offset, color, material, { shape = shape, t = t, collide = false })
	end)
	return model
end

-- רכב שאפשר לנסוע בו
function B.driveVehicle(parent, id)
	local spec = B.vehicles[id]
	local model = B.folder(parent, id, "Model")
	local slick = PhysicalProperties.new(1, 0, 0, 100, 100)
	local chassis = B.part(model, "Chassis", V(1.3, 1.6, 4.2), C(0, 2.2, 0), 0xffffff, nil, { t = 1, shadow = false })
	chassis.CustomPhysicalProperties = slick
	chassis.RootPriority = 100
	chassis.PivotOffset = C(0, -2.2, 0)
	model.PrimaryPart = chassis

	local function attach(p)
		local weld = Instance.new("Weld")
		weld.C0 = chassis.CFrame:Inverse() * p.CFrame
		weld.Part0 = chassis
		weld.Part1 = p
		weld.Parent = p
	end
	for i, z in { -2.4, 2.3 } do -- שני כדורים חלקים במקום גלגלים, כדי לעלות על מדרכות
		local ball = B.part(model, "Skid" .. i, V(2, 2, 2), C(0, 1, z), 0xffffff, nil, { t = 1, shape = "Ball", shadow = false })
		ball.CustomPhysicalProperties = slick
		attach(ball)
	end
	spec.draw(function(name, size, offset, color, material, shape, t)
		local p = B.part(model, name, size, offset, color, material, { shape = shape, t = t, collide = false })
		p.Massless = true
		attach(p)
	end)
	local function seat(class, name, cf)
		local s = Instance.new(class)
		s.Name = name
		s.Size = V(1, 0.2, 1)
		s.CFrame = cf
		s.Transparency = 1
		s.CanCollide = false
		s.CanTouch = false -- עולים רק עם הכפתור, לא בנגיעה
		s.Massless = true
		s.Anchored = true
		if class == "VehicleSeat" then
			s.HeadsUpDisplay = false
		end
		s.Parent = model
		attach(s)
	end
	seat("VehicleSeat", "DriverSeat", C(0, spec.seat - 0.1, spec.passenger and 0.7 or 0.6))
	if spec.passenger then
		seat("Seat", "PassengerSeat", spec.passenger)
	end

	local center = Instance.new("Attachment")
	center.Name = "Center"
	center.Parent = chassis
	local align = Instance.new("AlignOrientation")
	align.Name = "Align"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = center
	align.MaxTorque = 1e7
	align.Responsiveness = 35
	align.Parent = chassis
	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = center
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis = V(1, 0, 0)
	drive.SecondaryTangentAxis = V(0, 0, 1)
	drive.PlaneVelocity = roblox.Vector2.new(0, 0)
	drive.MaxForce = 12000
	drive.Parent = chassis

	B.prompt(chassis, "ride", nil, "לעלות", 0)
	return model
end

------------------------------------------------------------------ כלים
function B.tool(parent, name, kind, draw)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Kind", kind)
	local handle
	draw(function(partName, size, offset, color, material, shape)
		local p = B.part(tool, partName, size, offset, color, material, { shape = shape, collide = false })
		p.Anchored = false
		p.Massless = true
		if not handle then
			handle = p
			p.Name = "Handle"
		else
			local weld = Instance.new("Weld")
			weld.C0 = handle.CFrame:Inverse() * p.CFrame
			weld.Part0 = handle
			weld.Part1 = p
			weld.Parent = p
		end
		return p
	end)
	tool.Parent = parent
	return tool
end

-- הידית קודם; הקנה לכיוון -Z
B.weapons = {
	bat = function(add)
		add("Handle", V(1.2, 0.22, 0.22), C(0, 0, 0) * R(0, 90, 0), 0x2a2320, M.Fabric, "Cylinder")
		add("Barrel", V(2.4, 0.4, 0.4), C(0, 0, -1.7) * R(0, 90, 0), 0xb9834b, M.Wood, "Cylinder")
		add("Cap", V(0.12, 0.34, 0.34), C(0, 0, 0.62) * R(0, 90, 0), 0xb9834b, M.Wood, "Cylinder")
	end,
	pistol = function(add)
		add("Handle", V(0.24, 0.75, 0.36), C(0, 0, 0) * R(-12), 0x202226)
		add("Slide", V(0.26, 0.3, 1.35), C(0, 0.48, -0.42), 0x4a4f57, M.Metal)
		add("Sight", V(0.06, 0.08, 0.1), C(0, 0.67, -1), 0xff7a1a, M.Neon)
	end,
	smg = function(add)
		add("Handle", V(0.24, 0.75, 0.36), C(0, 0, 0) * R(-12), 0x202226)
		add("Body", V(0.36, 0.5, 1.8), C(0, 0.55, -0.4), 0x33363c, M.Metal)
		add("Mag", V(0.2, 1, 0.3), C(0, 0, -0.75) * R(8), 0x17181b)
		add("Barrel", V(0.5, 0.18, 0.18), C(0, 0.6, -1.5) * R(0, 90, 0), 0x17181b, M.Metal, "Cylinder")
		add("Stock", V(0.16, 0.4, 0.8), C(0, 0.5, 0.85), 0x202226)
	end,
	rifle = function(add)
		add("Handle", V(0.24, 0.75, 0.36), C(0, 0, 0) * R(-12), 0x202226)
		add("Body", V(0.36, 0.5, 2), C(0, 0.55, -0.5), 0x8a7a55, M.Metal)
		add("Guard", V(0.34, 0.36, 1.2), C(0, 0.58, -2), 0x5f5439)
		add("Barrel", V(1.1, 0.16, 0.16), C(0, 0.6, -3) * R(0, 90, 0), 0x17181b, M.Metal, "Cylinder")
		add("Mag", V(0.22, 0.95, 0.42), C(0, 0, -0.95) * R(14), 0x202226)
		add("Stock", V(0.26, 0.6, 1.2), C(0, 0.42, 1), 0x5f5439)
		add("Scope", V(0.9, 0.3, 0.3), C(0, 1, -0.5) * R(0, 90, 0), 0x17181b, M.Metal, "Cylinder")
	end,
}

return B
