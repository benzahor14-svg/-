-- פריטי הלבוש של "מגה אילת". כל חלק מצויר סביב האיבר שלו, כמו המדים. החזית לכיוון -Z
local roblox = require("@lune/roblox")
local B = require("./parts")
local Suit = require("./suit")
local V, C, R, M = roblox.Vector3.new, roblox.CFrame.new, B.R, roblox.Enum.Material

local GOLD, BLACK, STEEL = 0xe8b730, 0x15171b, 0x8d959e
local Wear = {}

Wear.items = {
	cap = function(p)
		p.limb = "Head"
		p.tube("Crown", 0.62, 0.36, 1.36, 0x14788c, M.Fabric)
		p.ball("Top", 0, 0.62, 0, 1.36, 0x14788c, M.Fabric)
		p.tube("Band", 0.41, 0.2, 1.39, 0x0f5868, M.Fabric)
		for i = 0, 5 do -- תפרים מלמעלה לצדדים
			for k = 0, 3 do
				p.put("Seam", V(0.03, 0.02, 0.24), C(0, 0.62, 0) * R(0, i * 60 + 30) * R(12 + k * 19) * C(0, 0.68, 0), 0x0f5868, M.Fabric)
			end
		end
		for i = -3, 3 do -- מצחייה מעוקלת
			p.put("Peak", V(0.3, 0.06, 0.74), C(0, 0.46, 0) * R(0, i * 11) * C(0, -i * i * 0.004, -0.92) * R(-9), 0xf2603f, M.Fabric)
			p.put("Stitch", V(0.2, 0.065, 0.03), C(0, 0.46, 0) * R(0, i * 11) * C(0, -i * i * 0.004 - 0.03, -1.16) * R(-9), 0xffd9a0, M.Fabric)
		end
		p.ball("Button", 0, 1.3, 0, 0.13, 0xf2603f, M.Fabric)
		p.put("Sun", V(0.06, 0.4, 0.4), C(0, 0.72, -0.665) * R(0, 90) * R(0, 0, 8), 0xffffff, M.Fabric, "Cylinder")
		p.put("Sun", V(0.07, 0.3, 0.3), C(0, 0.72, -0.67) * R(0, 90) * R(0, 0, 8), 0xffc83d, M.Fabric, "Cylinder")
		p.put("Wave", V(0.26, 0.06, 0.03), C(0, 0.63, -0.7), 0x1fa3b5, M.Fabric)
	end,
	glasses = function(p)
		p.limb = "Head"
		for _, s in { -1, 1 } do
			local at = C(s * 0.27, 0.1, -0.63) * R(0, -s * 8)
			p.plate("Rim", 0.5, 0.34, 0.05, 0.13, at, GOLD, M.Metal)
			p.plate("Lens", 0.44, 0.28, 0.07, 0.11, at, 0x101c2b, M.Glass)
			p.put("Shine", V(0.05, 0.17, 0.02), at * C(-0.09, 0.02, -0.04) * R(0, 0, -28), 0xbfe3ff, M.Neon).Transparency = 0.45
			p.rod("Arm", V(s * 0.5, 0.2, -0.6), V(s * 0.63, 0.2, 0.02), 0.055, GOLD, M.Metal)
			p.rod("Arm", V(s * 0.63, 0.2, 0.02), V(s * 0.62, 0.06, 0.16), 0.06, BLACK, M.Rubber)
			p.ball("Pad", s * 0.07, 0.04, -0.62, 0.05, 0xdfe5ea, M.Glass)
		end
		p.rod("Bridge", V(-0.07, 0.17, -0.66), V(0.07, 0.17, -0.66), 0.045, GOLD, M.Metal)
		p.rod("Bridge", V(-0.1, 0.25, -0.65), V(0.1, 0.25, -0.65), 0.035, GOLD, M.Metal)
	end,
	chain = function(p)
		p.limb = "UpperTorso"
		for i = 0, 20 do -- חוליות מתחלפות
			local a = math.rad(180 * i / 20)
			local x = math.cos(a) * 0.52
			p.put("Link", V(0.15, 0.1, i % 2 == 0 and 0.05 or 0.1), C(x, 0.68 - math.sin(a) * 0.66, -0.5 - math.sin(a) * 0.03) * R(0, 0, math.deg(a) - 90), GOLD, M.Metal, i % 2 == 0 and "Ball" or nil).Reflectance = 0.15
		end
		p.put("Medal", V(0.07, 0.48, 0.48), C(0, -0.2, -0.55) * R(0, 90), GOLD, M.Metal, "Cylinder").Reflectance = 0.2
		p.put("Medal", V(0.09, 0.38, 0.38), C(0, -0.2, -0.55) * R(0, 90), 0xb8860b, M.Metal, "Cylinder")
		for i = 0, 7 do
			p.put("Sun", V(0.05, 0.38, 0.1), C(0, -0.2, -0.552) * R(0, 0, i * 22.5), GOLD, M.Metal)
		end
		p.ball("Sun", 0, -0.2, -0.58, 0.18, 0xe5344b, M.Neon)
		for i = 0, 11 do -- יהלומים מסביב
			local a = math.rad(i * 30)
			p.ball("Diamond", math.cos(a) * 0.215, -0.2 + math.sin(a) * 0.215, -0.585, 0.055, 0xf4fbff, M.Neon)
		end
	end,
	bag = function(p)
		local ORANGE, DARK = 0xf2603f, 0x3a2622
		p.limb = "UpperTorso"
		p.pill("Bag", 1.36, 1.3, 0.62, 0.2, C(0, -0.05, 0.84), ORANGE, M.Fabric)
		p.pill("Lid", 1.42, 0.34, 0.7, 0.22, C(0, 0.6, 0.84), DARK, M.Fabric)
		p.plate("Pocket", 0.96, 0.56, 0.2, 0.12, C(0, -0.34, 1.2), 0xd94c2d, M.Fabric)
		p.put("Zip", V(0.8, 0.035, 0.03), C(0, -0.16, 1.31), 0xffd9a0, M.Metal)
		p.put("Pull", V(0.05, 0.13, 0.03), C(0.3, -0.23, 1.32), 0xffd9a0, M.Metal)
		p.put("Roll", V(1.5, 0.42, 0.42), C(0, 0.98, 0.84), 0x2f8f9c, M.Fabric, "Cylinder")
		for _, s in { -1, 1 } do
			p.put("RollEnd", V(0.03, 0.26, 0.26), C(s * 0.755, 0.98, 0.84), 0x8fe0ea, M.Fabric, "Cylinder")
			p.put("RollStrap", V(0.09, 0.47, 0.47), C(s * 0.42, 0.98, 0.84), DARK, M.Leather, "Cylinder")
			p.put("LidStrap", V(0.09, 0.62, 0.04), C(s * 0.42, 0.36, 1.19), DARK, M.Leather)
			p.put("Buckle", V(0.15, 0.11, 0.05), C(s * 0.42, 0.16, 1.2), 0xffc83d, M.Metal)
			p.tube("Bottle", -0.3, 0.62, 0.28, s > 0 and 0x35c8ff or 0xffc83d, M.Metal, s * 0.8, 0.86)
			p.tube("BottleCap", 0.05, 0.1, 0.17, BLACK, nil, s * 0.8, 0.86)
			for i = 0, 5 do -- רצועות מרופדות מעל הכתף
				local a = -90 + i * 30
				p.put("Strap", V(0.26, 0.11, 0.31), C(s * 0.56, 0.33, 0) * R(-a) * C(0, 0.51, 0), DARK, M.Fabric)
			end
			p.put("Strap", V(0.24, 0.9, 0.09), C(s * 0.56, -0.2, -0.51), DARK, M.Fabric)
		end
		p.put("ChestStrap", V(1, 0.08, 0.06), C(0, 0.12, -0.56), BLACK, M.Fabric)
		p.put("Buckle", V(0.17, 0.13, 0.08), C(0, 0.12, -0.57), 0xffc83d, M.Metal)
	end,
	board = function(p)
		p.limb = "UpperTorso"
		local at = C(0, 0.25, 0.72) * R(0, 0, 24)
		-- צורת גלשן: רצועות רוחב שמצטמצמות לקצוות
		for i = -8, 8 do
			local t = i / 8.6
			local w = 1.16 * math.sqrt(1 - math.abs(t) ^ 2.6) * (t > 0 and 1 - t * 0.18 or 1)
			p.put("Board", V(w, 0.27, 0.12), at * C(0, i * 0.255, math.max(t, 0) ^ 3 * -0.16), i % 8 == 0 and 0xffd35c or 0xf7f1e3, nil)
			p.put("Deck", V(w * 0.36, 0.275, 0.135), at * C(0, i * 0.255, math.max(t, 0) ^ 3 * -0.16), 0x1fa3b5)
			p.put("Line", V(0.07, 0.275, 0.14), at * C(w * 0.29, i * 0.255, math.max(t, 0) ^ 3 * -0.16), 0xf2603f)
		end
		p.put("Sun", V(0.15, 0.5, 0.5), at * C(0, 0.75, -0.0) * R(0, 90), 0xffc83d, nil, "Cylinder")
		for _, x in { -0.24, 0, 0.24 } do
			p.put("Fin", V(0.05, 0.34, 0.32), at * C(x, -1.55 + math.abs(x) * 0.8, 0.2) * R(18), 0x17303a)
		end
		p.pill("Strap", 0.2, 2.3, 1.1, 0.09, C(0, 0, 0) * R(0, 0, -44), BLACK, M.Fabric)
		p.put("Buckle", V(0.3, 0.2, 0.06), C(0.05, 0.05, -0.56) * R(0, 0, -44), 0xffc83d, M.Metal)
	end,
	glider = function(p)
		p.limb = "UpperTorso"
		p.pill("Pack", 1.24, 1.24, 0.5, 0.16, C(0, 0, 0.76), 0x2b2f38, M.Fabric)
		p.put("Flap", V(1.0, 0.2, 0.54), C(0, 0.35, 0.78), 0xffc83d, M.Fabric)
		p.put("Tail", V(0.08, 0.9, 0.7), C(0, 0.75, 1.5) * R(-20), 0xf2603f, M.Fabric)
		for _, s in { -1, 1 } do
			for i = 0, 6 do -- כנף מעוקלת מרצועות
				local x = 0.55 + i * 0.52
				p.put("Wing", V(0.56, 0.06, 1.85 - i * 0.17), C(s * x, 1.32 - i * i * 0.026, 0.95 + i * 0.05) * R(0, 0, -s * (4 + i * 3)), i % 2 == 0 and 0xf2603f or 0xffc83d, M.Fabric)
				p.put("Edge", V(0.56, 0.1, 0.1), C(s * x, 1.32 - i * i * 0.026, 0.02 + i * 0.135) * R(0, s * -14, -s * (4 + i * 3)), 0xf4f5f7, M.Metal, "Cylinder")
			end
			p.rod("Rod", V(s * 0.3, 0.5, 0.8), V(s * 2.4, 0.95, 0.75), 0.07, STEEL, M.Metal)
			p.rod("Rod", V(s * 0.3, 0.5, 0.95), V(s * 1.5, 1.15, 1.6), 0.06, STEEL, M.Metal)
			p.ball("Light", s * 3.78, 0.36, 1.1, 0.16, s > 0 and 0x3ddc6a or 0xff3b3b, M.Neon)
			p.put("Strap", V(0.18, 1.3, 0.08), C(s * 0.56, 0.0, -0.51), BLACK, M.Fabric)
		end
		p.put("Buckle", V(1.1, 0.12, 0.08), C(0, -0.05, -0.53), STEEL, M.Metal)
	end,
	halo = function(p)
		p.limb = "Head"
		for i = 0, 17 do
			p.put("Ring", V(0.25, 0.13, 0.13), C(0, 1.32, 0) * R(8, i * 20) * C(0, 0, 0.66), 0xffe27a, M.Neon, "Cylinder")
			p.put("Glow", V(0.27, 0.26, 0.26), C(0, 1.32, 0) * R(8, i * 20) * C(0, 0, 0.66), 0xfff3bf, M.Neon, "Cylinder").Transparency = 0.82
		end
		for i = 0, 5 do
			p.put("Star", V(0.09, 0.09, 0.09), C(0, 1.32, 0) * R(8, i * 60) * C(0, 0.18 + i % 2 * 0.1, 0.66) * R(45, 45), 0xffffff, M.Neon)
		end
	end,
	trail = function(p)
		p.limb = "LowerTorso"
		p.pill("TrailBelt", 1.98, 0.09, 1.08, 0.42, C(0, 0.06, 0), 0x3fd6e6, M.Neon)
		p.pill("TrailBelt", 1.98, 0.05, 1.08, 0.42, C(0, -0.06, 0), 0xff3f8e, M.Neon)
		p.plate("Buckle", 0.36, 0.26, 0.06, 0.1, C(0, 0, -0.56), 0x15171b, M.Metal)
		p.put("Bolt", V(0.07, 0.16, 0.03), C(0.02, 0.03, -0.6) * R(0, 0, -25), 0xffe27a, M.Neon)
		p.put("Bolt", V(0.07, 0.16, 0.03), C(-0.02, -0.04, -0.6) * R(0, 0, -25), 0xffe27a, M.Neon)
	end,
	crown = function(p)
		p.limb = "Head"
		p.tube("Band", 0.68, 0.26, 1.24, GOLD, M.Metal).Reflectance = 0.2
		p.tube("Trim", 0.56, 0.07, 1.3, 0xfff1c4, M.Metal)
		p.tube("Trim", 0.8, 0.05, 1.28, 0xfff1c4, M.Metal)
		p.ball("Velvet", 0, 0.9, 0, 1.06, 0xa31632, M.Fabric)
		for i = 0, 7 do
			local at = C(0, 0.68, 0) * R(0, i * 45) * C(0, 0, -0.6)
			local tall = i % 2 == 0
			for k = 0, 3 do -- קוץ שמצטמצם למעלה
				p.put("Point", V(0.32 - k * 0.075, tall and 0.13 or 0.09, 0.08), at * C(0, 0.18 + k * (tall and 0.12 or 0.08), 0.005 * k), GOLD, M.Metal).Reflectance = 0.2
			end
			p.put("Gem", V(0.15, 0.15, 0.15), at * C(0, tall and 0.68 or 0.5, 0), tall and 0xfff1c4 or GOLD, M.Metal, "Ball")
			p.put("Gem", V(0.05, 0.17, 0.17), at * C(0, 0, -0.03) * R(0, 90), tall and 0xe5344b or 0x2fb3e6, M.Neon, "Cylinder")
		end
		for i = 0, 1 do -- קשתות מעל הקטיפה
			for k = -3, 3 do
				p.put("Arch", V(0.1, 0.06, 0.27), C(0, 0.92, 0) * R(0, i * 90) * R(k * 26) * C(0, 0.56, 0), GOLD, M.Metal)
			end
		end
		p.ball("Orb", 0, 1.56, 0, 0.2, GOLD, M.Metal)
		p.put("Star", V(0.07, 0.24, 0.07), C(0, 1.74, 0), 0xfff1c4, M.Neon)
		p.put("Star", V(0.2, 0.07, 0.07), C(0, 1.76, 0), 0xfff1c4, M.Neon)
	end,
	wings = function(p)
		p.limb = "UpperTorso"
		for _, s in { -1, 1 } do
			-- עצם הכנף, ואז שלוש שכבות נוצות מעוגלות
			local shoulder, elbow, tip = V(s * 0.25, 0.3, 0.6), V(s * 1.5, 1.45, 0.95), V(s * 2.9, 1.75, 1.15)
			p.rod("Bone", shoulder, elbow, 0.26, 0xffffff, M.Fabric)
			p.ball("Bone", elbow.X, elbow.Y, elbow.Z, 0.27, 0xffffff, M.Fabric)
			p.rod("Bone", elbow, tip, 0.2, 0xffffff, M.Fabric)
			p.ball("Bone", tip.X, tip.Y, tip.Z, 0.2, 0xffffff, M.Fabric)
			for layer, look in { { 11, 2.3, 0.34, 0xf4f6fa }, { 9, 1.45, 0.32, 0xffffff }, { 8, 0.8, 0.3, 0xfff0cf } } do
				for i = 0, look[1] - 1 do
					local t = i / (look[1] - 1)
					local from = t < 0.45 and shoulder:Lerp(elbow, t / 0.45) or elbow:Lerp(tip, (t - 0.45) / 0.55)
					local len = look[2] * (0.62 + 0.5 * math.sin(t * 2.4))
					local cf = C(from) * R(0, 0, s * (6 + t * t * 58)) * C(0, -len / 2, (layer - 1) * 0.08 - 0.05 * t)
					p.put("Feather", V(look[3], len, 0.05), cf, look[4], layer == 3 and M.Neon or M.Fabric)
					p.put("FeatherTip", V(0.052, look[3], look[3]), cf * C(0, -len / 2, 0) * R(0, 90), look[4], layer == 3 and M.Neon or M.Fabric, "Cylinder")
				end
			end
		end
	end,
	jet = function(p)
		p.limb = "UpperTorso"
		local RED = 0xe23b2e
		p.pill("Frame", 0.95, 1.2, 0.24, 0.1, C(0, 0, 0.62), 0x23262c, M.Metal)
		p.plate("Core", 0.34, 0.8, 0.3, 0.12, C(0, 0.1, 0.95), 0x2f343c, M.Metal)
		p.put("Gauge", V(0.06, 0.24, 0.24), C(0, 0.3, 1.11) * R(0, 90), 0x31e0ff, M.Neon, "Cylinder")
		for i = 0, 3 do
			p.put("Vent", V(0.24, 0.04, 0.03), C(0, 0.06 - i * 0.09, 1.11), 0xffa53a, M.Neon)
		end
		for _, s in { -1, 1 } do
			local x = s * 0.44
			p.tube("Tank", 0.05, 1.2, 0.62, RED, M.Metal, x, 0.98).Reflectance = 0.15
			p.ball("Nose", x, 0.65, 0.98, 0.62, RED, M.Metal).Reflectance = 0.15
			p.ball("NoseTip", x, 0.93, 0.98, 0.16, 0xf4f5f7, M.Metal)
			p.tube("Ring", 0.5, 0.07, 0.66, 0xf4f5f7, M.Metal, x, 0.98)
			p.tube("Ring", 0.36, 0.04, 0.655, 0xffc83d, M.Metal, x, 0.98)
			p.tube("Ring", -0.4, 0.07, 0.66, 0xf4f5f7, M.Metal, x, 0.98)
			for i = 0, 3 do -- פעמון שמתרחב
				p.tube("Nozzle", -0.6 - i * 0.08, 0.1, 0.36 + i * 0.07, i % 2 == 0 and STEEL or 0x5a616b, M.Metal, x, 0.98)
			end
			p.tube("Glow", -0.885, 0.02, 0.44, 0xff8a1f, M.Neon, x, 0.98)
			p.put("Wing", V(0.62, 0.36, 0.06), C(s * 0.98, -0.22, 0.98) * R(0, 0, s * 24), 0x2f343c, M.Metal)
			p.put("WingTip", V(0.08, 0.38, 0.08), C(s * 1.26, -0.1, 0.98) * R(0, 0, s * 24), 0xffc83d, M.Neon)
			p.put("Flame", V(0.36, 0.36, 0.36), C(x, -1.05, 0.98), 0xfff0b0, M.Neon, "Ball").Transparency = 1
			p.tube("Flame", -1.35, 0.7, 0.28, 0xffa53a, M.Neon, x, 0.98).Transparency = 1
			p.tube("Flame", -1.75, 0.5, 0.15, 0xff5a1f, M.Neon, x, 0.98).Transparency = 1
			p.put("Strap", V(0.22, 1.35, 0.09), C(s * 0.56, 0.02, -0.51), BLACK, M.Fabric)
			p.rod("Hose", V(s * 0.2, 0.3, 0.9), V(s * 0.3, -0.2, 0.86), 0.08, 0x8d959e, M.Rubber)
		end
		p.put("Buckle", V(1.1, 0.14, 0.09), C(0, 0, -0.54), BLACK, M.Fabric)
		p.plate("Harness", 0.34, 0.34, 0.09, 0.1, C(0, 0, -0.57), STEEL, M.Metal)
		p.put("Harness", V(0.05, 0.14, 0.14), C(0, 0, -0.62) * R(0, 90), 0xe23b2e, M.Neon, "Cylinder")
	end,
}

function Wear.build(parent)
	local all = B.folder(parent, "Wear")
	for id, draw in Wear.items do
		local model = B.folder(all, id, "Model")
		draw(Suit.pen(model))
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
	Suit.doll(put, 0xe3e7eb, 0x9aa3ad)
	local p = Suit.pen(model) -- אותו ציור, רק שכל חלק נכנס דרך הבובה המוגדלת
	function p.put(name, size, cf, color, material, shape)
		return put(name, size, C(LIMB[p.limb]) * cf, color, material, shape)
	end
	Wear.items[id](p)
end

return Wear
