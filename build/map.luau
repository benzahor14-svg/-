-- בונה את האצטדיון: מגרש, יציעים, גג, עמדות ארגון ונקודות כניסה
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Vector2, Color3, UDim2, UDim, Enum, BrickColor =
	roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Vector2, roblox.Color3,
	roblox.UDim2, roblox.UDim, roblox.Enum, roblox.BrickColor
local V3 = Vector3.new

local HX, HZ, R0 = 205, 145, 45 -- שפת היציע הפנימית ורדיוס הפינות
local PX, PZ = 165, 105 -- חצי מגרש
local CORNER = 8
local FLOOR = 6
local LOW_ROWS, LOW_D, LOW_H = 18, 4.5, 1.8
local UP_ROWS, UP_D, UP_H = 16, 4.2, 2.4
local LOW_START = 9
local LOW_END = LOW_START + LOW_ROWS * LOW_D
local LOW_TOP = FLOOR + LOW_ROWS * LOW_H
local UP_START = LOW_END + 20
local UP_BASE = LOW_TOP + 14
local UP_END = UP_START + UP_ROWS * UP_D
-- כמו באצטדיון האמיתי: גג מוזהב, גבוה במערב (53 מ') ויורד למזרח (46 מ')
local EDGE = HX + UP_END + 12
local function tilt(x) return 11 * (1 - x / EDGE) end
local GOLD, GOLD2 = Color3.fromRGB(206, 164, 88), Color3.fromRGB(190, 148, 74)
-- מושבי הפינות: תערובת כחולים
local BLUES = { Color3.fromRGB(28, 78, 150), Color3.fromRGB(44, 104, 178), Color3.fromRGB(22, 58, 116), Color3.fromRGB(86, 142, 204) }

local rgb = Color3.fromRGB
local WHITE, CONCRETE, DARK = rgb(240, 242, 245), rgb(150, 154, 160), rgb(45, 50, 58)

-- צדדים ישרים. הגושים של הקבוצות מחלקים כל צד לחלקים שווים
local SIDES = {
	{ name = "West", out = V3(-1, 0, 0), half = HZ - R0, dist = HX },
	{ name = "East", out = V3(1, 0, 0), half = HZ - R0, dist = HX },
	{ name = "North", out = V3(0, 0, 1), half = HX - R0, dist = HZ },
	{ name = "South", out = V3(0, 0, -1), half = HX - R0, dist = HZ },
}

return function(Config, Art, workspace)
	local SECTIONS = {}
	for _, s in SIDES do
		local ids = Config.Sections[s.name]
		local w = s.half * 2 / #ids
		for i, id in ids do
			local c = -s.half + w * (i - 0.5)
			local wide = w > 80
			table.insert(SECTIONS, {
				side = s, id = id, club = Config.Clubs[id], c = c, w = w,
				p = wide and 18 or 11, -- חצי רוחב של עמדת הארגון
				ramp = c + w / 2 - 8,
				aisles = wide and { c - 22, c + 22 } or { c - 15, c + 15 },
			})
		end
	end
	local root = Instance.new("Folder")
	root.Name = "Stadium"
	root.Parent = workspace
	local function folder(name)
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
		return f
	end

	local function part(parent, size, cf, color, opts)
		opts = opts or {}
		local p = Instance.new(opts.class or "Part")
		p.Name = opts.name or "Part"
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Anchored = true
		p.Material = Enum.Material[opts.mat or "SmoothPlastic"]
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if opts.shape then p.Shape = Enum.PartType[opts.shape] end
		if opts.t then p.Transparency = opts.t end
		if opts.ghost then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
		end
		if opts.noshadow then p.CastShadow = false end
		p.Parent = parent
		return p
	end

	local function label(parent, text, color, props)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextColor3 = color
		l.TextScaled = true
		l.FontFace = roblox.Font.fromEnum(Enum.Font.GothamBold)
		for k, v in props or {} do
			l[k] = v
		end
		l.Parent = parent
		return l
	end
	local function surface(p, face)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId[face]
		local w = (face == "Left" or face == "Right") and p.Size.Z or p.Size.X
		g.CanvasSize = Vector2.new(math.floor(w * 20), math.floor(p.Size.Y * 20))
		g.LightInfluence = 0.2
		g.Parent = p
		return g
	end

	-- מסגרת על צד ישר: החזית (‎-Z) פונה למגרש. u הוא ציר לאורך היציע
	local function at(side, u, off, y)
		local pos = side.out * (side.dist + off) + V3(0, y, 0)
		local cf = CFrame.lookAt(pos, pos - side.out)
		return cf * CFrame.new(u, 0, 0)
	end
	local function eachCorner(fn)
		for ci, s in { { 1, 1, 0 }, { -1, 1, 90 }, { -1, -1, 180 }, { 1, -1, 270 } } do
			local c = V3(s[1] * (HX - R0), 0, s[2] * (HZ - R0))
			for k = 0, CORNER - 1 do
				local a0 = math.rad(s[3] + 90 / CORNER * k)
				local a1 = math.rad(s[3] + 90 / CORNER * (k + 1))
				fn(c, a0, a1, ci, k)
			end
		end
	end
	local function polar(c, a, off, y)
		return c + V3(math.cos(a), 0, math.sin(a)) * (R0 + off) + V3(0, y, 0)
	end

	-- טבעת אופקית סביב כל המגרש
	local function cornerSlabs(parent, off0, off1, y, h, color, opts)
		eachCorner(function(c, a0, a1)
			local mid = (a0 + a1) / 2
			local half = (a1 - a0) / 2
			-- השפה החיצונית נוגעת בפוליגון שמחבר את הקצוות
			local rOut = (R0 + off1) * math.cos(half)
			local rIn = (R0 + off0) * math.cos(half)
			local dir = V3(math.cos(mid), 0, math.sin(mid))
			local pos = c + dir * (rOut + rIn) / 2 + V3(0, y - h / 2, 0)
			part(parent, V3(2 * (R0 + off1) * math.sin(half) + 0.05, h, rOut - rIn),
				CFrame.lookAt(pos, pos - dir), color, opts)
		end)
	end
	local function ring(parent, off0, off1, y, h, color, opts)
		for _, s in SIDES do
			part(parent, V3(s.half * 2, h, off1 - off0), at(s, 0, (off0 + off1) / 2, y - h / 2), color, opts)
		end
		cornerSlabs(parent, off0, off1, y, h, color, opts)
	end

	-- משולש מדויק משני WedgePart
	local function triangle(parent, a, b, c, color, opts)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab).Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local h = math.abs(ab:Dot(up))
		opts.class = "WedgePart"
		part(parent, V3(1, h, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, opts)
		part(parent, V3(1, h, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, opts)
	end

	---------------------------------------------------------------- קרקע ומגרש
	local ground = folder("Ground")
	part(ground, V3(2000, 4, 1800), CFrame.new(0, -2.35, 0), rgb(92, 128, 76), { mat = "Grass", name = "Land" })
	part(ground, V3(1, 1240, 1240), CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(176, 170, 160), { mat = "Concrete", shape = "Cylinder", name = "Plaza" })
	part(ground, V3(HX * 2, 1, HZ * 2), CFrame.new(0, -0.4, 0), rgb(48, 92, 52), { mat = "Grass", name = "Apron" })

	local pitch = folder("Pitch")
	for i = 0, 14 do
		part(pitch, V3(22, 1, PZ * 2 + 12), CFrame.new(-PX + 11 + i * 22, -0.3, 0),
			i % 2 == 0 and rgb(62, 140, 58) or rgb(76, 158, 68), { mat = "Grass", name = "Grass" })
	end
	local function line(x0, z0, x1, z1)
		local a, b = V3(x0, 0.23, z0), V3(x1, 0.23, z1)
		part(pitch, V3(0.7, 0.1, (b - a).Magnitude + 0.5), CFrame.lookAt((a + b) / 2, b), WHITE, { ghost = true, name = "Line" })
	end
	local function box(x0, z0, x1, z1)
		line(x0, z0, x1, z0) line(x1, z0, x1, z1) line(x1, z1, x0, z1) line(x0, z1, x0, z0)
	end
	local function arc(cx, cz, r, from, to, n)
		for i = 0, n - 1 do
			local a, b = math.rad(from + (to - from) * i / n), math.rad(from + (to - from) * (i + 1) / n)
			line(cx + r * math.cos(a), cz + r * math.sin(a), cx + r * math.cos(b), cz + r * math.sin(b))
		end
	end
	local function spot(x)
		part(pitch, V3(0.1, 2, 2), CFrame.new(x, 0.23, 0) * CFrame.Angles(0, 0, math.pi / 2), WHITE, { ghost = true, shape = "Cylinder", name = "Spot" })
	end
	box(-PX, -PZ, PX, PZ)
	line(0, -PZ, 0, PZ)
	arc(0, 0, 28.8, 0, 360, 40)
	spot(0)
	for _, s in { -1, 1 } do
		box(s * PX, -63, s * (PX - 52), 63)
		box(s * PX, -29, s * (PX - 17), 29)
		spot(s * (PX - 34.5))
		local open = math.deg(math.acos((52 - 34.5) / 28.8))
		local base = s == 1 and 180 or 0
		arc(s * (PX - 34.5), 0, 28.8, base - open, base + open, 10)
		for _, z in { -1, 1 } do
			local start = s == 1 and (z == 1 and 180 or 90) or (z == 1 and 270 or 0)
			arc(s * PX, z * PZ, 4, start, start + 90, 4)
			part(pitch, V3(0.3, 6, 0.3), CFrame.new(s * PX, 3.2, z * PZ), WHITE, { ghost = true, name = "CornerPole" })
			part(pitch, V3(1.8, 1.2, 0.1), CFrame.new(s * (PX - 0.9), 5.6, z * PZ), rgb(255, 90, 40), { ghost = true, name = "CornerFlag" })
		end
		-- שער
		local goal = Instance.new("Model")
		goal.Name = s == 1 and "GoalEast" or "GoalWest"
		goal.Parent = pitch
		for _, z in { -12, 12 } do
			part(goal, V3(9.4, 0.8, 0.8), CFrame.new(s * PX, 4.8, z) * CFrame.Angles(0, 0, math.pi / 2), WHITE, { shape = "Cylinder", name = "Post" })
			part(goal, V3(8, 9, 0.2), CFrame.new(s * (PX + 4), 4.7, z), WHITE, { t = 0.75, noshadow = true, name = "Net" })
		end
		part(goal, V3(0.8, 0.8, 24.8), CFrame.new(s * PX, 9.4, 0), WHITE, { name = "Crossbar" })
		part(goal, V3(0.2, 9, 24), CFrame.new(s * (PX + 8), 4.7, 0), WHITE, { t = 0.75, noshadow = true, name = "Net" })
		part(goal, V3(8, 0.2, 24), CFrame.new(s * (PX + 4), 9.3, 0), WHITE, { t = 0.75, noshadow = true, name = "Net" })
		for i = 0, 11 do
			part(goal, V3(0.1, 9, 0.1), CFrame.new(s * (PX + 7.8), 4.7, -11 + i * 2), WHITE, { ghost = true, name = "NetLine" })
		end
		for i = 1, 4 do
			part(goal, V3(0.1, 0.1, 24), CFrame.new(s * (PX + 7.8), i * 2, 0), WHITE, { ghost = true, name = "NetLine" })
		end
		part(goal, V3(6, 8.6, 23), CFrame.new(s * (PX + 4.6), 4.5, 0), WHITE, { t = 1, ghost = true, name = "GoalZone" })
	end
	local ball = part(root, V3(3.4, 3.4, 3.4), CFrame.new(0, 2.5, 0), WHITE, { shape = "Ball", name = "Ball" })
	ball.Anchored = false
	ball.CustomPhysicalProperties = roblox.PhysicalProperties.new(0.25, 0.5, 0.65, 1, 1)

	---------------------------------------------------------------- יציעים
	local stands = folder("Stands")
	local seats = folder("Seats")
	ring(stands, 0.3, LOW_START, FLOOR, 1.5, CONCRETE, { mat = "Concrete", name = "Walkway" })
	cornerSlabs(stands, 0, 1, FLOOR + 3, FLOOR + 3, WHITE, { name = "FrontWall" })
	for _, k in SECTIONS do
		-- קיר קדמי עם פתחים לעמדת הארגון ולרמפה למגרש
		local s = k.side
		for _, r in { { k.c - k.w / 2, k.c - k.p }, { k.c + k.p, k.ramp - 5 }, { k.ramp + 5, k.c + k.w / 2 } } do
			part(stands, V3(r[2] - r[1], FLOOR + 3, 1), at(s, (r[1] + r[2]) / 2, 0.5, (FLOOR + 3) / 2), k.club.Primary, { name = "FrontWall" })
		end
		part(stands, V3(10, FLOOR, 1), at(s, k.ramp, 0.5, FLOOR / 2 - 0.02), CONCRETE, { mat = "Concrete" })
		-- WedgePart עולה לכיוון ‎+Z המקומי, כלומר החוצה אל היציע
		part(stands, V3(10, FLOOR, 12), at(s, k.ramp, -6, FLOOR / 2), CONCRETE, { class = "WedgePart", mat = "Concrete", name = "PitchRamp" })
	end
	local seatFolder = {}
	for _, k in SECTIONS do
		local f = Instance.new("Folder")
		f.Name = k.id
		f:SetAttribute("Club", k.id)
		f:AddTag("ClubSeats")
		f.Parent = seats
		seatFolder[k.id] = f
	end

	-- כל שורה נשמרת כפס אחד לכל קטע. הלקוח (Seats.client) בונה ממנו מושבים בודדים לפי איכות המסך,
	-- וכך הקובץ קטן ונטען מהר גם באינטרנט חלש
	local neutral = Instance.new("Folder")
	neutral.Name = "Corners"
	neutral:AddTag("ClubSeats")
	neutral.Parent = seats
	local function seatRow(parent, w, cf, color, row, upper, center)
		local p = part(parent, V3(w, 1.9, 0.6), cf, color, { ghost = true, name = "SeatRow" })
		p:SetAttribute("Row", row)
		p:SetAttribute("Upper", upper)
		p:SetAttribute("U", center)
	end
	local function tier(rows, start, depth, rise, base, first, upper)
		for i = 1, rows do
			local y = base + (first and i or i - 1) * rise
			local o0 = start + (i - 1) * depth
			ring(stands, o0, o0 + depth, y, rise + 0.8, i % 2 == 0 and rgb(140, 144, 150) or CONCRETE, { mat = "Concrete", name = "Row" })
			eachCorner(function(c, a0, a1, ci, k)
				local mid, half = (a0 + a1) / 2, (a1 - a0) / 2
				local r = (R0 + o0 + depth) * math.cos(half) - 1
				local dir = V3(math.cos(mid), 0, math.sin(mid))
				local pos = c + dir * r + V3(0, y + 0.95, 0)
				-- מעבר מדרגות בין כל שני קטעים
				local w = 2 * r * math.tan(half) - 2.4
				seatRow(neutral, w, CFrame.lookAt(pos, pos - dir), BLUES[(i * 7 + k * 3 + ci) % #BLUES + 1], i, upper, 0)
			end)
			for _, k in SECTIONS do
				local s, club, home = k.side, k.club, seatFolder[k.id]
				-- קטעי מושבים בין המעברים
				local edges = { k.c - k.w / 2 + 1 }
				for _, a in k.aisles do table.insert(edges, a - 3) table.insert(edges, a + 3) end
				table.insert(edges, k.c + k.w / 2 - 1)
				for e = 1, #edges, 2 do
					local u0, u1 = edges[e], edges[e + 1]
					seatRow(home, u1 - u0 - 0.4, at(s, (u0 + u1) / 2, o0 + depth - 1, y + 0.95),
						(i % 6 < 2) and club.Secondary or club.Primary, i, upper, (u0 + u1) / 2 - k.c)
				end
				for _, a in k.aisles do -- חצאי מדרגות
					if first or i > 1 then
						part(stands, V3(5, rise / 2, depth / 2), at(s, a, o0 - depth / 4, y - rise * 0.75), rgb(236, 196, 60), { mat = "Concrete", name = "Step" })
					end
				end
			end
		end
	end
	tier(LOW_ROWS, LOW_START, LOW_D, LOW_H, FLOOR, true, false)
	ring(stands, LOW_END, UP_START, LOW_TOP, 1.5, CONCRETE, { mat = "Concrete", name = "Concourse" })
	ring(stands, UP_START - 0.1, UP_START + 0.8, UP_BASE - 0.05, UP_BASE - LOW_TOP, rgb(38, 52, 74), { name = "BoxFront" })
	-- תאי צפייה עם אור חם, ומעליהם פס לדים היקפי
	for _, s in SIDES do
		for u = -s.half + 5, s.half - 5, 10 do
			part(stands, V3(9, 6.4, 0.3), at(s, u, UP_START - 0.15, LOW_TOP + 6.6), rgb(255, 214, 150), { mat = "Neon", t = 0.35, ghost = true, name = "BoxWindow" })
			part(stands, V3(9, 6.4, 0.2), at(s, u, UP_START - 0.45, LOW_TOP + 6.6), rgb(40, 60, 84), { mat = "Glass", t = 0.45, ghost = true, name = "BoxGlass" })
		end
	end
	cornerSlabs(stands, UP_START - 0.5, UP_START, LOW_TOP + 9.8, 6.4, rgb(70, 104, 140), { mat = "Glass", name = "CornerGlass", ghost = true })
	cornerSlabs(stands, UP_START - 0.7, UP_START - 0.1, UP_BASE - 0.4, 2.6, rgb(24, 92, 190), { mat = "Neon", name = "RibbonCorner", ghost = true })
	-- מעקה זכוכית בשפת היציע העליון
	ring(stands, UP_START - 0.1, UP_START + 0.3, UP_BASE + 3, 3, rgb(190, 216, 236), { mat = "Glass", t = 0.6, name = "Rail", ghost = true })
	tier(UP_ROWS, UP_START, UP_D, UP_H, UP_BASE, false, true)
	for _, k in SECTIONS do
		local s = k.side
		for _, a in k.aisles do
			part(stands, V3(6, UP_BASE - LOW_TOP, 14), at(s, a, UP_START - 7, (LOW_TOP + UP_BASE) / 2), CONCRETE, { class = "WedgePart", mat = "Concrete", name = "UpperRamp" })
		end
		-- שלט שם הקבוצה בין הקומות
		local b = part(stands, V3(k.w > 80 and 36 or 23, 8, 0.4), at(s, k.c, UP_START - 0.8, LOW_TOP + 6.2), k.club.Primary, { ghost = true, name = "Banner" })
		label(surface(b, "Front"), k.club.Name, k.club.OnPrimary)
		-- סמלים גדולים משני צדי השלט. השרת ממלא לפי Config.Logos
		for _, d in { -1, 1 } do
			local spot = part(stands, V3(9, 9, 0.3), at(s, k.c + d * (k.w > 80 and 34 or 25), UP_START - 0.9, LOW_TOP + 6.2), WHITE, { ghost = true, name = "LogoBoard" })
			spot:SetAttribute("Club", k.id)
			spot:AddTag("LogoBoard")
		end
		-- פס לדים עם כיתוב רץ (הלקוח מזיז אותו)
		local ribbon = part(stands, V3(k.w - 0.4, 2.6, 0.4), at(s, k.c, UP_START - 0.6, UP_BASE - 1.7), rgb(8, 12, 20), { ghost = true, name = "Ribbon" })
		local g = surface(ribbon, "Front")
		g.LightInfluence = 0
		g.Brightness = 1.6
		local clip = Instance.new("Frame")
		clip.Size = UDim2.fromScale(1, 1)
		clip.BackgroundColor3 = k.club.Primary
		clip.BorderSizePixel = 0
		clip.ClipsDescendants = true
		clip.Parent = g
		local line = label(clip, k.club.Name .. "   ★   " .. k.club.Org .. "   ★   " .. k.club.Name, k.club.OnPrimary, { Name = "Run", Size = UDim2.fromScale(1, 0.8), Position = UDim2.fromScale(0, 0.1) })
		line:AddTag("RibbonText")
	end

	-- שערי כניסה ממוספרים בפינות
	eachCorner(function(c, a0, a1, ci, k)
		if k % 4 == 1 then
			local mid = (a0 + a1) / 2
			local p = polar(c, mid, UP_START - 1.6, LOW_TOP + 5)
			local cf = CFrame.lookAt(p, V3(c.X, p.Y, c.Z))
			part(stands, V3(12, 10, 1), cf, rgb(18, 22, 30), { ghost = true, name = "Gate" })
			local plate = part(stands, V3(12, 2.6, 0.4), cf * CFrame.new(0, 3.6, -0.8), rgb(206, 164, 88), { ghost = true, name = "GateSign" })
			label(surface(plate, "Front"), "שער " .. (ci - 1) * 2 + (k == 1 and 1 or 2), rgb(20, 24, 32))
		end
	end)

	---------------------------------------------------------------- סביב הדשא
	local edge = folder("Pitchside")
	local ADS = { "אצטדיון סמי עופר", "ליגת העל", "חיפה", "קדימה לשער!", "כדורגל ישראלי", "כל היציע שר" }
	local function advert(cf, w, i)
		local b = part(edge, V3(w, 3, 0.5), cf, rgb(10, 14, 24), { name = "Advert" })
		local g = surface(b, "Front")
		g.LightInfluence = 0
		local tint = i % 3 == 0 and rgb(18, 88, 190) or i % 3 == 1 and rgb(14, 20, 34) or rgb(206, 164, 88)
		local f = label(g, ADS[i % #ADS + 1], i % 3 == 2 and rgb(20, 24, 32) or WHITE, { BackgroundTransparency = 0, BackgroundColor3 = tint, BorderSizePixel = 0 })
		f:SetAttribute("Index", i)
		f:AddTag("AdvertText")
	end
	for i = 0, 9 do
		local x = -148.5 + i * 33
		advert(CFrame.lookAt(V3(x, 1.7, PZ + 12), V3(x, 1.7, 0)), 32, i)
		advert(CFrame.lookAt(V3(x, 1.7, -PZ - 12), V3(x, 1.7, 0)), 32, i + 3)
	end
	for i = 0, 5 do
		local z = -80 + i * 32
		advert(CFrame.lookAt(V3(PX + 14, 1.7, z), V3(0, 1.7, z)), 31, i + 1)
	end
	-- ספסלי המחליפים לאורך הקו הדרומי
	for _, x in { -32, 32 } do
		local cf = CFrame.lookAt(V3(x, 0, -PZ - 8.8), V3(x, 0, 0))
		part(edge, V3(26, 0.6, 5), cf * CFrame.new(0, 0.4, 0), DARK, { name = "DugoutFloor" })
		part(edge, V3(26, 6, 0.4), cf * CFrame.new(0, 3.2, 2.4), rgb(160, 200, 225), { mat = "Glass", t = 0.45, name = "DugoutBack" })
		part(edge, V3(26, 0.4, 5), cf * CFrame.new(0, 6.3, 0), rgb(206, 164, 88), { mat = "Metal", name = "DugoutRoof" })
		for q = -5, 5 do
			part(edge, V3(1.9, 0.5, 1.8), cf * CFrame.new(q * 2.3, 1.7, 1), rgb(28, 78, 150), { name = "Bench" })
			part(edge, V3(1.9, 2.2, 0.4), cf * CFrame.new(q * 2.3, 3, 1.8), rgb(28, 78, 150), { name = "Bench" })
		end
	end

	---------------------------------------------------------------- קיר חיצוני וגג
	local shell = folder("Shell")
	local EAVE = 96 -- גובה קצה הגג במזרח
	-- חזית: קיר, זכוכית בקומת הכניסה וצלעות לבנות. הכול עולה יחד עם הגג
	local function facade(p, inward, w)
		local h = EAVE + tilt(p.X) - 2
		local cf = CFrame.lookAt(V3(p.X, h / 2, p.Z), V3(p.X, h / 2, p.Z) + inward)
		part(shell, V3(w + 0.1, h, 1.5), cf, rgb(224, 226, 228), { name = "OuterWall" })
		part(shell, V3(w, 12, 0.5), cf * CFrame.new(0, 7 - h / 2, 1), rgb(60, 96, 130), { mat = "Glass", name = "Glass", noshadow = true })
		for _, y in { 34, 60 } do
			part(shell, V3(w, 5, 0.5), cf * CFrame.new(0, y - h / 2, 1), rgb(74, 112, 150), { mat = "Glass", name = "Glass", noshadow = true })
		end
		local n = math.max(1, math.floor(w / 9 + 0.5))
		for q = 1, n do
			part(shell, V3(1.4, h - 12, 6), cf * CFrame.new((q - 0.5) * w / n - w / 2, 7, 4) * CFrame.Angles(math.rad(-3), 0, 0), q % 2 == 0 and WHITE or rgb(232, 214, 176), { name = "Fin" })
		end
	end
	for _, s in SIDES do
		local n = math.floor(s.half * 2 / 20 + 0.5)
		local w = s.half * 2 / n
		for i = 1, n do
			facade(at(s, -s.half + (i - 0.5) * w, UP_END + 0.75, 0).Position, -s.out, w)
		end
	end
	eachCorner(function(c, a0, a1)
		local mid, half = (a0 + a1) / 2, (a1 - a0) / 2
		local r = (R0 + UP_END) * math.cos(half) + 0.75
		local dir = V3(math.cos(mid), 0, math.sin(mid))
		facade(c + dir * r, -dir, 2 * (R0 + UP_END + 1) * math.sin(half))
	end)

	-- ארבע רצועות: שפה, כיפה ופנים. למעלה רעפי זהב, למטה תקרה בהירה עם קורות פלדה
	local profile = { { UP_END + 11, EAVE - 2 }, { UP_END - 8, EAVE + 17 }, { UP_END - 34, EAVE + 25 }, { UP_START + 4, EAVE + 24 }, { UP_START - 34, EAVE + 17 } }
	local function lifted(p) return p + V3(0, tilt(p.X), 0) end
	local function roofPoint(s, u, q, up) return lifted(at(s, u, q[1], q[2] + (up or 0)).Position) end
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		local shade = i % 2 == 0 and GOLD2 or GOLD
		for _, s in SIDES do
			local mid = (roofPoint(s, 0, a) + roofPoint(s, 0, b)) / 2
			local right = (roofPoint(s, 1, a) - roofPoint(s, -1, a)).Unit
			local across = roofPoint(s, 0, b) - roofPoint(s, 0, a)
			local up = right:Cross(across).Unit
			if up.Y < 0 then up = -up end
			local back = right:Cross(up).Unit
			local len = (roofPoint(s, s.half, a) - roofPoint(s, -s.half, a)).Magnitude
			local cf = CFrame.fromMatrix(mid, right, up, back)
			part(shell, V3(len, 0.8, across.Magnitude + 0.4), cf * CFrame.new(0, 0.5, 0), shade, { mat = "Metal", name = "Roof" })
			part(shell, V3(len, 0.4, across.Magnitude), cf * CFrame.new(0, -0.3, 0), rgb(236, 238, 240), { name = "Ceiling", noshadow = true })
			for u = -s.half, s.half, 20 do
				local q0, q1 = roofPoint(s, u, a, -1.8), roofPoint(s, u, b, -1.8)
				part(shell, V3(1.1, 2.4, (q1 - q0).Magnitude + 0.6), CFrame.lookAt((q0 + q1) / 2, q1), rgb(214, 220, 228), { name = "Rib", noshadow = true })
				q0, q1 = roofPoint(s, u, a, 1.1), roofPoint(s, u, b, 1.1)
				part(shell, V3(0.5, 0.5, (q1 - q0).Magnitude), CFrame.lookAt((q0 + q1) / 2, q1), rgb(232, 196, 124), { mat = "Metal", name = "Seam", noshadow = true })
			end
		end
		eachCorner(function(c, a0, a1)
			local p, q = lifted(polar(c, a0, a[1], a[2])), lifted(polar(c, a1, a[1], a[2]))
			local r, t = lifted(polar(c, a0, b[1], b[2])), lifted(polar(c, a1, b[1], b[2]))
			triangle(shell, p, q, r, shade, { name = "Roof", mat = "Metal" })
			triangle(shell, q, t, r, shade, { name = "Roof", mat = "Metal" })
			local drop = V3(0, 1, 0)
			triangle(shell, p - drop, q - drop, r - drop, rgb(236, 238, 240), { name = "Ceiling", noshadow = true })
			triangle(shell, q - drop, t - drop, r - drop, rgb(236, 238, 240), { name = "Ceiling", noshadow = true })
			local q0, q1 = p - V3(0, 1.9, 0), r - V3(0, 1.9, 0)
			part(shell, V3(1.1, 2.4, (q1 - q0).Magnitude + 0.6), CFrame.lookAt((q0 + q1) / 2, q1), rgb(214, 220, 228), { name = "Rib", noshadow = true })
		end)
	end
	-- שורת זרקורים לאורך שפת הגג הפנימית
	local rim = profile[#profile]
	local function beam(p, q)
		part(shell, V3(1.6, 1.6, (q - p).Magnitude + 0.8), CFrame.lookAt((p + q) / 2, q), rgb(255, 250, 232), { mat = "Neon", name = "LightRim", noshadow = true })
	end
	for _, s in SIDES do
		beam(roofPoint(s, -s.half, rim, -2), roofPoint(s, s.half, rim, -2))
		for u = -s.half + 10, s.half - 10, 20 do
			local p = roofPoint(s, u, rim, -3.4) + s.out * 2
			part(shell, V3(9, 2.6, 0.8), CFrame.lookAt(p, V3(p.X * 0.25, 0, p.Z * 0.25)), rgb(255, 253, 244), { mat = "Neon", name = "Floodlight", noshadow = true })
		end
		-- רמקולי ענק תלויים מהגג
		for _, u in { -s.half * 0.6, 0, s.half * 0.6 } do
			local top = roofPoint(s, u, rim, -2) + s.out * 12
			part(shell, V3(0.3, 8, 0.3), CFrame.new(top - V3(0, 4, 0)), DARK, { ghost = true, name = "Cable" })
			for q = 0, 3 do
				local p = top - V3(0, 9 + q * 2.6, 0) + s.out * (q * 0.5)
				local box = part(shell, V3(6, 2.5, 3), CFrame.lookAt(p, p - s.out * 10 - V3(0, 3 + q * 2, 0)), rgb(22, 22, 26), { name = "RoofSpeaker", noshadow = true })
				local grill = part(shell, V3(5.4, 2, 0.2), box.CFrame * CFrame.new(0, 0, -1.55), rgb(58, 60, 68), { ghost = true, name = "Grill" })
				grill:AddTag("SpeakerGlow")
			end
		end
	end
	eachCorner(function(c, a0, a1)
		beam(lifted(polar(c, a0, rim[1], rim[2] - 2)), lifted(polar(c, a1, rim[1], rim[2] - 2)))
	end)

	-- לוחות התוצאה. השרת מעדכן לפי Field
	do
		-- שני מסכי ענק, בצפון-מערב ובדרום-מזרח, כמו במציאות
		for _, sx in { -1, 1 } do
			local sz = -sx
			local c = V3(sx * (HX - R0), 0, sz * (HZ - R0))
			local dir = V3(sx, 0, sz).Unit
			local pos = c + dir * (R0 + UP_START + 10) + V3(0, 88 + tilt(c.X), 0)
			part(shell, V3(94, 36, 2), CFrame.lookAt(pos, pos - dir) * CFrame.new(0, 0, 0.6), rgb(206, 164, 88), { mat = "Metal", name = "ScreenFrame" })
			local b = part(shell, V3(90, 32, 2), CFrame.lookAt(pos, pos - dir), rgb(12, 16, 24), { name = "Scoreboard" })
			local g = surface(b, "Front")
			g.LightInfluence = 0
			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = rgb(12, 16, 24)
			bg.BorderSizePixel = 0
			bg.Parent = g
			local function field(name, text, x, y, w, h)
				local l = label(bg, text, WHITE, { Name = name, Size = UDim2.fromScale(w, h), Position = UDim2.fromScale(x, y) })
				l:SetAttribute("Field", name)
				l:AddTag("BoardLabel")
			end
			field("Title", "אצטדיון סמי עופר", 0.05, 0.03, 0.9, 0.17)
			field("Home", "ברוכים הבאים", 0.52, 0.22, 0.44, 0.2)
			field("Away", "ליגת העל", 0.04, 0.22, 0.44, 0.2)
			field("HomeScore", "", 0.6, 0.44, 0.28, 0.34)
			field("AwayScore", "", 0.12, 0.44, 0.28, 0.34)
			field("Clock", "", 0.4, 0.52, 0.2, 0.18)
			field("Ticker", "", 0.03, 0.81, 0.94, 0.16)
		end
	end

	---------------------------------------------------------------- עמדות ארגון וכניסות
	local spawns = folder("Spawns")
	local areas = folder("OrganizerAreas")
	for _, k in SECTIONS do
		do
			local s, id, club, P, C = k.side, k.id, k.club, k.p, k.c
			local area = Instance.new("Model")
			area.Name = id
			area.Parent = areas
			part(area, V3(P * 2, FLOOR, 16), at(s, C, -8, FLOOR / 2), DARK, { name = "Platform" })
			part(area, V3(P * 2, 0.1, 16), at(s, C, -8, FLOOR + 0.02), club.Primary, { ghost = true, name = "Carpet" })
			local front = part(area, V3(P * 2, FLOOR + 3, 0.8), at(s, C, -16, (FLOOR + 3) / 2), club.Primary, { name = "Front" })
			label(surface(front, "Front"), club.Org, club.OnPrimary)
			for _, u in { -P + 0.4, P - 0.4 } do
				part(area, V3(0.8, FLOOR + 3, 16), at(s, C + u, -8, (FLOOR + 3) / 2), club.Secondary, { name = "Rail" })
				local sp = part(area, V3(4, 7, 4), at(s, C + (u > 0 and P - 3 or 3 - P), -12.5, FLOOR + 3.5), rgb(24, 24, 28), { name = "Speaker" })
				sp:SetAttribute("Club", id)
				sp:AddTag("ClubSpeaker")
				for _, y in { -1.6, 1.4 } do
					part(area, V3(0.3, 2.6, 2.6), sp.CFrame * CFrame.new(0, y, 2.05) * CFrame.Angles(0, math.pi / 2, 0), rgb(70, 70, 78), { ghost = true, shape = "Cylinder", name = "Cone" }):AddTag("SpeakerGlow")
				end
			end
			-- שער כניסה: רק הארגון של הקבוצה עובר (נפתח בצד הלקוח)
			local door = part(area, V3(P * 2 - 1, 4, 0.5), at(s, C, 0.4, FLOOR + 2), club.Primary, { t = 0.35, mat = "Glass", name = "Door" })
			label(surface(door, "Back"), "כניסה לארגון בלבד", club.OnPrimary)
			local wall = part(area, V3(P * 2 - 1, 12, 0.5), at(s, C, 0.4, FLOOR + 10), WHITE, { t = 1, noshadow = true, name = "DoorTop" })
			for _, d in { door, wall } do
				d:SetAttribute("Club", id)
				d:AddTag("OrganizerDoor")
			end
			local drum = part(area, V3(3, 4, 4), at(s, C + P * 0.35, -9, FLOOR + 1.5) * CFrame.Angles(0, 0, math.pi / 2), club.Secondary, { shape = "Cylinder", name = "Drum" })
			drum:AddTag("Drum")
			part(area, V3(0.3, 3.7, 3.7), at(s, C + P * 0.35, -9, FLOOR + 3.05) * CFrame.Angles(0, 0, math.pi / 2), rgb(238, 232, 214), { ghost = true, shape = "Cylinder", name = "DrumSkin" })
			local click = Instance.new("ClickDetector")
			click.MaxActivationDistance = 14
			click.Parent = drum
			local snd = Instance.new("Sound")
			snd.Name = "Hit"
			snd.SoundId = "rbxasset://sounds/bass.wav"
			snd.Volume = 2
			snd.RollOffMaxDistance = 300
			snd.Parent = drum

			-- שלט מעל האזור
			local function spawnAt(role, u, off, y, faceCrowd)
				local cf = at(s, C + u, off, y)
				if faceCrowd then cf = cf * CFrame.Angles(0, math.pi, 0) end
				local sp = part(spawns, V3(5, 0.2, 5), cf, club.Primary, { class = "SpawnLocation", t = 1, noshadow = true, name = id .. role })
				sp.CanCollide = false
				sp.Neutral = true
				sp.Duration = 0
				sp:SetAttribute("Club", id)
				sp:SetAttribute("Role", role)
				sp:AddTag("ClubSpawn")
			end
			-- דוכן ציוד: כל אוהד לוקח לבד דגל וחולצה
			local stall = part(area, V3(5, 3, 2), at(s, C - k.w / 2 + 4, 2.2, FLOOR + 1.5), club.Primary, { name = "Stall" })
			part(area, V3(5.6, 0.3, 3), at(s, C - k.w / 2 + 4, 2.2, FLOOR + 7), club.Secondary, { mat = "Fabric", name = "StallRoof" })
			for _, d in { -2.3, 2.3 } do
				part(area, V3(0.3, 4, 0.3), at(s, C - k.w / 2 + 4 + d, 2.2, FLOOR + 5), WHITE, { name = "StallPost" })
			end
			label(surface(stall, "Back"), "ציוד", club.OnPrimary)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "קח דגל וחולצה"
			prompt.ObjectText = club.Name
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("Club", id)
			prompt:AddTag("Stall")
			prompt.Parent = stall
			for _, u in { -4, 3 } do spawnAt("Org", u, -5, FLOOR + 0.1, true) end
			for _, u in { -P - 10, -P - 4, P + 4, P + 9 } do spawnAt("Fan", u, 5, FLOOR + 0.1, false) end
		end
	end

	---------------------------------------------------------------- תפאורה ושלטים
	local decor = folder("Decor")
	for _, k in SECTIONS do
		local s, id, club, C = k.side, k.id, k.club, k.c
		local wide = k.w > 80
		-- תפאורת ענק זקופה מול היציע העליון
		local lo, hi = at(s, C, UP_START + 2, UP_BASE + 2.5).Position, at(s, C, UP_START + 21, 104).Position
		local up = (hi - lo).Unit
		local right = at(s, 0, 0, 0).RightVector
		local width = wide and 70 or 45
		local tifo = part(decor, V3(width, (hi - lo).Magnitude, 0.4), CFrame.fromMatrix((lo + hi) / 2, right, up, right:Cross(up)), club.Primary, { ghost = true, mat = "Fabric", name = "Tifo" })
		tifo:SetAttribute("Club", id)
		tifo:AddTag("Tifo")
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.LightInfluence = 0.2
		local W, H = width * 10, math.floor(tifo.Size.Y * 10)
		g.CanvasSize = Vector2.new(W, H)
		g.Parent = tifo
		Art.tifo(g, id, club, W, H)
		Art.tifoCrest(g, club, Config.Logos[id], W, H, Config.LogoCrop[id]).ZIndex = 10

		-- יריעות אנכיות משני צדי התפאורה
		for _, d in { -1, 1 } do
			local drop = part(decor, V3(6, 40, 0.4), at(s, C + d * (width / 2 + 4.6), UP_START - 5, 76), club.Secondary, { ghost = true, mat = "Fabric", name = "Drop" })
			part(decor, V3(2, 40, 0.5), drop.CFrame * CFrame.new(0, 0, -0.02), club.Primary, { ghost = true, mat = "Fabric", name = "DropStripe" })
		end
		-- שלטים גדולים על הקיר הקדמי
		for i, r in { { C - k.w / 2 + 1, C - k.p - 1 }, { C + k.p + 1, k.ramp - 6 } } do
			local w = r[2] - r[1]
			if w > 10 then
				local sign = part(decor, V3(w, 7.4, 0.3), at(s, (r[1] + r[2]) / 2, -0.15, 4.7), club.Secondary, { ghost = true, name = "BigSign" })
				label(surface(sign, "Front"), club.Signs[i], club.Primary)
			end
		end
		-- נקודות לדגלי ענק קבועים
		for _, u in { -k.w / 2 + 7, k.w / 2 - 7 } do
			local p = part(decor, V3(1, 1, 1), at(s, C + u, LOW_END + 1, LOW_TOP + 1), WHITE, { t = 1, ghost = true, name = "FlagPoint" })
			p:SetAttribute("Club", id)
			p:AddTag("FlagPoint")
		end
	end

	---------------------------------------------------------------- סביבה
	local out = folder("Outside")
	local far = UP_END + 60
	local south = SIDES[4]
	local sign = part(out, V3(150, 18, 3), at(south, 0, far - 30, 14) * CFrame.Angles(0, math.pi, 0), rgb(14, 60, 110), { name = "Sign" })
	label(surface(sign, "Front"), "אצטדיון סמי עופר", WHITE)
	-- שם האצטדיון על החזית
	for _, s in { SIDES[3], SIDES[4] } do
		local name = part(out, V3(190, 26, 1), at(s, 0, UP_END + 10, 62) * CFrame.Angles(0, math.pi, 0), rgb(14, 40, 84), { name = "FacadeSign", ghost = true })
		label(surface(name, "Front"), "סמי עופר", rgb(255, 226, 160))
	end
	for _, u in { -65, 65 } do
		part(out, V3(3, 6, 3), at(south, u, far - 30, 2.5), DARK)
	end
	for i = 0, 43 do
		local a = i / 44 * math.pi * 2
		local x, z = math.cos(a) * 560, math.sin(a) * 490
		if not (z < -420 and math.abs(x) < 110) then
			part(out, V3(3, 16, 3), CFrame.new(x, 7.8, z), rgb(104, 74, 50), { mat = "Wood", name = "Trunk" })
			part(out, V3(17, 17, 17), CFrame.new(x, 21, z), i % 2 == 0 and rgb(66, 120, 62) or rgb(82, 138, 70), { mat = "Grass", shape = "Ball", name = "Leaves" })
		end
	end
	-- חניה, עמודי תאורה והכרמל באופק
	for _, sx in { -1, 1 } do
		part(out, V3(150, 0.2, 420), CFrame.new(sx * 660, -0.1, 0), rgb(72, 76, 82), { mat = "Asphalt", name = "Parking" })
		for i = -9, 9 do
			part(out, V3(40, 0.1, 0.8), CFrame.new(sx * 630, 0.06, i * 21), WHITE, { ghost = true, name = "ParkingLine" })
			part(out, V3(40, 0.1, 0.8), CFrame.new(sx * 690, 0.06, i * 21), WHITE, { ghost = true, name = "ParkingLine" })
		end
		for i = -2, 2 do
			part(out, V3(1.2, 40, 1.2), CFrame.new(sx * 660, 20, i * 90), rgb(120, 126, 134), { mat = "Metal", name = "Lamp" })
			part(out, V3(10, 1, 3), CFrame.new(sx * 660, 40, i * 90), rgb(255, 246, 220), { mat = "Neon", name = "LampHead", noshadow = true })
		end
	end
	for i, h in { { -760, 760, 520 }, { -380, 860, 460 }, { 60, 900, 540 }, { 500, 850, 430 }, { 860, 700, 480 } } do
		part(out, V3(h[3], h[3], h[3]), CFrame.new(h[1], -h[3] * 0.24, h[2]), i % 2 == 0 and rgb(74, 108, 66) or rgb(86, 120, 72), { mat = "Grass", shape = "Ball", name = "Hill", noshadow = true })
	end
	root:SetAttribute("OutX", HX - 3)
	root:SetAttribute("OutZ", HZ - 3)
	return root
end
