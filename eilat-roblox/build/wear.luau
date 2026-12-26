-- פריטי הלבוש של "מגה אילת". כל חלק מצויר סביב האיבר שלו, כמו המדים. החזית לכיוון -Z
local roblox = require("@lune/roblox")
local B = require("./parts")
local V, C, R, M = roblox.Vector3.new, roblox.CFrame.new, B.R, roblox.Enum.Material

local GOLD, BLACK, STEEL = 0xe8b730, 0x15171b, 0x8d959e
local up = R(0, 0, 90)
local Wear = {}

Wear.items = {
	cap = function(add)
		add("Head", "Crown", V(0.55, 1.32, 1.32), C(0, 0.6, 0) * up, 0x14788c, M.Fabric, "Cylinder")
		add("Head", "Top", V(1.3, 0.5, 1.3), C(0, 0.86, 0), 0x14788c, M.Fabric, "Ball")
		add("Head", "Band", V(0.14, 1.35, 1.35), C(0, 0.4, 0) * up, 0xf2603f, M.Fabric, "Cylinder")
		add("Head", "Peak", V(1.05, 0.07, 0.85), C(0, 0.38, -0.9) * R(8), 0xf2603f, M.Fabric)
		add("Head", "Button", V(0.16, 0.12, 0.16), C(0, 1.12, 0), 0xffffff, M.Fabric, "Ball")
		add("Head", "Sun", V(0.05, 0.36, 0.36), C(0, 0.7, -0.66) * R(0, 90), 0xffc83d, nil, "Cylinder")
	end,
	glasses = function(add)
		for _, s in { -1, 1 } do
			add("Head", "Lens", V(0.42, 0.28, 0.06), C(s * 0.26, 0.1, -0.64), 0x1b2a3a, M.Glass).Reflectance = 0.35
			add("Head", "Rim", V(0.46, 0.05, 0.08), C(s * 0.26, 0.25, -0.64), GOLD, M.Metal)
			add("Head", "Arm", V(0.05, 0.06, 0.62), C(s * 0.6, 0.22, -0.34), GOLD, M.Metal)
		end
		add("Head", "Bridge", V(0.14, 0.05, 0.06), C(0, 0.16, -0.65), GOLD, M.Metal)
	end,
	chain = function(add)
		for i = 0, 8 do
			local t = (i - 4) / 4
			add("UpperTorso", "Link", V(0.16, 0.13, 0.1), C(t * 0.56, 0.18 + t * t * 0.58, -0.56) * R(0, 0, t * 55), GOLD, M.Metal, "Ball")
		end
		add("UpperTorso", "Medal", V(0.08, 0.46, 0.46), C(0, -0.08, -0.58) * R(0, 90), GOLD, M.Metal, "Cylinder")
		add("UpperTorso", "Sun", V(0.1, 0.24, 0.24), C(0, -0.08, -0.59) * R(0, 90), 0xf2603f, M.Neon, "Cylinder")
	end,
	bag = function(add)
		add("UpperTorso", "Bag", V(1.4, 1.4, 0.65), C(0, 0, 0.85), 0xf2603f, M.Fabric)
		add("UpperTorso", "Lid", V(1.44, 0.4, 0.7), C(0, 0.6, 0.86), 0x8b2f1c, M.Fabric)
		add("UpperTorso", "Pocket", V(1, 0.6, 0.2), C(0, -0.3, 1.24), 0x8b2f1c, M.Fabric)
		add("UpperTorso", "Roll", V(1.6, 0.42, 0.42), C(0, 0.98, 0.8), 0x2f8f9c, M.Fabric, "Cylinder")
		for _, s in { -1, 1 } do
			add("UpperTorso", "Strap", V(0.22, 1.5, 0.08), C(s * 0.6, 0.05, -0.53), 0x8b2f1c, M.Fabric)
		end
	end,
	board = function(add)
		local at = C(0, 0.2, 0.75) * R(0, 0, 24)
		add("UpperTorso", "Board", V(1.15, 3.2, 0.14), at, 0xf4ead6)
		for _, s in { -1, 1 } do
			add("UpperTorso", "Nose", V(0.14, 1.15, 1.15), at * C(0, s * 1.6, 0) * R(0, 90), 0xf4ead6, nil, "Cylinder")
		end
		add("UpperTorso", "Stripe", V(0.26, 3.9, 0.16), at, 0x1fa3b5)
		add("UpperTorso", "Stripe", V(0.1, 3.9, 0.17), at * C(0.24, 0, 0), 0xf2603f)
		add("UpperTorso", "Fin", V(0.06, 0.5, 0.4), at * C(0, -1.5, 0.25), BLACK)
		add("UpperTorso", "Strap", V(0.2, 2.3, 1.12), C(0, 0, 0) * R(0, 0, -44), BLACK, M.Fabric)
	end,
	glider = function(add)
		add("UpperTorso", "Pack", V(1.3, 1.3, 0.5), C(0, 0, 0.78), 0x2b2f38, M.Fabric)
		add("UpperTorso", "Flap", V(1.1, 0.24, 0.54), C(0, 0.35, 0.8), 0xffc83d, M.Fabric)
		for k, s in { -1, 1 } do
			for i = 0, 2 do
				add("UpperTorso", "Wing", V(1.25, 0.07, 1.7 - i * 0.32), C(s * (0.95 + i * 1.12), 1.15 - i * 0.24, 0.9) * R(0, 0, s * -12), (i + k) % 2 == 0 and 0xf2603f or 0xffc83d, M.Fabric)
			end
			add("UpperTorso", "Rod", V(3.6, 0.08, 0.08), C(s * 1.9, 0.98, 0.15) * R(0, 0, s * -12), STEEL, M.Metal, "Cylinder")
			add("UpperTorso", "Strap", V(0.18, 1.5, 0.08), C(s * 0.58, 0.05, -0.53), BLACK, M.Fabric)
		end
	end,
	halo = function(add)
		for i = 0, 11 do
			add("Head", "Ring", V(0.36, 0.11, 0.11), C(0, 1.35, 0) * R(8, i * 30) * C(0, 0, 0.62), 0xffe27a, M.Neon, "Cylinder")
		end
	end,
	trail = function(add)
		add("LowerTorso", "TrailBelt", V(2.06, 0.16, 1.06), C(0, 0, 0), 0x3fd6e6, M.Neon)
	end,
	crown = function(add)
		add("Head", "Band", V(0.3, 1.2, 1.2), C(0, 0.72, 0) * up, GOLD, M.Metal, "Cylinder")
		add("Head", "Velvet", V(0.95, 0.55, 0.95), C(0, 0.92, 0), 0xa31632, M.Fabric, "Ball")
		for i = 0, 7 do
			local at = C(0, 0.98, 0) * R(0, i * 45) * C(0, 0, -0.55)
			add("Head", "Point", V(0.28, i % 2 == 0 and 0.5 or 0.32, 0.09), at, GOLD, M.Metal)
			add("Head", "Gem", V(0.17, 0.17, 0.17), at * C(0, i % 2 == 0 and 0.3 or 0.2, 0), i % 2 == 0 and 0xe5344b or 0x2fb3e6, M.Neon, "Ball")
		end
	end,
	wings = function(add)
		for _, s in { -1, 1 } do
			for i = 0, 6 do -- נוצות בשתי שורות
				local tilt = 62 - i * 21
				add("UpperTorso", "Feather", V(0.42, 2.5 - math.abs(i - 1.5) * 0.26, 0.08), C(s * 0.35, 0.35, 0.62 + i * 0.02) * R(0, s * 14, s * -tilt) * C(0, 1.55, 0), 0xf7f8fa, M.Fabric)
				add("UpperTorso", "Down", V(0.4, 1.2, 0.1), C(s * 0.35, 0.35, 0.6 + i * 0.02) * R(0, s * 14, s * -tilt) * C(0, 0.75, 0), 0xffe9b8, M.Neon)
			end
		end
	end,
	jet = function(add)
		add("UpperTorso", "Frame", V(1, 1.2, 0.25), C(0, 0, 0.62), BLACK, M.Metal)
		for _, s in { -1, 1 } do
			add("UpperTorso", "Tank", V(1.5, 0.62, 0.62), C(s * 0.42, 0.05, 0.98) * up, 0xe23b2e, M.Metal, "Cylinder")
			add("UpperTorso", "Nose", V(0.62, 0.62, 0.62), C(s * 0.42, 0.8, 0.98), 0xf4f5f7, M.Metal, "Ball")
			add("UpperTorso", "Ring", V(0.12, 0.66, 0.66), C(s * 0.42, 0.35, 0.98) * up, STEEL, M.Metal, "Cylinder")
			add("UpperTorso", "Nozzle", V(0.3, 0.46, 0.46), C(s * 0.42, -0.84, 0.98) * up, STEEL, M.Metal, "Cylinder")
			add("UpperTorso", "Flame", V(0.36, 1.1, 0.36), C(s * 0.42, -1.5, 0.98), 0xffa53a, M.Neon, "Ball").Transparency = 1
			add("UpperTorso", "Strap", V(0.2, 1.5, 0.08), C(s * 0.6, 0.05, -0.53), BLACK, M.Fabric)
		end
		add("UpperTorso", "Buckle", V(1.2, 0.18, 0.1), C(0, 0, -0.54), STEEL, M.Metal)
	end,
}

function Wear.build(parent)
	local all = B.folder(parent, "Wear")
	for id, draw in Wear.items do
		local model = B.folder(all, id, "Model")
		draw(function(limb, name, size, cf, color, material, shape)
			local p = B.part(model, name, size, cf, color, material, { shape = shape, collide = false, shadow = false })
			p.Anchored, p.Massless, p.CanQuery, p.CanTouch = false, true, false, false
			p:SetAttribute("Limb", limb)
			return p
		end)
	end
	return all
end

-- בובת תצוגה עם הפריט
local LIMB = { Head = V(0, 4.6, 0), UpperTorso = V(0, 3.2, 0), LowerTorso = V(0, 2.2, 0) }
function Wear.show(parent, id, at)
	local model = B.folder(parent, "Doll_" .. id, "Model")
	local function put(name, size, cf, color, material, shape)
		return B.part(model, name, size * 1.5, at * (C(cf.Position * 1.5) * cf.Rotation), color, material, { shape = shape, collide = false, shadow = false })
	end
	put("Head", V(1.2, 1.15, 1.15), C(0, 4.6, 0) * up, 0xd5d9dd, nil, "Cylinder")
	put("Torso", V(2, 2, 1), C(0, 3, 0), 0xd5d9dd)
	for _, s in { -1, 1 } do
		put("Arm", V(0.95, 2, 0.95), C(s * 1.5, 3, 0), 0xc3c8cd)
		put("Leg", V(0.95, 2, 0.95), C(s * 0.5, 1, 0), 0xb4babf)
	end
	Wear.items[id](function(limb, name, size, cf, color, material, shape)
		return put(name, size, C(LIMB[limb]) * cf, color, material, shape)
	end)
end

return Wear
