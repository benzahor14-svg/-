-- בונה את האצטדיון: מגרש, יציעים, גג, עמדות ארגון ונקודות כניסה
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Vector2, Color3, UDim2, UDim, Enum, BrickColor =
	roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Vector2, roblox.Color3,
	roblox.UDim2, roblox.UDim, roblox.Enum, roblox.BrickColor
local V3 = Vector3.new

local HX, HZ, R0 = 195, 135, 45 -- שפת היציע הפנימית ורדיוס הפינות
local PX, PZ = 165, 105 -- חצי מגרש
local CORNER = 6
local FLOOR = 6
local LOW_ROWS, LOW_D, LOW_H = 14, 4.5, 1.8
local UP_ROWS, UP_D, UP_H = 12, 4.2, 2.4
local LOW_START = 9
local LOW_END = LOW_START + LOW_ROWS * LOW_D
local LOW_TOP = FLOOR + LOW_ROWS * LOW_H
local UP_START = LOW_END + 14
local UP_BASE = LOW_TOP + 10
local UP_END = UP_START + UP_ROWS * UP_D

local rgb = Color3.fromRGB
local WHITE, CONCRETE, DARK = rgb(240, 242, 245), rgb(150, 154, 160), rgb(45, 50, 58)

-- לכל צד: כיוון החוצה, חצי אורך ישר, מרחק, הקבוצה, מעברים
local SIDES = {
	{ out = V3(-1, 0, 0), half = HZ - R0, dist = HX, club = "Haifa", aisles = { -60, -24, 24, 60 }, ramps = { -60, 60 } },
	{ out = V3(1, 0, 0), half = HZ - R0, dist = HX, club = "BeerSheva", aisles = { -60, -24, 24, 60 }, ramps = { -60, 60 } },
	{ out = V3(0, 0, 1), half = HX - R0, dist = HZ, club = "Beitar", aisles = { -110, -40, 40, 110 }, ramps = { -110, 110 } },
	{ out = V3(0, 0, -1), half = HX - R0, dist = HZ, aisles = { -110, -40, 40, 110 }, ramps = { -110, 110 } },
}

return function(Config, workspace)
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
	part(ground, V3(1300, 4, 1100), CFrame.new(0, -2.2, 0), rgb(112, 116, 120), { mat = "Concrete", name = "Plaza" })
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
	for _, s in SIDES do
		-- קיר קדמי עם פתחים לרמפות ולעמדת הארגון
		local gaps = {}
		for _, u in s.ramps do table.insert(gaps, { u - 5, u + 5 }) end
		if s.club then table.insert(gaps, { -18, 18 }) end
		table.sort(gaps, function(a, b) return a[1] < b[1] end)
		local cursor = -s.half
		table.insert(gaps, { s.half, s.half })
		for _, g in gaps do
			local club = s.club and Config.Clubs[s.club]
			part(stands, V3(g[1] - cursor, FLOOR + 3, 1), at(s, (g[1] + cursor) / 2, 0.5, (FLOOR + 3) / 2),
				club and club.Primary or WHITE, { name = "FrontWall" })
			cursor = g[2]
		end
		for _, u in s.ramps do
			part(stands, V3(10, FLOOR, 1), at(s, u, 0.5, FLOOR / 2 - 0.02), CONCRETE, { mat = "Concrete" })
			-- WedgePart עולה לכיוון ‎+Z המקומי, כלומר החוצה אל היציע
			part(stands, V3(10, FLOOR, 12), at(s, u, -6, FLOOR / 2), CONCRETE, { class = "WedgePart", mat = "Concrete", name = "PitchRamp" })
		end
	end

	local function tier(rows, start, depth, rise, base, first, individual)
		for i = 1, rows do
			local y = base + (first and i or i - 1) * rise
			local o0 = start + (i - 1) * depth
			ring(stands, o0, o0 + depth, y, rise + 0.8, i % 2 == 0 and rgb(140, 144, 150) or CONCRETE, { mat = "Concrete", name = "Row" })
			cornerSlabs(seats, o0 + depth - 1.3, o0 + depth - 0.7, y + 1.9, 1.9, i % 4 < 2 and rgb(205, 211, 219) or rgb(174, 184, 197), { ghost = true, name = "SeatRow" })
			for _, s in SIDES do
				local club = s.club and Config.Clubs[s.club]
				local c1 = club and club.Primary or rgb(205, 211, 219)
				local c2 = club and club.Secondary or rgb(70, 88, 120)
				-- קטעי מושבים בין המעברים
				local edges = { -s.half }
				for _, a in s.aisles do table.insert(edges, a - 3) table.insert(edges, a + 3) end
				table.insert(edges, s.half)
				for e = 1, #edges, 2 do
					local u0, u1 = edges[e], edges[e + 1]
					if individual then
						local n = math.floor((u1 - u0) / 4)
						for k = 1, n do
							local u = u0 + (u1 - u0) * (k - 0.5) / n
							local col = math.floor((u + 400) / 4)
							part(seats, V3(3.1, 1.9, 0.6), at(s, u, o0 + depth - 1, y + 0.95),
								(col + i) % 11 < 2 and c2 or c1, { ghost = true, name = "Seat" })
						end
					else
						part(seats, V3(u1 - u0 - 0.6, 1.9, 0.6), at(s, (u0 + u1) / 2, o0 + depth - 1, y + 0.95),
							(i == 6 or i == 7) and c2 or c1, { ghost = true, name = "SeatRow" })
					end
				end
				for _, a in s.aisles do -- חצאי מדרגות
					if first or i > 1 then
						part(stands, V3(5, rise / 2, depth / 2), at(s, a, o0 - depth / 4, y - rise * 0.75), rgb(236, 196, 60), { mat = "Concrete", name = "Step" })
					end
				end
			end
		end
	end
	tier(LOW_ROWS, LOW_START, LOW_D, LOW_H, FLOOR, true, true)
	ring(stands, LOW_END, UP_START, LOW_TOP, 1.5, CONCRETE, { mat = "Concrete", name = "Concourse" })
	ring(stands, UP_START - 0.1, UP_START + 0.8, UP_BASE - 0.05, UP_BASE - LOW_TOP, rgb(38, 52, 74), { name = "BoxFront" })
	tier(UP_ROWS, UP_START, UP_D, UP_H, UP_BASE, false, false)
	for _, s in SIDES do
		for _, a in s.aisles do
			part(stands, V3(6, UP_BASE - LOW_TOP, 10), at(s, a, UP_START - 5, (LOW_TOP + UP_BASE) / 2), CONCRETE, { class = "WedgePart", mat = "Concrete", name = "UpperRamp" })
		end
		-- שלטי הקבוצה בין הקומות
		local club = s.club and Config.Clubs[s.club]
		local bw = s.half > 100 and 66 or 38
		for _, u in { -(s.half > 100 and 75 or 42) * 1, 0, (s.half > 100 and 75 or 42) } do
			local w = u == 0 and (s.half > 100 and bw or 38) or (s.half > 100 and 56 or 26)
			local b = part(stands, V3(w, 7, 0.4), at(s, u, UP_START - 0.3, LOW_TOP + 5.5), club and club.Primary or rgb(24, 60, 120), { ghost = true, name = "Banner" })
			label(surface(b, "Front"), club and club.Name or "סמי עופר", club and club.OnPrimary or WHITE)
		end
	end

	---------------------------------------------------------------- קיר חיצוני וגג
	local shell = folder("Shell")
	ring(shell, UP_END, UP_END + 1.5, 80, 80.2, rgb(226, 230, 235), { name = "OuterWall" })
	for _, s in SIDES do
		for u = -s.half + 6, s.half - 6, 12 do
			part(shell, V3(1.6, 76, 6), at(s, u, UP_END + 4, 38) * CFrame.Angles(math.rad(-3), 0, 0), WHITE, { name = "Fin" })
		end
		part(shell, V3(s.half * 2, 9, 0.5), at(s, 0, UP_END + 1.9, 10), rgb(60, 90, 120), { mat = "Glass", name = "Glass" })
	end
	eachCorner(function(c, a0, a1)
		for _, a in { a0, (a0 + a1) / 2 } do
			local p = polar(c, a, UP_END + 4, 38)
			part(shell, V3(1.6, 76, 6), CFrame.lookAt(p, V3(c.X, 38, c.Z)), WHITE, { name = "Fin" })
		end
	end)
	local profile = { { UP_END + 9, 76 }, { UP_END - 6, 93 }, { UP_END - 40, 101 }, { UP_START - 26, 95 } }
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		local shade = i == 2 and rgb(233, 237, 242) or rgb(247, 249, 251)
		for _, s in SIDES do
			local p0, p1 = at(s, 0, a[1], a[2]).Position, at(s, 0, b[1], b[2]).Position
			part(shell, V3(s.half * 2, 1, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), shade, { name = "Roof" })
			for u = -s.half, s.half, 30 do
				local q0, q1 = at(s, u, a[1], a[2] + 0.9).Position, at(s, u, b[1], b[2] + 0.9).Position
				part(shell, V3(1.2, 1.6, (q1 - q0).Magnitude), CFrame.lookAt((q0 + q1) / 2, q1), rgb(196, 204, 214), { name = "Rib", noshadow = true })
			end
		end
		eachCorner(function(c, a0, a1)
			local p, q = polar(c, a0, a[1], a[2]), polar(c, a1, a[1], a[2])
			local r, t = polar(c, a0, b[1], b[2]), polar(c, a1, b[1], b[2])
			triangle(shell, p, q, r, shade, { name = "Roof" })
			triangle(shell, q, t, r, shade, { name = "Roof" })
		end)
	end
	local rim = profile[#profile]
	ring(shell, rim[1] - 1, rim[1] + 1, rim[2] - 0.6, 1, rgb(255, 252, 235), { mat = "Neon", name = "LightRim", noshadow = true })

	-- לוח תוצאות מעל היציע הניטרלי
	for _, s in { SIDES[4] } do
		local b = part(shell, V3(100, 25, 2), at(s, 0, rim[1], 80), rgb(12, 16, 24), { name = "Scoreboard" })
		local g = surface(b, "Front")
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = rgb(12, 16, 24)
		bg.BorderSizePixel = 0
		bg.Parent = g
		label(bg, "אצטדיון סמי עופר", WHITE, { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.05) })
		for k, id in Config.ClubOrder do
			local club = Config.Clubs[id]
			local card = Instance.new("Frame")
			card.Size = UDim2.fromScale(0.3, 0.62)
			card.Position = UDim2.fromScale(0.025 + (3 - k) * 0.325, 0.31)
			card.BackgroundColor3 = club.Primary
			card.BorderSizePixel = 0
			card.Parent = bg
			label(card, club.Name, club.OnPrimary, { Size = UDim2.fromScale(0.9, 0.3), Position = UDim2.fromScale(0.05, 0.05) })
			local n = label(card, "0", club.OnPrimary, { Name = "Score", Size = UDim2.fromScale(0.9, 0.58), Position = UDim2.fromScale(0.05, 0.38) })
			n:SetAttribute("Club", id)
			n:AddTag("ScoreLabel")
		end
	end

	---------------------------------------------------------------- עמדות ארגון וכניסות
	local spawns = folder("Spawns")
	local areas = folder("OrganizerAreas")
	for _, s in SIDES do
		if s.club then
			local id, club = s.club, Config.Clubs[s.club]
			local area = Instance.new("Model")
			area.Name = id
			area.Parent = areas
			part(area, V3(36, FLOOR, 16), at(s, 0, -8, FLOOR / 2), DARK, { name = "Platform" })
			part(area, V3(36, 0.1, 16), at(s, 0, -8, FLOOR + 0.02), club.Primary, { ghost = true, name = "Carpet" })
			local front = part(area, V3(36, FLOOR + 3, 0.8), at(s, 0, -16, (FLOOR + 3) / 2), club.Primary, { name = "Front" })
			label(surface(front, "Front"), "ארגון " .. club.Name, club.OnPrimary)
			for _, u in { -17.6, 17.6 } do
				part(area, V3(0.8, FLOOR + 3, 16), at(s, u, -8, (FLOOR + 3) / 2), club.Secondary, { name = "Rail" })
				local sp = part(area, V3(4, 7, 4), at(s, u > 0 and 14.5 or -14.5, -12.5, FLOOR + 3.5), rgb(24, 24, 28), { name = "Speaker" })
				sp:SetAttribute("Club", id)
				sp:AddTag("ClubSpeaker")
				for _, y in { -1.6, 1.4 } do
					part(area, V3(0.3, 2.6, 2.6), sp.CFrame * CFrame.new(0, y, 2.05) * CFrame.Angles(0, math.pi / 2, 0), rgb(70, 70, 78), { ghost = true, shape = "Cylinder", name = "Cone" })
				end
			end
			-- שער כניסה: רק הארגון של הקבוצה עובר (נפתח בצד הלקוח)
			local door = part(area, V3(35, 4, 0.5), at(s, 0, 0.4, FLOOR + 2), club.Primary, { t = 0.35, mat = "Glass", name = "Door" })
			label(surface(door, "Back"), "כניסה לארגון בלבד", club.OnPrimary)
			local wall = part(area, V3(35, 12, 0.5), at(s, 0, 0.4, FLOOR + 10), WHITE, { t = 1, noshadow = true, name = "DoorTop" })
			for _, d in { door, wall } do
				d:SetAttribute("Club", id)
				d:AddTag("OrganizerDoor")
			end
			local drum = part(area, V3(3, 4, 4), at(s, 8, -9, FLOOR + 1.5) * CFrame.Angles(0, 0, math.pi / 2), club.Secondary, { shape = "Cylinder", name = "Drum" })
			drum:AddTag("Drum")
			part(area, V3(0.3, 3.7, 3.7), at(s, 8, -9, FLOOR + 3.05) * CFrame.Angles(0, 0, math.pi / 2), rgb(238, 232, 214), { ghost = true, shape = "Cylinder", name = "DrumSkin" })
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
				local cf = at(s, u, off, y)
				if faceCrowd then cf = cf * CFrame.Angles(0, math.pi, 0) end
				local sp = part(spawns, V3(5, 0.2, 5), cf, club.Primary, { class = "SpawnLocation", t = 1, noshadow = true, name = id .. role })
				sp.CanCollide = false
				sp.Neutral = true
				sp.Duration = 0
				sp:SetAttribute("Club", id)
				sp:SetAttribute("Role", role)
				sp:AddTag("ClubSpawn")
			end
			for _, u in { -6, 0, 6 } do spawnAt("Org", u, -5, FLOOR + 0.1, true) end
			for _, u in { -48, -36, -24, 24, 36, 48 } do spawnAt("Fan", u, 5, FLOOR + 0.1, false) end
		end
	end

	---------------------------------------------------------------- תפאורה ושלטים
	local function frame(parent, x, y, w, h, color, radius, rotation)
		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Rotation = rotation or 0
		if radius then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(radius, 0)
			c.Parent = f
		end
		f.Parent = parent
		return f
	end
	-- ציורים מקוריים: ים וכרמל לחיפה, שמש ודיונות לבאר שבע, חומות לירושלים
	local ART = {
		Haifa = function(bg, W, H, c)
			frame(bg, W * 0.62, H * 0.42, W * 0.6, H * 1.4, rgb(0, 84, 44), 0.5)
			frame(bg, W * 0.4, H * 0.58, W * 0.45, H * 1.1, rgb(0, 100, 52), 0.5)
			for row = 0, 2 do
				for i = -1, 13 do
					frame(bg, i * W / 13 + row * W / 26, H * (0.76 + row * 0.08), W / 12, W / 12, row % 2 == 0 and c.Secondary or c.Primary, 0.5)
				end
			end
		end,
		BeerSheva = function(bg, W, H, c)
			for i = 0, 11 do
				frame(bg, W / 2 - W * 0.7, H * 0.74, W * 1.4, H * 0.07, rgb(232, 70, 60), nil, i * 15)
			end
			frame(bg, W / 2 - H * 0.42, H * 0.32, H * 0.84, H * 0.84, c.Secondary, 0.5)
			frame(bg, -W * 0.15, H * 0.76, W * 0.75, H * 1.2, rgb(120, 8, 16), 0.5)
			frame(bg, W * 0.42, H * 0.82, W * 0.75, H * 1.2, rgb(150, 12, 22), 0.5)
		end,
		Beitar = function(bg, W, H, c)
			frame(bg, 0, H * 0.78, W, H * 0.22, c.Secondary)
			for i = 0, 20 do
				frame(bg, i * W / 20.5, H * 0.71, W / 34, H * 0.08, c.Secondary)
			end
			for _, x in { 0.05, 0.85 } do
				frame(bg, W * x, H * 0.4, W * 0.1, H * 0.6, c.Secondary)
				for k = 0, 2 do frame(bg, W * (x + k * 0.04), H * 0.33, W * 0.02, H * 0.08, c.Secondary) end
				frame(bg, W * (x + 0.035), H * 0.52, W * 0.03, H * 0.2, c.Primary, 0.4)
			end
		end,
	}
	local decor = folder("Decor")
	for _, s in SIDES do
		if s.club then
			local id, club, text = s.club, Config.Clubs[s.club], Config.Decor[s.club]
			local long = s.half > 100
			-- תפאורת ענק זקופה מול היציע העליון
			local lo, hi = at(s, 0, UP_START + 2, UP_BASE + 2.5).Position, at(s, 0, UP_START + 20, 89).Position
			local up = (hi - lo).Unit
			local right = at(s, 0, 0, 0).RightVector
			local width = long and 220 or 134
			local tifo = part(decor, V3(width, (hi - lo).Magnitude, 0.4), CFrame.fromMatrix((lo + hi) / 2, right, up, right:Cross(up)), club.Primary, { ghost = true, mat = "Fabric", name = "Tifo" })
			tifo:SetAttribute("Club", id)
			tifo:AddTag("Tifo")
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Front
			g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			g.LightInfluence = 0.2
			local W, H = width * 8, math.floor(tifo.Size.Y * 8)
			g.CanvasSize = Vector2.new(W, H)
			g.Parent = tifo
			local bg = frame(g, 0, 0, W, H, club.Primary)
			bg.ClipsDescendants = true
			ART[id](bg, W, H, club)
			frame(bg, 0, H * 0.06, W, H * 0.44, club.Secondary)
			label(bg, text.Tifo, club.Primary, { Size = UDim2.fromOffset(W * 0.9, H * 0.38), Position = UDim2.fromOffset(W * 0.05, H * 0.09) })

			-- יריעות אנכיות משני צדי התפאורה
			for _, u in { -(width / 2 + 11), width / 2 + 11 } do
				local drop = part(decor, V3(14, 40, 0.4), at(s, u, UP_START - 5, 70), club.Secondary, { ghost = true, mat = "Fabric", name = "Drop" })
				for _, x in { -5, 5 } do
					part(decor, V3(2, 40, 0.5), drop.CFrame * CFrame.new(x, 0, -0.02), club.Primary, { ghost = true, mat = "Fabric", name = "DropStripe" })
				end
				local word = part(decor, V3(14, 9, 0.7), drop.CFrame * CFrame.new(0, 8, -0.05), club.Primary, { ghost = true, name = "DropSign" })
				label(surface(word, "Front"), club.Short, club.OnPrimary)
			end
			-- שלטים גדולים על הקיר הקדמי, משני צדי הארגון
			for k, dir in { -1, 1 } do
				local w = long and 80 or 34
				local sign = part(decor, V3(w, 7.4, 0.3), at(s, dir * (long and 62 or 36.5), -0.15, 4.7), club.Secondary, { ghost = true, name = "BigSign" })
				label(surface(sign, "Front"), text.Signs[k], club.Primary)
			end
			-- נקודות לדגלי ענק קבועים שמתנופפים
			for _, u in long and { -75, -20, 20, 75 } or { -42, -12, 12, 42 } do
				local p = part(decor, V3(1, 1, 1), at(s, u, LOW_END + 1, LOW_TOP + 1), WHITE, { t = 1, ghost = true, name = "FlagPoint" })
				p:SetAttribute("Club", id)
				p:AddTag("FlagPoint")
			end
		end
	end

	---------------------------------------------------------------- סביבה
	local out = folder("Outside")
	local far = UP_END + 60
	local south = SIDES[4]
	local sign = part(out, V3(150, 18, 3), at(south, 0, far - 30, 14) * CFrame.Angles(0, math.pi, 0), rgb(14, 60, 110), { name = "Sign" })
	label(surface(sign, "Front"), "אצטדיון סמי עופר", WHITE)
	for _, u in { -65, 65 } do
		part(out, V3(3, 6, 3), at(south, u, far - 30, 2.5), DARK)
	end
	for i = 0, 43 do
		local a = i / 44 * math.pi * 2
		local x, z = math.cos(a) * 470, math.sin(a) * 405
		if not (z < -330 and math.abs(x) < 110) then
			part(out, V3(3, 16, 3), CFrame.new(x, 7.8, z), rgb(104, 74, 50), { mat = "Wood", name = "Trunk" })
			part(out, V3(17, 17, 17), CFrame.new(x, 21, z), i % 2 == 0 and rgb(66, 120, 62) or rgb(82, 138, 70), { mat = "Grass", shape = "Ball", name = "Leaves" })
		end
	end
	return root
end
