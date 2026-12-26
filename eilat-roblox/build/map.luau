-- המפה של אילת. ציר X = מזרח, ציר Z = דרום (לים). הקרקע ב-y=0
local roblox = require("@lune/roblox")
local B = require("./parts")
local Land = require("../src/Land")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local M = Enum.Material
local C, V, R = CFrame.new, Vector3.new, B.R
local part, sign, folder = B.part, B.sign, B.folder

-- מספרים אקראיים קבועים, כדי שכל בנייה תצא זהה
local seed = 7
local function rnd(a, b)
	seed = (seed * 16807) % 2147483647
	return a + (b - a) * (seed / 2147483647)
end

return function(workspace)
	local map = folder(workspace, "Map")
	local ground = folder(map, "Ground")
	local city = folder(map, "City")
	local nature = folder(map, "Nature")
	local beach = folder(map, "Beach")
	local points = folder(map, "Points")

	local function box(parent, name, x0, x1, y0, y1, z0, z1, color, material, extra)
		return part(parent, name, V(x1 - x0, y1 - y0, z1 - z0),
			C((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material, extra)
	end
	local function marker(parent, name, cf)
		return part(parent, name, V(4, 1, 4), cf, 0xffffff, nil, { t = 1, collide = false, shadow = false })
	end

	---------------------------------------------------------------- קרקע וכבישים
	box(ground, "Desert", -330, 330, -4, 0, -620, 118, 0xd9b585, M.Sand)
	for _, x in { -180, 0, 180 } do
		box(ground, "Road", x - 12, x + 12, 0, 0.1, -552, 82, 0x44464a, M.Asphalt)
		for z = -527, 60, 14 do
			if math.abs(z + 60) > 14 and math.abs(z + 220) > 14 and math.abs(z + 380) > 14 then
				box(ground, "Dash", x - 0.3, x + 0.3, 0.1, 0.16, z - 3, z + 3, 0xf4f1e6, nil, { collide = false, shadow = false })
			end
		end
	end
	for _, z in { -540, -380, -220, -60, 70 } do
		box(ground, "Road", -320, 320, 0, 0.12, z - 12, z + 12, 0x44464a, M.Asphalt)
		for x = -310, 310, 14 do
			if math.abs(x) > 16 and math.abs(math.abs(x) - 180) > 16 then
				box(ground, "Dash", x - 3, x + 3, 0.12, 0.18, z - 0.3, z + 0.3, 0xf4f1e6, nil, { collide = false, shadow = false })
			end
		end
	end
	local paint = { collide = false, shadow = false }
	for _, x in { -180, 0, 180 } do -- מעברי חציה וקווי עצירה בכל צומת
		for _, z in { 54, -44, -76, -204, -236, -364, -396, -524 } do
			for i = -4, 4 do
				box(ground, "Zebra", x + i * 2.5 - 0.7, x + i * 2.5 + 0.7, 0.1, 0.17, z - 2.5, z + 2.5, 0xffffff, nil, paint)
			end
		end
		for _, z in { { 48.5, 1 }, { -38.5, -1 }, { -81.5, 1 }, { -198.5, -1 }, { -241.5, 1 }, { -358.5, -1 }, { -401.5, 1 }, { -518.5, -1 } } do
			local x0 = z[2] > 0 and x + 1 or x - 11
			box(ground, "StopLine", x0, x0 + 10, 0.1, 0.17, z[1] - 0.4, z[1] + 0.4, 0xffffff, nil, paint)
		end
	end
	-- שחיקה: פסי צמיגים כהים, טלאים, מכסי ביוב וקווי שוליים
	for _, x in { -180, 0, 180 } do
		for _, z in { { -518, -402 }, { -358, -242 }, { -200, -82 }, { -38, 48 } } do
			for _, dx in { -7.6, -4.2, 4.2, 7.6 } do
				box(ground, "Track", x + dx - 0.7, x + dx + 0.7, 0.1, 0.13, z[1], z[2], 0x303236, M.Asphalt, { collide = false, shadow = false, t = 0.78 })
			end
			for _, dx in { -10.8, 10.8 } do
				box(ground, "EdgeLine", x + dx - 0.15, x + dx + 0.15, 0.1, 0.15, z[1], z[2], 0xd9d6cc, M.Asphalt, paint)
			end
		end
	end
	for _, z in { -540, -380, -220, -60, 70 } do
		for _, x in { { -320, -196 }, { -164, -16 }, { 16, 164 }, { 196, 320 } } do
			for _, dz in { -7.6, -4.2, 4.2, 7.6 } do
				box(ground, "Track", x[1], x[2], 0.12, 0.15, z + dz - 0.7, z + dz + 0.7, 0x303236, M.Asphalt, { collide = false, shadow = false, t = 0.78 })
			end
			for _, dz in { -10.8, 10.8 } do
				box(ground, "EdgeLine", x[1], x[2], 0.12, 0.17, z + dz - 0.15, z + dz + 0.15, 0xd9d6cc, M.Asphalt, paint)
			end
		end
	end
	for i = 1, 34 do
		local along, across = rnd(-190, 45), rnd(-8, 8)
		local road = ({ -180, 0, 180 })[i % 3 + 1]
		if math.abs(along + 60) > 26 then
			if i % 3 == 0 then
				part(ground, "Manhole", V(0.06, 2.4, 2.4), C(road + across, 0.13, along) * R(0, 0, 90), 0x54565a, M.DiamondPlate, { shape = "Cylinder", collide = false, shadow = false })
			else
				part(ground, "Patch", V(rnd(2, 5), 0.05, rnd(3, 9)), C(road + across, 0.115, along) * R(0, rnd(-4, 4)), i % 2 == 0 and 0x36383c or 0x525458, M.Asphalt, paint)
			end
		end
	end
	local blocks = { { -300, -192 }, { -168, -12 }, { 12, 168 }, { 192, 300 } }
	for _, x in blocks do
		for _, z in { { -528, -392 }, { -368, -232 }, { -208, -72 }, { -48, 58 } } do
			box(ground, "Sidewalk", x[1], x[2], 0, 0.3, z[1], z[2], 0xb8b0a2, M.Pavement)
			box(ground, "Paving", x[1] + 6, x[2] - 6, 0.3, 0.36, z[1] + 6, z[2] - 6, 0xcbbd9f, M.Pavement)
			for _, side in { x[1], x[2] } do
				-- אבן שפה מבטון. צבועה רק ליד הצומת (אדום-לבן) ולאורך הרחוב הראשי (כחול-לבן)
				box(ground, "Curb", side - 0.3, side + 0.3, 0, 0.37, z[1], z[2], 0xa9a59c, M.Concrete, paint)
				local n = 0
				for zz = z[1], z[2] - 4, 8 do
					n += 1
					local corner = zz < z[1] + 16 or zz > z[2] - 20
					if math.abs(side) < 290 and (corner or math.abs(side) == 12) then
						box(ground, "Curb", side - 0.32, side + 0.32, 0, 0.39, zz, math.min(zz + 4, z[2]), corner and 0xb03a30 or 0x3b679c, M.Concrete, paint)
					end
				end
			end
			for _, side in { z[1], z[2] } do
				box(ground, "Curb", x[1], x[2], 0, 0.37, side - 0.3, side + 0.3, 0xa9a59c, M.Concrete, paint)
			end
		end
	end

	---------------------------------------------------------------- חוף וים
	box(beach, "Promenade", -330, 330, 0, 0.4, 82, 97, 0xcfc2a6, M.Pavement)
	for x = -324, 324, 24 do
		box(beach, "Wave", x, x + 12, 0.4, 0.46, 88, 91, 0x4f8f98, M.Pavement, { shadow = false })
	end
	-- שיפוע החול לתוך המים. הצד הגבוה של טריז הוא +Z ולכן מסובבים
	part(beach, "Slope", V(660, 14, 56), C(0, -7, 146) * R(0, 180), 0xd6b382, M.Sand, { wedge = true })
	-- חול רטוב בקו המים, וקצף גלים שהלקוח מזיז
	part(beach, "WetSand", V(660, 0.1, 10), C(0, -1.05, 122.4) * R(14.04), 0xa98d63, M.Sand, { collide = false, shadow = false })
	local foam = folder(beach, "Foam")
	for i = 0, 27 do
		local x = -318 + i * 23.6
		if math.abs(x + 230) > 10 and math.abs(x - 184) > 10 then
			local p = part(foam, "Foam", V(24.5, 0.08, rnd(0.7, 1.7)), C(x, -1.9, 126 + rnd(-0.8, 0.8)) * R(6, rnd(-2.5, 2.5)), 0xf4f8f8, M.Sand, { collide = false, shadow = false, t = 0.25 })
			p:SetAttribute("Phase", rnd(0, 6.28))
		end
	end
	for i = 1, 26 do -- אבנים וצדפים על החול
		local x, s = rnd(-320, 320), rnd(0.5, 1.6)
		part(beach, "Pebble", V(s * 1.4, s * 0.7, s), C(x, 0.1, rnd(99, 116)) * R(0, rnd(0, 360)), i % 3 == 0 and 0x8d7a66 or 0xb7a184, M.Rock, { shape = "Ball", collide = false, shadow = false })
	end
	box(beach, "SeaFloor", -330, 330, -20, -14, 118, 560, 0xd8c08e, M.Sand)
	box(map, "SeaPreview", -330, 330, -2.4, -2, 118, 560, 0x1b9bb5, M.Glass, { t = 0.25, collide = false, shadow = false })

	local bright = { 0xc9573f, 0x2f8f9c, 0xd9a83a, 0xe6e3da }
	for i, x in { -290, -262, -120, -92, -64, -36, 30, 58, 114, 142, 260, 288 } do
		local color = bright[i % #bright + 1]
		local z = 106 + (i % 3) * 3
		part(beach, "Pole", V(8, 0.28, 0.28), C(x, 4, z) * R(0, 0, 90), 0x8a6a48, M.Wood, { shape = "Cylinder" })
		-- שמשיות קש ובד בצורת חרוט
		local straw = i % 3 ~= 0
		for k = 0, 7 do
			local a, b = k * math.pi / 4, (k + 1) * math.pi / 4
			B.triangle(function(name, size, cf, c, material)
				part(beach, name, size, cf, c, material, { wedge = true, collide = false })
			end, "Umbrella", V(x, 8, z), V(x + math.cos(a) * 4.8, 5.9, z + math.sin(a) * 4.8), V(x + math.cos(b) * 4.8, 5.9, z + math.sin(b) * 4.8),
				straw and 0.3 or 0.08, straw and (k % 2 == 0 and 0xb1935c or 0xa58850) or (k % 2 == 0 and color or 0xf0ede4), straw and M.Grass or M.Fabric)
		end
		for _, dx in { -3, 3 } do
			part(beach, "Bed", V(2.2, 0.3, 5), C(x + dx, 0.9, z), 0xffffff, M.Fabric)
			part(beach, "BedBack", V(2.2, 0.3, 2.2), C(x + dx, 1.5, z - 3) * R(40), color, M.Fabric)
		end
	end
	-- סוכות מציל
	for _, x in { -150, 0, 230 } do
		for _, d in { { -2.5, -2.5 }, { 2.5, -2.5 }, { -2.5, 2.5 }, { 2.5, 2.5 } } do
			box(beach, "Leg", x + d[1] - 0.3, x + d[1] + 0.3, 0, 7, 111 + d[2] - 0.3, 111 + d[2] + 0.3, 0xf2f4f7, M.Wood)
		end
		box(beach, "Deck", x - 4, x + 4, 7, 7.5, 107, 115, 0xc99a63, M.WoodPlanks)
		box(beach, "Hut", x - 3, x + 3, 7.5, 12, 108, 112, 0xff6b4a, M.WoodPlanks)
		box(beach, "Roof", x - 4.5, x + 4.5, 12, 12.6, 106.5, 115.5, 0xf2f4f7, M.WoodPlanks)
		local s = box(beach, "Sign", x - 3, x + 3, 12.6, 14.6, 106.8, 107.2, 0xf2f4f7)
		sign(s, "מציל", 0xd8351f, "Front")
	end
	-- מזח ומצפה תת-ימי
	box(beach, "Pier", -234, -226, 0.2, 1, 97, 232, 0xb98a56, M.WoodPlanks)
	for z = 110, 225, 14 do
		for _, x in { -233, -227 } do
			box(beach, "Pile", x - 0.5, x + 0.5, -14, 3.6, z - 0.5, z + 0.5, 0x7d5b39, M.Wood)
		end
	end
	for _, x in { -233.6, -226.4 } do
		box(beach, "Rail", x - 0.15, x + 0.15, 3.2, 3.6, 104, 226, 0xf2f4f7, M.Wood)
	end
	local tower = C(-230, 0, 246)
	part(beach, "Platform", V(1.2, 40, 40), tower * C(0, 0.5, 0) * R(0, 0, 90), 0xe9e4d8, M.Concrete, { shape = "Cylinder" })
	part(beach, "Column", V(48, 12, 12), tower * C(0, 10, 0) * R(0, 0, 90), 0xf5f5f2, nil, { shape = "Cylinder" })
	part(beach, "Gallery", V(6, 24, 24), tower * C(0, 32, 0) * R(0, 0, 90), 0x5fc7d8, M.Glass, { shape = "Cylinder", t = 0.2 })
	part(beach, "GalleryBase", V(1.5, 26, 26), tower * C(0, 28.5, 0) * R(0, 0, 90), 0xf5f5f2, nil, { shape = "Cylinder" })
	part(beach, "GalleryTop", V(1.5, 26, 26), tower * C(0, 35.5, 0) * R(0, 0, 90), 0xff6b4a, nil, { shape = "Cylinder" })
	part(beach, "Mast", V(12, 0.7, 0.7), tower * C(0, 42, 0) * R(0, 0, 90), 0xf5f5f2, M.Metal, { shape = "Cylinder" })
	local arch = box(beach, "ArchTop", -237, -223, 9, 13, 98, 99.5, 0x14788c)
	sign(arch, "המצפה התת-ימי", 0xffffff, "Front")
	box(beach, "ArchL", -237, -235.6, 0.4, 9, 98, 99.5, 0x14788c)
	box(beach, "ArchR", -224.4, -223, 0.4, 9, 98, 99.5, 0x14788c)
	-- שונית אלמוגים
	local coral = { 0xff5d73, 0xff9a3d, 0xb45cff, 0xffd23d, 0x35d0a5 }
	for i = 1, 60 do
		local x, z = rnd(-300, -150), rnd(180, 320)
		if math.abs(x + 230) > 24 or math.abs(z - 246) > 24 then
			local s = rnd(2, 5)
			part(nature, "Coral", V(s, s, s), C(x, -14 + s * 0.3, z), coral[i % #coral + 1], M.Slate, { shape = "Ball" })
			part(nature, "CoralArm", V(0.7, s * 1.6, 0.7), C(x + 1, -13 + s * 0.6, z) * R(rnd(-25, 25), 0, rnd(-25, 25)), coral[(i + 2) % #coral + 1], M.Slate)
		end
	end
	-- מרינה
	box(beach, "Marina", 180, 188, 0.2, 1, 97, 220, 0xb98a56, M.WoodPlanks)
	for i, z in { 142, 168, 194, 216 } do
		for _, side in { -1, 1 } do
			local at = C(184 + side * 17, -1.2, z) * R(0, side * -90)
			local trim = bright[(i + side) % 3 + 1]
			box(beach, "Finger", 184 + math.min(side * 4, side * 26), 184 + math.max(side * 4, side * 26), 0.2, 0.8, z + 6, z + 8, 0xb98a56, M.WoodPlanks)
			B.hull(beach, at, trim)
			part(beach, "Cabin", V(5, 2.6, 6), at * C(0, 2.8, 1), 0x2b3a4a, M.Glass, { t = 0.1 })
			part(beach, "CabinRoof", V(5.6, 0.4, 7), at * C(0, 4.3, 1), 0xf7f8fa)
			part(beach, "BoatMast", V(16, 0.3, 0.3), at * C(0, 10, -2) * R(0, 0, 90), 0xf2f4f7, M.Metal, { shape = "Cylinder" })
		end
	end

	---------------------------------------------------------------- עזרי עיר
	local function palm(x, z, h)
		h = h or rnd(14, 20)
		-- גזע דק שמתעקל, חצאית כפות יבשות וכפות מקושתות
		local yaw, bend = rnd(0, 360), rnd(1.5, 5)
		local at = C(x, 0, z) * R(0, yaw)
		part(nature, "Trunk", V(0.8, 2, 2), at * C(0, 0.5, 0) * R(0, 0, 90), 0x6f5a45, M.Wood, { shape = "Cylinder" })
		for i = 0, 3 do
			local piece = at * R(0, 0, bend)
			part(nature, "Trunk", V(h / 4 + 0.25, 1.35 - i * 0.12, 1.35 - i * 0.12), piece * C(0, h / 8, 0) * R(0, 0, 90), i % 2 == 0 and 0x7f6a52 or 0x8a745a, M.Wood, { shape = "Cylinder" })
			at = piece * C(0, h / 4, 0)
		end
		at = C(at.Position)
		part(nature, "Skirt", V(1.9, 1.9, 1.9), at * C(0, -0.7, 0), 0x8b7348, M.Grass, { shape = "Ball", collide = false })
		local greens = { 0x566b38, 0x4a6033, 0x64793f }
		for i = 0, 8 do
			local up = i % 3 == 0 and 48 or i % 3 == 1 and 24 or 2
			local f = at * R(0, i * 40 + rnd(-9, 9)) * R(up + rnd(-5, 5))
			local reach = rnd(0.9, 1.1)
			for k = 0, 2 do
				local long, wide = ({ 2.5, 2.7, 2.6 })[k + 1] * reach, ({ 0.8, 1.35, 0.9 })[k + 1]
				local name = k == 2 and "LeafTip" or "Leaf"
				-- שני צדדים מוטים, כמו עלה אמיתי
				if k == 1 then
					for _, s in { -1, 1 } do
						part(nature, name, V(wide * 0.62, 0.06, long + 0.3), f * C(s * wide * 0.27, -0.12, -long / 2) * R(0, 0, s * -24), greens[(i + k) % 3 + 1], M.Grass, { collide = false, shadow = s > 0 })
					end
				else
					part(nature, name, V(wide, 0.07, long + 0.3), f * C(0, 0, -long / 2), greens[(i + k) % 3 + 1], M.Grass, { collide = false })
				end
				f = f * C(0, 0, -long) * R(-27)
			end
		end
		if h > 17 then -- אשכולות תמרים
			for _, s in { -1, 1 } do
				part(nature, "Dates", V(0.9, 1.5, 0.9), at * C(s * 0.9, -1.1, 0.4), 0xa8642c, M.Grass, { shape = "Ball", collide = false })
			end
		end
	end
	-- עץ צל: גזע מתפצל וצמרת מכמה גושים
	local function tree(x, z, s)
		s = s or rnd(0.85, 1.2)
		part(nature, "TreeTrunk", V(5 * s, 0.9 * s, 0.9 * s), C(x, 2.5 * s, z) * R(0, 0, 90), 0x6b5847, M.Wood, { shape = "Cylinder" })
		for i = 0, 4 do
			local a = i * 1.257 + rnd(0, 0.6)
			local out = i == 4 and 0 or 2.1 * s
			local size = (i == 4 and 5 or rnd(3.6, 4.6)) * s
			part(nature, "Foliage", V(size, size * 0.72, size), C(x + math.cos(a) * out, (i == 4 and 7.4 or 6.2) * s, z + math.sin(a) * out) * R(0, rnd(0, 360)), ({ 0x4e6638, 0x5b7340, 0x455b32 })[i % 3 + 1], M.LeafyGrass, { shape = "Ball", collide = false })
		end
	end
	local function hedge(x0, x1, z0, z1)
		box(nature, "Hedge", x0, x1, 0.3, 2.5, z0, z1, 0x4d6638, M.LeafyGrass)
	end
	local function lamp(x, z, dir)
		part(city, "LampPole", V(14, 0.45, 0.45), C(x, 7, z) * R(0, 0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
		box(city, "LampArm", math.min(x, x + dir * 4), math.max(x, x + dir * 4), 13.7, 14, z - 0.2, z + 0.2, 0x3a4048, M.Metal, { collide = false })
		local head = part(city, "LampHead", V(1.6, 0.25, 0.8), C(x + dir * 4, 13.6, z), 0xffe9b8, M.Neon, { collide = false })
		local light = roblox.Instance.new("PointLight")
		light.Color = B.rgb(0xffe0a8)
		light.Range = 26
		light.Brightness = 1.2
		light.Parent = head
	end
	local function bench(x, z, yaw)
		local at = C(x, 0.3, z) * R(0, yaw)
		part(city, "BenchSeat", V(6, 0.3, 1.8), at * C(0, 1.6, 0), 0xb98a56, M.WoodPlanks)
		part(city, "BenchBack", V(6, 1.5, 0.3), at * C(0, 2.8, 0.9), 0xb98a56, M.WoodPlanks)
		part(city, "BenchLegs", V(5, 1.4, 1.2), at * C(0, 0.7, 0), 0x3a4048, M.Metal)
	end

	-- מלון / בניין מגורים: גוף, פסי חלונות ומרפסות בחזית הדרומית ובצפונית
	-- style: "hotel" מרפסות זכוכית רציפות, "flats" מרפסות נפרדות, "old" תריסים ומזגנים
	local glass = { r = 0.32, shadow = false }
	local styles = { "hotel", "flats", "old" }
	local count = 0
	local function facade(m, x, z, w, d, y0, floors, fh, wall, style)
		local h = y0 + floors * fh
		local bays = math.max(2, math.floor(w / 11))
		local bay, front, back = w / bays, z + d / 2, z - d / 2
		for f = 0, floors - 1 do
			local y = y0 + f * fh
			box(m, "Windows", x - w / 2 + 1, x + w / 2 - 1, y + 1.1, y + 7, back - 0.05, front + 0.05, 0x2f4450, nil, glass)
			box(m, "SideWindows", x - w / 2 - 0.05, x + w / 2 + 0.05, y + 2.4, y + 6.8, z - d / 2 + 3, z + d / 2 - 3, 0x2f4450, nil, glass)
			if style == "hotel" then
				box(m, "Balcony", x - w / 2, x + w / 2, y, y + 0.6, front, front + 3.4, 0xe8e4da, M.Concrete)
				box(m, "Railing", x - w / 2 + 0.2, x + w / 2 - 0.2, y + 0.6, y + 2.9, front + 3.15, front + 3.3, 0x9fc3cc, M.Glass, { t = 0.55, shadow = false })
				box(m, "TopRail", x - w / 2, x + w / 2, y + 2.9, y + 3.08, front + 3.1, front + 3.35, 0xc9ccd0, M.Metal, { shadow = false })
			end
			for i = 0, bays - 1 do
				local bx = x - w / 2 + (i + 0.5) * bay
				if style == "flats" and (i + f) % 2 == 0 or style == "old" and i % 2 == 0 then
					box(m, "Balcony", bx - bay * 0.42, bx + bay * 0.42, y, y + 0.6, front, front + 3.6, wall, M.Plaster)
					if style == "flats" then
						box(m, "Railing", bx - bay * 0.42, bx + bay * 0.42, y + 0.6, y + 2.9, front + 3.35, front + 3.5, 0x9fc3cc, M.Glass, { t = 0.5, shadow = false })
					else
						box(m, "Parapet", bx - bay * 0.42, bx + bay * 0.42, y + 0.6, y + 3, front + 3.3, front + 3.6, wall, M.Plaster)
					end
				elseif style == "old" and rnd(0, 1) < 0.55 then
					part(m, "AirCon", V(2.6, 1.6, 1.1), C(bx + bay * 0.2, y + 0.4, front + 0.7), 0xd8d8d2, M.Metal, { collide = false })
				end
				local luck = rnd(0, 1)
				if luck < 0.3 then -- וילון
					box(m, "Curtain", bx - bay * 0.25, bx - bay * 0.25 + bay * rnd(0.12, 0.4), y + 1.2, y + 6.9, front + 0.04, front + 0.1, luck < 0.08 and 0xb08e72 or 0xd9d2c4, M.Fabric, paint)
				elseif luck < 0.55 and style ~= "hotel" then -- תריס חצי סגור
					box(m, "Shutter", bx - bay * 0.27, bx + bay * 0.27, y + 7 - rnd(1.5, 5), y + 7, front + 0.04, front + 0.14, 0xc4bfb2, M.WoodPlanks, paint)
				elseif luck > 0.93 then -- מגבת על המעקה
					box(m, "Towel", bx - 1, bx + 1, y + 1.1, y + 3.1, front + 3.36, front + 3.66, bright[f % 3 + 1], M.Fabric, paint)
				end
			end
		end
		for i = 0, bays do -- קירות בין החלונות, לכל הגובה
			local px, half = x - w / 2 + i * bay, bay * 0.21
			box(m, "Pier", math.max(px - half, x - w / 2), math.min(px + half, x + w / 2), y0, h, back - 0.35, front + 0.35, wall, M.Plaster)
			if style == "hotel" and i % 2 == 0 then
				box(m, "Fin", px - 0.35, px + 0.35, y0, h, front, front + 3.5, wall, M.Plaster)
			end
			if i < bays then
				box(m, "Mullion", px + bay / 2 - 0.12, px + bay / 2 + 0.12, y0, h - 1, back - 0.15, front + 0.15, 0xc9ccd0, M.Metal, { shadow = false })
			end
		end
		for _, pz in { back + 2.3, z, front - 2.3 } do
			box(m, "SidePier", x - w / 2 - 0.35, x + w / 2 + 0.35, y0, h, pz - 1.9, pz + 1.9, wall, M.Plaster)
		end
	end
	local function rooftop(m, x, z, w, d, h, wall)
		box(m, "Parapet", x - w / 2 - 0.4, x + w / 2 + 0.4, h, h + 1.8, z + d / 2 - 0.2, z + d / 2 + 0.5, wall, M.Plaster)
		box(m, "Parapet", x - w / 2 - 0.4, x + w / 2 + 0.4, h, h + 1.8, z - d / 2 - 0.5, z - d / 2 + 0.2, wall, M.Plaster)
		for _, s in { -1, 1 } do
			box(m, "Parapet", x + s * w / 2 - 0.4, x + s * w / 2 + 0.4, h, h + 1.8, z - d / 2, z + d / 2, wall, M.Plaster)
		end
		for i = 0, math.floor(w / 13) - 1 do -- דודי שמש
			local px = x - w * 0.36 + i * 10
			part(m, "SolarTank", V(4.2, 1.7, 1.7), C(px, h + 3.4, z - d * 0.12), 0xdfe1e0, M.Metal, { shape = "Cylinder", collide = false })
			part(m, "SolarPanel", V(4.2, 0.2, 4.4), C(px, h + 1.9, z - d * 0.12 + 3) * R(30), 0x18222e, nil, { r = 0.25, collide = false })
			box(m, "TankLeg", px - 1.4, px + 1.4, h, h + 2.6, z - d * 0.12 - 0.1, z - d * 0.12 + 0.1, 0x9a9da0, M.Metal, { collide = false, shadow = false })
		end
		box(m, "LiftRoom", x + w * 0.24, x + w * 0.24 + 8, h, h + 6, z - d * 0.4, z - d * 0.4 + 7, wall, M.Plaster)
		part(m, "Antenna", V(9, 0.16, 0.16), C(x + w * 0.24 + 4, h + 10, z - d * 0.3) * R(0, 0, 90), 0x8e9296, M.Metal, { shape = "Cylinder", collide = false })
		box(m, "RoofUnit", x - 3, x + 3, h, h + 2.6, z - d * 0.42, z - d * 0.42 + 4, 0xb9bcbd, M.Metal)
	end
	local function tower_(x, z, w, d, floors, color, accent, name)
		count += 1
		local m = folder(city, name or "Building", "Model")
		local fh = 9
		local h = 10 + (floors - 1) * fh
		local style = name and "hotel" or styles[count % 2 + 2]
		local front = z + d / 2
		box(m, "Body", x - w / 2, x + w / 2, 0.3, h, z - d / 2, front, color, M.Plaster)
		facade(m, x, z, w, d, 10, floors - 1, fh, color, style)
		-- קומת קרקע מאבן, כניסה מזכוכית וגגון
		box(m, "Lobby", x - w / 2 - 0.5, x + w / 2 + 0.5, 0.3, 9.4, z - d / 2 - 0.5, front + 0.4, 0xa8977d, M.Limestone)
		box(m, "Band", x - w / 2 - 0.8, x + w / 2 + 0.8, 9.4, 10, z - d / 2 - 0.8, front + 0.8, 0xe3ddd0, M.Concrete)
		box(m, "LobbyGlass", x - w * 0.36, x + w * 0.36, 0.5, 7.8, front - 0.3, front + 0.5, 0x2b3d47, nil, glass)
		for i = 0, 8 do
			local px = x - w * 0.36 + i * w * 0.09
			box(m, "Mullion", px - 0.13, px + 0.13, 0.5, 7.8, front + 0.4, front + 0.65, 0x3a3f45, M.Metal, { shadow = false })
		end
		box(m, "Awning", x - w * 0.24, x + w * 0.24, 8.3, 8.9, front, front + 6.5, 0xe3ddd0, M.Concrete)
		box(m, "AwningEdge", x - w * 0.24 - 0.1, x + w * 0.24 + 0.1, 8.2, 9, front + 6.4, front + 6.7, accent, M.Metal)
		for _, px in { -0.22, 0.22 } do
			part(m, "Column", V(8, 0.9, 0.9), C(x + w * px, 4.3, front + 5.6) * R(0, 0, 90), 0xd6cfbf, M.Limestone, { shape = "Cylinder" })
		end
		box(m, "Door", x - 3, x + 3, 0.4, 7, front + 0.5, front + 0.7, 0x5d7f8b, nil, glass)
		box(m, "DoorFrame", x - 0.12, x + 0.12, 0.4, 7, front + 0.6, front + 0.85, 0x2f3338, M.Metal)
		box(m, "AwningLight", x - w * 0.2, x + w * 0.2, 8.1, 8.25, front + 2, front + 2.5, 0xfff0cc, M.Neon, paint)
		for _, s in { -1, 1 } do
			hedge(x + s * w * 0.38 - w * 0.1, x + s * w * 0.38 + w * 0.1, front + 1.4, front + 3.2)
		end
		rooftop(m, x, z, w, d, h, color)
		if name then -- אותיות על הגג, על שלד מתכת
			local s = box(m, "RoofSign", x - w * 0.42, x + w * 0.42, h + 2, h + 9, front - 1.2, front - 0.8, accent, nil, { t = 1, collide = false, shadow = false })
			sign(s, name, accent)
			for _, y in { 2.6, 8.4 } do
				box(m, "SignRail", x - w * 0.4, x + w * 0.4, h + y, h + y + 0.2, front - 1.5, front - 1.3, 0x5a5f64, M.Metal, { collide = false })
			end
			for i = -2, 2 do
				box(m, "SignPost", x + i * w * 0.19 - 0.12, x + i * w * 0.19 + 0.12, h, h + 8.6, front - 1.7, front - 1.5, 0x5a5f64, M.Metal, { collide = false })
			end
		end
	end

	-- חנות רחוב סגורה, ומעליה שתי קומות דירות
	local function shop(x, z, w, d, color, accent, name)
		local m = folder(city, name, "Model")
		local front = z + d / 2
		box(m, "Body", x - w / 2, x + w / 2, 0.3, 32.5, z - d / 2, front, color, M.Plaster)
		facade(m, x, z, w, d, 14.5, 2, 9, color, "old")
		box(m, "Base", x - w / 2 - 0.3, x + w / 2 + 0.3, 0.3, 1.8, z - d / 2 - 0.3, front + 0.3, 0x9b8d77, M.Limestone)
		box(m, "Window", x - w / 2 + 1.5, x + w / 2 - 6, 1.8, 8.2, front - 0.3, front + 0.2, 0x2b3d47, nil, glass)
		for i = 0, 3 do
			local px = x - w / 2 + 1.5 + i * (w - 7.5) / 3
			box(m, "WindowFrame", px - 0.15, px + 0.15, 1.8, 8.2, front + 0.1, front + 0.35, 0x3a3f45, M.Metal, { shadow = false })
		end
		box(m, "Door", x + w / 2 - 5, x + w / 2 - 1.5, 0.3, 8, front - 0.3, front + 0.4, 0x54616a, nil, glass)
		box(m, "DoorHandle", x + w / 2 - 4.6, x + w / 2 - 4.4, 3, 5, front + 0.4, front + 0.6, 0xc9ccd0, M.Metal, paint)
		for i = 0, 7 do
			local step = w / 8
			part(m, "Awning", V(step, 0.14, 4.5), C(x - w / 2 + step * (i + 0.5), 8.9, front + 2) * R(16), i % 2 == 0 and accent or 0xe9e5db, M.Fabric)
			part(m, "AwningFlap", V(step, 0.8, 0.1), C(x - w / 2 + step * (i + 0.5), 7.95, front + 4.2), i % 2 == 0 and accent or 0xe9e5db, M.Fabric, { collide = false })
		end
		sign(box(m, "Sign", x - w / 2 + 1, x + w / 2 - 1, 10.2, 13.2, front, front + 0.6, accent), name)
		box(m, "SignFrame", x - w / 2 + 0.8, x + w / 2 - 0.8, 10, 13.4, front, front + 0.4, 0x2f3338, M.Metal)
		box(m, "Band", x - w / 2 - 0.4, x + w / 2 + 0.4, 13.9, 14.5, z - d / 2 - 0.4, front + 0.8, 0xe3ddd0, M.Concrete)
		rooftop(m, x, z, w, d, 32.5, color)
	end

	-- מבנה פתוח שנכנסים אליו (פתח רחב בצד הדרומי)
	local function hall(m, x0, x1, z0, z1, h, wall, floor, door)
		box(m, "Floor", x0, x1, 0.3, 0.5, z0, z1, floor, M.Marble)
		box(m, "WallBack", x0, x1, 0.3, h, z0, z0 + 1, wall, M.Concrete)
		box(m, "WallL", x0, x0 + 1, 0.3, h, z0 + 1, z1, wall, M.Concrete)
		box(m, "WallR", x1 - 1, x1, 0.3, h, z0 + 1, z1, wall, M.Concrete)
		local mid, half = (x0 + x1) / 2, door / 2
		box(m, "FrontL", x0 + 1, mid - half, 0.3, h, z1 - 1, z1, 0x3a6f86, M.Glass, { t = 0.45 })
		box(m, "FrontR", mid + half, x1 - 1, 0.3, h, z1 - 1, z1, 0x3a6f86, M.Glass, { t = 0.45 })
		box(m, "Roof", x0 - 1, x1 + 1, h, h + 1, z0 - 1, z1 + 1, 0xf2ece0, M.Concrete)
		for x = x0 + 12, x1 - 12, 18 do
			local strip = box(m, "CeilingLight", x - 4, x + 4, h - 0.3, h, (z0 + z1) / 2 - 0.6, (z0 + z1) / 2 + 0.6, 0xffffff, M.Neon, { collide = false })
			local light = roblox.Instance.new("PointLight")
			light.Range = 24
			light.Brightness = 0.9
			light.Parent = strip
		end
	end

	---------------------------------------------------------------- כיכר הכניסה
	local plaza = folder(city, "Plaza", "Model")
	part(plaza, "Circle", V(0.2, 44, 44), C(90, 0.4, 14) * R(0, 0, 90), 0xf1e3c4, M.Limestone, { shape = "Cylinder" })
	part(plaza, "CircleInner", V(0.2, 30, 30), C(90, 0.45, 14) * R(0, 0, 90), 0x2aa7b8, M.Limestone, { shape = "Cylinder" })
	part(plaza, "CircleCore", V(0.2, 22, 22), C(90, 0.5, 14) * R(0, 0, 90), 0xf1e3c4, M.Limestone, { shape = "Cylinder" })
	for i = -1, 1 do
		local spawn = roblox.Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Size = V(6, 1, 6)
		spawn.CFrame = C(90 + i * 8, 0.7, 14) * R(0, 180) -- הפנים לים, חנות הרכבים מאחור
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 6
		spawn.Parent = plaza
	end
	local welcome = box(plaza, "Welcome", 72, 108, 9, 15, 50, 51.2, 0x14788c)
	sign(welcome, "ברוכים הבאים לאילת", 0xffffff, "Front")
	sign(welcome, "ברוכים הבאים לאילת", 0xffffff, "Back")
	box(plaza, "WelcomeTrim", 71.5, 108.5, 15, 15.7, 49.7, 51.5, 0xffc83d)
	box(plaza, "WelcomeL", 74, 75.4, 0.3, 9, 50, 51.2, 0xf2ece0, M.Concrete)
	box(plaza, "WelcomeR", 104.6, 106, 0.3, 9, 50, 51.2, 0xf2ece0, M.Concrete)
	for _, p in { { 58, 6, -90 }, { 58, 24, -90 }, { 122, 6, 90 }, { 122, 24, 90 } } do
		bench(p[1], p[2], p[3])
	end
	for _, p in { { 60, 36 }, { 120, 36 }, { 54, 15 }, { 126, 15 }, { 30, 44 }, { 150, 44 }, { 30, 8 } } do
		palm(p[1], p[2])
	end

	---------------------------------------------------------------- חנות הרכבים (מאחורי נקודת הכניסה)
	local dealer = folder(city, "VehicleShop", "Model")
	local showroom = folder(workspace, "DisplayVehicles")
	hall(dealer, 50, 130, -46, -10, 14, 0xf4f6f8, 0xdfe5ea, 40)
	sign(box(dealer, "Sign", 58, 122, 15, 21.5, -11, -10, 0x262b31), "חנות הרכבים של אילת")
	box(dealer, "SignLine", 58, 122, 14.7, 15, -11.1, -9.8, 0xe0683c, M.Neon, paint)
	for i, id in { "inoko", "nami", "soron", "tmaxa" } do
		local x = 62 + (i - 1) * 18.7
		part(dealer, "Podium", V(0.6, 10, 10), C(x, 0.8, -32) * R(0, 0, 90), 0x2b2f38, nil, { shape = "Cylinder" })
		part(dealer, "PodiumRing", V(0.3, 10.4, 10.4), C(x, 0.75, -32) * R(0, 0, 90), 0x20b5c4, M.Neon, { shape = "Cylinder", collide = false })
		B.displayVehicle(showroom, id, C(x, 1.1, -32) * R(0, 215))
		local stand = part(dealer, "Stand", V(2.2, 2, 0.4), C(x + 5.5, 1.5, -26) * R(-15), 0x14788c)
		B.priceTag(stand, 5.4)
		B.prompt(stand, "vehicle", id)
	end
	local pads = folder(points, "VehiclePads")
	box(dealer, "Lot", 134, 163, 0.36, 0.42, -46, 6, 0x4a4e55, M.Asphalt)
	for i = 0, 4 do
		local z = -41 + i * 10
		marker(pads, "Pad", C(148, 0.42, z) * R(0, -90))
		box(dealer, "Line", 136, 161, 0.42, 0.46, z + 4.8, z + 5.2, 0xffffff, nil, { collide = false, shadow = false })
	end

	---------------------------------------------------------------- חנות הנשקים
	local arms = folder(city, "WeaponShop", "Model")
	hall(arms, -66, -20, -46, -16, 13, 0x4a4338, 0x6b5f4c, 14)
	sign(box(arms, "Sign", -62, -24, 14, 19.5, -17, -16, 0x2b2620), "חנות הנשקים", 0xffc83d)
	box(arms, "Counter", -62, -24, 0.5, 3.8, -38, -35.5, 0x7a5a38, M.WoodPlanks)
	box(arms, "CounterTop", -62.4, -23.6, 3.8, 4.1, -38.4, -35, 0x2b2620, M.Wood)
	box(arms, "Rack", -62, -24, 4.5, 11.5, -45, -44.6, 0xd8c09a, M.Wood)
	box(arms, "RackFrame", -62.4, -23.6, 11.5, 11.8, -45, -44.4, 0x2b2620, M.Wood)
	box(arms, "RackShelf", -62, -24, 7.9, 8.05, -44.6, -44.1, 0x2b2620, M.Wood)
	box(arms, "RackLight", -61, -25, 11.35, 11.5, -44.4, -44.2, 0xfff0d0, M.Neon, { collide = false, shadow = false })
	-- שלושה טורים בשתי שורות, לפי סדר השלטים על הדלפק
	for i, id in { "bat", "pistol", "smg", "shotgun", "rifle", "sniper" } do
		local at = C(-55.5 + math.floor((i - 1) / 2) * 12.8, i % 2 == 1 and 9.5 or 5.9, -44)
		local show = folder(arms, "Display_" .. id, "Model")
		B.weapons[id](function(name, size, offset, color, material, shape)
			local s = 1.5
			part(show, name, size * s, at * R(0, 90) * (C(offset.Position * s) * offset.Rotation), color, material, { shape = shape ~= "Wedge" and shape or nil, wedge = shape == "Wedge", collide = false, shadow = false })
		end)
		local tag = part(arms, "Tag", V(4.6, 0.3, 2), C(-59 + (i - 1) * 6.4, 4.25, -36.4), 0xffc83d)
		B.priceTag(tag, 1.9)
		tag.PriceTag.MaxDistance, tag.PriceTag.PriceLabel.TextSize = 32, 14
		B.prompt(tag, "weapon", id)
	end

	---------------------------------------------------------------- תחנת המשטרה
	local police = folder(city, "PoliceStation", "Model")
	hall(police, -160, -90, -46, -4, 15, 0xe6ebf2, 0xb9c4d2, 16)
	sign(box(police, "Sign", -152, -98, 16, 22.5, -5, -4, 0x1b3a8a), "משטרת אילת")
	box(police, "SirenBlue", -128, -125.2, 22.5, 24, -5.4, -3.6, 0x2a6bff, M.Neon)
	box(police, "SirenRed", -124.8, -122, 22.5, 24, -5.4, -3.6, 0xff2b2b, M.Neon)
	box(police, "Desk", -134, -116, 0.5, 4, -20, -17, 0x1b3a8a, M.Wood)
	box(police, "DeskTop", -134.5, -115.5, 4, 4.3, -20.5, -16.5, 0xf2f4f7, M.Marble)
	box(police, "Monitor", -128, -125, 4.6, 6.6, -18.6, -18.3, 0x17181b)
	sign(box(police, "Board", -158.9, -158.6, 4, 11, -22, -9, 0x1b3a8a), "חותמים על המסמך\nורק אז נכנסים לתא", 0xffffff, "Right")
	-- תאי מעצר לאורך הקיר האחורי
	local jail = folder(points, "Jail")
	for i = 0, 3 do
		local x0 = -157 + i * 16
		local x1 = x0 + 16
		box(police, "CellWall", x0 - 0.3, x0 + 0.3, 0.5, 15, -45, -31, 0x8f9aa8, M.Concrete)
		for b = 0, 10 do
			local x = x0 + 1 + b * 1.4
			part(police, "Bar", V(14.5, 0.35, 0.35), C(x, 7.75, -31) * R(0, 0, 90), 0x4a4f57, M.Metal, { shape = "Cylinder" })
		end
		box(police, "CellBlock", x0, x1, 0.5, 15, -31.3, -30.7, 0xffffff, nil, { t = 1, shadow = false })
		box(police, "Bunk", x0 + 1, x0 + 7, 1.6, 2.1, -44.8, -42, 0x3d6fb5, M.Fabric)
		sign(box(police, "CellSign", x0 + 5, x1 - 5, 12, 14, -30.8, -30.4, 0x1b3a8a), "תא " .. (i + 1))
		marker(jail, "Cell" .. (i + 1), C((x0 + x1) / 2, 4, -37) * R(0, 180))
	end
	box(police, "CellWall", -93.3, -92.7, 0.5, 15, -45, -31, 0x8f9aa8, M.Concrete)
	marker(points, "Release", C(-125, 4, 8) * R(0, 180))
	box(police, "Lot", -160, -92, 0.36, 0.42, 22, 50, 0x4a4e55, M.Asphalt)
	for i = 0, 6 do
		box(police, "Line", -158 + i * 10.6, -157.6 + i * 10.6, 0.42, 0.46, 24, 46, 0xffffff, nil, { collide = false, shadow = false })
	end
	B.displayVehicle(showroom, "police", C(-147, 0.42, 34) * R(0, 180))
	B.displayVehicle(showroom, "policecar", C(-131.2, 0.42, 34) * R(0, 180))
	B.displayVehicle(showroom, "policecar", C(-120.6, 0.42, 34) * R(0, 180))

	-- גינה ליד חנות הנשקים
	box(city, "Lawn", -80, -20, 0.36, 0.5, 6, 50, 0x63803f, M.Grass)
	part(city, "Fountain", V(2, 16, 16), C(-50, 1.3, 28) * R(0, 0, 90), 0xe9dcc3, M.Limestone, { shape = "Cylinder" })
	part(city, "FountainWater", V(0.3, 14, 14), C(-50, 2.25, 28) * R(0, 0, 90), 0x35b9d1, M.Glass, { shape = "Cylinder" })
	part(city, "FountainPost", V(5, 2, 2), C(-50, 4, 28) * R(0, 0, 90), 0xe9dcc3, M.Limestone, { shape = "Cylinder" })
	part(city, "FountainBall", V(4, 4, 4), C(-50, 7.4, 28), 0xcfc2a6, M.Limestone, { shape = "Ball" })
	for _, p in { { -74, 12 }, { -26, 12 }, { -74, 44 }, { -26, 44 } } do
		palm(p[1], p[2])
	end
	bench(-50, 12, 0)
	bench(-50, 44, 180)

	---------------------------------------------------------------- מלונות, דירות וחנויות
	tower_(-246, 12, 80, 30, 9, 0xf4ead6, 0x14788c, "מלון גלי האלמוג")
	tower_(246, 10, 84, 32, 11, 0xf7f4ec, 0xff6b4a, "מלון שקיעה אדומה")
	tower_(222, -120, 44, 34, 8, 0xe9d3b0, 0x9a5b3c, "מלון המפרץ")
	tower_(276, -150, 38, 34, 10, 0xf4ead6, 0x2f6f73)
	tower_(-270, -120, 40, 32, 6, 0xe3c7a2, 0xb5623f)
	tower_(-218, -160, 38, 32, 7, 0xf1e6d4, 0x3b7f8c)
	tower_(-140, -170, 42, 30, 5, 0xf1dfc3, 0xc47a45)
	tower_(-60, -172, 50, 30, 6, 0xe8d6bb, 0x4f7a5c)
	tower_(50, -172, 46, 30, 5, 0xf4ead6, 0x8a5a78)
	tower_(130, -170, 46, 32, 7, 0xe9d3b0, 0x14788c, "מלון חוף התמרים")
	shop(-146, -96, 28, 22, 0xf4ead6, 0xd8351f, "פלאפל המדבר")
	shop(-108, -96, 28, 22, 0xe8d6bb, 0x20a0b0, "גלידת ים סוף")
	shop(-70, -96, 28, 22, 0xf1dfc3, 0x3a8f4a, "סופר אילת")
	shop(-32, -96, 28, 22, 0xf4ead6, 0x8a4fb0, "בגדי ים")
	shop(150, -96, 26, 22, 0xe8d6bb, 0xe08a1e, "מועדון צלילה")
	-- קניון
	local mall = folder(city, "קניון אילת", "Model")
	box(mall, "Body", 24, 128, 0.3, 26, -122, -90, 0xd9cfbb, M.Limestone)
	box(mall, "Base", 23.7, 128.3, 0.3, 2.4, -122.3, -89.7, 0x7e7568, M.Slate)
	for x = 28, 124, 8 do -- חריצים בין לוחות האבן
		box(mall, "Seam", x - 0.08, x + 0.08, 2.4, 22, -90.02, -89.95, 0xa89d88, nil, paint)
	end
	for _, y in { 9, 15.5 } do
		box(mall, "Seam", 24, 128, y - 0.08, y + 0.08, -90.02, -89.94, 0xa89d88, nil, paint)
	end
	box(mall, "Glass", 48, 104, 1, 22, -90.5, -89, 0x2f4d59, nil, glass)
	for x = 48, 104, 8 do
		box(mall, "Mullion", x - 0.3, x + 0.3, 0.3, 22, -89.2, -88.5, 0xf2f4f7, M.Metal)
	end
	box(mall, "Band", 22, 130, 22, 24, -124, -88, 0x3b7f8c, M.Metal)
	sign(box(mall, "Sign", 46, 106, 26, 36, -91, -90, 0x14788c), "קניון אילת")
	for i, x in { 36, 116 } do
		box(mall, "Poster", x - 8, x + 8, 5, 19, -90, -89.6, i == 1 and 0xc99a3d or 0xb0553f, M.Fabric)
		box(mall, "PosterFrame", x - 8.3, x + 8.3, 4.7, 19.3, -90, -89.8, 0x2f3338, M.Metal)
		sign(box(mall, "PosterText", x - 7, x + 7, 9, 15, -89.7, -89.55, 0xffffff, nil, { t = 1, collide = false, shadow = false }), i == 1 and "מבצעי\nסוף עונה" or "קולקציה\nחדשה")
	end

	---------------------------------------------------------------- דקלים ותאורה לאורך הרחובות
	for z = -200, 50, 25 do
		if math.abs(z + 60) > 16 then
			palm(-15.5, z)
			palm(15.5, z)
		end
	end
	for x = -310, 310, 31 do
		palm(x, 94)
	end
	for z = -190, 40, 46 do
		if math.abs(z + 60) > 16 then
			lamp(-14, z + 11, 1)
			lamp(14, z + 11, -1)
			lamp(-194, z + 11, 1)
			lamp(194, z + 11, -1)
		end
	end
	for x = -300, 300, 50 do
		lamp(x, 84, 1)
	end

	---------------------------------------------------------------- מקומות חדשים
	-- תחנת דלק
	local fuel = folder(city, "GasStation", "Model")
	box(fuel, "Lot", 206, 290, 0.36, 0.42, -46, -9, 0x4a4e55, M.Asphalt)
	box(fuel, "Canopy", 210, 252, 13, 15, -40, -16, 0xf7f8fa)
	box(fuel, "CanopyBand", 209.7, 252.3, 13.4, 14.6, -40.3, -15.7, 0x20a0b0)
	for _, x in { 219, 231, 243 } do
		box(fuel, "CanopyLight", x - 2, x + 2, 12.85, 13, -29, -27, 0xffffff, M.Neon, paint)
	end
	for _, x in { 219, 243 } do
		part(fuel, "Post", V(13, 1.2, 1.2), C(x, 6.7, -28) * R(0, 0, 90), 0xf2f4f7, M.Metal, { shape = "Cylinder" })
		box(fuel, "Island", x - 5, x + 5, 0.42, 0.9, -29.6, -26.4, 0xf2ece0, M.Concrete)
		for _, dx in { -3.2, 3.2 } do
			box(fuel, "Pump", x + dx - 0.9, x + dx + 0.9, 0.9, 5.4, -28.6, -27.4, 0xff6b4a)
			box(fuel, "PumpScreen", x + dx - 0.6, x + dx + 0.6, 3.6, 4.7, -28.7, -27.3, 0x9fe3c0, M.Neon, paint)
			box(fuel, "PumpBase", x + dx - 1, x + dx + 1, 0.9, 1.7, -28.7, -27.3, 0x2b2f38)
		end
	end
	box(fuel, "Shop", 262, 288, 0.3, 11, -44, -26, 0xf4ead6, M.Concrete)
	box(fuel, "ShopGlass", 264, 280, 1.4, 8, -26.2, -25.7, 0x3a6f86, M.Glass)
	box(fuel, "ShopDoor", 282, 286, 0.4, 8, -26.2, -25.7, 0x9fd4de, M.Glass)
	sign(box(fuel, "ShopSign", 263, 287, 8.6, 11.8, -26.2, -25.4, 0x20a0b0), "דלק הנגב")
	-- מגרש כדורסל
	local court = folder(city, "Court", "Model")
	box(court, "Floor", -286, -206, 0.36, 0.44, -45, -8, 0x2f7f9a, M.Concrete)
	box(court, "Middle", -246.2, -245.8, 0.44, 0.48, -43, -10, 0xffffff, nil, paint)
	part(court, "CircleOut", V(0.05, 12, 12), C(-246, 0.45, -26.5) * R(0, 0, 90), 0xffffff, nil, { shape = "Cylinder", collide = false, shadow = false })
	part(court, "CircleIn", V(0.06, 11.4, 11.4), C(-246, 0.46, -26.5) * R(0, 0, 90), 0xe0703a, nil, { shape = "Cylinder", collide = false, shadow = false })
	for _, z in { -43, -10 } do
		box(court, "Edge", -284, -208, 0.44, 0.48, z - 0.2, z + 0.2, 0xffffff, nil, paint)
	end
	for _, s in { -1, 1 } do
		local x = -246 + s * 38
		box(court, "Edge", x - 0.2, x + 0.2, 0.44, 0.48, -43, -10, 0xffffff, nil, paint)
		box(court, "Key", math.min(x, x - s * 14), math.max(x, x - s * 14), 0.44, 0.47, -32, -21, 0xe0703a, nil, paint)
		part(court, "HoopPole", V(11, 0.7, 0.7), C(x + s * 1, 5.8, -26.5) * R(0, 0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
		box(court, "HoopArm", math.min(x + s, x - s * 2), math.max(x + s, x - s * 2), 10.6, 11.1, -26.8, -26.2, 0x3a4048, M.Metal)
		box(court, "Board", x - s * 2 - 0.15, x - s * 2 + 0.15, 9.4, 13.4, -29.5, -23.5, 0xf7f8fa)
		for i = 0, 7 do
			local a = i * math.pi / 4
			part(court, "Rim", V(0.9, 0.16, 0.16), C(x - s * 3.4 + math.cos(a) * 1.05, 10, -26.5 + math.sin(a) * 1.05) * CFrame.Angles(0, math.pi / 2 - a, 0), 0xff6b2a, M.Metal, paint)
		end
	end
	-- בריכות המלונות
	for _, x in { -246, 246 } do
		local pool = folder(city, "Pool", "Model")
		box(pool, "Deck", x - 38, x + 38, 0.36, 0.5, 35, 56, 0xefe2c8, M.WoodPlanks)
		box(pool, "Edge", x - 21, x + 21, 0.5, 0.9, 38, 53, 0xffffff, M.Marble)
		box(pool, "Water", x - 20, x + 20, 0.55, 0.95, 39, 52, 0x35c4dd, M.Glass, { t = 0.1, shadow = false })
		for _, dx in { -34, -29, -24, 24, 29, 34 } do
			part(pool, "Bed", V(2.2, 0.35, 5), C(x + dx, 1.1, 46), 0xffffff, M.Fabric)
			part(pool, "BedBack", V(2.2, 0.35, 2.2), C(x + dx, 1.7, 43) * R(40), 0x20b5c4, M.Fabric)
		end
	end
	-- גלגל ענק על רציף בים. הלקוח מסובב את כל מה שבתיקיית Wheel
	local fair = folder(city, "Fair", "Model")
	box(fair, "Walkway", 76, 84, 0.2, 1, 97, 136, 0xb98a56, M.WoodPlanks)
	box(fair, "Deck", 48, 112, 0.2, 1, 134, 172, 0xb98a56, M.WoodPlanks)
	for _, x in { 52, 80, 108 } do
		for _, z in { 138, 168 } do
			box(fair, "Pile", x - 0.8, x + 0.8, -15, 0.2, z - 0.8, z + 0.8, 0x7d5b39, M.Wood)
		end
	end
	for _, e in { { 48, 48.4, 134, 172 }, { 111.6, 112, 134, 172 }, { 48, 112, 171.6, 172 }, { 48, 76, 134, 134.4 }, { 84, 112, 134, 134.4 } } do
		box(fair, "Rail", e[1], e[2], 3.4, 3.8, e[3], e[4], 0xf2f4f7, M.Metal)
		box(fair, "RailPanel", e[1], e[2], 1, 3.4, e[3], e[4], 0xbfe3ea, M.Glass, { t = 0.6, shadow = false })
	end
	local hub, size = C(80, 32, 153), 25
	for _, z in { -4, 4 } do
		for _, s in { -1, 1 } do
			B.legs(fair, V(80 + s * 15, 1, 153 + z * 1.6), V(80, 32, 153 + z), 1.3, 0xf2f4f7)
		end
	end
	part(fair, "Axle", V(9.5, 2, 2), hub * R(0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
	local wheel = folder(fair, "Wheel")
	wheel:SetAttribute("Hub", hub.Position)
	local moving = { collide = false, shadow = false }
	for i = 0, 15 do
		local a = i * math.pi / 8
		for _, z in { -2.4, 2.4 } do
			part(wheel, "Rim", V(size * 0.4, 0.5, 0.5), hub * CFrame.Angles(0, 0, a) * C(0, size - 0.2, z), 0xf7f8fa, M.Metal, moving)
			if i % 2 == 0 then
				part(wheel, "Spoke", V(0.3, size, 0.3), hub * CFrame.Angles(0, 0, a) * C(0, size / 2, z), 0xe6eaee, M.Metal, moving)
			end
		end
		part(wheel, "Bulb", V(0.7, 0.7, 0.7), hub * CFrame.Angles(0, 0, a + math.pi / 16) * C(0, size, 2.8), i % 2 == 0 and 0xffd35c or 0x3fd6e6, M.Neon, moving)
	end
	for i = 0, 7 do -- תאים: נשארים ישרים בזמן הסיבוב
		local a = i * math.pi / 4
		local at = C((hub * CFrame.Angles(0, 0, a) * C(0, size, 0)).Position)
		local color = bright[i % 3 + 1]
		for _, piece in {
			{ "Roof", V(4.4, 0.5, 4.2), C(0, -0.6, 0), color }, { "Floor", V(4, 0.4, 3.8), C(0, -4.6, 0), color },
			{ "Side", V(4, 1.5, 3.8), C(0, -3.8, 0), color }, { "Glass", V(3.8, 2.4, 3.6), C(0, -1.9, 0), 0xbfe3ea },
		} do
			local glass = piece[1] == "Glass"
			local p = part(wheel, "Cabin" .. piece[1], piece[2], at * piece[3], piece[4], glass and M.Glass or nil, { collide = false, shadow = false, t = glass and 0.5 or 0 })
			p:SetAttribute("Cabin", a)
			p:SetAttribute("Drop", piece[3].Position.Y)
		end
	end
	sign(box(fair, "FairSign", 73, 87, 8, 11, 98, 98.8, 0xff6b4a), "הגלגל הענק", 0xffffff, "Front")
	box(fair, "FairPost", 73, 74, 0.4, 8, 98, 98.8, 0xf2ece0)
	box(fair, "FairPost", 86, 87, 0.4, 8, 98, 98.8, 0xf2ece0)
	-- בר חוף עם גג קש
	local bar = folder(beach, "BeachBar", "Model")
	box(bar, "Deck", -202, -174, 0.1, 0.6, 99, 116, 0xc99a63, M.WoodPlanks)
	box(bar, "Counter", -196, -180, 0.6, 4, 106, 108, 0x7a5a38, M.WoodPlanks)
	box(bar, "CounterTop", -197, -179, 4, 4.4, 105.4, 108.6, 0xf2ece0, M.Marble)
	for _, x in { -199, -177 } do
		for _, z in { 101, 114 } do
			part(bar, "Post", V(9, 0.7, 0.7), C(x, 5, z) * R(0, 0, 90), 0x9a7650, M.Wood, { shape = "Cylinder" })
		end
	end
	part(bar, "Thatch", V(30, 4, 10), C(-188, 11.4, 102.5), 0xc9a45c, M.Grass, { wedge = true })
	part(bar, "Thatch", V(30, 4, 10), C(-188, 11.4, 112.5) * R(0, 180), 0xc9a45c, M.Grass, { wedge = true })
	for i = 0, 4 do
		part(bar, "Stool", V(0.4, 1.6, 1.6), C(-194 + i * 3, 2.8, 103.4) * R(0, 0, 90), bright[i % 4 + 1], nil, { shape = "Cylinder" })
		part(bar, "StoolLeg", V(2.2, 0.3, 0.3), C(-194 + i * 3, 1.6, 103.4) * R(0, 0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
	end
	sign(box(bar, "Sign", -195, -181, 8.8, 11, 98.6, 99, 0x14788c), "בר החוף", 0xffffff, "Front")

	---------------------------------------------------------------- ריהוט רחוב
	-- רמזורים בצומת המרכזי. הלקוח מחליף את האורות לפי Axis
	local lights = folder(city, "TrafficLights")
	for _, d in { { 14.5, -45.5, 180, "Z" }, { -14.5, -74.5, 0, "Z" }, { -14.5, -45.5, 90, "X" }, { 14.5, -74.5, -90, "X" } } do
		local at = C(d[1], 0, d[2]) * R(0, d[3])
		part(lights, "Pole", V(13, 0.5, 0.5), at * C(0, 6.8, 0) * R(0, 0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
		local case = part(lights, "Case", V(1.6, 4.2, 1.2), at * C(0, 11.4, 0.7), 0x17181b)
		case.CanCollide = false
		for i, lamp_ in { { "Red", 0xff3b30 }, { "Yellow", 0xffc21a }, { "Green", 0x34d158 } } do
			local bulb = part(lights, lamp_[1], V(0.2, 1, 1), at * C(0, 12.7 - (i - 1) * 1.3, 1.35) * R(0, 90), lamp_[2], M.Neon, { shape = "Cylinder", collide = false, shadow = false })
			bulb:SetAttribute("Axis", d[4])
		end
	end
	-- תחנות אוטובוס
	for _, b in { { 60, -47, 0 }, { -70, -73, 180 }, { 110, 57.5, 180 } } do
		local at = C(b[1], 0.3, b[2]) * R(0, b[3])
		part(city, "BusBack", V(12, 7, 0.3), at * C(0, 4, 2), 0xbfe3ea, M.Glass, { t = 0.5 })
		part(city, "BusRoof", V(13, 0.4, 5), at * C(0, 7.8, 0.3), 0x14788c)
		part(city, "BusSeat", V(8, 0.4, 1.4), at * C(0, 1.8, 1), 0xb98a56, M.WoodPlanks)
		part(city, "BusSide", V(0.3, 7, 3.6), at * C(6, 4, 0.3), 0x39424a, M.Metal)
		part(city, "BusPole", V(0.4, 7.4, 0.4), at * C(-6, 3.8, 1.8), 0x3a4048, M.Metal)
		sign(part(city, "BusSign", V(6, 1.3, 0.3), at * C(0, 8.6, -1.9), 0x14788c), "תחנת אוטובוס", 0xffffff, "Front")
	end
	-- ערוגות בוגנוויליה, פחים ושיחים
	local flowers = { 0xa83568, 0xb94f7f, 0x96306f, 0xc2693f }
	local function planter(x, z)
		box(city, "Planter", x - 3, x + 3, 0.3, 1.7, z - 1.2, z + 1.2, 0xe9dcc3, M.Limestone)
		for i = -1, 1 do
			part(nature, "Bush", V(2.6, 2.4, 2.4), C(x + i * 1.8, 2.3 + (i == 0 and 0.4 or 0), z), i == 0 and flowers[math.floor(rnd(1, 4.99))] or 0x4e6638, M.LeafyGrass, { shape = "Ball", collide = false })
		end
	end
	for _, p in { { 40, 55 }, { 140, 55 }, { -30, 55 }, { -100, 55 }, { -150, 55 }, { 40, -74.5 }, { 120, -74.5 }, { -50, -74.5 }, { -140, -74.5 }, { 200, 55 }, { 290, 55 },
		{ -200, 55 }, { -290, 55 }, { 72, -7.5 }, { 108, -7.5 }, { -66, -12.5 }, { -20, -12.5 }, { -156, -0.5 }, { -94, -0.5 } } do
		planter(p[1], p[2])
	end
	for _, p in { { 20, 20 }, { 20, -100 }, { -20, -20 }, { -20, -130 }, { 164, 30 }, { -164, -90 }, { 60, 86 }, { -60, 86 }, { 160, 86 }, { -160, 86 } } do
		part(city, "Bin", V(2.6, 1.7, 1.7), C(p[1], 1.6, p[2]) * R(0, 0, 90), 0x3a8f4a, M.Metal, { shape = "Cylinder" })
	end
	-- שולחנות בחוץ ליד הפלאפל והגלידה
	for i, x in { -156, -147, -138, -118, -109, -100 } do
		part(city, "Table", V(0.25, 3.6, 3.6), C(x, 3, -79) * R(0, 0, 90), 0xf2f4f7, nil, { shape = "Cylinder" })
		part(city, "TableLeg", V(2.7, 0.4, 0.4), C(x, 1.65, -79) * R(0, 0, 90), 0x3a4048, M.Metal, { shape = "Cylinder" })
		part(city, "Parasol", V(0.3, 7, 7), C(x, 8, -79) * R(0, 0, 90), i <= 3 and 0xd8351f or 0x20a0b0, M.Fabric, { shape = "Cylinder", collide = false })
		part(city, "ParasolPole", V(5.4, 0.2, 0.2), C(x, 5.6, -79) * R(0, 0, 90), 0xf2f4f7, M.Metal, { shape = "Cylinder", collide = false })
		for _, dx in { -2.8, 2.8 } do
			part(city, "Chair", V(1.5, 0.25, 1.5), C(x + dx, 1.9, -79), 0xf7f8fa)
			part(city, "ChairBack", V(0.2, 1.7, 1.5), C(x + dx * 1.24, 2.8, -79), 0xf7f8fa)
		end
	end
	-- שלטי הכוונה ירוקים מעל הרחוב הראשי
	for _, g in { { 40, "Front", "↑ מרכז העיר   משטרה ←" }, { -100, "Back", "↑ חוף הים   קניון ←" } } do
		box(city, "Gantry", -14, 14, 17, 17.6, g[1] - 0.3, g[1] + 0.3, 0x6c7680, M.Metal)
		for _, x in { -14, 14 } do
			box(city, "GantryPost", x - 0.4, x + 0.4, 0.3, 17.6, g[1] - 0.4, g[1] + 0.4, 0x6c7680, M.Metal)
		end
	end
	sign(box(city, "RoadSign", 1, 13, 13, 17, 40.3, 40.7, 0x1f7a4a), "מרכז העיר\nמשטרה · קניון")
	sign(box(city, "RoadSign", -13, -1, 13, 17, -100.7, -100.3, 0x1f7a4a), "חוף הים\nגלגל ענק · מרינה", 0xffffff, "Front")
	-- מכוניות חונות (עיצוב כללי, רק לתפאורה)
	for _, c in { { -8, -110, 0, 0xe4e5e4 }, { -8, -150, 0, 0x2c4a78 }, { 8, -130, 180, 0x9da2a6 }, { 8, -172, 180, 0x7c2a26 }, { -172, -120, 180, 0xe4e5e4 },
		{ -188, -10, 0, 0x2b2e33 }, { 188, -140, 180, 0xb99a4a }, { 172, 24, 0, 0xdfe0de }, { 231, -21.5, 90, 0x3a5f8f }, { 280, -16, 90, 0xe4e5e4 } } do
		B.civilCar(folder(city, "ParkedCar", "Model"), C(c[1], 0.12, c[2]) * R(0, c[3]), c[4])
	end
	-- צל וירק בין הבניינים
	for _, p in { { 26, -30 }, { 34, 50 }, { 146, 50 }, { 166, 14 }, { -90, 52 }, { -84, 24 }, { -88, 6 }, { -160, -84 }, { 140, -84 }, { 20, -140 }, { -30, -140 },
		{ -100, -140 }, { 90, -140 }, { 160, -140 }, { -200, -90 }, { -240, -92 }, { -285, -92 }, { 205, -92 }, { 250, -92 }, { 290, -92 }, { -60, 18 }, { -40, 38 } } do
		tree(p[1], p[2])
	end
	for _, e in { { 24, 48, -78, -76.4 }, { 104, 128, -78, -76.4 }, { -80, -20, 49.4, 51 }, { -80, -20, 5, 6.4 }, { 206, 290, -8, -6.6 }, { -286, -206, -7, -5.6 } } do
		hedge(e[1], e[2], e[3], e[4])
	end
	-- תמרורים
	for _, p in { { 13.6, 47, 0 }, { -13.6, -37, 180 }, { 193.6, 47, 0 }, { -166.4, 47, 0 }, { 13.6, -83, 0 }, { -193.6, -37, 180 } } do
		local at = C(p[1], 0, p[2]) * R(0, p[3])
		part(city, "SignPole", V(8.4, 0.25, 0.25), at * C(0, 4.2, 0) * R(0, 0, 90), 0x9a9da0, M.Metal, { shape = "Cylinder" })
		for i = 0, 1 do -- מתומן
			for k = 0, 1 do
				part(city, "StopPlate", V(2.1, 0.88, 0.08 + i * 0.01), at * C(0, 7.6, 0.18) * R(0, 0, i * 45 + k * 90), 0xa92a24, M.Metal, { collide = false, shadow = false })
			end
		end
		sign(part(city, "StopText", V(1.7, 0.9, 0.05), at * C(0, 7.6, 0.24), 0xa92a24, nil, { t = 1, collide = false, shadow = false }), "עצור")
	end

	---------------------------------------------------------------- הרובע הצפוני
	require("./north")({
		city = city, ground = ground, nature = nature, points = points, box = box, marker = marker, rnd = rnd, palm = palm, tree = tree, lamp = lamp,
		bench = bench, tower = tower_, hall = hall, Config = require("../src/Config"),
	})

	---------------------------------------------------------------- הרי אילת
	-- הרים פשוטים לפי Land.height. כשהשרת עולה הוא בונה מאותה פונקציה הרים חלקים ומוחק את אלה
	local hills = folder(map, "Hills")
	local function rock(name, size, cf, color, material)
		return part(hills, name, size, cf, color, material, { wedge = true, collide = false, shadow = false })
	end
	local cell = 52
	for x = Land.Bounds[1], Land.Bounds[2] - cell, cell do
		for z = Land.Bounds[3], Land.Bounds[4] - cell, cell do
			local function top(dx, dz)
				return V(x + dx, Land.height(x + dx, z + dz), z + dz)
			end
			local a, b, c, d = top(0, 0), top(cell, 0), top(cell, cell), top(0, cell)
			if math.max(a.Y, b.Y, c.Y, d.Y) > -2 then
				for _, t in { { a, b, c }, { a, c, d } } do
					local mid = (t[1] + t[2] + t[3]) / 3
					local colors = Land.isEast(mid.X) and Land.Colors.East or Land.Colors.West
					B.triangle(rock, "Mountain", t[1], t[2], t[3], 3, colors[math.max(1, Land.layer(mid.X, mid.Y, mid.Z))], M.Rock)
				end
			end
		end
	end
	box(ground, "OuterDesert", -560, -330, -5, -0.2, -840, 260, 0xc89a6c, M.Sand)
	box(ground, "OuterDesertN", -330, 600, -5, -0.2, -840, -620, 0xc89a6c, M.Sand)
	box(ground, "OuterDesertE", 330, 600, -5, -0.2, -620, 600, 0xc89a6c, M.Sand)

	---------------------------------------------------------------- גבולות בלתי נראים
	local edge = folder(map, "Bounds")
	local hidden = { t = 1, shadow = false }
	box(edge, "W", -334, -330, -20, 140, -624, 460, 0xffffff, nil, hidden)
	box(edge, "E", 330, 334, -20, 140, -624, 460, 0xffffff, nil, hidden)
	box(edge, "N", -334, 334, -20, 140, -624, -620, 0xffffff, nil, hidden)
	box(edge, "S", -334, 334, -20, 140, 456, 460, 0xffffff, nil, hidden)
	return map
end
