-- הרובע הצפוני: חווה, שוק, מגה אילת, מטווח, פארק קפיצות, שכונה, אצטדיון ומחנה במדבר (z מתחת ל--232)
local roblox = require("@lune/roblox")
local B = require("./parts")
local Wear = require("./wear")
local Vector3, CFrame, M = roblox.Vector3, roblox.CFrame, roblox.Enum.Material
local C, V, R = CFrame.new, Vector3.new, B.R
local part, sign, folder = B.part, B.sign, B.folder
local flat = { collide = false, shadow = false }

return function(kit)
	local city, ground, nature, points = kit.city, kit.ground, kit.nature, kit.points
	local box, marker, rnd = kit.box, kit.marker, kit.rnd
	local upright = R(0, 0, 90)
	local function pole(parent, name, x, z, y0, y1, d, color, material, extra)
		extra = extra or {}
		extra.shape = "Cylinder"
		return part(parent, name, V(y1 - y0, d, d), C(x, (y0 + y1) / 2, z) * upright, color, material, extra)
	end
	local function disc(parent, name, x, y, z, d, h, color, material, extra)
		extra = extra or {}
		extra.shape = "Cylinder"
		return part(parent, name, V(h, d, d), C(x, y, z) * upright, color, material, extra)
	end
	-- כפתור עולם: אובייקט, כותרת ופעולה
	local function press(on, kind, id, title, action, hold)
		local p = B.prompt(on, kind, id, action, hold)
		p.ObjectText = title
		return p
	end
	local function kiosk(parent, x, z, yaw, title, color, kind, id, action)
		local at = C(x, 0.36, z) * R(0, yaw)
		part(parent, "KioskBase", V(6, 3.2, 3), at * C(0, 1.6, 0), 0x2b2f38)
		part(parent, "KioskFront", V(5.6, 2.4, 0.1), at * C(0, 1.6, 1.52), color, nil, flat)
		part(parent, "KioskTop", V(6.6, 0.3, 3.6), at * C(0, 3.35, 0), 0xf4ead6, M.WoodPlanks)
		for _, s in { -1, 1 } do
			part(parent, "KioskPost", V(5, 0.3, 0.3), at * C(s * 2.9, 5.8, -1.2) * upright, 0xf2f4f7, M.Metal, { shape = "Cylinder" })
		end
		part(parent, "KioskRoof", V(7.6, 0.3, 5), at * C(0, 8.4, 0) * R(-7), color)
		sign(part(parent, "KioskSign", V(7.2, 1.8, 0.3), at * C(0, 9.8, 1.9), color), title)
		local top = part(parent, "KioskButton", V(1.4, 0.3, 1.4), at * C(0, 3.6, 0.5), 0xffc83d, M.Neon, flat)
		press(top, kind, id, title, action)
	end

	---------------------------------------------------------------- חווה
	local farm = folder(city, "Farm", "Model")
	box(farm, "Field", -294, -198, 0.36, 0.44, -362, -238, 0x7a5a3a, M.Ground)
	for _, z in { -362, -238 } do
		for x = -294, -206, 8 do
			if not (z == -238 and math.abs(x + 246) < 9) then
				box(farm, "Fence", x, x + 8, 1.5, 1.8, z - 0.1, z + 0.1, 0xe9e2d2, M.Wood)
				box(farm, "Fence", x, x + 8, 2.6, 2.9, z - 0.1, z + 0.1, 0xe9e2d2, M.Wood)
				box(farm, "FencePost", x - 0.25, x + 0.25, 0.4, 3.3, z - 0.25, z + 0.25, 0xe9e2d2, M.Wood)
			end
		end
	end
	for _, x in { -294, -198 } do
		for z = -362, -246, 8 do
			box(farm, "Fence", x - 0.1, x + 0.1, 1.5, 1.8, z, z + 8, 0xe9e2d2, M.Wood)
			box(farm, "Fence", x - 0.1, x + 0.1, 2.6, 2.9, z, z + 8, 0xe9e2d2, M.Wood)
			box(farm, "FencePost", x - 0.25, x + 0.25, 0.4, 3.3, z - 0.25, z + 0.25, 0xe9e2d2, M.Wood)
		end
	end
	box(farm, "Path", -250, -242, 0.44, 0.5, -362, -232, 0xc9a877, M.Sand, flat)
	for _, x in { -255, -237 } do
		pole(farm, "GatePost", x, -238, 0.3, 11, 1, 0x7a5535, M.Wood)
	end
	sign(box(farm, "GateSign", -257, -235, 8.6, 12.4, -237.8, -237.2, 0x3a7a3a, M.WoodPlanks), "החווה של אילת")
	-- ערוגות: כל צמח נקטף בכפתור, והשרת מגדל אותו מחדש
	local crops = folder(farm, "Crops")
	local rows = { "tomato", "cucumber", "carrot", "eggplant", "pepper", "melon" }
	local look = {
		tomato = { 0xd8301f, V(0.8, 0.8, 0.8) }, cucumber = { 0x3f8f34, V(0.5, 1.2, 0.5) }, carrot = { 0xf08324, V(0.55, 0.9, 0.55) },
		eggplant = { 0x4a2358, V(0.7, 1.2, 0.7) }, pepper = { 0xf2c21c, V(0.75, 0.95, 0.75) }, melon = { 0x2f7a33, V(2.1, 1.7, 1.7) },
	}
	for i, veg in rows do
		local z = -350 + (i - 1) * 13
		for side = 0, 1 do
			local x0 = side == 0 and -290 or -239
			box(farm, "Bed", x0, x0 + 37, 0.44, 0.95, z - 2.2, z + 2.2, 0x5b3f27, M.Mud)
			for k = 0, 2 do
				local x = x0 + 6 + k * 12.5
				local plant = folder(crops, veg, "Model")
				local base = box(plant, "Base", x - 1, x + 1, 0.95, 2.6, z - 1, z + 1, 0xffffff, nil, { t = 1, collide = false, shadow = false })
				if veg ~= "melon" and veg ~= "carrot" then
					pole(plant, "Stem", x, z, 0.9, 3.6, 0.22, 0x5f7d3a, M.Wood, { collide = false, shadow = false })
				end
				for n = 0, 3 do
					part(plant, "Leaf", V(1.9, 0.12, 0.9), C(x, veg == "melon" and 1.15 or veg == "carrot" and 1.5 or 1.6 + n * 0.55, z) * R(0, n * 95) * C(0.7, 0, 0) * R(0, 0, veg == "carrot" and 50 or 18), n % 2 == 0 and 0x4f8a35 or 0x3f7430, M.LeafyGrass, flat)
				end
				for n = 0, veg == "melon" and 0 or 2 do
					local a = n * 2.1 + i
					local low = veg == "carrot"
					part(plant, "Fruit", look[veg][2], C(x + math.cos(a) * 0.75, low and 1.05 or veg == "melon" and 1.7 or 1.7 + n * 0.6, z + math.sin(a) * 0.75), look[veg][1], nil, { shape = "Ball", collide = false, shadow = false })
				end
				press(base, "crop", veg, kit.Config.Farm.Crops[veg].Name, "לקטוף", 0.25)
			end
		end
	end
	-- אסם אדום
	local barn = folder(farm, "Barn", "Model")
	box(barn, "Body", -228, -202, 0.4, 13, -272, -248, 0xa3352a, M.WoodPlanks)
	part(barn, "Roof", V(27, 8, 13.4), C(-215, 17, -266.5), 0x4a4e55, M.Metal, { wedge = true })
	part(barn, "Roof", V(27, 8, 13.4), C(-215, 17, -253.5) * R(0, 180), 0x4a4e55, M.Metal, { wedge = true })
	box(barn, "Door", -220, -210, 0.4, 9, -248.1, -247.7, 0xf2ece0, M.WoodPlanks)
	for _, a in { 42, -42 } do
		part(barn, "Cross", V(12, 0.5, 0.2), C(-215, 4.7, -247.6) * R(0, 0, a), 0xa3352a, M.WoodPlanks, flat)
	end
	for _, x in { -227.6, -202.4 } do
		box(barn, "Trim", x - 0.5, x + 0.5, 0.4, 13, -248.2, -247.6, 0xf2ece0, M.Wood)
	end
	disc(barn, "Silo", -196 - 8, 10.4, -278, 9, 20, 0xc9ced2, M.Metal)
	part(barn, "SiloTop", V(9, 6, 9), C(-204, 20.4, -278), 0x8f979d, M.Metal, { shape = "Ball" })
	-- חממה
	part(farm, "Greenhouse", V(26, 12, 12), C(-276, 0.4, -256), 0xcfeef2, M.Glass, { shape = "Cylinder", t = 0.6 })
	for x = -288, -264, 6 do
		box(farm, "Rib", x - 0.15, x + 0.15, 6.2, 6.5, -258, -254, 0xf2f4f7, M.Metal, flat)
	end
	-- טחנת רוח
	for _, s in { -1, 1 } do
		for _, q in { -1, 1 } do
			B.legs(farm, V(-203 + s * 3, 0.4, -300 + q * 3), V(-203 + s * 0.6, 24, -300 + q * 0.6), 0.5, 0xb9bec4)
		end
	end
	disc(farm, "Hub", -203, 25, -298, 2, 1, 0xb23a2c, M.Metal)
	for i = 0, 11 do
		part(farm, "Blade", V(0.9, 5, 0.15), C(-203, 25, -296.8) * R(0, 0, i * 30) * C(0, 3.6, 0) * R(0, 25), i % 3 == 0 and 0xb23a2c or 0xe9ecef, M.Metal, flat)
	end
	-- טרקטור
	do
		local at = C(-266, 0.45, -276) * R(0, -60)
		part(farm, "TractorBody", V(3, 2.6, 6), at * C(0, 3.4, -1.6), 0x2f8a3c, M.Metal)
		part(farm, "TractorNose", V(2.6, 0.3, 5), at * C(0, 4.8, -1.8), 0xf2c21c, M.Metal)
		part(farm, "TractorCab", V(3.4, 3.6, 3), at * C(0, 6.2, 2.4), 0x9fc3cc, M.Glass, { t = 0.45 })
		part(farm, "TractorRoof", V(4, 0.4, 3.8), at * C(0, 8.2, 2.4), 0xf2c21c, M.Metal)
		part(farm, "TractorPipe", V(2.4, 0.4, 0.4), at * C(0.8, 6, -3) * upright, 0x2b2f38, M.Metal, { shape = "Cylinder" })
		for _, s in { -1, 1 } do
			part(farm, "BigWheel", V(1.4, 5, 5), at * C(s * 2.4, 2.5, 2.4), 0x1d1e21, M.Rubber, { shape = "Cylinder" })
			part(farm, "Rim", V(1.45, 2.6, 2.6), at * C(s * 2.4, 2.5, 2.4), 0xf2c21c, M.Metal, { shape = "Cylinder" })
			part(farm, "Wheel", V(1, 3, 3), at * C(s * 1.9, 1.5, -3.4), 0x1d1e21, M.Rubber, { shape = "Cylinder" })
			part(farm, "Rim", V(1.05, 1.5, 1.5), at * C(s * 1.9, 1.5, -3.4), 0xf2c21c, M.Metal, { shape = "Cylinder" })
		end
	end
	for i, p in { { -232.5, -262 }, { -232.5, -268 }, { -262, -246 } } do
		part(farm, "Hay", V(4, 4.4, 4.4), C(p[1], 2.6, p[2]) * R(0, i * 35), 0xd9b75c, M.Grass, { shape = "Cylinder" })
	end
	do -- דחליל
		local x, z = -246, -311
		pole(farm, "ScarePole", x, z, 0.4, 7, 0.3, 0x7a5535, M.Wood)
		part(farm, "ScareArms", V(5, 0.35, 0.35), C(x, 5, z), 0x7a5535, M.Wood)
		part(farm, "ScareShirt", V(2.4, 2.4, 1), C(x, 4.6, z), 0x3d6fb5, M.Fabric)
		part(farm, "ScareHead", V(1.6, 1.6, 1.6), C(x, 7, z), 0xe2c48a, M.Fabric, { shape = "Ball" })
		disc(farm, "ScareBrim", x, 7.7, z, 2.8, 0.15, 0xc9a45c, M.Grass)
		disc(farm, "ScareHat", x, 8.2, z, 1.5, 0.9, 0xc9a45c, M.Grass)
	end

	---------------------------------------------------------------- שוק הירק
	local market = folder(city, "Market", "Model")
	box(market, "Floor", -162, -18, 0.36, 0.44, -362, -238, 0xb9a27c, M.Cobblestone)
	box(market, "Aisle", -158, -22, 0.44, 0.5, -307, -291, 0xd8c6a2, M.Limestone, flat)
	box(market, "Aisle", -98, -82, 0.44, 0.5, -291, -236, 0xd8c6a2, M.Limestone, flat)
	for _, x in { -101, -79 } do
		box(market, "Gate", x - 1.4, x + 1.4, 0.3, 14, -240, -237, 0xd8b98a, M.Limestone)
		disc(market, "GateBall", x, 15, -238.5, 2.4, 1.6, 0xffc83d, M.Metal)
	end
	sign(box(market, "GateSign", -102, -78, 10, 14.6, -239.6, -237.2, 0xb8432c), "שוק אילת")
	box(market, "GateNeon", -102, -78, 9.7, 10, -239.7, -237, 0xffc83d, M.Neon, flat)
	local produce = {
		{ "ירקות של בוקר", 0x2f8a3c, { 0xd8301f, 0x3f8f34, 0xf2c21c, 0x4a2358 } }, { "פירות אילת", 0xe0683c, { 0xf08324, 0xf2d13a, 0xb3202c, 0x7fb83a } },
		{ "תמרים ותבלינים", 0x8a4fb0, { 0x6b3a1c, 0xc4581e, 0xd9a322, 0x8c2a1c } }, { "אבטיחים", 0xc8303a, { 0x2f7a33, 0x2f7a33, 0xe6d04a, 0x2f7a33 } },
		{ "עלים וירוקים", 0x3f7430, { 0x4f8a35, 0x6fae4a, 0x3f7430, 0x8fc45a } }, { "זיתים וחמוצים", 0x6d7a2c, { 0x59632a, 0x2c2a30, 0xa9b04a, 0xb33a50 } },
	}
	local function stall(x, z, yaw, info)
		local at = C(x, 0.44, z) * R(0, yaw)
		local function p(name, size, cf, color, material, extra)
			return part(market, name, size, at * cf, color, material, extra)
		end
		for _, s in { -1, 1 } do
			p("Post", V(9, 0.45, 0.45), C(s * 9, 4.5, -4) * upright, 0x7a5535, M.Wood, { shape = "Cylinder" })
			p("Post", V(7.6, 0.45, 0.45), C(s * 9, 3.8, 4) * upright, 0x7a5535, M.Wood, { shape = "Cylinder" })
		end
		for i = 0, 7 do
			p("Awning", V(2.45, 0.15, 11), C(-8.6 + i * 2.45, 8.4, 0.6) * R(10), i % 2 == 0 and info[2] or 0xf4ead6, M.Fabric)
			p("Flap", V(2.45, 0.9, 0.1), C(-8.6 + i * 2.45, 7, 6), i % 2 == 0 and info[2] or 0xf4ead6, M.Fabric, flat)
		end
		p("Table", V(18, 2, 5), C(0, 1, 0.5), 0x8a6a42, M.WoodPlanks)
		for i = 0, 3 do
			local tray = C(-6.6 + i * 4.4, 2.9, 0.8) * R(18)
			p("Crate", V(4, 0.9, 4.2), tray, 0xb98a56, M.WoodPlanks)
			for k = 0, 8 do
				local big = info[1] == "אבטיחים"
				if not big or k % 2 == 0 then
					local d = big and 1.7 or rnd(1, 1.25)
					p("Produce", V(d, d, d), tray * C((k % 3 - 1) * 1.15, 0.6 + (k == 4 and 0.35 or 0), (k // 3 - 1) * 1.15), info[3][i + 1], nil, { shape = "Ball", collide = false, shadow = false })
				end
			end
			p("PriceCard", V(1.4, 0.8, 0.08), C(-6.6 + i * 4.4, 2.6, 3.2) * R(-15), 0xffffff, nil, flat)
		end
		p("SignBack", V(14, 2.2, 0.3), C(0, 9.9, -3.6), info[2])
		local s = p("Sign", V(13.4, 1.9, 0.1), C(0, 9.9, -3.4), info[2], nil, flat)
		sign(s, info[1])
	end
	for i, info in produce do
		stall(-146 + ((i - 1) % 3) * 22 + ((i - 1) % 3 == 2 and 0 or 0), i <= 3 and -317 or -280, i <= 3 and 0 or 180, info)
	end
	-- דוכני אוכל, ודוכן שקונה ירקות מהחווה
	for i, food in { "juice", "falafel", "watermelon" } do
		local info = kit.Config.Foods[food]
		local x = -68 + (i - 1) * 17
		local at = C(x, 0.44, -316)
		local color = ({ 0xb3202c, 0xd9a322, 0x2f8a3c })[i]
		part(market, "Cart", V(11, 3, 5), at * C(0, 1.9, 0), 0xf4ead6, M.WoodPlanks)
		part(market, "CartTop", V(11.6, 0.3, 5.6), at * C(0, 3.5, 0), 0xf2ece0, M.Marble)
		for _, s in { -1, 1 } do
			part(market, "CartWheel", V(0.4, 2.8, 2.8), at * C(s * 5.7, 1.4, 0), 0x7a5535, M.Wood, { shape = "Cylinder" })
			part(market, "CartPost", V(4.6, 0.25, 0.25), at * C(s * 5, 5.9, 0) * upright, 0xf2f4f7, M.Metal, { shape = "Cylinder" })
		end
		part(market, "CartRoof", V(12.6, 0.4, 7), at * C(0, 8.3, 0), color, M.Fabric)
		sign(part(market, "CartSign", V(11.6, 1.8, 0.3), at * C(0, 9.5, 2.6), color), info.Name)
		for k = -1, 1 do
			if food == "juice" then
				part(market, "Glass", V(1.3, 0.8, 0.8), at * C(k * 2, 4.3, 0) * upright, 0xd0243a, M.Glass, { shape = "Cylinder", collide = false, shadow = false, t = 0.15 })
			elseif food == "falafel" then
				part(market, "Ball", V(1, 1, 1), at * C(k * 1.5, 4.1, 0), 0x8a5a24, M.Sand, { shape = "Ball", collide = false, shadow = false })
			else
				part(market, "Slice", V(0.4, 1.7, 1.7), at * C(k * 2, 4.2, 0) * R(0, 60), k == 0 and 0x2f7a33 or 0xe0384a, nil, { shape = "Cylinder", collide = false, shadow = false })
			end
		end
		local spot = part(market, "FoodSpot", V(1, 0.4, 1), at * C(0, 3.9, 1.8), 0xffc83d, M.Neon, flat)
		B.priceTag(spot, 3)
		B.prompt(spot, "food", food)
	end
	kiosk(market, -52, -277, 180, "קונים ירקות מהחווה", 0x2f8a3c, "sell", nil, "למכור הכול")
	-- בדים צבעוניים ונורות מעל המעבר
	for i = 0, 7 do
		local x = -150 + i * 17
		part(market, "Shade", V(13, 0.12, 24), C(x, 14.5 + i % 2, -298.5) * R(i % 2 == 0 and 5 or -5, 0, i % 2 == 0 and 4 or -4), ({ 0xf2603f, 0xffc83d, 0x1fa3b5, 0xf4ead6 })[i % 4 + 1], M.Fabric, { collide = false })
		for k = 0, 4 do
			part(market, "Bulb", V(0.5, 0.5, 0.5), C(x + 8.5, 12.2 - (k == 2 and 0.8 or k % 4 ~= 0 and 0.5 or 0), -308 + k * 4.8), 0xffe2a0, M.Neon, { shape = "Ball", collide = false, shadow = false })
		end
	end
	for _, x in { -159, -21 } do
		for _, z in { -311, -287 } do
			pole(market, "ShadePole", x, z, 0.4, 15.5, 0.6, 0x7a5535, M.Wood)
		end
	end
	for i = 0, 5 do -- חביות ושקי תבלינים
		local x = -154 + i * 9
		disc(market, "Sack", x, 1.7, -342, 3.4, 2.6, 0xc9ad7c, M.Fabric)
		part(market, "Spice", V(3, 1.6, 3), C(x, 3, -342), ({ 0xd9a322, 0xb3341c, 0x6b3a1c, 0x7a8a2c, 0xe0683c, 0x8c2a1c })[i + 1], M.Sand, { shape = "Ball", collide = false })
	end
	for i, x in { -92, -78, -64, -50, -36 } do
		disc(market, "Table", x, 3, -342, 4.4, 0.3, 0xf2ece0, M.Marble)
		pole(market, "TableLeg", x, -342, 0.4, 3, 0.4, 0x3a4048, M.Metal)
		disc(market, "Parasol", x, 8.5, -342, 8, 0.25, i % 2 == 0 and 0x1fa3b5 or 0xf2603f, M.Fabric, { collide = false })
		pole(market, "ParasolPole", x, -342, 3, 8.5, 0.2, 0xf2f4f7, M.Metal, { collide = false })
		for _, dx in { -3.2, 3.2 } do
			disc(market, "Stool", x + dx, 1.9, -342, 1.6, 0.3, 0x8a6a42, M.Wood)
			pole(market, "StoolLeg", x + dx, -342, 0.4, 1.9, 0.3, 0x3a4048, M.Metal, { collide = false })
		end
	end
	for _, p in { { -156, -250 }, { -128, -248 }, { -60, -248 }, { -26, -250 }, { -26, -354 }, { -110, -354 }, { -154, -356 } } do
		kit.tree(p[1], p[2])
	end
	kiosk(market, -122, -246, 0, "משלוחים", 0xe0683c, "game", "delivery", "להתחיל משלוח")

	---------------------------------------------------------------- מגה אילת
	local mega = folder(city, "MegaShop", "Model")
	kit.hall(mega, 22, 158, -356, -266, 22, 0x1a1c2a, 0x23263a, 40)
	sign(box(mega, "Sign", 40, 140, 24, 38, -267, -265.6, 0x14121f), "מגה אילת", 0xffd35c)
	for i, y in { 23.2, 38.4 } do
		box(mega, "Neon", 38, 142, y, y + 0.6, -267.2, -265.2, i == 1 and 0xff3f8e or 0x26d9ff, M.Neon, flat)
	end
	for _, x in { 38, 141.4 } do
		box(mega, "Neon", x, x + 0.6, 23.2, 39, -267.2, -265.2, 0x9b4bff, M.Neon, flat)
	end
	for i, x in { 24, 62, 117.4, 155.4 } do
		box(mega, "NeonColumn", x, x + 0.6, 0.4, 22, -265.9, -265.2, i % 2 == 0 and 0xff3f8e or 0x26d9ff, M.Neon, flat)
	end
	for i, y in { 5, 12, 19 } do
		local color = ({ 0x26d9ff, 0xff3f8e, 0x9b4bff })[i]
		box(mega, "WallNeon", 23.2, 156.8, y, y + 0.3, -354.9, -354.6, color, M.Neon, flat)
		box(mega, "WallNeon", 23.05, 23.3, y, y + 0.3, -354, -268, color, M.Neon, flat)
		box(mega, "WallNeon", 156.7, 156.95, y, y + 0.3, -354, -268, color, M.Neon, flat)
	end
	for i = 0, 8 do -- רצפת אורות באמצע
		for k = 0, 3 do
			box(mega, "Tile", 63 + i * 6, 68.6 + i * 6, 0.5, 0.56, -324 + k * 6, -318.4 + k * 6, ({ 0x26d9ff, 0xff3f8e, 0x9b4bff, 0xffd35c })[(i + k) % 4 + 1], M.Neon, { collide = false, shadow = false, t = 0.45 })
		end
	end
	box(mega, "Ceiling", 23, 157, 21.4, 21.65, -355, -267, 0x14121f, nil, flat)
	part(mega, "DiscoBall", V(5, 5, 5), C(90, 17.4, -313), 0xe6ebf2, M.Metal, { shape = "Ball", r = 0.6 })
	pole(mega, "DiscoRod", 90, -313, 19.6, 22, 0.2, 0x8d959e, M.Metal, { collide = false })
	local order = {}
	for id, info in kit.Config.Items do
		order[info.Order] = id
	end
	for i, id in order do
		local back = i <= 6
		local x = 34 + ((i - 1) % 6) * 22.4
		local z = back and -344 or -290
		disc(mega, "Podium", x, 0.9, z, 8, 0.8, 0x2b2f42)
		disc(mega, "PodiumRing", x, 0.8, z, 8.5, 0.35, i % 2 == 0 and 0xff3f8e or 0x26d9ff, M.Neon, flat)
		if id == "fireworks" then
			for k = 0, 4 do
				local a = k * 1.257
				pole(mega, "Rocket", x + math.cos(a) * 1.4, z + math.sin(a) * 1.4, 1.6, 5, 0.6, ({ 0xf2603f, 0x26d9ff, 0xffd35c, 0xff3f8e, 0x9b4bff })[k + 1], nil, flat)
				part(mega, "RocketTip", V(0.8, 1.2, 0.8), C(x + math.cos(a) * 1.4, 5.2, z + math.sin(a) * 1.4), 0xffffff, nil, { shape = "Ball", collide = false, shadow = false })
			end
		else
			Wear.show(mega, id, C(x, 1.3, z) * R(0, (kit.Config.Items[id].Slot == "back" and 0 or 180) + (back and 20 or -15)))
		end
		local stand = part(mega, "Stand", V(2.2, 2.4, 0.5), C(x + 4.6, 1.7, z + 3.4) * R(-15), 0xffd35c)
		B.priceTag(stand, 4.6)
		B.prompt(stand, "item", id)
	end
	box(mega, "Parking", 20, 160, 0.36, 0.42, -260, -238, 0x4a4e55, M.Asphalt)
	for i = 0, 12 do
		box(mega, "Line", 24 + i * 11, 24.4 + i * 11, 0.42, 0.46, -258, -240, 0xffffff, nil, flat)
	end

	---------------------------------------------------------------- מטווח
	local range = folder(city, "Range", "Model")
	box(range, "Floor", 200, 292, 0.36, 0.46, -362, -268, 0xc7a676, M.Sand)
	box(range, "BackWall", 198, 294, 0.3, 18, -365, -362, 0x8a7258, M.Concrete)
	box(range, "SideWall", 198, 200, 0.3, 12, -362, -262, 0x8a7258, M.Concrete)
	box(range, "SideWall", 292, 294, 0.3, 12, -362, -262, 0x8a7258, M.Concrete)
	box(range, "Deck", 200, 292, 0.36, 0.7, -268, -246, 0x54463a, M.WoodPlanks)
	box(range, "Counter", 206, 286, 0.7, 3.6, -268, -266.6, 0x3a4030, M.WoodPlanks)
	box(range, "Roof", 200, 292, 12, 12.6, -270, -246, 0x3a4030, M.Metal)
	for x = 204, 288, 21 do
		pole(range, "Post", x, -247, 0.7, 12, 0.7, 0x2b2f28, M.Metal)
	end
	sign(box(range, "Sign", 222, 270, 12.8, 18.4, -247, -246, 0x3a4030), "מטווח אילת", 0xffc83d)
	for i = 0, 3 do
		box(range, "Berm", 206 + i * 22, 220 + i * 22, 0.4, 2, -318 - i % 2 * 14, -315 - i % 2 * 14, 0xa8875c, M.Sand)
	end
	local targets = folder(range, "Targets")
	for i = 0, 11 do
		local x, z, y = 210 + (i % 6) * 14.4, i < 6 and -304 or -340, i < 6 and 5 or 8
		pole(range, "TargetPole", x, z, 0.4, y, 0.3, 0x3a4048, M.Metal, { collide = false })
		part(range, "TargetBack", V(0.3, 5, 5), C(x, y, z - 0.35) * R(0, 90), 0xf2ece0, M.Wood, { shape = "Cylinder", shadow = false })
		part(targets, "Target" .. i + 1, V(0.4, 4.2, 4.2), C(x, y, z) * R(0, 90), 0x5a5f64, nil, { shape = "Cylinder" })
		part(range, "Bull", V(0.1, 1.3, 1.3), C(x, y, z + 0.24) * R(0, 90), 0xffffff, nil, { shape = "Cylinder", collide = false, shadow = false }).CanQuery = false
	end
	marker(points, "Range", C(246, 1, -258))
	kiosk(range, 246, -240, 0, "אימון ירי", 0x3a4030, "game", "range", "להתחיל אימון")

	---------------------------------------------------------------- פארק הקפיצות
	local park = folder(city, "JumpPark", "Model")
	box(park, "Floor", -294, -198, 0.36, 0.5, -522, -398, 0x3c8fc0, M.Rubber)
	local stops = folder(points, "Obby")
	local rainbow = { 0xf2603f, 0xffc83d, 0x5bbf5a, 0x26b8d9, 0x9b5bff, 0xff5fa2 }
	local x, y, z, n = -206, 1, -404, 0
	local dirX, dirZ = -1, 0
	local function step(dx, dy, dz, w, d, kind)
		x, y, z = x + dx, y + dy, z + dz
		n += 1
		local color = rainbow[n % #rainbow + 1]
		if kind == "disc" then
			disc(park, "Step", x, y, z, w, 1, color, nil)
		else
			box(park, "Step", x - w / 2, x + w / 2, y - 0.5, y + 0.5, z - d / 2, z + d / 2, color)
		end
		if n % 3 == 0 then
			pole(park, "StepPole", x, z, 0.4, y - 0.5, 0.9, 0xe9ecef, M.Metal, { shadow = false })
		end
	end
	local count = 0
	local function rest()
		count += 1
		disc(park, "Flag", x, y + 0.62, z, 6, 0.3, 0xffffff, M.Neon, { collide = false, shadow = false, t = 0.2 })
		marker(stops, tostring(count), C(x, y + 3, z))
	end
	disc(park, "Start", x, 0.9, z, 12, 0.8, 0x2b2f38)
	-- קטע 1: עיגולים לאורך הצד הדרומי
	for i = 1, 9 do
		step(-8.6, 1.4, i % 2 == 0 and 2.5 or -2.5, 5, 5, "disc")
	end
	rest()
	-- קטע 2: קורות צרות צפונה
	for i = 1, 8 do
		step(i % 2 == 0 and 3 or -3, 1.2, -12.5, 2.4, 7.5)
	end
	rest()
	-- קטע 3: קוביות קטנות מזרחה
	for i = 1, 9 do
		step(7.6, i % 3 == 0 and 3.2 or 0.8, i % 2 == 0 and 4 or -4, 3.4, 3.4)
	end
	rest()
	-- קטע 4: סולם מסתובב לפסגה
	local cx, cz = x, z + 19
	for i = 0, 11 do
		local a = i * 0.62
		local nx, nz = cx + math.sin(a) * 11, cz - math.cos(a) * 11
		step(nx - x, i == 0 and 1 or 2.2, nz - z, 4.6, 4.6, i % 2 == 0 and "disc" or nil)
	end
	-- הפסגה
	x, z, y = cx, cz, y + 2
	disc(park, "Summit", x, y, z, 13, 1, 0xffc83d, M.Metal)
	pole(park, "SummitPole", x, z, 0.4, y - 0.5, 3, 0xf4f5f7, M.Metal)
	for i = 0, 1 do
		disc(park, "CupBase", x, y + 1 + i, z, 3 - i * 1.2, 1, 0xe8b730, M.Metal, { collide = false })
	end
	part(park, "Cup", V(3.4, 3.4, 3.4), C(x, y + 4.2, z), 0xffd35c, M.Neon, { shape = "Ball", collide = false })
	count += 1
	marker(stops, tostring(count), C(x, y + 3, z))
	sign(box(park, "Sign", -224, -200, 9, 13, -396.4, -395.8, 0x9b5bff), "פארק הקפיצות")
	for _, px in { -222, -202 } do
		pole(park, "SignPost", px, -396.4, 0.3, 9, 0.6, 0xf4f5f7, M.Metal)
	end
	kiosk(park, -204, -412, 90, "מסלול קפיצות", 0x9b5bff, "game", "obby", "להתחיל")

	---------------------------------------------------------------- שכונת וילות
	local homes = folder(city, "Villas", "Model")
	local function villa(hx, hz, yaw, wall, accent)
		local at = C(hx, 0.36, hz) * R(0, yaw)
		local function p(name, size, cf, color, material, extra)
			return part(homes, name, size, at * cf, color, material, extra)
		end
		p("Lawn", V(62, 0.14, 50), C(0, 0.05, 0), 0x6f8c46, M.Grass)
		p("House", V(34, 12, 20), C(-8, 6, -10), wall, M.Plaster)
		p("Upper", V(22, 10, 16), C(-12, 17, -11), wall, M.Plaster)
		p("Slab", V(36, 0.8, 22), C(-8, 12.2, -10), 0xf2ece0, M.Concrete)
		p("TopSlab", V(25, 0.8, 19), C(-12, 22.3, -11), 0xf2ece0, M.Concrete)
		p("Glass", V(15, 8, 0.4), C(-13, 5, 0.1), 0x2f4450, nil, { r = 0.32, shadow = false })
		p("Glass", V(16, 6, 0.4), C(-12, 17, -2.9), 0x2f4450, nil, { r = 0.32, shadow = false })
		for i = -1, 1 do
			p("Frame", V(0.25, 8, 0.5), C(-13 + i * 5, 5, 0.15), 0xf2f4f7, M.Metal, flat)
		end
		p("Rail", V(11, 2.4, 0.2), C(3.5, 13.8, -0.4), 0x9fc3cc, M.Glass, { t = 0.5, shadow = false })
		p("Door", V(4, 7.4, 0.5), C(-1, 3.7, 0.15), accent, M.WoodPlanks)
		p("Porch", V(8, 0.5, 6), C(-1, 8.4, 2.6), 0xf2ece0, M.Concrete)
		p("Garage", V(9.4, 7.6, 0.4), C(4.3 + 0.2, 3.8, 0.15) * C(0.6, 0, 0), 0xc9ced2, M.Metal)
		p("Drive", V(10, 0.1, 25), C(5, 0.16, 12.6), 0x8f8b84, M.Concrete, flat)
		p("PoolEdge", V(17, 0.6, 13), C(20, 0.3, -9), 0xf7f3ea, M.Marble)
		p("Pool", V(15, 0.3, 11), C(20, 0.55, -9), 0x35c4dd, M.Glass, { t = 0.1, shadow = false })
		for i = 0, 1 do
			p("Bed", V(2.2, 0.35, 5), C(15 + i * 5, 0.9, 2), 0xffffff, M.Fabric)
		end
		p("SolarTank", V(4, 1.7, 1.7), C(-16, 24, -13), 0xdfe1e0, M.Metal, { shape = "Cylinder", collide = false })
		p("SolarPanel", V(4, 0.2, 4.4), C(-16, 23.4, -9.6) * R(30), 0x18222e, nil, { r = 0.25, collide = false })
		for _, s in { -1, 1 } do
			p("Hedge", V(1.6, 3, 50), C(s * 30.4, 1.5, 0), 0x4d6638, M.LeafyGrass)
		end
		p("Hedge", V(60, 3, 1.6), C(0, 1.5, -24.4), 0x4d6638, M.LeafyGrass)
		p("Mailbox", V(1, 1.2, 1.8), C(-24, 3, 23), accent, M.Metal)
		p("MailPost", V(0.3, 2.6, 0.3), C(-24, 1.3, 23), 0x3a4048, M.Metal)
		local t = at * C(-22, 0, 14)
		kit.tree(t.X, t.Z)
	end
	villa(-128, -424, 0, 0xf7f3ea, 0x14788c)
	villa(-52, -424, 0, 0xead9bd, 0x8a5a3a)
	villa(-128, -496, 180, 0xe8d6bb, 0xb5623f)
	villa(-52, -496, 180, 0xf4f5f2, 0x3b4a5a)
	-- גן שעשועים בין הבתים
	box(homes, "PlayFloor", -106, -74, 0.4, 0.5, -470, -450, 0xe08a4a, M.Rubber)
	box(homes, "Tower", -102, -96, 6, 6.5, -463, -457, 0xf2603f)
	for _, p in { { -101.6, -462.6 }, { -96.4, -462.6 }, { -101.6, -457.4 }, { -96.4, -457.4 } } do
		pole(homes, "TowerPost", p[1], p[2], 0.4, 11, 0.4, 0x1fa3b5, M.Metal)
	end
	box(homes, "TowerRoof", -103, -95, 11, 11.5, -464, -456, 0xffc83d)
	part(homes, "Slide", V(13, 0.4, 3), C(-90.4, 3.4, -460) * R(0, 0, -27), 0xffc83d)
	for i = 0, 5 do
		box(homes, "Ladder", -104.4 + i * 0.35, -104 + i * 0.35, 0.9 + i, 1.2 + i, -461.5, -458.5, 0x1fa3b5, M.Metal)
	end
	for _, sx in { -86, -76 } do
		pole(homes, "SwingPost", sx, -453, 0.4, 9, 0.4, 0x5bbf5a, M.Metal)
	end
	box(homes, "SwingBar", -86, -76, 8.8, 9.2, -453.2, -452.8, 0x5bbf5a, M.Metal)
	for _, sx in { -83, -79 } do
		box(homes, "SwingSeat", sx - 0.9, sx + 0.9, 2.2, 2.4, -453.5, -452.5, 0x2b2f38)
		for _, s in { -0.8, 0.8 } do
			box(homes, "SwingRope", sx + s - 0.05, sx + s + 0.05, 2.4, 8.8, -453.05, -452.95, 0x8d959e, M.Metal, flat)
		end
	end
	kit.bench(-98, -447, 180)
	kit.bench(-82, -447, 180)

	---------------------------------------------------------------- אצטדיון
	local stadium = folder(city, "Stadium", "Model")
	for i = 0, 9 do
		box(stadium, "Grass", 34 + i * 11.2, 45.2 + i * 11.2, 0.36, 0.5, -496, -426, i % 2 == 0 and 0x4d8a3a or 0x579a42, M.Grass)
	end
	local function line(x0, x1, z0, z1)
		box(stadium, "Line", x0, x1, 0.5, 0.54, z0, z1, 0xffffff, nil, flat)
	end
	line(38, 142, -493.2, -492.8)
	line(38, 142, -429.2, -428.8)
	for _, lx in { 38, 90, 142 } do
		line(lx - 0.2, lx + 0.2, -493, -429)
	end
	for i = 0, 23 do
		part(stadium, "Circle", V(2.7, 0.04, 0.4), C(90, 0.52, -461) * R(0, i * 15) * C(0, 0, 10), 0xffffff, nil, flat)
	end
	for s, gx in { [-1] = 38, [1] = 142 } do
		line(gx - s * 14 - 0.2, gx - s * 14 + 0.2, -477, -445)
		line(math.min(gx, gx - s * 14), math.max(gx, gx - s * 14), -477.2, -476.8)
		line(math.min(gx, gx - s * 14), math.max(gx, gx - s * 14), -445.2, -444.8)
		for _, gz in { -470, -452 } do
			pole(stadium, "GoalPost", gx, gz, 0.4, 8.4, 0.5, 0xffffff, M.Metal)
		end
		box(stadium, "GoalBar", gx - 0.25, gx + 0.25, 8, 8.5, -470, -452, 0xffffff, M.Metal)
		box(stadium, "Net", gx + s * 5 - 0.1, gx + s * 5 + 0.1, 0.4, 8, -470, -452, 0xf2f4f7, M.Fabric, { t = 0.6, shadow = false })
		for _, gz in { -470, -452 } do
			box(stadium, "Net", math.min(gx, gx + s * 5), math.max(gx, gx + s * 5), 0.4, 8, gz - 0.1, gz + 0.1, 0xf2f4f7, M.Fabric, { t = 0.6, shadow = false })
		end
		part(points, s < 0 and "GoalWest" or "GoalEast", V(4, 8, 17.6), C(gx + s * 2.8, 4.4, -461), 0xffffff, nil, { t = 1, collide = false, shadow = false }).CanQuery = false
	end
	for _, side in { { -504, -1 }, { -418, 1 } } do -- יציעים
		for i = 0, 4 do
			local z0 = side[1] + side[2] * i * 3
			box(stadium, "Step", 44, 136, 0.36, 2 + i * 1.8, z0 - 1.5, z0 + 1.5, 0xb9bec4, M.Concrete)
			for k = 0, 7 do
				box(stadium, "Seats", 45 + k * 11.4, 55 + k * 11.4, 2 + i * 1.8, 2.9 + i * 1.8, z0 - 0.7, z0 + 0.7, (i + k) % 2 == 0 and 0x1fa3b5 or 0xf2603f)
			end
		end
	end
	for _, p in { { 26, -508 }, { 154, -508 }, { 26, -412 }, { 154, -412 } } do
		pole(stadium, "LightPole", p[1], p[2], 0.3, 34, 1, 0x8d959e, M.Metal)
		local head = part(stadium, "LightHead", V(9, 5, 0.8), B.lookAt(V(p[1], 35, p[2]), V(90, 0, -461)), 0xffffff, M.Neon)
		local lamp = roblox.Instance.new("SpotLight")
		lamp.Range, lamp.Angle, lamp.Brightness, lamp.Face = 60, 80, 2, roblox.Enum.NormalId.Front
		lamp.Parent = head
	end
	sign(box(stadium, "Sign", 62, 118, 12, 18, -404.4, -403.6, 0x14788c), "אצטדיון אילת")
	for _, px in { 64, 116 } do
		pole(stadium, "SignPost", px, -404, 0.3, 12, 0.9, 0x8d959e, M.Metal)
	end
	local ball = part(stadium, "Ball", V(3, 3, 3), C(90, 2.2, -461), 0xffffff, nil, { shape = "Ball" })
	ball.CustomPhysicalProperties = roblox.PhysicalProperties.new(0.15, 0.4, 0.75)

	---------------------------------------------------------------- מגדלים, מרוץ, קהילה
	kit.tower(226, -494, 44, 32, 9, 0xf4ead6, 0x26b8d9, "מגדלי הצפון")
	kit.tower(272, -430, 36, 30, 7, 0xe9d3b0, 0x9a5b3c)
	kit.tower(218, -428, 34, 28, 5, 0xf1e6d4, 0x3b7f8c)
	local race = folder(city, "Race", "Model")
	for _, side in { -553, -527 } do
		pole(race, "ArchPost", 90, side, 0, 17, 1.4, 0xf2f4f7, M.Metal)
	end
	local arch = box(race, "Arch", 89, 91, 15, 21, -554, -526, 0x17181b)
	sign(arch, "מרוץ אילת", 0xffc83d, "Right")
	sign(arch, "מרוץ אילת", 0xffc83d, "Left")
	for i = 0, 27 do
		for k = 0, 1 do
			box(race, "Check", 88 + k * 2, 90 + k * 2, 0.12, 0.18, -552 + i * 0.86, -551.14 + i * 0.86, (i + k) % 2 == 0 and 0xffffff or 0x17181b, nil, flat)
		end
	end
	local gates = folder(points, "Race")
	for i, p in { { 90, -540 }, { 0, -540 }, { -180, -540 }, { -180, -380 }, { -180, -220 }, { 0, -220 }, { 180, -220 }, { 180, -380 }, { 180, -540 }, { 90, -540 } } do
		marker(gates, tostring(i), C(p[1], 3, p[2]))
	end
	kiosk(race, 74, -521, 0, "מרוץ", 0xc8202a, "game", "race", "להירשם למרוץ")
	for _, p in { { -196, -536 }, { -196, -532 }, { 196, -536 }, { 196, -532 }, { -196, -224 }, { 196, -224 } } do
		for i = 0, 2 do
			disc(race, "Tyre", p[1], 0.8 + i * 1.1, p[2], 3.4, 1, i == 1 and 0xf2f4f7 or 0x1d1e21, M.Rubber)
		end
	end
	-- דיג על המזח
	local docks = folder(city, "Fishing", "Model")
	for i, p in { { -230, 150 }, { -230, 190 }, { 184, 130 }, { 184, 205 } } do
		part(docks, "Bucket", V(1.6, 1.5, 1.5), C(p[1], 1.8, p[2]) * upright, 0x1fa3b5, M.Metal, { shape = "Cylinder" })
		part(docks, "Rod", V(5.5, 0.14, 0.14), C(p[1] + 1, 3.6, p[2]) * R(0, i <= 2 and 0 or 180, 52), 0x7a5535, M.Wood, { shape = "Cylinder", collide = false })
		local spot = part(docks, "FishSpot", V(1, 0.2, 1), C(p[1], 2.7, p[2]), 0xffc83d, M.Neon, flat)
		press(spot, "game", "fish", "דיג", "לזרוק חכה")
	end
	-- שלט קהילה בכיכר. ברובלוקס אסור לכתוב קישור בתוך המשחק, רק להפנות לעמוד המשחק
	local board = folder(city, "Community", "Model")
	sign(box(board, "Board", 129, 143, 4, 11, 36, 36.6, 0x3b3f9e), "הצטרפו לשרת הקהילה!\nהקישור בעמוד המשחק", 0xffffff, "Front")
	sign(box(board, "BoardBack", 129, 143, 4, 11, 36.6, 37, 0x3b3f9e), "שרת הקהילה של אילת סיטי")
	box(board, "Trim", 128.6, 143.4, 11, 11.5, 35.8, 37.2, 0xffc83d, M.Neon, flat)
	for _, px in { 130, 142 } do
		pole(board, "Post", px, 36.4, 0.3, 4, 0.6, 0xf2f4f7, M.Metal)
	end

	---------------------------------------------------------------- מחנה במדבר
	local camp = folder(city, "Camp", "Model")
	for i, tx in { -110, -84, -58 } do
		local color = ({ 0x8c2a1c, 0x3a2f2a, 0xb98a56 })[i]
		part(camp, "Tent", V(20, 8, 9), C(tx, 4, -590.5), color, M.Fabric, { wedge = true })
		part(camp, "Tent", V(20, 8, 9), C(tx, 4, -581.5) * R(0, 180), color, M.Fabric, { wedge = true })
		box(camp, "Rug", tx - 7, tx + 7, 0, 0.12, -576, -570, i % 2 == 0 and 0xb3341c or 0x1b3a8a, M.Fabric, flat)
	end
	for i = 0, 7 do
		part(camp, "FireStone", V(1.4, 1.2, 1.4), C(-84, 0.4, -563) * R(0, i * 45) * C(0, 0, 3), 0x6f655a, M.Rock, { shape = "Ball" })
	end
	for i = 0, 2 do
		part(camp, "Log", V(4, 0.7, 0.7), C(-84, 0.6, -563) * R(0, i * 60), 0x5b3f27, M.Wood, { shape = "Cylinder" })
	end
	local fire = part(camp, "Fire", V(2.4, 3, 2.4), C(-84, 1.9, -563), 0xff8a2a, M.Neon, { shape = "Ball", collide = false, shadow = false, t = 0.3 })
	local glow = roblox.Instance.new("Fire")
	glow.Size, glow.Heat = 7, 9
	glow.Parent = fire
	local function camel(cx, cz, yaw)
		local at = C(cx, 0, cz) * R(0, yaw)
		local fur = 0xc49a62
		local function p(size, cf, color, shape, material)
			part(camp, "Camel", size, at * cf, color or fur, material or M.Sand, { shape = shape, collide = false })
		end
		p(V(3, 3, 7), C(0, 6, 0), fur, "Ball")
		p(V(2.4, 2.6, 5.6), C(0, 6, 0))
		p(V(2, 2.6, 2.6), C(0, 7.6, 0.4), fur, "Ball")
		p(V(2.6, 0.5, 3), C(0, 7.7, 0.4), 0xb3341c, nil, M.Fabric)
		p(V(1.1, 4.4, 1.1), C(0, 7.6, -3.7) * R(-28))
		p(V(1.2, 1.3, 2.4), C(0, 9.7, -5.4) * R(-10))
		p(V(0.9, 0.7, 1), C(0, 9.3, -6.6), 0xa87e4c)
		for _, s in { -1, 1 } do
			p(V(0.3, 0.6, 0.2), C(s * 0.5, 10.6, -4.7))
			for _, lz in { -2, 2 } do
				p(V(0.7, 4.8, 0.7), C(s * 0.8, 2.6, lz))
				p(V(0.9, 0.4, 1.1), C(s * 0.8, 0.2, lz - 0.1), 0x6b5236)
			end
		end
	end
	camel(-128, -566, 40)
	camel(-40, -568, -60)
	for i = 1, 40 do -- אבנים ושיחים
		local px, pz = rnd(-310, 310), rnd(-612, -558)
		if px < -140 or px > -28 then
			if i % 4 == 0 then
				kit.tree(px, pz, 0.8)
			else
				local s = rnd(1.5, 4.5)
				part(nature, "Boulder", V(s * 1.5, s, s * 1.2), C(px, s * 0.2, pz) * R(0, rnd(0, 360)), i % 3 == 0 and 0xa9694a or 0x9c8062, M.Rock, { shape = "Ball" })
			end
		end
	end

	---------------------------------------------------------------- עצים, דקלים ותאורה
	for _, pz in { -240, -275, -310, -345, -400, -435, -470, -505 } do
		kit.palm(-15.5, pz)
		kit.tree(17, pz, 0.8)
	end
	for _, tx in { -186 - 9, 195 } do
		for pz = -250, -510, -40 do
			if math.abs(pz + 380) > 22 then
				kit.tree(tx - 2 * math.sign(tx), pz, 0.75)
			end
		end
	end
	for _, pz in { -255, -300, -345, -415, -460, -505 } do
		kit.lamp(-14, pz, 1)
		kit.lamp(14, pz, -1)
	end
	for _, px in { -270, -230, -140, -90, -40, 40, 90, 140, 230, 270 } do
		kit.lamp(px, -367, -1)
	end
	-- יעדים למשלוחים: מקום על המדרכה ליד הכתובת
	local drops = folder(points, "Deliveries")
	for _, d in { { "מלון גלי האלמוג", -246, 33 }, { "מלון שקיעה אדומה", 246, 32 }, { "מלון המפרץ", 222, -97 }, { "מלון חוף התמרים", 130, -148 }, { "קניון אילת", 76, -84 },
		{ "חנות הרכבים", 90, -4 }, { "תחנת המשטרה", -125, 6 }, { "בר החוף", -188, 97 }, { "המרינה", 184, 100 }, { "תחנת דלק", 262, -20 }, { "אצטדיון אילת", 90, -400 },
		{ "וילה בשכונה", -52, -398 }, { "המטווח", 270, -242 }, { "מגדלי הצפון", 226, -470 } } do
		marker(drops, d[1], C(d[2], 3, d[3]))
	end
end
