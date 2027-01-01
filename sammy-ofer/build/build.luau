-- בונה את SammyOfer.rbxl:  lune run build/build.luau
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")

local Instance = roblox.Instance
local CFrame = require("./cframe")
local Vector3, Color3, Enum = roblox.Vector3, roblox.Color3, roblox.Enum
local Vector2, UDim2, UDim = roblox.Vector2, roblox.UDim2, roblox.UDim
local Font = roblox.Font
local ARIMO = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold)
local V, C = Vector3.new, CFrame.new
local RGB = Color3.fromRGB

local loadShared
function loadShared(name)
	local src = fs.readFile("src/shared/" .. name .. ".luau")
	return luau.load(luau.compile(src), {
		debugName = name, injectGlobals = true,
		environment = { script = { Parent = { PhotoIndex = "PhotoIndex" } }, require = loadShared, Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum,
			Vector2 = Vector2, UDim2 = UDim2, UDim = UDim, Font = Font },
	})()
end
local Geo = loadShared("Geo")
local Art = loadShared("Art")

local game = Instance.new("DataModel")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local count = 0

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function model(name, parent)
	return new("Model", { Name = name }, parent)
end
local M = Enum.Material
local function part(parent, size, cf, color, mat, extra)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or M.SmoothPlastic
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	p.Parent = parent
	count += 1
	return p
end
local GHOST = { CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }
local function ghost(parent, size, cf, color, mat, extra)
	local p = part(parent, size, cf, color, mat, GHOST)
	for k, v in extra or {} do
		p[k] = v
	end
	return p
end
-- קורה בין שתי נקודות
local function beam(parent, a, b, t, color, mat)
	local d = b - a
	local up = if math.abs(d.Unit.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)
	return ghost(parent, V(t, t, d.Magnitude), CFrame.lookAt((a + b) / 2, b, up), color, mat or M.Metal)
end
local function label(p, face, text, color, bg, canvas, extra)
	local g = new("SurfaceGui", { Name = "Label", Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = canvas, LightInfluence = 0, Brightness = 1.4, MaxDistance = 2000 }, p)
	local t = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = bg or Color3.new(0, 0, 0),
		BackgroundTransparency = if bg then 0 else 1, BorderSizePixel = 0, Text = text, TextColor3 = color,
		TextScaled = true, FontFace = ARIMO }, g)
	for k, v in extra or {} do
		t[k] = v
	end
	return g
end

local CONCRETE, DARKC = RGB(172, 174, 170), RGB(104, 108, 106)
local STEEL = RGB(226, 232, 230)
local GREEN, DGREEN, WHITE = RGB(0, 132, 66), RGB(0, 92, 48), RGB(240, 244, 240)

local Map = model("SammyOfer", Workspace)

---------------------------------------------------------------- מגרש
local pitch = model("Pitch", Map)
for i = 0, 19 do
	part(pitch, V(344 / 20, 2, 232), C(-172 + 344 / 20 * (i + 0.5), -1, 0),
		if i % 2 == 0 then RGB(74, 138, 46) else RGB(92, 160, 56), M.Grass)
end
local function line(x, z, w, d, rot)
	ghost(pitch, V(w, 0.06, d), C(x, 0.04, z) * CFrame.Angles(0, rot or 0, 0), WHITE)
end
local LW = 0.45
for _, s in { -1, 1 } do
	line(0, s * 97, 300 + LW, LW) -- קווי צד
	line(s * 150, 0, LW, 194)
	line(s * (150 - 47), 0, LW, 115) -- רחבה
	for _, k in { -1, 1 } do
		line(s * (150 - 23.5), k * 57.5, 47, LW)
		line(s * (150 - 8), k * 26, 16, LW)
	end
	line(s * (150 - 16), 0, LW, 52)
	ghost(pitch, V(0.07, 1.3, 1.3), C(s * (150 - 31), 0.04, 0) * CFrame.Angles(0, 0, math.pi / 2), WHITE, nil, { Shape = Enum.PartType.Cylinder })
end
line(0, 0, LW, 194)
ghost(pitch, V(0.07, 1.6, 1.6), C(0, 0.04, 0) * CFrame.Angles(0, 0, math.pi / 2), WHITE, nil, { Shape = Enum.PartType.Cylinder })
local function arc(cx, cz, r, a0, a1, n)
	for i = 0, n - 1 do
		local a = a0 + (a1 - a0) * (i + 0.5) / n
		line(cx + math.cos(a) * r, cz + math.sin(a) * r, LW, r * (a1 - a0) / n + 0.25, -a)
	end
end
arc(0, 0, 26, 0, math.pi * 2, 48)
local k = math.acos(16 / 26)
arc(-119, 0, 26, -k, k, 12)
arc(119, 0, 26, math.pi - k, math.pi + k, 12)
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		local a = if sx > 0 then (if sz > 0 then math.pi else math.pi / 2) else (if sz > 0 then math.pi * 1.5 else 0)
		arc(sx * 150, sz * 97, 2.9, a, a + math.pi / 2, 6)
		ghost(pitch, V(0.22, 5, 0.22), C(sx * 150, 2.5, sz * 97), RGB(250, 220, 60))
		ghost(pitch, V(1.6, 1.1, 0.06), C(sx * 150 - sx * 0.85, 4.4, sz * 97), GREEN, M.Fabric)
	end
end
-- שערים עם רשת
for _, s in { -1, 1 } do
	local g = model(if s < 0 then "GoalWest" else "GoalEast", Map)
	local function post(size, cf)
		part(g, size, cf, WHITE, M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	end
	for _, z in { -10.5, 10.5 } do
		post(V(7.2, 0.5, 0.5), C(s * 150, 3.6, z) * CFrame.Angles(0, 0, math.pi / 2))
		beam(g, V(s * 150, 7, z), V(s * 153, 7, z), 0.16, WHITE)
		beam(g, V(s * 153, 7, z), V(s * 156.5, 0, z), 0.16, WHITE)
	end
	post(V(21.5, 0.5, 0.5), C(s * 150, 7.1, 0) * CFrame.Angles(0, math.pi / 2, 0))
	local net = RGB(235, 240, 238)
	local function str(a, b)
		beam(g, a, b, 0.05, net, M.Fabric).Transparency = 0.25
	end
	for i = 0, 21 do
		local z = -10.5 + i
		str(V(s * 153, 7, z), V(s * 156.5, 0, z))
		str(V(s * 150, 7, z), V(s * 153, 7, z))
	end
	for i = 0, 7 do
		local x = s * (156.5 - 3.5 * i / 7)
		str(V(x, i, -10.5), V(x, i, 10.5))
		for _, z in { -10.5, 10.5 } do
			str(V(s * 150, i, z), V(x, i, z))
		end
	end
	for i = 1, 2 do
		str(V(s * (150 + i), 7, -10.5), V(s * (150 + i), 7, 10.5))
	end
end
-- ספסלים
for _, x in { -34, 34 } do
	local b = model("Dugout", Map)
	local z = -107
	part(b, V(34, 0.5, 7), C(x, 0.25, z), DARKC, M.Concrete)
	part(b, V(34, 6.5, 0.4), C(x, 3.5, z - 3.4), RGB(190, 220, 210), M.Glass, { Transparency = 0.45 })
	part(b, V(34, 0.4, 7.4), C(x, 6.9, z) * CFrame.Angles(math.rad(6), 0, 0), if x < 0 then GREEN else RGB(40, 60, 120), M.Metal)
	for i = 0, 11 do
		part(b, V(2.1, 0.5, 2), C(x - 15 + i * 2.75, 1.9, z - 1.2), if x < 0 then GREEN else RGB(40, 60, 120), M.Plastic)
		part(b, V(2.1, 2.6, 0.5), C(x - 15 + i * 2.75, 3.2, z - 2.3), if x < 0 then GREEN else RGB(40, 60, 120), M.Plastic)
	end
	for _, e in { -17, 17 } do
		part(b, V(0.3, 6.5, 6.5), C(x + e, 3.5, z), RGB(190, 220, 210), M.Glass, { Transparency = 0.5 })
	end
end

---------------------------------------------------------------- יציעים
local stands = model("Stands", Map)
local CSEG = 8 -- חלקים בכל פינה
local function eachSeg(sec, fn) -- u, מידת רוחב לפי מרחק
	if sec.corner then
		for i = 0, CSEG - 1 do
			fn((i + 0.5) * math.pi / 2 / CSEG, function(d)
				return 2 * (Geo.R + d) * math.tan(math.pi / 4 / CSEG) + 0.12
			end)
		end
	else
		fn(0, function()
			return sec.len
		end)
	end
end
local seatColors = { RGB(0, 120, 62), RGB(0, 138, 72), RGB(0, 104, 54), RGB(18, 150, 84) }
local seed = 7
local function rnd(n)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return math.floor(seed / 65536) % n + 1
end
for _, tierName in { "Lower", "Upper" } do
	local T = Geo[tierName]
	for _, sec in Geo.Sections do
		local m = model(tierName .. "_" .. sec.id, stands)
		for r = 0, T.rows - 1 do
			local d, y = T.d0 + r * T.depth, T.y0 + r * T.rise
			local th = if tierName == "Lower" then 2.4 else 3.4
			local blocks = Geo.blocks(sec)
			if sec.id == "E" and tierName == "Lower" then
				for _, s in { -1, 1 } do
					part(m, V(67.2, th, T.depth), Geo.at(sec, s * 50.4, d + 1.5, y - th / 2), CONCRETE, M.Concrete)
					part(m, V(0.6, y, T.depth), Geo.at(sec, s * 16.8, d + 1.5, y / 2), DARKC, M.Concrete)
				end
			else
				eachSeg(sec, function(u, w)
					part(m, V(w(d + 3), th, T.depth), Geo.at(sec, u, d + 1.5, y - th / 2), CONCRETE, M.Concrete)
				end)
			end
			-- כיסאות
			for bi, b in blocks do
				if Geo.isGate(sec, tierName, bi) then
					continue
				end
				local sc = if sec.corner then Geo.R + d + 2.3 else 1
				local u0, u1 = b[1] + Geo.AISLE / sc, b[2] - Geo.AISLE / sc
				local n = if sec.corner then 4 else 2
				for i = 0, n - 1 do
					local u = u0 + (u1 - u0) * (i + 0.5) / n
					local w = (u1 - u0) * sc / n - 0.15
					local col = seatColors[rnd(#seatColors)]
					if rnd(9) == 1 then
						col = WHITE
					end
					ghost(m, V(w, 0.25, 1), Geo.at(sec, u, d + 2.1, y + 1.05), col, M.Plastic)
					ghost(m, V(w, 1.3, 0.22), Geo.at(sec, u, d + 2.7, y + 1.7), col, M.Plastic)
				end
			end
			-- חצאי מדרגות במעברים
			if r > 0 then
				for _, b in blocks do
					local sc = if sec.corner then Geo.R + d else 1
					part(m, V(Geo.AISLE * 2, T.rise / 2, 1.4), Geo.at(sec, b[2] - Geo.AISLE / sc * (if sec.corner then 1 else 0), d - 0.7, y - T.rise * 0.75),
						RGB(214, 196, 96), M.Concrete)
				end
			end
		end
	end
end

-- שביל קדמי, קיר, ומדרגות מהמגרש
local front = model("FrontWall", Map)
for _, sec in Geo.Sections do
	if sec.id == "E" then
		for _, s in { -1, 1 } do
			part(front, V(67.2, 3, 4), Geo.at(sec, s * 50.4, 2, 1.5), CONCRETE, M.Concrete)
		end
	else
		eachSeg(sec, function(u, w)
			part(front, V(w(4), 3, 4), Geo.at(sec, u, 2, 1.5), CONCRETE, M.Concrete)
		end)
	end
	for bi, b in Geo.blocks(sec) do
		if Geo.isGate(sec, "Lower", bi) then
			continue
		end
		if sec.corner then
			for i = 0, 1 do
				local u = b[1] + (b[2] - b[1]) * (i + 0.5) / 2
				part(front, V(15.9, 5.6, 0.5), Geo.at(sec, u, 0, 2.8), DARKC, M.Concrete)
			end
		else
			local w = b[2] - b[1]
			part(front, V(w - 5, 5.6, 0.5), Geo.at(sec, (b[1] + b[2]) / 2, 0, 2.8), DARKC, M.Concrete)
			-- לוחות LED
			local led = ghost(front, V(w - 5.4, 3, 0.3), Geo.at(sec, (b[1] + b[2]) / 2, -0.5, 2.6), RGB(6, 60, 34), M.SmoothPlastic, { Name = "LED" })
			led:AddTag("LED")
			label(led, Enum.NormalId.Front, "מכבי חיפה", WHITE, GREEN, Vector2.new(600, 60))
			if b[2] < sec.len / 2 - 1 and not (sec.id == "E") then
				for st = 1, 2 do
					part(front, V(4, st, 1.5), Geo.at(sec, b[2], -0.75 - (2 - st) * 1.5, st / 2), RGB(214, 196, 96), M.Concrete)
				end
			end
		end
	end
end

-- מסדרון, תקרת ביניים, עמודים וטבעת LED
local conc = model("Concourse", Map)
for _, sec in Geo.Sections do
	eachSeg(sec, function(u, w)
		part(conc, V(w(97), 1.5, 39), Geo.at(sec, u, 77.5, Geo.ConcourseY - 0.75), RGB(150, 152, 148), M.Concrete)
		if sec.id ~= "E" then
			part(conc, V(w(58.5), 28.5, 0.8), Geo.at(sec, u, 58.4, 14.25), DARKC, M.Concrete)
		end
		-- חזית היציע העליון
		local f = ghost(conc, V(w(52), 4.4, 0.6), Geo.at(sec, u, 51.6, 38), RGB(20, 26, 24), M.Metal)
		f.CanCollide = true
		ghost(conc, V(w(51), 2.2, 0.2), Geo.at(sec, u, 51.2, 37.6), RGB(0, 190, 92), M.Neon, { Name = "Ribbon" }):AddTag("NightGlow")
		ghost(conc, V(w(51), 0.25, 0.25), Geo.at(sec, u, 51.8, 42.9), STEEL, M.Metal)
		part(conc, V(w(52), 2.8, 0.15), Geo.at(sec, u, 51.8, 41.4), RGB(200, 225, 215), M.Glass, { Transparency = 0.7 })
		part(conc, V(w(97), 1.2, 4), Geo.at(sec, u, 96, Geo.TopY - 0.6), CONCRETE, M.Concrete)
		-- מעקה אחורי ומסגרת תא הכבוד
		part(conc, V(w(106), 4, 0.3), Geo.at(sec, u, 106, Geo.ConcourseY + 2), STEEL, M.Metal, { Transparency = 0.1 })
	end)
	if sec.id == "E" then
		for _, s in { -1, 1 } do
			part(conc, V(67.2, 28.5, 0.8), Geo.at(sec, s * 50.4, 58.4, 14.25), DARKC, M.Concrete)
		end
	end
	local us = {}
	if sec.corner then
		for i = 0, 2 do
			table.insert(us, (i + 0.5) * math.pi / 6)
		end
	else
		local n = math.floor(sec.len / 28)
		for i = 0, n - 1 do
			table.insert(us, -sec.len / 2 + sec.len * (i + 0.5) / n)
		end
	end
	for _, u in us do
		part(conc, V(1.8, 16, 1.8), Geo.at(sec, u, 64, 38), STEEL, M.Concrete)
		if not (sec.id == "E" and math.abs(u) < 17) then
			part(conc, V(2.6, 30, 2.6), Geo.at(sec, u, 90, 14.25), CONCRETE, M.Concrete)
		end
		local L = ghost(conc, V(8, 0.3, 1), Geo.at(sec, u, 72, 44), RGB(255, 246, 225), M.Neon)
		new("PointLight", { Range = 34, Brightness = 0.9, Color = RGB(255, 240, 215), Shadows = false }, L)
	end
end

-- מדרגות: קרקע > מסדרון > יציע עליון
local stairs = model("Stairs", Map)
for id, off in { N = 0, S = 0, W = 16 } do
	local sec = Geo.ById[id]
	local function flight(u0, y0, n)
		for i = 0, n - 1 do
			part(stairs, V(2.1, 1, 8), Geo.at(sec, u0 + i * 2 + 1, 101.5, y0 + i + 0.5), RGB(190, 192, 188), M.Concrete)
		end
		local len = n * 2
		local cf = Geo.at(sec, u0 + len / 2, 97.2, y0 + n / 2 + 3.4)
		local a = math.atan2(n, len)
		for _, dd in { 97.4, 105.6 } do
			local rail = Geo.at(sec, u0 + len / 2, dd, y0 + n / 2 + 3.4) * CFrame.Angles(0, 0, -a)
			part(stairs, V(math.sqrt(len * len + n * n), 0.3, 0.3), rail, GREEN, M.Metal)
		end
		return cf
	end
	flight(-100 + off, 0, 30)
	part(stairs, V(12, 1.5, 9), Geo.at(sec, -34 + off, 101.5, Geo.ConcourseY - 0.75), CONCRETE, M.Concrete)
	flight(-28 + off, Geo.ConcourseY, 37)
	part(stairs, V(12, 1.2, 9), Geo.at(sec, 52 + off, 101.5, Geo.TopY - 0.6), CONCRETE, M.Concrete)
	local sign = ghost(stairs, V(18, 4, 0.4), Geo.at(sec, -36 + off, 95, 41), RGB(10, 70, 40), M.Metal)
	label(sign, Enum.NormalId.Front, "ליציע העליון ⬆", WHITE, GREEN, Vector2.new(450, 100))
end

-- מזנונים
for i, s in { { "N", -90 }, { "N", 90 }, { "S", -90 }, { "S", 90 }, { "W", -50 }, { "E", 40 } } do
	local sec = Geo.ById[s[1]]
	local kiosk = model("Kiosk" .. i, Map)
	local function at(du, d, y)
		return Geo.at(sec, s[2] + du, d, y)
	end
	part(kiosk, V(18, 3.6, 2), at(0, 84, 31.8), GREEN, M.WoodPlanks)
	part(kiosk, V(19, 0.4, 3), at(0, 83.8, 33.8), WHITE, M.Marble)
	part(kiosk, V(18, 11, 0.5), at(0, 92, 35.5), RGB(70, 50, 36), M.WoodPlanks)
	local top = part(kiosk, V(20, 2.8, 10), at(0, 87.5, 42), DGREEN, M.Metal)
	label(top, Enum.NormalId.Front, ({ "פלאפל הכרמל", "נקניקיות", "שתייה קרה", "גרעינים ופופקורן", "חנות האוהדים", "קפה היציע" })[i], WHITE, GREEN, Vector2.new(700, 98))
	for j = 0, 5 do
		ghost(kiosk, V(1, 1.4, 1), at(-7 + j * 2.8, 84, 34.7), ({ RGB(210, 60, 40), RGB(240, 190, 70), WHITE })[j % 3 + 1])
	end
end

---------------------------------------------------------------- גג
local roof = model("Roof", Map)
local function roofFrame(sec, u, d)
	return 84 + (d - 16) * 0.1
end
local tilt = -math.atan(0.1)
for _, sec in Geo.Sections do
	eachSeg(sec, function(u, w)
		for _, band in { { 16, 34, 0.45 }, { 34, 72, 0.06 }, { 72, 112, 0 } } do
			local d = (band[1] + band[2]) / 2
			local cf = Geo.at(sec, u, d, roofFrame(sec, u, d) + 5.5) * CFrame.Angles(-tilt * -1, 0, 0)
			part(roof, V(w(band[2]), 0.5, band[2] - band[1] + 0.3), cf, if band[3] > 0.4 then RGB(226, 240, 236) else RGB(236, 238, 236), M.SmoothPlastic,
				{ Transparency = band[3], CastShadow = band[3] < 0.4 })
		end
		-- קורת טבעת ותאורת הצפה
		ghost(roof, V(w(17), 0.7, 0.7), Geo.at(sec, u, 17, 84), STEEL, M.Metal)
		ghost(roof, V(w(17), 0.7, 0.7), Geo.at(sec, u, 17, 88.4), STEEL, M.Metal)
		ghost(roof, V(w(96), 0.9, 0.9), Geo.at(sec, u, 96, 91), STEEL, M.Metal)
		local n = if sec.corner then 2 else math.floor(sec.len / 7)
		for i = 0, n - 1 do
			local uu = if sec.corner then u + (i - 0.5) * 0.1 else -sec.len / 2 + (i + 0.5) * sec.len / n
			ghost(roof, V(3.4, 1.9, 0.5), Geo.at(sec, uu, 16.2, 86.2) * CFrame.Angles(math.rad(-38), 0, 0), RGB(255, 255, 248), M.Neon, { Name = "Flood" }):AddTag("Flood")
		end
	end)
	-- מסבכים
	local us = {}
	if sec.corner then
		for i = 0, 3 do
			table.insert(us, (i + 0.5) * math.pi / 8)
		end
	else
		local n = math.floor(sec.len / 23)
		for i = 0, n - 1 do
			table.insert(us, -sec.len / 2 + sec.len * (i + 0.5) / n)
		end
	end
	for _, u in us do
		local function P(d, y)
			return Geo.at(sec, u, d, y).Position
		end
		beam(roof, P(17, 88.6), P(108, 98), 0.7, STEEL)
		beam(roof, P(17, 84), P(96, 84), 0.7, STEEL)
		local prev = P(17, 84)
		for i = 1, 7 do
			local d = 17 + i * 11.3
			local p = if i % 2 == 1 then P(d, 88.6 + (d - 17) * 0.103) else P(d, 84)
			beam(roof, prev, p, 0.45, STEEL)
			prev = p
		end
		beam(roof, P(96, 84), P(107, 40), 1.4, STEEL)
		beam(roof, P(107, 98), P(107, 0), 1.6, STEEL)
	end
end

---------------------------------------------------------------- מעטפת חיצונית
local shell = model("Facade", Map)
local GOLD = { RGB(206, 150, 92), RGB(194, 138, 82), RGB(216, 164, 106) }
for _, sec in Geo.Sections do
	local n = if sec.corner then 12 else math.floor(sec.len / 14)
	for i = 0, n - 1 do
		local u = if sec.corner then (i + 0.5) * math.pi / 2 / n else -sec.len / 2 + (i + 0.5) * sec.len / n
		local ring = Geo.ring(sec, u)
		local wave = math.sin(ring * math.pi * 4)
		local bottom = 17 + 7 * math.sin(ring * math.pi * 4 + 1)
		local top = 90 + 11 * wave
		local w = (if sec.corner then 2 * (Geo.R + 116) * math.tan(math.pi / 4 / n) else sec.len / n) + 0.1
		for b = 0, 2 do
			local h = (top - bottom) / 3
			local y = bottom + h * (b + 0.5)
			local bulge = ({ 110.6, 113.4, 113.2 })[b + 1]
			local cf = Geo.at(sec, u, bulge, y) * CFrame.Angles(math.rad(({ 8, 1, -6 })[b + 1]), 0, 0)
			part(shell, V(w, h + 1, 0.8), cf, GOLD[(i + b) % 3 + 1], M.Metal, { Name = "FacadePanel" }):AddTag("Facade")
		end
		if i % 2 == 0 then
			local up = ghost(shell, V(w * 0.7, 0.4, 0.6), Geo.at(sec, u, 112.5, bottom - 0.6), RGB(255, 150, 40), M.Neon, { Name = "Uplight" })
			up:AddTag("NightGlow")
		end
	end
end
-- שלט השם
for _, s in { { "E", 0 }, { "N", 60 }, { "W", 0 }, { "S", -60 } } do
	local sec = Geo.ById[s[1]]
	local sg = ghost(shell, V(96, 22, 0.5), Geo.at(sec, s[2], 116.5, 58) * CFrame.Angles(0, math.pi, 0), WHITE, M.SmoothPlastic, { Transparency = 1, Name = "NameSign" })
	label(sg, Enum.NormalId.Front, "אצטדיון סמי עופר\nSAMMY OFER STADIUM", RGB(236, 226, 255), nil, Vector2.new(960, 220), { RichText = false })
end

---------------------------------------------------------------- מסכי ענק
for i, s in { { "NE", math.pi / 4 }, { "SW", math.pi / 4 } } do
	local sec = Geo.ById[s[1]]
	local sb = model("Scoreboard" .. i, Map)
	local cf = Geo.at(sec, s[2], 24, 72) * CFrame.Angles(math.rad(-8), 0, 0)
	part(sb, V(62, 32, 2.4), cf * C(0, 0, 1.4), RGB(18, 22, 20), M.Metal)
	local scr = ghost(sb, V(59, 29.5, 0.2), cf * C(0, 0, 0.1), RGB(4, 20, 12), M.SmoothPlastic, { Name = "Screen" })
	scr:AddTag("ScoreScreen")
	for _, x in { -24, 24 } do
		ghost(sb, V(1, 5, 1), cf * C(x, 17, 2), STEEL, M.Metal)
	end
end

---------------------------------------------------------------- יציע הקופים הירוקים
local W = Geo.ById.W
local apes = model("GreenApes", Map)
-- באנר גדר קדמי
local fence = ghost(apes, V(60, 5, 0.25), Geo.at(W, 0, -0.9, 3.4), RGB(10, 16, 12), M.Fabric, { Name = "FenceBanner" })
Art.surface(fence, Enum.NormalId.Front, "fence", 2, 0, 0, 600, 100).CanvasSize = Vector2.new(1200, 200)
for _, u in { -52, 52 } do -- באנר GA המצולם, הלקוח מלביש עליו את התמונה
	ghost(apes, V(26, 5.4, 0.15), Geo.at(W, u, -0.9, 3.5), RGB(10, 16, 12), M.Fabric, { Name = "PhotoBanner" }):AddTag("PhotoBanner")
end
-- במת הקאפו והתופים
part(apes, V(40, 0.6, 9), Geo.at(W, 0, -7, 2.7), RGB(44, 48, 46), M.DiamondPlate, { Name = "Stage" })
for _, u in { -19, -6, 6, 19 } do
	for _, d in { -11, -3 } do
		part(apes, V(0.5, 2.4, 0.5), Geo.at(W, u, d, 1.2), STEEL, M.Metal)
	end
end
for _, s in { -1, 1 } do
	part(apes, V(3, 0.9, 5), Geo.at(W, s * 22.8, -7, 0.45), DARKC, M.Metal)
	part(apes, V(1.6, 1.8, 5), Geo.at(W, s * 20.8, -7, 0.9), DARKC, M.Metal)
end
local drums = model("Drums", apes)
for i, u in { -14, -5, 5, 14 } do
	local d = model("Drum" .. i, drums)
	local cf = Geo.at(W, u, -6.4, 5.2)
	local lay = cf * CFrame.Angles(math.rad(-28), 0, math.rad(90))
	local body = part(d, V(2.6, 4.2, 4.2), lay, if i % 2 == 0 then GREEN else WHITE, M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Name = "Body", CanCollide = false })
	body:AddTag("Drum")
	body:SetAttribute("Index", i)
	for _, s in { -1, 1 } do
		ghost(d, V(0.16, 3.9, 3.9), lay * C(s * 1.3, 0, 0), RGB(250, 248, 238), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Name = "Head" })
		ghost(d, V(0.35, 4.45, 4.45), lay * C(s * 1.15, 0, 0), RGB(30, 30, 30), M.Metal, { Shape = Enum.PartType.Cylinder })
	end
	for _, s in { -1, 1 } do
		beam(d, (cf * C(s * 1.4, -0.8, 0)).Position, (cf * C(s * 1.4, -2.2, 0.9)).Position, 0.25, RGB(40, 40, 40))
	end
	new("ProximityPrompt", { Name = "DrumPrompt", ActionText = "לתופף", ObjectText = "תוף הקופים", HoldDuration = 0, MaxActivationDistance = 11, RequiresLineOfSight = false }, body)
end
-- עמדת תפאורות
local desk = part(apes, V(5, 3.4, 2), Geo.at(W, 30, -6, 1.7), DGREEN, M.Metal, { Name = "TifoDesk" })
label(desk, Enum.NormalId.Back, "תפאורות", WHITE, GREEN, Vector2.new(250, 170))
label(desk, Enum.NormalId.Front, "תפאורות", WHITE, GREEN, Vector2.new(250, 170))
new("ProximityPrompt", { Name = "TifoPrompt", ActionText = "לבחור תפאורה", ObjectText = "עמדת התפאורות", MaxActivationDistance = 11, RequiresLineOfSight = false }, desk)
-- מתקן דגלים ואבוקות
local rack = part(apes, V(5, 3.4, 2), Geo.at(W, -30, -6, 1.7), RGB(90, 60, 40), M.WoodPlanks, { Name = "FlagRack" })
label(rack, Enum.NormalId.Back, "דגלים", WHITE, GREEN, Vector2.new(250, 170))
label(rack, Enum.NormalId.Front, "דגלים", WHITE, GREEN, Vector2.new(250, 170))
new("ProximityPrompt", { Name = "FlagPrompt", ActionText = "לקחת דגל", ObjectText = "מתקן הדגלים", MaxActivationDistance = 11, RequiresLineOfSight = false }, rack)
for i = -2, 2 do
	beam(apes, Geo.at(W, -30 + i * 0.8, -6, 2).Position, Geo.at(W, -30 + i * 1.3, -6.3, 9).Position, 0.16, RGB(220, 220, 210), M.Wood)
end

-- עמדות דגלים קבועות ביציע. הלקוח מצייר את הבד המתנופף
local flagPts = model("FlagPoints", Map)
local function flagPoint(sec, u, d, y, design, size, active)
	local p = ghost(flagPts, V(0.3, 0.3, 0.3), Geo.at(sec, u, d, y), WHITE, nil, { Transparency = 1, Name = "FlagPoint" })
	p:SetAttribute("Design", design)
	p:SetAttribute("Size", size)
	p:SetAttribute("Active", active)
	p:AddTag("FlagPoint")
	return p
end
local designs = { "gold", "star", "israel", "club", "roar", "apes", "bite", "ape2" }
for i = 1, 8 do
	local b = ({ -67, -50, -33.6, -16.8, 16.8, 33.6, 50, 67 })[i]
	local row = ({ 2, 6, 1, 8, 9, 1, 5, 3 })[i]
	local p = flagPoint(W, b, 4 + row * 3 + 1.2, 3 + row * 1.5 + 2.4, designs[i], 11, true)
	p.CanQuery = true
	new("ProximityPrompt", { Name = "WavePrompt", ActionText = "להניף / להוריד", ObjectText = "דגל ענק", MaxActivationDistance = 10, RequiresLineOfSight = false }, p)
end
flagPoint(Geo.ById.N, 70, 20, 13, "club", 9, true)
flagPoint(Geo.ById.N, -70, 20, 13, "israel", 9, true)
flagPoint(Geo.ById.S, 70, 20, 13, "greek", 9, true)
flagPoint(Geo.ById.S, -70, 20, 13, "roar", 9, true)
flagPoint(Geo.ById.S, 70, 20, 13, "star", 9, true)
flagPoint(Geo.ById.S, -70, 20, 13, "club", 9, true)

---------------------------------------------------------------- סביבה חיצונית
local out = model("Outside", Map)
local PAV = RGB(168, 162, 150)
-- רצפה חיצונית סביב המגרש (ארבע יריעות סביב משטח הדשא)
part(out, V(1400, 2, 384), C(0, -1.05, 308), PAV, M.Concrete)
part(out, V(1400, 2, 384), C(0, -1.05, -308), PAV, M.Concrete)
part(out, V(528, 2, 232), C(436, -1.05, 0), PAV, M.Concrete)
part(out, V(528, 2, 232), C(-436, -1.05, 0), PAV, M.Concrete)
-- שביל השחקנים מתחת ליציע
part(out, V(120, 0.1, 20), C(232, 0, 0), DGREEN, M.Fabric)
local gateSign = ghost(out, V(30, 5, 0.5), Geo.at(Geo.ById.E, 0, 57.4, 25.5), GREEN, M.Metal)
label(gateSign, Enum.NormalId.Front, "ברוכים הבאים לבית הירוק", WHITE, GREEN, Vector2.new(900, 150))
label(gateSign, Enum.NormalId.Back, "כניסה למגרש", WHITE, GREEN, Vector2.new(900, 150))
-- כביש וחניה
part(out, V(1400, 0.2, 44), C(0, 0, 400), RGB(58, 60, 62), M.Asphalt)
for x = -680, 680, 40 do
	ghost(out, V(16, 0.1, 0.8), C(x, 0.14, 400), WHITE)
end
local carCols = { RGB(200, 30, 30), RGB(230, 230, 230), RGB(40, 60, 140), RGB(20, 20, 24), RGB(0, 120, 60), RGB(170, 170, 175) }
for row = 0, 1 do
	for i = 0, 21 do
		local x, z = -330 + i * 30, -300 - row * 46
		ghost(out, V(0.5, 0.1, 20), C(x - 7, 0.01, z), WHITE)
		if (i * 7 + row * 5) % 4 ~= 0 then
			local col = carCols[(i * 5 + row) % 6 + 1]
			part(out, V(7.4, 2.6, 16), C(x, 2.2, z), col, M.Metal)
			part(out, V(6.6, 2.2, 8.4), C(x, 4.6, z + 0.6), RGB(28, 34, 40), M.Glass)
			for _, sx in { -3.5, 3.5 } do
				for _, sz in { -5, 5 } do
					ghost(out, V(1, 2.6, 2.6), C(x + sx, 1.3, z + sz), RGB(18, 18, 18), M.Rubber, { Shape = Enum.PartType.Cylinder })
				end
			end
		end
	end
end
-- עצים, פנסים ודגלי כניסה
local function tree(x, z, s)
	part(out, V(9 * s, 1.5, 1.5), C(x, 4.5 * s, z) * CFrame.Angles(0, 0, math.pi / 2), RGB(96, 66, 42), M.Wood, { Shape = Enum.PartType.Cylinder })
	for i, o in { { 0, 11, 0, 9 }, { 3, 9, 1, 6.5 }, { -3, 9.4, -1.5, 7 }, { 0.5, 9, -3, 6 } } do
		ghost(out, V(o[4], o[4], o[4]) * s, C(x + o[1] * s, o[2] * s, z + o[3] * s), if i % 2 == 0 then RGB(52, 104, 44) else RGB(66, 122, 52), M.Grass, { Shape = Enum.PartType.Ball, CastShadow = true })
	end
end
for i = 0, 15 do
	local x = -300 + i * 40
	tree(x, 352, 1 + (i % 3) * 0.18)
	tree(x + 14, -262, 1 + ((i + 1) % 3) * 0.2)
end
for i = 0, 7 do
	tree(-372, -140 + i * 40, 1.2)
	if math.abs(-140 + i * 40) > 30 then
		tree(400, -140 + i * 40, 1.1)
	end
end
local function lamp(x, z)
	part(out, V(0.7, 20, 0.7), C(x, 10, z), RGB(50, 54, 54), M.Metal)
	local h = ghost(out, V(5, 0.5, 1.6), C(x, 20, z), RGB(255, 236, 200), M.Neon)
	h:AddTag("NightGlow")
	local l = new("PointLight", { Name = "NightLight", Range = 46, Brightness = 1.3, Color = RGB(255, 226, 180), Shadows = false }, h)
	l:AddTag("NightLight")
end
for i = -3, 3 do
	lamp(i * 80, 330)
	lamp(i * 80, -245)
end
for _, z in { -90, -45, 45, 90 } do
	lamp(345, z)
	lamp(-345, z)
end
for i, z in { -36, -24, 24, 36 } do
	part(out, V(0.5, 34, 0.5), C(322, 17, z), STEEL, M.Metal)
	flagPoint(Geo.ById.E, z, 322 - 180, 27, if i % 2 == 0 then "club" else "apes", 9, true):SetAttribute("Fixed", true)
end
-- שערי כניסה
for i = -2, 2 do
	part(out, V(2, 5, 4), C(316, 2.5, i * 9), GREEN, M.Metal)
	ghost(out, V(0.3, 0.3, 5), C(316, 3.4, i * 9 + 3.4), STEEL, M.Metal)
end
-- פסל כדור ברחבה
part(out, V(14, 3, 14), C(360, 1.5, 0), CONCRETE, M.Marble)
part(out, V(10, 10, 10), C(360, 8, 0), WHITE, M.Marble, { Shape = Enum.PartType.Ball })
for i = 0, 7 do
	local a = i * math.pi / 4
	local y = if i % 2 == 0 then 0.45 else -0.35
	local dir = V(math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y))
	ghost(out, V(0.5, 3, 3), CFrame.lookAt(V(360, 8, 0) + dir * 4.85, V(360, 8, 0) + dir * 9) * CFrame.Angles(0, math.pi / 2, 0), RGB(0, 110, 58), M.Marble, { Shape = Enum.PartType.Cylinder, Color = RGB(0, 110, 58) })
end

---------------------------------------------------------------- תאורת מגרש, נקודות כניסה ומחסום
local lights = model("PitchLights", Map)
for _, x in { -130, -65, 0, 65, 130 } do
	for _, z in { -75, 0, 75 } do
		local p = ghost(lights, V(1, 1, 1), C(x, 30, z), WHITE, nil, { Transparency = 1 })
		new("PointLight", { Name = "NightLight", Range = 60, Brightness = 1.5, Color = RGB(244, 250, 255), Shadows = false }, p):AddTag("NightLight")
	end
end
local sp = Geo.at(W, 0, -24, 0.6)
new("SpawnLocation", { Name = "Spawn", Anchored = true, Size = V(14, 1, 14), CFrame = CFrame.lookAt(sp.Position, sp.Position + V(-1, 0, 0)), Transparency = 1, CanCollide = false,
	Neutral = true, Duration = 0, CanQuery = false }, Map)
for _, b in { { 0, 400, 1400, 2, 500 }, { 0, -400, 1400, 2, 500 } } do
	ghost(Map, V(1400, 200, 2), C(0, 99, math.sign(b[2]) * 470), WHITE, nil, { Transparency = 1, CanCollide = true, Name = "Barrier" })
end
for _, s in { -1, 1 } do
	ghost(Map, V(2, 200, 940), C(s * 560, 99, 0), WHITE, nil, { Transparency = 1, CanCollide = true, Name = "Barrier" })
end
Workspace.FallenPartsDestroyHeight = -200

---------------------------------------------------------------- תאורת עולם
Lighting.ClockTime = 20.5
Lighting.GeographicLatitude = 32.8
Lighting.Brightness = 2
Lighting.Ambient = RGB(88, 96, 100)
Lighting.OutdoorAmbient = RGB(104, 112, 120)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.8
Lighting.ExposureCompensation = 0.1
Lighting.GlobalShadows = true
for _, kv in { { "Technology", "Technology", "Future" }, { "LightingStyle", "LightingStyle", "Realistic" }, { "PrioritizeLightingQuality" } } do
	local ok, e = pcall(function()
		Lighting[kv[1]] = if kv[2] then Enum[kv[2]][kv[3]] else true
	end)
	if not ok then print("note", kv[1], e) end
end
new("BloomEffect", { Name = "Bloom", Intensity = 0.55, Size = 30, Threshold = 1.35 }, Lighting)
new("ColorCorrectionEffect", { Name = "Color", Contrast = 0.1, Saturation = 0.14, Brightness = 0.01 }, Lighting)
new("SunRaysEffect", { Name = "SunRays", Intensity = 0.06, Spread = 0.7 }, Lighting)
new("Atmosphere", { Name = "Atmosphere", Density = 0.24, Offset = 0.1, Color = RGB(190, 205, 215), Decay = RGB(90, 110, 130), Glare = 0.1, Haze = 1 }, Lighting)

---------------------------------------------------------------- סקריפטים
local RS = game:GetService("ReplicatedStorage")
local function addScripts(dir, parent, default)
	for _, f in fs.readDir(dir) do
		local name = f:match("^(.-)%.luau$")
		if name then
			local class = default
			if name:match("%.server$") then
				class, name = "Script", name:gsub("%.server$", "")
			elseif name:match("%.client$") then
				class, name = "LocalScript", name:gsub("%.client$", "")
			end
			new(class, { Name = name, Source = fs.readFile(dir .. "/" .. f) }, parent)
		end
	end
end
addScripts("src/shared", new("Folder", { Name = "Shared" }, RS), "ModuleScript")
addScripts("src/pictures", new("Folder", { Name = "Pictures" }, RS.Shared), "ModuleScript")
addScripts("src/server", new("Folder", { Name = "Game" }, game:GetService("ServerScriptService")), "ModuleScript")
local SP = game:GetService("StarterPlayer")
local sps = SP:FindFirstChildOfClass("StarterPlayerScripts") or new("StarterPlayerScripts", { Name = "StarterPlayerScripts" }, SP)
addScripts("src/client", new("Folder", { Name = "Game" }, sps), "ModuleScript")
SP.CharacterWalkSpeed = 22
SP.CameraMaxZoomDistance = 90
game:GetService("Players").CharacterAutoLoads = true
game:GetService("SoundService").AmbientReverb = Enum.ReverbType.Arena

fs.writeFile("SammyOfer.rbxl", roblox.serializePlace(game))
print("parts:", count)
