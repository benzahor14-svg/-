-- דמות מפורקת לחלקים (אוהדים קרובים, שחקני כדורגל, מתופפים) עם אנימציה פרוצדורלית
local Rig = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

Rig.Skins = { Color3.fromRGB(238, 196, 160), Color3.fromRGB(214, 164, 122), Color3.fromRGB(176, 124, 86), Color3.fromRGB(120, 80, 56), Color3.fromRGB(246, 212, 180) }
Rig.Hairs = { Color3.fromRGB(30, 22, 18), Color3.fromRGB(62, 42, 28), Color3.fromRGB(110, 78, 46), Color3.fromRGB(16, 16, 18), Color3.fromRGB(196, 160, 96) }

local function part(parent, size, color, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- סדר החלקים: 1 גוף, 2 ראש, 3 שיער, 4-5 ידיים, 6-7 רגליים, 8 צעיף
function Rig.new(parent: Instance, spec)
	local b = Enum.PartType.Ball
	local r = { parts = {}, spec = spec }
	r.parts[1] = part(parent, V(1.5, 1.8, 0.85), spec.shirt)
	r.parts[2] = part(parent, V(1.15, 1.15, 1.15), spec.skin, b)
	r.parts[3] = part(parent, V(1.22, 1.22, 1.22), spec.hair, b)
	r.parts[4] = part(parent, V(0.5, 1.75, 0.55), spec.sleeve or spec.shirt)
	r.parts[5] = part(parent, V(0.5, 1.75, 0.55), spec.sleeve or spec.shirt)
	r.parts[6] = part(parent, V(0.66, 1.95, 0.72), spec.legs)
	r.parts[7] = part(parent, V(0.66, 1.95, 0.72), spec.legs)
	if spec.scarf then
		r.parts[8] = part(parent, V(1.35, 0.42, 1.1), spec.scarf)
	end
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = r.parts[2]
	return r
end

function Rig.recolor(r, spec)
	r.parts[1].Color = spec.shirt
	r.parts[2].Color = spec.skin
	r.parts[3].Color = spec.hair
	r.parts[4].Color = spec.sleeve or spec.shirt
	r.parts[5].Color = spec.sleeve or spec.shirt
	r.parts[6].Color = spec.legs
	r.parts[7].Color = spec.legs
	if r.parts[8] and spec.scarf then
		r.parts[8].Color = spec.scarf
	end
end

local TORSO, HEAD, HAIR, SCARF = C(0, 2.8, 0), C(0, 4.2, 0), C(0, 4.32, 0.12), C(0, 3.72, 0)
local SH_L, SH_R = C(-1.0, 3.55, 0), C(1.0, 3.55, 0)
local HIP_L, HIP_R = C(-0.39, 1.95, 0), C(0.39, 1.95, 0)
local ARM, LEG = C(0, -0.75, 0), C(0, -0.97, 0)

-- cf = כפות הרגליים. זוויות ברדיאנים. יד: 0 = למטה, pi = למעלה
function Rig.pose(r, cf: CFrame, armL: number, armR: number, outL: number, outR: number, legL: number, legR: number, lean: number, parts, cfs)
	local body = if lean ~= 0 then cf * A(lean, 0, 0) else cf
	local p = r.parts
	local n = #parts
	parts[n + 1], cfs[n + 1] = p[1], body * TORSO
	parts[n + 2], cfs[n + 2] = p[2], body * HEAD
	parts[n + 3], cfs[n + 3] = p[3], body * HAIR
	parts[n + 4], cfs[n + 4] = p[4], body * SH_L * A(armL, 0, -outL) * ARM
	parts[n + 5], cfs[n + 5] = p[5], body * SH_R * A(armR, 0, outR) * ARM
	parts[n + 6], cfs[n + 6] = p[6], cf * HIP_L * A(legL, 0, 0) * LEG
	parts[n + 7], cfs[n + 7] = p[7], cf * HIP_R * A(legR, 0, 0) * LEG
	if p[8] then
		parts[n + 8], cfs[n + 8] = p[8], body * SCARF
	end
end

return Rig
