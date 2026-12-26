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
	p.Reflectance = extra.r or 0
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
function B.sign(p, text, color, face, bg, pixels)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId[face or "Back"]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels or 40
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

-- CFrame.lookAt של Lune 0.10 מחזיר סיבוב הפוך (transposed), לכן מחשבים לבד
-- side (לא חובה): לאיזה כיוון פונה הצד הימני, כדי שקורות כמעט אנכיות לא יתפתלו
function B.lookAt(from, to, side)
	local look = (to - from).Unit
	if not side and math.abs(look.Y) > 0.9999 then
		side = V(1, 0, 0) -- קו אנכי לגמרי: אין לו צד משלו
	end
	local right = side and look:Cross(side:Cross(look).Unit) or look:Cross(V(0, 1, 0)).Unit
	local up = right:Cross(look)
	return CFrame.new(from.X, from.Y, from.Z,
		right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z)
end

-- קורה בין שתי נקודות (עוזר לבנות שלדות, מזלגות וזרועות)
local function beam(add, name, a, b, w, h, color, material, round)
	local cf = B.lookAt((a + b) / 2, b)
	local len = (b - a).Magnitude
	if round then
		add(name, V(len, w, h), cf * R(0, 90), color, material or M.Metal, "Cylinder")
	else
		add(name, V(w, h, len), cf, color, material or M.SmoothPlastic)
	end
end

------------------------------------------------------------------ בנייה מפורטת
-- שמות שמתחילים ב-Wheel_ מסתובבים עם הגלגל, ושמות שמתחילים ב-Steer_ פונים עם הכידון

-- צינור עגול בין שתי נקודות
local function tube(add, name, a, b, d, color, material)
	beam(add, name, a, b, d, d, color, material or M.Metal, true)
end

-- גרסה פשוטה של אותו דגם, למבט מרחוק: פחות מקטעים בעקומות, גלגלים מגליל אחד ובלי חלקים קטנים
local lite = false
local function seg(n)
	return lite and math.max(2, math.ceil(n / 4)) or n
end

-- מוט שטוח עם שפות עגולות
local function rbeam(add, name, a, b, w, h, color, material, side)
	local cf = B.lookAt((a + b) / 2, b, side)
	local len, d = (b - a).Magnitude, math.min(w, h)
	if lite then
		add(name, V(w, h, len), cf, color, material)
		return
	end
	local flat = w >= h
	add(name, flat and V(w - d, h, len) or V(w, h - d, len), cf, color, material)
	for _, s in { -1, 1 } do
		local off = flat and C(s * (w - d) / 2, 0, 0) or C(0, s * (h - d) / 2, 0)
		add(name, V(len, d, d), cf * off * R(0, 90), color, material, "Cylinder")
	end
end

local function curve(p0, p1, p2, t)
	return p0 * ((1 - t) * (1 - t)) + p1 * (2 * t * (1 - t)) + p2 * (t * t)
end
-- כבל דק לאורך עקומה
local function cable(add, name, p0, p1, p2, d, color)
	for i = 0, 5 do
		tube(add, name, curve(p0, p1, p2, i / 6), curve(p0, p1, p2, (i + 1.08) / 6), d, color or 0x101114, M.Rubber)
	end
end

-- טבעת מקטעים סביב ציר X
local function ring(add, name, c, radius, count, w, h, color, material, round)
	if lite then
		if name == "Wheel_Tire" then
			add(name, V(h, 2 * radius + h, 2 * radius + h), c, color, material, "Cylinder")
		elseif name == "Wheel_Rim" then
			add(name, V(w * 1.75, 2 * radius, 2 * radius), c, color, material, "Cylinder")
		end
		return
	end
	local len = 2 * radius * math.tan(math.pi / count) * 1.04
	for i = 0, count - 1 do
		local cf = c * R(i * 360 / count) * C(0, radius, 0)
		if round then
			add(name, V(len, h, h), cf * R(0, 90), color, material, "Cylinder")
		else
			add(name, V(w, h, len), cf, color, material)
		end
	end
end

-- גליל לרוחב החיבור בין שני מקטעים, כדי שגוף מעוקל ייראה רציף
local function smooth(add, name, p, i, w, h, color, material, p0, p2)
	if lite or i == 0 or w <= h * 1.3 or math.abs(p0.X) + math.abs(p2.X) > 0.01 then
		return
	end
	add(name, V(w - h, h, h), C(p), color, material, "Cylinder")
	for _, s in { -1, 1 } do
		add(name, V(h, h, h), C(p + V(s * (w - h) / 2, 0, 0)), color, material, "Ball")
	end
end

-- משולש דק משני טריזים: כך בונים לוחות גוף מעוקלים
local function triangle(add, name, a, b, c, thick, color, material)
	local ab, ac, bc = b - a, c - a, c - b
	local ab2, ac2, bc2 = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if ab2 > ac2 and ab2 > bc2 then
		a, c = c, a
	elseif ac2 > bc2 and ac2 > ab2 then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normal = ac:Cross(ab)
	if normal.Magnitude < 0.002 then
		return
	end
	local right, back = normal.Unit, bc.Unit
	local up = back:Cross(right).Unit
	local height = math.abs(ab:Dot(up))
	local function half(mid, x, z, length)
		if length > 0.01 then
			add(name, V(thick, height, length), CFrame.new(mid.X, mid.Y, mid.Z, x.X, up.X, z.X, x.Y, up.Y, z.Y, x.Z, up.Z, z.Z), color, material, "Wedge")
		end
	end
	half((a + b) / 2, right, back, math.abs(ab:Dot(back)))
	half((a + c) / 2, -right, -back, math.abs(ac:Dot(back)))
end

-- עמוד אלכסוני בין שתי נקודות, למפה
function B.legs(parent, a, b, d, color)
	return B.part(parent, "Leg", V(d, d, (b - a).Magnitude), B.lookAt((a + b) / 2, b), color, M.Metal)
end
B.triangle = triangle

-- משולש ישר זווית מטריז אחד, בלי תפר באמצע (לחלונות)
local function gore(add, name, corner, q, r, thick, color, material)
	local up, back = (q - corner).Unit, (corner - r).Unit
	local right, mid = up:Cross(back).Unit, (q + r) / 2
	add(name, V(thick, (q - corner).Magnitude, (r - corner).Magnitude), CFrame.new(mid.X, mid.Y, mid.Z,
		right.X, up.X, back.X, right.Y, up.Y, back.Y, right.Z, up.Z, back.Z), color, material, "Wedge")
end

-- משטח חלק שעובר דרך שורות של נקודות. מחזיר נקודה לפי u (בין השורות) ו-v (לאורך השורה), 0 עד 1
local function surface(rows)
	local function spline(points, t)
		local n = #points - 1
		local x = math.clamp(t, 0, 1) * n
		local i = math.min(math.floor(x), n - 1)
		local k = x - i
		local p1, p2 = points[i + 1], points[i + 2]
		local p0, p3 = points[i] or p1 * 2 - p2, points[i + 3] or p2 * 2 - p1
		return (p1 * 2 + (p2 - p0) * k + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * (k * k) + (p1 * 3 - p0 - p2 * 3 + p3) * (k * k * k)) * 0.5
	end
	return function(u, v)
		local across = {}
		for i, row in rows do
			across[i] = spline(row, v)
		end
		return spline(across, u)
	end
end

-- פורסים לוחות על המשטח, משני צדי הרכב. o.lift מרים מהמשטח, ו-o.area מצמצם לחלק ממנו
local function skin(add, name, at, nu, nv, color, o)
	o = o or {}
	local area = o.area or { 0, 1, 0, 1 }
	if lite then
		nu, nv = o.wide or nu > 3 and 2 or 1, math.min(nv, o.far or 2)
	end
	local function point(i, j, s)
		local u, v = area[1] + (area[2] - area[1]) * i / nu, area[3] + (area[4] - area[3]) * j / nv
		local p = at(u, v)
		local middle = math.abs(p.X) < 0.001
		if o.lift then
			local d = 0.02
			local n = (at(math.min(u + d, 1), v) - at(math.max(u - d, 0), v)):Cross(at(u, math.min(v + d, 1)) - at(u, math.max(v - d, 0))).Unit
			p += n * (n:Dot(o.out or V(1, 0, 0)) < 0 and -o.lift or o.lift)
		end
		return V(middle and 0 or p.X * s, p.Y, p.Z)
	end
	for _, s in { -1, 1 } do
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				local a, b, c, d = point(i, j, s), point(i + 1, j, s), point(i + 1, j + 1, s), point(i, j + 1, s)
				local ab, ad = b - a, d - a
				if (a + c - b - d).Magnitude < 0.03 and ab.Magnitude > 0.05 and ad.Magnitude > 0.05 and math.abs(ab.Unit:Dot(ad.Unit)) < 0.03 then
					local right, back = ab.Unit, ad.Unit -- מלבן ישר: חלק אחד במקום ארבעה
					local up, mid = back:Cross(right).Unit, (a + c) / 2
					add(name, V(ab.Magnitude, o.thick or 0.02, ad.Magnitude), CFrame.new(mid.X, mid.Y, mid.Z,
						right.X, up.X, back.X, right.Y, up.Y, back.Y, right.Z, up.Z, back.Z), color, o.material)
				else
					triangle(add, name, a, b, c, o.thick or 0.02, color, o.material)
					triangle(add, name, a, c, d, o.thick or 0.02, color, o.material)
				end
			end
		end
	end
end

-- גוף מעוגל לאורך מסלול. rows: { מרכז, חצי רוחב, חצי גובה }. o.full לחלק שלא יושב במרכז הרכב, ו-o.caps סוגר קצוות
-- מחזיר את המשטח, כדי להניח עליו פסים
local function body(add, name, rows, n, nv, color, o)
	o = o or {}
	local grid = {}
	for i = 0, n do
		local a = math.rad(90 - i / n * (o.full and 360 or 180))
		local x, y = math.cos(a), math.sin(a)
		x, y = math.sign(x) * math.abs(x) ^ 0.5, math.sign(y) * math.abs(y) ^ 0.5
		grid[i + 1] = {}
		for k, row in rows do
			local t = (rows[math.min(k + 1, #rows)][1] - rows[math.max(k - 1, 1)][1]).Unit
			grid[i + 1][k] = row[1] + V(x * row[2], y * row[3] * t.Z, -y * row[3] * t.Y)
		end
	end
	local at = surface(grid)
	if lite then -- מרחוק: קופסה אחת לכל קטע
		for k = 1, #rows - 1 do
			local a, b = rows[k], rows[k + 1]
			for s = o.full and -1 or 1, 1, 2 do
				local m = V(s, 1, 1)
				rbeam(add, name, a[1] * m, b[1] * m, a[2] + b[2], a[3] + b[3], color, o.material)
			end
		end
		return at
	end
	skin(add, name, at, n, nv, color, o)
	for _, v in o.caps and { 0, 1 } or {} do
		local mid = (at(0, v) + at(o.full and 0.5 or 1, v)) / 2
		skin(add, name, function(u, w)
			return mid:Lerp(at(u, v), w)
		end, n, 1, color, o)
	end
	return at
end

-- כנף מעוגלת מעל גלגל
local function mudguard(add, name, z, r, reach, half, from, step, color, o)
	local rows = {}
	for i, x in { 0, half * 0.75, half } do
		rows[i] = {}
		for k = 0, 5 do
			local a = math.rad(from + k * step)
			local d = reach - (i == 3 and 0.13 or i == 2 and 0.02 or 0)
			rows[i][k + 1] = V(k % 5 == 0 and x * 0.7 or x, r + math.cos(a) * d, z + math.sin(a) * d)
		end
	end
	skin(add, name, surface(rows), 2, 6, color, o or { far = 3 })
end

---- לוגואים מקוריים. at: ציר X פונה החוצה אל מי שמסתכל, ו-Y למעלה
local function outward(x, y, z, s)
	return C(x, y, z) * R(0, s < 0 and 180 or 0)
end
-- מסגרת שיושבת על קורה בצד הרכב, מקבילה לה
local function along(front, back, s, out)
	return B.lookAt((front + back) / 2, front) * R(0, s < 0 and 180 or 0) * C(out, 0, 0)
end
local function word(add, at, h, w, text, color)
	add("LogoText", V(0.02, h, w), at, color, nil, nil, 1, { text, color, "Right" })
end
-- קווי הסמל: { גובה, ימינה, אורך, זווית } ביחס לקוטר
local MARKS = {
	gal = { { 0.12, -0.2, 0.24, 28 }, { 0.12, 0, 0.24, -28 }, { 0.12, 0.2, 0.24, 28 }, { -0.12, -0.2, 0.24, 28 }, { -0.12, 0, 0.24, -28 }, { -0.12, 0.2, 0.24, 28 } },
	reef = { { 0.16, 0.05, 0.36, 62 }, { 0, 0, 0.3, 0 }, { -0.16, -0.05, 0.36, 62 } },
	negev = { { -0.02, -0.2, 0.36, 50 }, { -0.02, 0.02, 0.36, -50 }, { -0.08, 0.14, 0.24, 50 }, { -0.08, 0.29, 0.24, -50 }, { 0.26, 0.16, 0.12, 0 } },
	laguna = { { 0.16, -0.15, 0.36, 28 }, { 0.16, 0.15, 0.36, -28 }, { 0, -0.12, 0.3, 28 }, { 0, 0.12, 0.3, -28 }, { -0.16, -0.08, 0.2, 28 }, { -0.16, 0.08, 0.2, -28 } },
}
local function badge(add, at, d, mark, ground, accent)
	add("Logo", V(0.03, d, d), at, ground, nil, "Cylinder")
	add("LogoRing", V(0.022, d * 1.13, d * 1.13), at, 0xd5d9de, M.Metal, "Cylinder")
	for _, m in MARKS[mark] do
		add("LogoMark", V(0.045, d * 0.085, d * m[3]), at * C(0, d * m[1], -d * m[2]) * R(m[4]), accent)
	end
end

local function roadWheel(add, z, o)
	local r = o.d / 2
	local c = C(0, r, z)
	add("Tire", V(o.hubWidth, 0.3, 0.3), c, 0x2a2d33, M.Metal, "Cylinder") -- הטבור: ציר הסיבוב
	-- צמיג עגול באמת, עם פס אמצע וחריצים
	ring(add, "Wheel_Tire", c, r - o.w / 2, o.road and 36 or 24, 0, o.w, 0x15161a, M.Rubber, true)
	local grooves = o.road and 12 or 18
	for i = 0, grooves - 1 do
		for _, s in { -1, 1 } do
			add("Wheel_Groove", V(0.15, 0.03, 0.04), c * R((i + s * 0.25) * 360 / grooves) * C(s * o.w * 0.27, r - 0.05, 0) * R(0, s * 28, s * -32), 0x33363c, M.Rubber)
		end
	end
	-- חישוק אלומיניום ופס צבע
	local rim = r - o.w + 0.03
	ring(add, "Wheel_Rim", c, rim, o.road and 28 or 18, o.w * 0.72, 0.07, 0xb7bcc4, M.Metal)
	for _, s in { -1, 1 } do
		ring(add, "Wheel_Lip", c * C(s * o.w * 0.37, 0, 0), rim - 0.02, o.road and 28 or 18, 0.03, 0.05, o.accent)
	end
	for i = 0, 4 do -- חמישה חישורים מפוצלים
		local at = c * R(i * 72)
		rbeam(function(n, size, cf, ...) add(n, size, at * cf, ...) end, "Wheel_Spoke",
			V(0, 0.1, 0), V(0, rim * 0.52, 0), 0.13, 0.13, 0x3a3e46, M.Metal)
		for _, s in { -1, 1 } do
			rbeam(function(n, size, cf, ...) add(n, size, at * cf, ...) end, "Wheel_Spoke",
				V(0, rim * 0.48, 0), V(0, rim * 0.98, s * rim * 0.24), 0.11, 0.08, 0x3a3e46, M.Metal)
		end
	end
	-- דיסק בלם מחורר משמאל
	for _, s in o.road and { -1, 1 } or { -1 } do
		local disc, size = c * C(s * o.w * 0.46, 0, 0), o.road and rim * 0.68 or 0.29
		ring(add, "Wheel_Disc", disc, size, o.road and 20 or 14, 0.022, o.road and rim * 0.2 or 0.09, 0xd5d9de, M.Metal)
		for i = 0, 4 do
			add("Wheel_DiscArm", V(0.02, size * 0.76, 0.045), disc * R(i * 72) * C(0, size * 0.59, 0) * R(28), 0x8b9096, M.Metal)
		end
	end
	if o.motor then -- מנוע בתוך הגלגל, עם צלעות קירור וברגים
		add("Wheel_Motor", V(o.w * 0.8, rim * 1.12, rim * 1.12), c, 0x1d1f24, M.Metal, "Cylinder")
		for _, s in { -1, 1 } do
			for i = 0, 5 do
				add("Wheel_Bolt", V(0.03, 0.05, 0.05), c * R(i * 60) * C(s * o.w * 0.41, rim * 0.4, 0), 0xb7bcc4, M.Metal, "Cylinder")
			end
		end
	end
	add("Wheel_Cap", V(o.hubWidth + 0.03, 0.17, 0.17), c, o.accent, M.Metal, "Cylinder")
end

-- כידון מלא: ידיות גומי, בלמים, כבלים, צג ופעמון
local function cockpit(add, o)
	local graphite, steel, dark, extra = 0x33373e, 0xb7bcc4, 0x0f1013, o.wide or 0
	---- כידון מעוקל
	local hub = V(0, 4.68, -1.64)
	rbeam(add, "Steer_StemHead", hub - V(0.17, 0, 0), hub + V(0.17, 0, 0), 0.3, 0.26, graphite, M.Metal)
	for _, s in { -1, 1 } do
		local p = { hub, V(s * 0.38, 4.72, -1.64), V(s * 0.68, 4.8, -1.58), V(s * 1.28, 4.82, -1.46) }
		for i = 1, 3 do
			tube(add, "Steer_Bar", p[i], p[i + 1], 0.12, graphite)
			add("Steer_Bar", V(0.12, 0.12, 0.12), C(p[i + 1]), graphite, M.Metal, "Ball")
		end
		local dir = (p[4] - p[3]).Unit
		tube(add, "Steer_Grip", p[3] + dir * 0.12, p[4], 0.19, dark, M.Rubber)
		for i = 0, 6 do
			tube(add, "Steer_GripRib", p[3] + dir * (0.17 + i * 0.065), p[3] + dir * (0.2 + i * 0.065), 0.215, 0x1b1d21, M.Rubber)
		end
		tube(add, "Steer_GripEnd", p[4], p[4] + dir * 0.03, 0.22, o.accent, M.SmoothPlastic)
		-- ידית בלם מעוקלת ומכל נוזל
		local mount = p[3] + dir * 0.02
		tube(add, "Steer_Mount", mount - dir * 0.05, mount + dir * 0.05, 0.2, graphite)
		tube(add, "Steer_Master", mount + V(-s * 0.05, 0.02, -0.12), mount + V(s * 0.16, 0.02, -0.16), 0.11, dark)
		local l0, l1, l2 = mount + V(s * 0.12, 0, -0.17), mount + V(s * 0.3, -0.02, -0.32), mount + V(s * 0.6, 0, -0.17)
		for i = 0, 5 do
			tube(add, "Steer_Lever", curve(l0, l1, l2, i / 6), curve(l0, l1, l2, (i + 1.1) / 6), 0.055, steel)
		end
		add("Steer_LeverTip", V(0.08, 0.08, 0.08), C(l2), steel, M.Metal, "Ball")
		cable(add, "Steer_Cable", mount + V(-s * 0.05, 0.02, -0.13), V(s * 0.32, 4.55, -2.35), V(s * 0.12, 3.75, -2.02), 0.035)
	end
	-- צג, פעמון ומתג
	rbeam(add, "Steer_Display", V(-0.2 - extra, 4.88, -1.68), V(0.2 + extra, 4.88, -1.68), 0.26, 0.12, dark)
	add("Steer_Screen", V(0.32 + extra * 2, 0.012, 0.17), C(0, 4.944, -1.68), o.screen, M.Neon)
	add("Steer_Bell", V(0.15, 0.15, 0.15), C(-0.46, 4.88, -1.63), steel, M.Metal, "Ball")
	add("Steer_Button", V(0.1, 0.1, 0.1), C(0.46, 4.86, -1.62), 0xd8352a, nil, "Ball")
end

local function inoko(add)
	local black, graphite, steel, lime, dark = 0x17181b, 0x2b2e33, 0xb7bcc4, 0xd4e62a, 0x0f1013
	local wheelOptions = { d = 1.7, w = 0.36, hubWidth = 0.6, accent = 0x2b2e33, road = true, motor = true }
	roadWheel(add, -2.75, wheelOptions)
	roadWheel(add, 2.75, wheelOptions)

	---- סיפון: גוף סוללה עם שפות עגולות ומשטח אחיזה
	body(add, "Body", { { V(0, 0.95, -1.5), 0.44, 0.14 }, { V(0, 0.93, -1), 0.54, 0.19 }, { V(0, 0.93, 1.5), 0.54, 0.19 }, { V(0, 0.95, 2), 0.44, 0.14 } }, 4, 3, black, { caps = true })
	rbeam(add, "DeckRim", V(0, 1.13, -1.4), V(0, 1.13, 1.95), 1.26, 0.12, graphite, M.Metal)
	rbeam(add, "DeckTop", V(0, 1.19, -1.3), V(0, 1.19, 1.85), 1.1, 0.05, dark, M.Rubber)
	for _, z in { -1.4, 1.95 } do -- קצוות מעוגלים
		tube(add, "DeckEnd", V(-0.55, 1.13, z), V(0.55, 1.13, z), 0.12, graphite)
	end
	for i = 0, 12 do -- דוגמת חצים על משטח האחיזה
		local z = -1.1 + i * 0.22
		for _, s in (i < 3 or i > 9) and { -1, 1 } or {} do
			add("Tread", V(0.4, 0.02, 0.045), C(s * 0.19, 1.22, z) * R(0, s * -24), i % 4 == 2 and lime or 0x2b2e34, M.Rubber)
		end
	end
	for _, s in { -1, 1 } do
		tube(add, "SideLight", V(s * 0.63, 1.03, -1.1), V(s * 0.63, 1.03, 1.65), 0.035, lime, M.Neon)
		rbeam(add, "SidePanel", V(s * 0.52, 0.9, -0.9), V(s * 0.52, 0.9, 1.45), 0.05, 0.2, graphite, M.Metal)
		word(add, outward(s * 0.56, 0.9, 0.29, s), 0.18, 1.2, "GAL", lime)
		for i = 0, 1 do
			add("Bolt", V(0.03, 0.055, 0.055), C(s * 0.555, 0.9, -0.75 + i * 2.08), steel, M.Metal, "Cylinder")
		end
		for i = 0, 5 do -- צלעות קירור מתחת לסיפון
			add("Fin", V(0.05, 0.05, 0.12), C(s * 0.4, 0.74, -0.7 + i * 0.36), graphite, M.Metal)
		end
	end
	for _, s in { -1, 1 } do -- פנס צד כסוף בקדמת הסיפון
		add("SideLampBase", V(0.04, 0.2, 0.5), C(s * 0.56, 0.92, -1.12), steel, M.Metal)
		add("SideLampGlass", V(0.05, 0.11, 0.38), C(s * 0.565, 0.93, -1.1), 0xf3f8ff, M.Neon)
		for i = 0, 8 do -- פסי פחמן אלכסוניים לאורך הסוללה
			add("SideWeave", V(0.012, 0.2, 0.018), C(s * 0.552, 0.9, 0.98 + i * 0.05) * R(-35), 0x474b52)
		end
	end
	add("Port", V(0.04, 0.12, 0.12), C(0.575, 0.93, 1.6), steel, M.Metal, "Cylinder")

	word(add, C(0, 1.225, 0.21) * R(0, 0, 90), 0.62, 1.3, "GAL", lime)

	---- צוואר יצוק שעולה מהסיפון לראש ההיגוי
	local neck = body(add, "Neck", { { V(0, 1.02, -1.05), 0.56, 0.17 }, { V(0, 1.08, -1.52), 0.48, 0.18 }, { V(0, 1.5, -1.9), 0.31, 0.2 }, { V(0, 2.12, -2.08), 0.23, 0.21 } }, 4, 6, black)
	skin(add, "NeckTrim", neck, 1, 6, lime, { area = { 0.93, 1, 0.12, 0.9 }, lift = 0.02, out = V(0, 1, 1) })
	tube(add, "HeadTube", V(0, 1.98, -2.12), V(0, 2.42, -2.04), 0.46, graphite)
	tube(add, "HeadRing", V(0, 2.4, -2.045), V(0, 2.46, -2.035), 0.5, steel)
	tube(add, "HeadRing", V(0, 1.95, -2.125), V(0, 2, -2.115), 0.5, steel)

	---- מזלג קדמי: כתר, רגליים וזרוע מתלה
	rbeam(add, "Steer_Crown", V(-0.42, 1.86, -2.14), V(0.42, 1.86, -2.14), 0.34, 0.16, graphite, M.Metal)
	for _, s in { -1, 1 } do
		local x = s * 0.4
		rbeam(add, "Steer_Leg", V(x, 1.88, -2.14), V(x, 1.28, -2.08), 0.12, 0.26, graphite, M.Metal)
		tube(add, "Steer_Pivot", V(x - 0.09, 1.24, -2.08), V(x + 0.09, 1.24, -2.08), 0.36, lime, M.SmoothPlastic)
		tube(add, "Steer_Pivot", V(x + s * 0.09, 1.24, -2.08), V(x + s * 0.11, 1.24, -2.08), 0.21, dark)
		-- זרוע פתוחה: שתי צלעות שנפגשות בציר הגלגל
		rbeam(add, "Steer_Arm", V(x, 1.24, -2.04), V(x, 0.85, -2.77), 0.13, 0.3, lime) -- זרוע יצוקה אחת עם חריץ
		rbeam(add, "Steer_ArmSlot", V(x, 1.13, -2.24), V(x, 0.95, -2.59), 0.145, 0.085, 0x0b0c0e)
		tube(add, "Steer_Axle", V(x - 0.07, 0.85, -2.75), V(x + 0.07, 0.85, -2.75), 0.27, lime, M.SmoothPlastic)
		tube(add, "Steer_Nut", V(x + s * 0.07, 0.85, -2.75), V(x + s * 0.11, 0.85, -2.75), 0.13, steel)
		-- זרוע אחורית באותה שפה
		tube(add, "Pivot", V(x - 0.09, 1, 1.72), V(x + 0.09, 1, 1.72), 0.38, lime, M.SmoothPlastic)
		tube(add, "Pivot", V(x + s * 0.09, 1, 1.72), V(x + s * 0.11, 1, 1.72), 0.22, dark)
		rbeam(add, "ArmRear", V(x, 1, 1.7), V(x, 0.85, 2.78), 0.13, 0.3, lime) -- זרוע יצוקה אחת עם חריץ
		rbeam(add, "ArmRearSlot", V(x, 0.96, 1.98), V(x, 0.89, 2.5), 0.145, 0.085, 0x0b0c0e)
		tube(add, "Axle", V(x - 0.07, 0.85, 2.75), V(x + 0.07, 0.85, 2.75), 0.27, lime, M.SmoothPlastic)
		tube(add, "Nut", V(x + s * 0.07, 0.85, 2.75), V(x + s * 0.11, 0.85, 2.75), 0.13, steel)
	end
	-- קליפרים של הבלמים
	rbeam(add, "Steer_Caliper", V(-0.27, 1.12, -2.55), V(-0.27, 1.02, -2.42), 0.15, 0.17, dark, M.Metal)
	rbeam(add, "Caliper", V(-0.27, 1.13, 2.55), V(-0.27, 1.03, 2.42), 0.15, 0.17, dark, M.Metal)

	mudguard(add, "Steer_Guard", -2.75, 0.85, 0.95, 0.23, -38, 15, black)
	mudguard(add, "Guard", 2.75, 0.85, 0.95, 0.23, -30, 16, black)

	---- משענת רגל משופעת עם פתח אחיזה
	local kick = surface({
		{ V(0, 1.17, 1.72), V(0, 1.42, 2.02), V(0, 1.92, 2.34) },
		{ V(0.44, 1.17, 1.72), V(0.42, 1.44, 2), V(0.36, 1.98, 2.32) },
		{ V(0.55, 1.12, 1.76), V(0.5, 1.36, 2.08), V(0.42, 1.86, 2.4) },
	})
	skin(add, "Kick", kick, 2, 3, graphite, { thick = 0.06 })
	skin(add, "KickSlot", kick, 1, 1, 0x050506, { area = { 0, 0.36, 0.62, 0.78 }, lift = 0.035, out = V(0, 1, -1) })
	tube(add, "TailLamp", V(-0.24, 1.83, 2.46), V(0.24, 1.83, 2.46), 0.07, 0xff2b2b, M.Neon)

	---- מוט טלסקופי: חלק תחתון רחב, צווארון וחלק עליון דק
	local foot, top = V(0, 2.46, -2.035), V(0, 4.62, -1.65)
	body(add, "Steer_Stem", { { foot, 0.2, 0.3 }, { foot:Lerp(top, 0.5), 0.17, 0.25 }, { top, 0.14, 0.17 } }, 4, 3, black)
	local function steer(name, ...)
		add("Steer_" .. name, ...)
	end
	for _, s in { -1, 1 } do
		badge(steer, outward(s * 0.2, 0, 0, s) + foot:Lerp(top, 0.23), 0.28, "gal", graphite, lime)
		word(steer, along(foot:Lerp(top, 0.32) + V(s * 0.185, 0, 0), foot:Lerp(top, 0.72) + V(s * 0.155, 0, 0), s, 0.03), 0.34, 0.86, "GAL", lime)
		for i = 0, 22 do -- מרקם סיבי פחמן
			local t = 0.14 + i * 0.037
			add("Steer_Weave", V(0.012, 0.018, 0.42 - t * 0.16), outward(s * (0.2 - t * 0.056), 0, 0, s) * R(s * 45) + foot:Lerp(top, t), 0x474b52)
		end
	end
	rbeam(add, "Steer_Clamp", V(0, 2.5, -2.03), V(0, 2.76, -1.985), 0.46, 0.62, graphite, M.Metal)
	rbeam(add, "Steer_Latch", V(0.27, 2.52, -2.1), V(0.27, 2.86, -1.9), 0.07, 0.14, 0xd8352a)
	tube(add, "Steer_LatchPin", V(-0.27, 2.64, -2.0), V(0.31, 2.64, -2.0), 0.09, steel)
	-- פנס ראשי עגול
	local lampAt, front = V(0, 4.12, -1.95), V(0, 0.02, -0.1).Unit
	tube(add, "Steer_LampBody", lampAt - front * 0.12, lampAt + front * 0.12, 0.36, dark)
	tube(add, "Steer_LampRing", lampAt + front * 0.12, lampAt + front * 0.15, 0.38, steel)
	tube(add, "Steer_LampGlass", lampAt + front * 0.13, lampAt + front * 0.165, 0.29, 0xfff6d6, M.Neon)

	cockpit(add, { accent = lime, screen = 0xeef7a0 })
	-- כבל שיורד לאורך הצוואר לגוף
	cable(add, "Steer_Cable", V(0.12, 2.75, -2.25), V(0.28, 2.3, -2.55), V(0.3, 1.5, -2.2), 0.04)

	---- רגלית צד
	tube(add, "StandMount", V(-0.48, 0.78, 0.35), V(-0.3, 0.78, 0.35), 0.16, graphite)
	tube(add, "Stand", V(-0.45, 0.78, 0.35), V(-0.88, 0.1, 0.55), 0.08, steel)
	tube(add, "StandFoot", V(-0.96, 0.06, 0.52), V(-0.8, 0.06, 0.6), 0.1, dark, M.Rubber)
end

-- בולם עם קפיץ סליל
local function coilShock(add, prefix, a, b, d, color)
	local dir = (b - a).Unit
	tube(add, prefix .. "Damper", a, a:Lerp(b, 0.62), d * 0.52, 0x15161a)
	tube(add, prefix .. "Rod", a:Lerp(b, 0.55), b, d * 0.34, 0xd5d9de)
	for i = 0, 6 do
		local p = a:Lerp(b, 0.14 + i * 0.115)
		tube(add, prefix .. "Coil", p - dir * 0.02, p + dir * 0.02, d, color, M.SmoothPlastic)
	end
	for _, t in { 0.06, 0.93 } do
		local p = a:Lerp(b, t)
		tube(add, prefix .. "Seat", p - dir * 0.025, p + dir * 0.025, d * 1.12, 0x33373e)
	end
end

local function nami(add)
	local night, graphite, steel, ice, dark = 0x1a1b1f, 0x2b2e33, 0xb7bcc4, 0x9aa1aa, 0x0f1013
	local wheelOptions = { d = 1.9, w = 0.46, hubWidth = 0.72, accent = graphite, road = true, motor = true }
	roadWheel(add, -2.85, wheelOptions)
	roadWheel(add, 2.85, wheelOptions)

	---- סיפון רחב: סוללה, מסגרת צינורות ושני משטחי אחיזה
	body(add, "Battery", { { V(0, 0.96, -1.45), 0.5, 0.15 }, { V(0, 0.94, -1), 0.58, 0.21 }, { V(0, 0.94, 1.45), 0.58, 0.21 }, { V(0, 0.96, 1.85), 0.48, 0.15 } }, 4, 3, night, { caps = true })
	add("BatteryLow", V(0.8, 0.12, 2.5), C(0, 0.7, 0.2), graphite, M.Metal)
	add("DeckTop", V(1.3, 0.08, 3.05), C(0, 1.17, 0.2), dark, M.Metal)
	for _, z in { -1.32, 1.72 } do
		tube(add, "FrameEnd", V(-0.66, 1.13, z), V(0.66, 1.13, z), 0.16, graphite)
	end
	for _, s in { -1, 1 } do
		tube(add, "FrameRail", V(s * 0.68, 1.13, -1.32), V(s * 0.68, 1.13, 1.72), 0.16, graphite)
		for _, z in { -1.32, 1.72 } do
			add("FrameJoint", V(0.2, 0.2, 0.2), C(s * 0.68, 1.13, z), graphite, M.Metal, "Ball")
		end
		rbeam(add, "GripPad", V(s * 0.31, 1.215, -1.15), V(s * 0.31, 1.215, 1.55), 0.5, 0.04, 0x202228, M.Rubber)
		for i = 0, 10 do
			add("GripRib", V(0.42, 0.02, 0.05), C(s * 0.31, 1.24, -1.05 + i * 0.25), 0x33373e, M.Rubber)
		end
		tube(add, "SideLight", V(s * 0.6, 0.98, -1.05), V(s * 0.6, 0.98, 1.45), 0.04, ice, M.Neon)
		for i = 0, 3 do -- תומכים אלכסוניים בין המסגרת לסוללה
			local z = -0.95 + i * 0.68
			tube(add, "Brace", V(s * 0.66, 1.1, z), V(s * 0.57, 0.8, z + 0.3), 0.06, steel)
		end
		for i = 0, 4 do
			add("Bolt", V(0.03, 0.06, 0.06), C(s * 0.585, 0.86, -0.85 + i * 0.52), steel, M.Metal, "Cylinder")
		end
	end
	add("DeckLine", V(0.06, 0.02, 2.7), C(0, 1.22, 0.2), ice, M.SmoothPlastic)

	---- צוואר: שתי קורות מעוקלות ולוח מגן ביניהן
	for _, s in { -1, 1 } do
		local a0, a1, a2 = V(s * 0.52, 1.1, -1.2), V(s * 0.46, 1.16, -1.72), V(s * 0.17, 2.3, -2.0)
		for i = 0, 6 do
			tube(add, "NeckRail", curve(a0, a1, a2, i / 7), curve(a0, a1, a2, (i + 1.12) / 7), 0.17, graphite)
		end
	end
	local neck = body(add, "NeckPlate", { { V(0, 1.03, -1), 0.6, 0.16 }, { V(0, 1.08, -1.5), 0.5, 0.16 }, { V(0, 1.5, -1.88), 0.33, 0.18 }, { V(0, 2.2, -2.04), 0.22, 0.19 } }, 4, 6, night)
	for i = 0, 3 do -- פתחי אוורור
		skin(add, "Vent", neck, 1, 1, ice, { area = { 0.84, 1, 0.4 + i * 0.08, 0.425 + i * 0.08 }, lift = 0.02, out = V(0, 1, 1) })
	end
	tube(add, "HeadTube", V(0, 2.02, -2.12), V(0, 2.62, -2.01), 0.44, night)
	tube(add, "HeadRing", V(0, 2.6, -2.015), V(0, 2.67, -2.0), 0.49, steel)
	tube(add, "HeadRing", V(0, 1.98, -2.125), V(0, 2.05, -2.115), 0.49, steel)

	---- מזלג כפול עם קפיצים
	rbeam(add, "Steer_CrownLow", V(-0.5, 2.18, -2.28), V(0.5, 2.18, -2.28), 0.32, 0.12, graphite, M.Metal)
	rbeam(add, "Steer_CrownTop", V(-0.5, 2.72, -2.06), V(0.5, 2.72, -2.06), 0.34, 0.12, graphite, M.Metal)
	for _, s in { -1, 1 } do
		local x = s * 0.47
		local top, axle = V(x, 2.78, -2.0), V(x, 0.95, -2.85)
		tube(add, "Steer_ForkTop", top, top:Lerp(axle, 0.36), 0.2, 0x4a505a)
		coilShock(add, "Steer_", top:Lerp(axle, 0.36), top:Lerp(axle, 0.82), 0.3, 0x454a52)
		tube(add, "Steer_ForkLow", top:Lerp(axle, 0.78), axle, 0.22, graphite)
		tube(add, "Steer_ForkCap", top - (axle - top).Unit * 0.05, top, 0.23, ice, M.SmoothPlastic)
		tube(add, "Steer_Axle", V(x - 0.1, 0.95, -2.85), V(x + 0.1, 0.95, -2.85), 0.3, graphite)
		tube(add, "Steer_Nut", V(x + s * 0.1, 0.95, -2.85), V(x + s * 0.14, 0.95, -2.85), 0.15, steel)

		-- זרוע אחורית ובולם
		tube(add, "Pivot", V(x - 0.12, 0.95, 1.55), V(x + 0.1, 0.95, 1.55), 0.34, dark)
		tube(add, "PivotCap", V(x + s * 0.1, 0.95, 1.55), V(x + s * 0.13, 0.95, 1.55), 0.17, ice, M.SmoothPlastic)
		if s > 0 then
			body(add, "SwingArm", { { V(x, 0.95, 1.5), 0.08, 0.17 }, { V(x + 0.02, 1.07, 2.1), 0.07, 0.13 }, { V(x, 0.95, 2.9), 0.075, 0.16 } }, 6, 4, night, { full = true, caps = true })
		end
		tube(add, "Axle", V(x - 0.09, 0.95, 2.85), V(x + 0.09, 0.95, 2.85), 0.32, graphite)
		tube(add, "Nut", V(x + s * 0.09, 0.95, 2.85), V(x + s * 0.13, 0.95, 2.85), 0.15, steel)
		tube(add, "Hoop", V(x, 1.15, 1.7), V(x, 1.84, 2), 0.14, graphite)
		add("HoopJoint", V(0.18, 0.18, 0.18), C(x, 1.84, 2), graphite, M.Metal, "Ball")
		coilShock(add, "Rear", V(x + s * 0.13, 1.8, 2), V(x + s * 0.13, 1.02, 2.55), 0.28, 0x454a52)
		tube(add, "ShockPin", V(x, 1.8, 2), V(x + s * 0.2, 1.8, 2), 0.1, steel)
		tube(add, "ShockPin", V(x, 1.02, 2.55), V(x + s * 0.2, 1.02, 2.55), 0.1, steel)
	end
	tube(add, "HoopTop", V(-0.47, 1.84, 2), V(0.47, 1.84, 2), 0.14, graphite)
	local kick = surface({
		{ V(0, 1.18, 1.62), V(0, 1.42, 1.86), V(0, 1.96, 2.06) },
		{ V(0.46, 1.18, 1.62), V(0.44, 1.44, 1.84), V(0.4, 1.99, 2.05) },
		{ V(0.62, 1.16, 1.66), V(0.6, 1.46, 1.84), V(0.54, 2.07, 2.08) },
	})
	skin(add, "FootRest", kick, 2, 3, dark, { material = M.Metal, thick = 0.05 })
	for i = 1, 4 do
		local p = kick(0, i / 5) + V(0, 0.03, -0.04)
		tube(add, "FootRib", p - V(0.3, 0, 0), p + V(0.3, 0, 0), 0.035, 0x33373e, M.Rubber)
	end
	rbeam(add, "Steer_Caliper", V(-0.33, 1.3, -2.66), V(-0.33, 1.12, -2.55), 0.13, 0.19, ice, M.SmoothPlastic)
	rbeam(add, "Caliper", V(-0.33, 1.24, 2.62), V(-0.33, 1.1, 2.5), 0.13, 0.19, ice, M.SmoothPlastic)

	---- כנפיים
	mudguard(add, "Steer_Guard", -2.85, 0.95, 1.05, 0.29, -40, 14, night)
	mudguard(add, "Guard", 2.85, 0.95, 1.05, 0.3, -22, 19, night)
	for _, s in { -1, 1 } do -- מוטות שמחזיקים את הכנפיים
		tube(add, "Steer_Stay", V(s * 0.47, 1.05, -2.8), V(s * 0.28, 1.78, -3.3), 0.05, steel)
		tube(add, "Stay", V(s * 0.47, 1.05, 2.85), V(s * 0.29, 1.58, 3.64), 0.05, steel)
	end
	rbeam(add, "TailLamp", V(-0.2, 1.42, 3.8), V(0.2, 1.42, 3.8), 0.1, 0.09, 0xff2b2b, M.Neon)

	---- פנס גדול גבוה מתחת לכידון, ושתי נורות ערפל על המזלג
	local front = V(0, -0.06, -1).Unit
	local p = V(0, 4.3, -2.05)
	tube(add, "Steer_LampBody", p - front * 0.2, p + front * 0.1, 0.42, dark)
	tube(add, "Steer_LampRing", p + front * 0.1, p + front * 0.14, 0.45, steel)
	tube(add, "Steer_LampGlass", p + front * 0.12, p + front * 0.155, 0.35, 0xf3f8ff, M.Neon)
	rbeam(add, "Steer_LampArm", V(0, 4.3, -1.95), V(0, 4.38, -1.68), 0.16, 0.12, graphite, M.Metal)
	for i = 0, 3 do
		tube(add, "Steer_LampFin", p - front * (0.18 - i * 0.05), p - front * (0.16 - i * 0.05), 0.46, graphite)
	end
	for _, s in { -1, 1 } do
		local q = V(s * 0.24, 2.45, -2.42)
		tube(add, "Steer_LampBody", q - front * 0.12, q + front * 0.06, 0.2, dark)
		tube(add, "Steer_LampGlass", q + front * 0.06, q + front * 0.085, 0.15, 0xf3f8ff, M.Neon)
	end

	---- מוט עגול עם מנגנון קיפול
	local foot, head = V(0, 2.66, -2.0), V(0, 4.62, -1.65)
	tube(add, "Steer_Stem", foot, head, 0.25, dark)
	tube(add, "Steer_Fold", foot:Lerp(head, 0.1), foot:Lerp(head, 0.26), 0.46, graphite)
	for _, t in { 0.1, 0.26, 0.5 } do
		tube(add, "Steer_FoldRing", foot:Lerp(head, t - 0.01), foot:Lerp(head, t + 0.01), t == 0.5 and 0.29 or 0.49, ice, M.SmoothPlastic)
	end
	rbeam(add, "Steer_FoldLever", foot:Lerp(head, 0.12) + V(0.25, 0, 0), foot:Lerp(head, 0.32) + V(0.27, 0, 0.05), 0.06, 0.13, steel, M.Metal)
	cockpit(add, { accent = ice, screen = 0xa8e2ff, wide = 0.14 })
	cable(add, "Steer_Cable", V(0.12, 3.75, -2.02), V(0.45, 3.2, -2.5), V(0.4, 2.3, -2.4), 0.04)
	cable(add, "Steer_Cable", V(-0.12, 3.75, -2.02), V(-0.6, 3.1, -2.45), V(-0.42, 1.35, -2.62), 0.035)

	---- רגלית צד
	tube(add, "StandMount", V(-0.6, 0.72, 0.5), V(-0.35, 0.72, 0.5), 0.17, graphite)
	tube(add, "Stand", V(-0.52, 0.72, 0.5), V(-0.98, 0.1, 0.72), 0.09, steel)
	tube(add, "StandFoot", V(-1.06, 0.06, 0.69), V(-0.9, 0.06, 0.77), 0.11, dark, M.Rubber)
	for _, s in { -1, 1 } do
		rbeam(add, "NamePlate", V(s * 0.71, 0.9, -0.36), V(s * 0.71, 0.9, 0.86), 0.05, 0.26, night)
		word(add, outward(s * 0.745, 0.9, 0.25, s), 0.2, 1, "REEF", 0xf1f3f6)
	end
	local function steer(name, ...)
		add("Steer_" .. name, ...)
	end
	badge(steer, C(foot:Lerp(head, 0.6)) * R(0, 90) * C(0.14, 0, 0), 0.26, "reef", night, ice)
end

-- גלגל שטח: צמיג עם קוביות, חישורי תיל וגלגל שיניים
local function dirtWheel(add, z, w, o)
	local r = 1.25
	local c = C(0, r, z)
	add("Tire", V(0.5, 0.26, 0.26), c, 0x2f333b, M.Metal, "Cylinder")
	ring(add, "Wheel_Tire", c, r - 0.06 - w / 2, 36, 0, w, 0x15161a, M.Rubber, true)
	for i = 0, 25 do -- קוביות קטנות וצפופות: שתיים באמצע, ואחת בכל צד
		for _, s in { -1, 1 } do
			add("Wheel_Knob", V(w * 0.3, 0.1, 0.13), c * R((i + s * 0.12) * 360 / 26) * C(s * w * 0.18, r - 0.065, 0), 0x1d1e23, M.Rubber)
			add("Wheel_Knob", V(0.1, 0.11, 0.12), c * R((i + 0.5) * 360 / 26) * C(s * w * 0.42, r - 0.13, 0) * R(0, 0, s * -32), 0x1d1e23, M.Rubber)
		end
	end
	local rim = r - w - 0.02
	ring(add, "Wheel_Rim", c, rim, 32, w * 0.7, 0.08, o.rim, M.Metal)
	for i = 0, 27 do -- חישורים מוצלבים
		local s = i % 2 == 0 and 1 or -1
		local lead = (i % 4 < 2 and 1 or -1) * 22
		local a = c * R(i * 360 / 28 + lead) * V(s * 0.17, 0.16, 0)
		local b = c * R(i * 360 / 28) * V(s * 0.03, rim, 0)
		tube(add, "Wheel_Spoke", a, b, 0.024, 0xd5d9de)
	end
	for _, s in { -1, 1 } do
		tube(add, "Wheel_Flange", c * V(s * 0.15, 0, 0), c * V(s * 0.19, 0, 0), 0.4, 0x2f333b)
	end
	ring(add, "Wheel_Disc", c * C(-0.235, 0, 0), 0.47, 20, 0.022, 0.13, 0xd5d9de, M.Metal)
	for i = 0, 4 do
		add("Wheel_DiscArm", V(0.02, 0.3, 0.05), c * C(-0.235, 0, 0) * R(i * 72) * C(0, 0.27, 0) * R(28), 0x8b9096, M.Metal)
	end
	if o.sprocket then
		ring(add, "Wheel_Sprocket", c * C(0.3, 0, 0), 0.4, 18, 0.03, 0.08, 0xb7bcc4, M.Metal)
		for i = 0, 5 do
			add("Wheel_SprocketArm", V(0.03, 0.3, 0.06), c * C(0.3, 0, 0) * R(i * 60) * C(0, 0.24, 0), 0xb7bcc4, M.Metal)
		end
	end
end

local function soron(add)
	local rust, sand, graphite, steel, dark, gold = 0x2c2f35, 0x1b1c20, 0x33373e, 0xb7bcc4, 0x101114, 0x3a3e45
	local orange, brass = 0xf0702a, 0xc9a24a
	dirtWheel(add, -2.85, 0.27, { rim = dark })
	dirtWheel(add, 2.75, 0.31, { rim = dark, sprocket = true })

	-- שרשרת קורות מעוגלות לאורך עקומה, עם רוחב שמשתנה
	local function sweep(name, p0, p1, p2, n, w0, w1, h0, h1, color, material)
		n = seg(math.ceil(n * 1.4))
		for i = 0, n - 1 do
			local t = i / n
			rbeam(add, name, curve(p0, p1, p2, t), curve(p0, p1, p2, (i + 1.12) / n), w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material)
			smooth(add, name, curve(p0, p1, p2, t), i, w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material, p0, p2)
		end
	end

	---- שלדה: שתי קורות עליונות מעוקלות ועריסה תחתונה
	tube(add, "HeadTube", V(0, 2.9, -1.93), V(0, 3.62, -1.6), 0.36, rust)
	body(add, "Spar", { { V(0.2, 3.32, -1.74), 0.1, 0.32 }, { V(0.42, 3.2, -1.05), 0.1, 0.3 }, { V(0.54, 2.72, -0.3), 0.1, 0.25 }, { V(0.5, 2.05, 0.28), 0.09, 0.24 }, { V(0.42, 1.4, 0.72), 0.1, 0.3 } },
		6, 5, rust, { full = true })
	body(add, "SwingArm", { { V(0.46, 1.45, 0.6), 0.08, 0.2 }, { V(0.5, 1.6, 1.4), 0.07, 0.17 }, { V(0.46, 1.42, 2.2), 0.065, 0.11 }, { V(0.42, 1.25, 2.88), 0.07, 0.14 } },
		6, 4, graphite, { full = true, caps = true })
	for _, s in { -1, 1 } do
		sweep("DownTube", V(s * 0.14, 2.98, -1.82), V(s * 0.46, 2, -1.45), V(s * 0.36, 0.98, -0.45), 7, 0.13, 0.13, 0.24, 0.17, rust, M.Metal)
		tube(add, "Cradle", V(s * 0.36, 0.98, -0.5), V(s * 0.36, 0.98, 0.45), 0.17, graphite)
		tube(add, "CradleUp", V(s * 0.36, 0.98, 0.42), V(s * 0.42, 1.45, 0.72), 0.17, graphite)
		tube(add, "SubFrame", V(s * 0.36, 2.55, 0.15), V(s * 0.2, 3.12, 2.35), 0.11, graphite)
		tube(add, "Strut", V(s * 0.42, 1.75, 0.6), V(s * 0.23, 2.98, 1.75), 0.1, graphite)
		-- זרוע אחורית
		tube(add, "Pivot", V(s * 0.36, 1.45, 0.7), V(s * 0.56, 1.45, 0.7), 0.36, dark)
		tube(add, "PivotCap", V(s * 0.56, 1.45, 0.7), V(s * 0.59, 1.45, 0.7), 0.2, gold)
		tube(add, "Axle", V(s * 0.32, 1.25, 2.75), V(s * 0.52, 1.25, 2.75), 0.28, steel)
		tube(add, "Nut", V(s * 0.52, 1.25, 2.75), V(s * 0.56, 1.25, 2.75), 0.14, gold)
		-- רגליות
		tube(add, "PegMount", V(s * 0.36, 1.02, 0.5), V(s * 0.56, 1.02, 0.5), 0.14, dark)
		rbeam(add, "Peg", V(s * 0.56, 1.02, 0.5), V(s * 0.98, 1.05, 0.5), 0.24, 0.07, steel, M.Metal)
		for i = 0, 3 do
			add("PegTooth", V(0.05, 0.05, 0.2), C(s * (0.62 + i * 0.1), 1.08, 0.5), steel, M.Metal)
		end
	end
	tube(add, "SwingBrace", V(-0.46, 1.47, 1.18), V(0.46, 1.47, 1.18), 0.2, graphite)
	tube(add, "CradleBar", V(-0.36, 0.98, -0.45), V(0.36, 0.98, -0.45), 0.15, graphite)
	rbeam(add, "SkidPlate", V(0, 0.92, -0.75), V(0, 0.85, 0.45), 0.66, 0.06, steel, M.Metal)

	---- סוללה ומנוע
	body(add, "Battery", { { V(0, 1.58, -0.5), 0.24, 0.38 }, { V(0, 2.05, -0.64), 0.32, 0.52 }, { V(0, 2.6, -0.74), 0.32, 0.52 }, { V(0, 3.1, -0.74), 0.26, 0.4 } }, 4, 4, 0x30333a, { caps = true })
	for _, s in { -1, 1 } do -- צלעות לאורך הסוללה
		for i = 0, 4 do
			local z = -0.98 + i * 0.16
			rbeam(add, "BatteryFin", V(s * 0.325, 2, z + 0.06), V(s * 0.325, 2.68, z - 0.04), 0.05, 0.05, graphite, M.Metal)
		end
	end
	tube(add, "Motor", V(-0.33, 1.38, 0.05), V(0.33, 1.38, 0.05), 0.86, graphite)
	for _, x in { -0.24, -0.12, 0, 0.12, 0.24 } do
		tube(add, "MotorFin", V(x - 0.02, 1.38, 0.05), V(x + 0.02, 1.38, 0.05), 0.95, 0x4a505a)
	end
	for _, s in { -1, 1 } do
		tube(add, "MotorCap", V(s * 0.33, 1.38, 0.05), V(s * 0.4, 1.38, 0.05), 0.62, s < 0 and rust or steel)
		tube(add, "MotorHub", V(s * 0.4, 1.38, 0.05), V(s * 0.43, 1.38, 0.05), 0.24, dark)
		for i = 0, 5 do
			local p = C(s * 0.41, 1.38, 0.05) * R(i * 60) * V(0, 0.23, 0)
			add("Bolt", V(0.03, 0.055, 0.055), C(p), gold, M.Metal, "Cylinder")
		end
	end
	-- שרשרת
	for _, y in { { 1.53, 1.64 }, { 1.23, 0.86 } } do
		local a, b = V(0.3, y[1], 0.1), V(0.3, y[2], 2.75)
		rbeam(add, "Chain", a, b, 0.03, 0.05, 0x6b5a2c, M.Metal)
		for i = 0, 21 do
			tube(add, "ChainPin", a:Lerp(b, i / 22), a:Lerp(b, (i + 0.55) / 22), 0.075, i % 2 == 0 and brass or 0x8b7434, M.Metal)
		end
	end
	coilShock(add, "Rear", V(0, 2.7, 0.3), V(0, 1.55, 1.12), 0.38, rust)

	---- מושב, כיסוי עליון ופלסטיקה
	body(add, "Saddle", { { V(0, 3.44, -0.55), 0.13, 0.07 }, { V(0, 3.27, 0.05), 0.2, 0.12 }, { V(0, 3.1, 0.75), 0.24, 0.13 }, { V(0, 3.17, 1.5), 0.23, 0.12 }, { V(0, 3.36, 2.4), 0.15, 0.06 } },
		6, 10, dark, { material = M.Fabric, caps = true })
	body(add, "Tank", { { V(0, 3.52, -1.45), 0.18, 0.1 }, { V(0, 3.56, -1), 0.25, 0.17 }, { V(0, 3.44, -0.4), 0.18, 0.1 } }, 4, 3, sand)
	for _, s in { -1, 1 } do -- תפר על המושב, ברגים על השלדה ומפתח כתום
		for i = 0, 11 do
			local z = -0.2 + i * 0.2
			local y = 3.19 + (z - 0.85) ^ 2 * 0.085 + z * 0.02
			add("SeatStitch", V(0.015, 0.015, 0.12), C(s * 0.15, y + 0.02, z), 0x4a505a)
		end
		for _, b in { V(0.62, 2.72, -0.3), V(0.58, 2.05, 0.28), V(0.53, 3.2, -1.05) } do
			add("Bolt", V(0.04, 0.09, 0.09), C(b.X * s, b.Y, b.Z), steel, M.Metal, "Cylinder")
		end
	end
	tube(add, "KeyRing", V(0.12, 3.68, -0.72), V(0.12, 3.76, -0.7), 0.12, orange, M.SmoothPlastic)
	tube(add, "TankCap", V(0, 3.68, -1.02), V(0, 3.78, -1.0), 0.2, dark)
	local shroud = surface({
		{ V(0.24, 3.66, -1.55), V(0.36, 3.69, -1.0), V(0.24, 3.5, -0.3) },
		{ V(0.44, 3.45, -1.6), V(0.59, 3.45, -1), V(0.44, 3.36, -0.2) },
		{ V(0.4, 3.12, -1.42), V(0.55, 3.08, -1), V(0.48, 3.18, -0.4) },
	})
	skin(add, "Shroud", shroud, 3, 4, sand)
	skin(add, "SideStripe", shroud, 1, 4, orange, { area = { 0.86, 0.93, 0.06, 0.94 }, lift = 0.02 })
	local side = surface({
		{ V(0.27, 2.98, 0.55), V(0.27, 3.04, 1.3), V(0.17, 3.28, 2.3) },
		{ V(0.33, 2.8, 0.62), V(0.31, 2.9, 1.35), V(0.2, 3.2, 2.25) },
		{ V(0.28, 2.6, 0.75), V(0.27, 2.76, 1.4), V(0.17, 3.12, 2.15) },
	})
	skin(add, "SidePanel", side, 2, 3, sand)
	skin(add, "SideStripe", side, 1, 3, orange, { area = { 0.48, 0.6, 0.12, 0.8 }, lift = 0.02 })
	skin(add, "TailFender", surface({
		{ V(0, 3.34, 2.1), V(0, 3.42, 3), V(0, 3.54, 3.95) },
		{ V(0.22, 3.29, 2.1), V(0.18, 3.38, 3), V(0.09, 3.52, 3.9) },
	}), 1, 4, sand, { thick = 0.04 })
	tube(add, "LampStalk", V(0, 3.4, 3.35), V(0, 3.3, 3.5), 0.12, dark)
	rbeam(add, "TailLamp", V(-0.1, 3.3, 3.54), V(0.1, 3.3, 3.54), 0.09, 0.09, 0xff2b2b, M.Neon)
	for i = 0, 4 do -- מגן בוץ מאחורי הבולם
		local a = math.rad(-72 + i * 13)
		add("MudGuard", V(0.42, 0.05, 0.34), C(0, 1.25 + math.cos(a) * 1.36, 2.75 + math.sin(a) * 1.36) * CFrame.Angles(a, 0, 0), dark)
	end

	---- מזלג קדמי הפוך
	local top, axle = 3.78, 1.25
	local function onFork(x, y)
		return V(x, y, -2.85 + (y - 1.25) * 0.476)
	end
	for _, y in { 2.98, 3.62 } do
		local p = onFork(0, y)
		rbeam(add, "Steer_Crown", p - V(0.4, 0, 0), p + V(0.4, 0, 0), 0.32, 0.13, graphite, M.Metal)
	end
	for _, s in { -1, 1 } do
		local x = s * 0.38
		tube(add, "Steer_ForkTop", onFork(x, top), onFork(x, 2.35), 0.23, gold)
		tube(add, "Steer_ForkCap", onFork(x, top), onFork(x, top + 0.04), 0.19, orange)
		tube(add, "Steer_ForkRod", onFork(x, 2.95), onFork(x, axle), 0.15, 0x9aa1aa)
		tube(add, "Steer_ForkSeal", onFork(x, 2.38), onFork(x, 2.3), 0.26, dark)
		rbeam(add, "Steer_ForkGuard", onFork(x, 2.2) + V(s * 0.02, -0.04, -0.13), onFork(x, 1.35) + V(s * 0.02, -0.04, -0.13), 0.24, 0.05, sand)
		tube(add, "Steer_Axle", V(s * 0.27, axle, -2.85), V(s * 0.48, axle, -2.85), 0.27, graphite)
		tube(add, "Steer_Nut", V(s * 0.48, axle, -2.85), V(s * 0.52, axle, -2.85), 0.14, gold)
		tube(add, "Steer_Riser", V(s * 0.13, 3.64, -1.7), V(s * 0.13, 4.18, -1.5), 0.14, graphite)
	end
	rbeam(add, "Steer_Caliper", V(-0.27, 1.55, -2.58), V(-0.27, 1.35, -2.42), 0.13, 0.2, dark, M.Metal)
	rbeam(add, "Caliper", V(-0.27, 1.6, 2.5), V(-0.27, 1.4, 2.35), 0.13, 0.2, dark, M.Metal)

	-- כנף קדמית גבוהה
	local fender = surface({
		{ V(0, 2.84, -1.98), V(0, 2.99, -2.7), V(0, 2.95, -3.25), V(0, 2.8, -3.75) },
		{ V(0.22, 2.8, -1.98), V(0.22, 2.96, -2.7), V(0.18, 2.92, -3.25), V(0.08, 2.79, -3.72) },
		{ V(0.29, 2.7, -2), V(0.28, 2.85, -2.7), V(0.22, 2.83, -3.25), V(0.1, 2.75, -3.68) },
	})
	skin(add, "Steer_Fender", fender, 2, 5, sand)
	skin(add, "Steer_FenderLine", fender, 1, 5, orange, { area = { 0, 0.1, 0.1, 0.9 }, lift = 0.02, out = V(0, 1, 0) })
	-- לוחית קדמית ופנס
	skin(add, "Steer_Plate", surface({
		{ V(0, 3.02, -2.42), V(0, 3.5, -2.22), V(0, 4.02, -1.96) },
		{ V(0.22, 3.04, -2.38), V(0.27, 3.5, -2.16), V(0.22, 4, -1.92) },
		{ V(0.3, 3.1, -2.26), V(0.36, 3.5, -2.04), V(0.28, 3.94, -1.84) },
	}), 2, 3, sand)
	local lamp, front = V(0, 3.52, -2.14), V(0, 0.1, -1).Unit
	tube(add, "Steer_LampBody", lamp - front * 0.06, lamp + front * 0.09, 0.42, dark)
	tube(add, "Steer_LampRing", lamp + front * 0.09, lamp + front * 0.12, 0.42, rust, M.SmoothPlastic)
	tube(add, "Steer_LampGlass", lamp + front * 0.1, lamp + front * 0.14, 0.31, 0xfff6d6, M.Neon)

	-- כידון (אותו כידון מפורט, נמוך יותר)
	cockpit(function(name, size, cf, ...)
		add(name, size, C(0, -0.46, 0.14) * cf, ...)
	end, { accent = rust, screen = 0xffd9a8 })
	cable(add, "Cable", V(0.2, 3.1, -1.6), V(0.62, 2.6, -1.3), V(0.36, 1.7, -0.3), 0.045)
	cable(add, "Cable", V(-0.35, 1.6, 0.4), V(-0.55, 1.95, 1.5), V(-0.3, 1.6, 2.42), 0.035)

	tube(add, "Stand", V(-0.42, 1, 0.4), V(-0.92, 0.08, 0.72), 0.09, steel)
	tube(add, "StandFoot", V(-1.02, 0.06, 0.68), V(-0.82, 0.06, 0.78), 0.12, dark, M.Rubber)
	for _, s in { -1, 1 } do
		word(add, along(V(s * 0.585, 3.36, -1.36), V(s * 0.585, 3.32, -0.66), s, 0.02), 0.17, 0.7, "NEGEV", 0xd5d9de)
		badge(add, outward(s * 0.45, 1.38, 0.05, s), 0.42, "negev", dark, orange)
	end
end

local function tmaxa(add)
	local silver, trim, graphite, steel, dark = 0x98a1a7, 0x3a3f47, 0x2b2e34, 0xb7bcc4, 0x131417
	local gold, light = 0xc9953c, 0xe4e9ed
	roadWheel(add, -3.05, { d = 2.1, w = 0.44, hubWidth = 0.7, road = true, accent = trim })
	roadWheel(add, 2.75, { d = 2.1, w = 0.52, hubWidth = 0.84, road = true, accent = trim })

	local function sweep(name, p0, p1, p2, n, w0, w1, h0, h1, color, material, side)
		n = seg(math.ceil(n * 1.4))
		for i = 0, n - 1 do
			local t = i / n
			rbeam(add, name, curve(p0, p1, p2, t), curve(p0, p1, p2, (i + 1.06) / n), w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material, side)
			smooth(add, name, curve(p0, p1, p2, t), i, w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material, p0, p2)
		end
	end
	local function line(name, p0, p1, p2, n, d, color, material)
		n = seg(n)
		for i = 0, n - 1 do
			tube(add, name, curve(p0, p1, p2, i / n), curve(p0, p1, p2, (i + 1.1) / n), d, color, material)
		end
	end

	---- לוחות הגוף. כל שורה היא קו לאורך הרכב, מהמרכז החוצה או מלמעלה למטה
	local cowl = surface({
		{ V(0, 2.74, -3.62), V(0, 3.08, -3.22), V(0, 3.4, -2.75), V(0, 3.6, -2.2) },
		{ V(0.36, 2.74, -3.48), V(0.44, 3.08, -3.08), V(0.5, 3.4, -2.6), V(0.5, 3.6, -2.08) },
		{ V(0.64, 2.84, -3.1), V(0.8, 3.06, -2.72), V(0.86, 3.3, -2.25), V(0.76, 3.52, -1.72) },
	})
	local wing = surface({
		{ V(0.64, 2.84, -3.1), V(0.8, 3.06, -2.72), V(0.86, 3.3, -2.25), V(0.76, 3.52, -1.72) },
		{ V(0.74, 2.52, -2.86), V(0.94, 2.66, -2.42), V(1.02, 2.86, -1.92), V(0.9, 3.16, -1.4) },
		{ V(0.76, 2.26, -2.6), V(0.92, 2.34, -2.24), V(0.99, 2.55, -1.76), V(0.9, 2.94, -1.29) },
		{ V(0.74, 1.98, -2.44), V(0.83, 2.04, -2.2), V(0.92, 2.3, -1.75), V(0.88, 2.74, -1.27) },
	})
	local leg = surface({
		{ V(0.74, 1.98, -2.44), V(0.83, 2.04, -2.2), V(0.92, 2.3, -1.75), V(0.88, 2.74, -1.27) },
		{ V(0.7, 1.45, -2.08), V(0.84, 1.36, -1.86), V(0.93, 1.4, -1.5), V(0.92, 1.62, -1.08) },
		{ V(0.58, 0.88, -1.86), V(0.78, 0.8, -1.6), V(0.92, 0.82, -1.15), V(0.95, 1.02, -0.6) },
	})
	local chin = surface({
		{ V(0, 2.74, -3.62), V(0.36, 2.74, -3.48), V(0.64, 2.84, -3.1) },
		{ V(0, 2.4, -3.3), V(0.38, 2.42, -3.18), V(0.74, 2.52, -2.84) },
	})
	local belly = surface({
		{ V(0, 2.4, -1.75), V(0, 2.36, -1.1), V(0, 2.62, -0.5), V(0, 2.76, 0), V(0, 2.6, 0.8) },
		{ V(0.36, 2.26, -1.75), V(0.38, 2.22, -1.1), V(0.42, 2.46, -0.5), V(0.46, 2.6, 0), V(0.52, 2.55, 0.8) },
		{ V(0.46, 1.75, -1.75), V(0.48, 1.7, -1.1), V(0.52, 1.8, -0.5), V(0.62, 1.98, 0.1), V(0.66, 2.1, 0.9) },
		{ V(0.44, 1.02, -1.75), V(0.46, 1.02, -1.1), V(0.5, 1.02, -0.4), V(0.6, 1.2, 0.3), V(0.62, 1.72, 1.15) },
	})
	local sill = surface({
		{ V(0.9, 1.06, -1.3), V(0.95, 1.05, -0.4), V(0.92, 1.12, 0.4), V(0.74, 1.3, 1.1) },
		{ V(0.94, 0.8, -1.3), V(0.98, 0.72, -0.4), V(0.92, 0.82, 0.4), V(0.7, 1.12, 1.15) },
		{ V(0.6, 0.6, -1.3), V(0.62, 0.52, -0.4), V(0.58, 0.62, 0.4), V(0.5, 1, 1.1) },
	})
	local tail = surface({
		{ V(0.5, 2.62, 0.55), V(0.6, 2.72, 1.3), V(0.56, 2.98, 2.3), V(0.42, 3.24, 3.15), V(0.2, 3.5, 3.95) },
		{ V(0.64, 2.44, 0.7), V(0.72, 2.46, 1.4), V(0.64, 2.74, 2.35), V(0.46, 3.06, 3.2), V(0.22, 3.36, 3.95) },
		{ V(0.6, 2.22, 0.95), V(0.6, 2.18, 1.6), V(0.5, 2.5, 2.45), V(0.38, 2.86, 3.2), V(0.18, 3.18, 3.85) },
	})
	local under = surface({
		{ V(0.6, 2.22, 0.95), V(0.6, 2.18, 1.6), V(0.5, 2.5, 2.45), V(0.38, 2.86, 3.2), V(0.18, 3.18, 3.85) },
		{ V(0, 2.1, 0.95), V(0, 2.12, 1.6), V(0, 2.42, 2.45), V(0, 2.78, 3.2), V(0, 3.12, 3.8) },
	})
	local seatTop = surface({
		{ V(0, 2.62, -0.12), V(0, 2.84, -0.02), V(0, 2.82, 0.65), V(0, 2.94, 1.15), V(0, 3.26, 1.45), V(0, 3.26, 2.2), V(0, 3.38, 3.05) },
		{ V(0.3, 2.56, -0.06), V(0.34, 2.8, 0.02), V(0.44, 2.8, 0.65), V(0.46, 2.92, 1.15), V(0.42, 3.22, 1.48), V(0.38, 3.24, 2.2), V(0.24, 3.36, 3.05) },
		{ V(0.4, 2.48, 0.02), V(0.44, 2.6, 0.1), V(0.58, 2.62, 0.65), V(0.62, 2.7, 1.2), V(0.6, 2.86, 1.6), V(0.54, 3, 2.25), V(0.34, 3.26, 3.05) },
	})
	local screen = surface({
		{ V(0, 3.58, -2.42), V(0, 4.25, -2.16), V(0, 4.95, -1.74) },
		{ V(0.36, 3.58, -2.26), V(0.36, 4.2, -2.04), V(0.3, 4.86, -1.68) },
		{ V(0.64, 3.54, -1.9), V(0.58, 4.02, -1.76), V(0.44, 4.55, -1.54) },
	})
	skin(add, "Cowl", cowl, 3, 4, silver)
	skin(add, "Wing", wing, 4, 4, silver)
	skin(add, "Leg", leg, 3, 3, dark, { far = 1 })
	skin(add, "Chin", chin, 1, 3, dark, { far = 1 })
	skin(add, "Belly", belly, 3, 6, dark)
	skin(add, "Sill", sill, 2, 4, graphite)
	skin(add, "SillBlade", sill, 1, 4, silver, { area = { 0.12, 0.42, 0.3, 1 }, lift = 0.03 })
	skin(add, "Tail", tail, 2, 7, silver, { far = 1 })
	skin(add, "UnderTail", under, 1, 4, dark)
	add("TailEnd", V(0.42, 0.34, 0.05), C(0, 3.34, 3.93) * R(-12), 0x0b0c0f)
	tube(add, "TailLamp", V(-0.22, 3.42, 3.98), V(0.22, 3.42, 3.98), 0.08, 0xff2b2b, M.Neon)
	skin(add, "TailLamp", tail, 1, 1, 0xff2b2b, { area = { 0.22, 0.5, 0.88, 1 }, lift = 0.02, material = M.Neon })
	skin(add, "Saddle", seatTop, 2, 9, dark, { material = M.Fabric })
	skin(add, "Windshield", screen, 2, 3, 0xbfe3ea, { material = M.Glass, far = 1, wide = 1 }) -- שמשה אחת מעוקלת עם שפה
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local a, b = screen(1, i / 5), screen(1, (i + 1.05) / 5)
			tube(add, "ScreenEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.035, 0x30353c, M.SmoothPlastic)
			a, b = screen(i / 5, 1), screen((i + 1.05) / 5, 1)
			tube(add, "ScreenEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.035, 0x30353c, M.SmoothPlastic)
		end
	end
	skin(add, "ScreenBase", screen, 2, 1, dark, { area = { 0, 0.9, 0, 0.24 }, lift = 0.03, out = V(0, 0.3, -1) })
	-- פנסים אלכסוניים שקועים בחזית, עם קו אור
	skin(add, "HeadLamp", cowl, 2, 2, 0x0b0c0f, { far = 1, area = { 0.4, 0.97, 0.08, 0.42 }, lift = 0.03, out = V(0, 0.3, -1) })
	skin(add, "LightBar", cowl, 3, 1, 0xfff6e0, { far = 1, area = { 0.42, 0.95, 0.1, 0.145 }, lift = 0.05, out = V(0, 0.3, -1), material = M.Neon })
	for _, s in { -1, 1 } do
		for i = 0, lite and -1 or 1 do
			local p = cowl(0.56 + i * 0.22, 0.29)
			p = V(p.X * s, p.Y, p.Z)
			tube(add, "Lens", p, p + V(s * 0.02, 0.012, -0.05), 0.15, steel)
			tube(add, "LensGlass", p + V(s * 0.02, 0.012, -0.05), p + V(s * 0.025, 0.014, -0.065), 0.11, 0xfff6e0, M.Neon)
		end
		-- קו הפרדה בין הכסוף לשחור, ושפת מגן הרגליים
		for i = 0, 4 do
			local a, b = wing(1, i / 5), wing(1, (i + 1.05) / 5)
			tube(add, "WingEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.05, graphite)
			a, b = wing(i / 5, 1), wing((i + 1.05) / 5, 1)
			tube(add, "ShieldEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.09, dark, M.SmoothPlastic)
			a, b = leg(i / 5, 1), leg((i + 1.05) / 5, 1)
			tube(add, "ShieldEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.09, dark, M.SmoothPlastic)
			a, b = belly(0.52, 0.12 + i * 0.16), belly(0.52, 0.12 + (i + 1.05) * 0.16)
			tube(add, "BellyLine", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.045, trim)
		end
		line("GrabRail", V(s * 0.5, 3.04, 2.2), V(s * 0.56, 3.4, 3), V(s * 0.24, 3.56, 3.85), 6, 0.1, silver, M.SmoothPlastic)
	end
	---- מרכז: מנהרה, מדרסים וחצאיות
	for _, s in { -1, 1 } do
		rbeam(add, "Floor", V(s * 0.6, 0.98, -1.45), V(s * 0.6, 0.98, 0.7), 0.56, 0.14, graphite)
		rbeam(add, "FloorFront", V(s * 0.6, 0.98, -1.4), V(s * 0.54, 1.5, -1.85), 0.5, 0.12, graphite)
		add("Mat", V(0.4, 0.03, 1.9), C(s * 0.6, 1.06, -0.38), 0x1b1c20, M.Rubber)
		for i = 0, 5 do
			add("MatRib", V(0.36, 0.02, 0.07), C(s * 0.6, 1.085, -1.2 + i * 0.33), 0x3a3e46, M.Rubber)
		end
	end

	---- הצד הפנימי של מגן הרגליים
	sweep("Shield", V(0, 1.1, -1.62), V(0, 2.3, -1.5), V(0, 3.36, -1.82), 6, 1.66, 1.5, 0.12, 0.12, 0x1c1d21, nil, V(1, 0, 0))
	add("GloveBox", V(0.8, 0.42, 0.05), C(0, 2.85, -1.55) * R(12), graphite)
	tube(add, "GloveLock", V(0, 2.85, -1.54), V(0, 2.85, -1.5), 0.08, steel)

	---- שמשה קדמית משלושה לוחות, לוח שעונים ומראות
	for _, s in { -1, 1 } do
		tube(add, "MirrorArm", V(s * 0.72, 3.5, -1.95), V(s * 1.05, 4.05, -1.86), 0.07, dark)
		rbeam(add, "Mirror", V(s * 0.92, 4.14, -1.85), V(s * 1.42, 4.22, -1.78), 0.12, 0.27, dark)
		add("MirrorGlass", V(0.46, 0.2, 0.02), C(s * 1.15, 4.17, -1.745) * R(0, s * -9), 0xaec4d4, M.Metal)
	end
	rbeam(add, "Dash", V(-0.44, 3.46, -1.86), V(0.44, 3.46, -1.86), 0.4, 0.2, dark)
	for _, s in { -1, 1 } do
		local face = V(0, 0.75, 0.66).Unit
		local p = V(s * 0.27, 3.54, -1.78)
		tube(add, "Gauge", p, p + face * 0.07, 0.3, trim)
		tube(add, "GaugeFace", p + face * 0.05, p + face * 0.08, 0.25, 0x0c1420, M.SmoothPlastic)
		beam(add, "Needle", p + face * 0.09, p + face * 0.09 + V(s * 0.06, 0.05, -0.06), 0.015, 0.01, 0xff5a3c, M.Neon)
	end

	---- מזלג, כנף וכידון
	for _, s in { -1, 1 } do
		local x = s * 0.4
		tube(add, "Steer_ForkTop", V(x, 2.42, -2.45), V(x, 1.6, -2.81), 0.17, gold)
		tube(add, "Steer_ForkLow", V(x, 1.75, -2.74), V(x, 1.05, -3.05), 0.23, graphite)
		tube(add, "Steer_Axle", V(s * 0.33, 1.05, -3.05), V(s * 0.5, 1.05, -3.05), 0.27, graphite)
		tube(add, "Steer_Nut", V(s * 0.5, 1.05, -3.05), V(s * 0.54, 1.05, -3.05), 0.14, steel)
		-- בולמים אחוריים
		coilShock(add, "Rear", V(s * 0.56, 2.2, 1.7), V(s * 0.56, 1.15, 2.5), 0.27, trim)
	end
	tube(add, "Steer_Column", V(0, 2.4, -2.45), V(0, 3.72, -1.72), 0.2, graphite)
	rbeam(add, "Steer_Caliper", V(-0.32, 1.42, -2.8), V(-0.32, 1.22, -2.66), 0.13, 0.2, gold, M.Metal)
	local fender = {}
	for i, x in { 0, 0.24, 0.34 } do
		fender[i] = {}
		for k = 0, 5 do
			local a = math.rad(-54 + k * 19)
			local reach = i == 3 and 1.02 or i == 2 and 1.15 or 1.18
			fender[i][k + 1] = V(k == 0 and x * 0.55 or x, 1.05 + math.cos(a) * reach, -3.05 + math.sin(a) * reach)
		end
	end
	skin(add, "Steer_Fender", surface(fender), 2, 6, silver, { far = 3 })
	cockpit(function(name, size, cf, ...)
		if name ~= "Steer_Bell" and name ~= "Steer_Button" then
			add(name, size, C(0, -0.96, 0.22) * cf, ...)
		end
	end, { accent = trim, screen = 0xffe2b0, wide = 0.05 })

	---- מנוע, תיבת הילוכים ואגזוז
	rbeam(add, "Engine", V(0, 1.45, 0.2), V(0, 1.4, 1.35), 0.84, 0.76, graphite, M.Metal)
	for i = 0, 5 do
		add("EngineFin", V(0.92, 0.6, 0.04), C(0, 1.42, 0.4 + i * 0.13), 0x4a505a, M.Metal)
	end
	rbeam(add, "Gearbox", V(-0.58, 1.3, 0.95), V(-0.56, 1.08, 2.75), 0.24, 0.46, graphite, M.Metal)
	for _, g in { { 1.32, 0.95, 0.66 }, { 1.05, 2.75, 0.5 } } do
		tube(add, "GearCover", V(-0.72, g[1], g[2]), V(-0.66, g[1], g[2]), g[3], steel)
		tube(add, "GearCap", V(-0.75, g[1], g[2]), V(-0.7, g[1], g[2]), g[3] * 0.4, trim)
		for i = 0, 5 do
			local p = C(-0.725, g[1], g[2]) * R(i * 60) * V(0, g[3] * 0.38, 0)
			add("Bolt", V(0.03, 0.05, 0.05), C(p), dark, M.Metal, "Cylinder")
		end
	end
	rbeam(add, "SwingRight", V(0.54, 1.3, 1.1), V(0.5, 1.05, 2.75), 0.14, 0.24, graphite, M.Metal)
	tube(add, "Axle", V(0.42, 1.05, 2.75), V(0.62, 1.05, 2.75), 0.2, steel)
	line("Pipe", V(0.45, 0.85, 0.5), V(0.66, 0.68, 1.2), V(0.76, 0.98, 1.85), 6, 0.17, steel)
	tube(add, "Muffler", V(0.76, 0.95, 1.75), V(0.8, 1.42, 3.3), 0.42, graphite)
	tube(add, "MufflerRing", V(0.761, 0.965, 1.8), V(0.763, 0.99, 1.88), 0.45, trim)
	tube(add, "MufflerEnd", V(0.8, 1.41, 3.27), V(0.803, 1.45, 3.4), 0.36, steel)
	tube(add, "MufflerHole", V(0.803, 1.45, 3.38), V(0.804, 1.455, 3.415), 0.22, 0x050506)
	rbeam(add, "HeatShield", V(0.96, 1.1, 2), V(0.99, 1.36, 2.9), 0.05, 0.24, steel, M.Metal)

	---- מגן בוץ אחורי, מחזיק לוחית ורגלית
	for i = 0, 5 do
		local a = math.rad(-34 + i * 13)
		add("Hugger", V(0.76, 0.05, 0.28), C(0, 1.05 + math.cos(a) * 1.13, 2.75 + math.sin(a) * 1.13) * CFrame.Angles(a, 0, 0), dark)
	end
	rbeam(add, "PlateArm", V(0, 3.05, 3.7), V(0, 2.15, 4.2), 0.3, 0.07, dark)
	add("Plate", V(0.62, 0.36, 0.03), C(0, 2.3, 4.2) * R(-28), 0xf2c230)
	tube(add, "Stand", V(-0.5, 0.88, 0.5), V(-1, 0.08, 0.78), 0.1, steel)
	tube(add, "StandFoot", V(-1.1, 0.06, 0.74), V(-0.9, 0.06, 0.84), 0.13, dark, M.Rubber)
	local function tailMark(v, s)
		local p = tail(0.42, v + 0.06)
		return V(p.X * s, p.Y, p.Z)
	end
	for _, s in { -1, 1 } do
		word(add, along(tailMark(0.18, s), tailMark(0.4, s), s, 0.05), 0.17, 0.8, "LAGUNA", dark)
	end
	word(add, along(V(0.96, 1.1, 2), V(0.99, 1.36, 2.9), 1, 0.04), 0.18, 0.8, "LAGUNA", dark)
	badge(add, outward(-0.76, 1.32, 0.95, -1), 0.4, "laguna", dark, light)
	badge(add, C(cowl(0, 0.52)) * R(0, 90) * R(0, 0, 56) * C(0.03, 0, 0), 0.3, "laguna", dark, light)
end

-- קורות וצינורות לאורך עקומה
local function kit(add)
	local function sweep(name, p0, p1, p2, n, w0, w1, h0, h1, color, material, side)
		n = seg(math.ceil(n * 1.4))
		for i = 0, n - 1 do
			local t = i / n
			rbeam(add, name, curve(p0, p1, p2, t), curve(p0, p1, p2, (i + 1.06) / n), w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material, side)
			smooth(add, name, curve(p0, p1, p2, t), i, w0 + (w1 - w0) * t, h0 + (h1 - h0) * t, color, material, p0, p2)
		end
	end
	local function line(name, p0, p1, p2, n, d, color, material)
		n = seg(n)
		for i = 0, n - 1 do
			tube(add, name, curve(p0, p1, p2, i / n), curve(p0, p1, p2, (i + 1.1) / n), d, color, material)
		end
	end
	return sweep, line
end

local BLACK, WHITE, BLUE, GOLD = 0x111317, 0xf1f3f6, 0x2f7be0, 0xf2b632

-- סמל משטרת אילת (מומצא): שמש זהובה מעל גל. at: ציר X פונה החוצה
local function emblem(add, at, d)
	add("Emblem", V(0.03, d, d), at, BLACK, nil, "Cylinder")
	add("EmblemRing", V(0.02, d * 1.12, d * 1.12), at, GOLD, M.Metal, "Cylinder")
	add("EmblemSun", V(0.05, d * 0.36, d * 0.36), at * C(0, d * 0.08, 0), GOLD, nil, "Cylinder")
	for i = 0, 6 do
		add("EmblemRay", V(0.045, d * 0.1, d * 0.05), at * C(0, d * 0.08, 0) * R(-90 + i * 30) * C(0, d * 0.28, 0), GOLD)
	end
	for i = -1, 1 do
		add("EmblemWave", V(0.05, d * 0.07, d * 0.26), at * C(0, -d * 0.22, i * d * 0.22) * R(i % 2 == 0 and 14 or -14), BLUE)
	end
end

local function carWheel(add, x, z)
	local r, s = 1.25, x < 0 and -1 or 1
	local c = C(x, r, z)
	add("Tire", V(0.5, 0.4, 0.4), c, 0x2a2d33, M.Metal, "Cylinder")
	for _, o in { -0.2, 0.2 } do
		ring(add, "Wheel_Tire", c * C(o, 0, 0), r - 0.16, 24, 0, 0.32, 0x15161a, M.Rubber, true)
	end
	ring(add, "Wheel_Tread", c, r - 0.03, 24, 0.44, 0.06, 0x1b1c20, M.Rubber)
	ring(add, "Wheel_Rim", c, 0.93, 24, 0.56, 0.07, 0xc9ced5, M.Metal)
	local face = c * C(s * 0.27, 0, 0)
	for i = 0, 4 do -- חמישה חישורים כפולים
		for _, k in { -1, 1 } do
			rbeam(function(n, size, cf, ...) add(n, size, face * R(i * 72) * cf, ...) end, "Wheel_Spoke",
				V(0, 0.12, k * 0.1), V(-s * 0.03, 0.92, k * 0.2), 0.1, 0.13, 0xc9ced5, M.Metal, V(1, 0, 0))
		end
		add("Wheel_Bolt", V(0.05, 0.06, 0.06), face * R(i * 72 + 36) * C(s * 0.05, 0.16, 0), 0x33363c, M.Metal, "Cylinder")
	end
	add("Wheel_Disc", V(0.05, 1.3, 1.3), c * C(s * 0.08, 0, 0), 0x8b9096, M.Metal, "Cylinder")
	add("Wheel_Cap", V(0.12, 0.22, 0.22), face * C(s * 0.02, 0, 0), 0x33363c, nil, "Cylinder")
end

local function patrol(add)
	local sweep, line = kit(add)
	local graphite, steel, dark, glass = 0x2f333b, 0xb7bcc4, 0x121317, 0x6f97a8
	for _, x in { -2.48, 2.48 } do
		carWheel(add, x, -4.6)
		carWheel(add, x, 4.5)
	end

	---- גוף מרכזי, מכסה מנוע ותא מטען
	add("Floor", V(4, 0.4, 13), C(0, 1.05, 0), dark, M.Metal)
	add("FloorMid", V(5.9, 0.4, 6), C(0, 1.05, 0), dark, M.Metal)
	add("Bay", V(3.7, 1.7, 3.6), C(0, 2.1, -4.85), dark)
	add("Boot", V(3.7, 2, 2.7), C(0, 2.2, 5.1), dark)
	add("Firewall", V(5.6, 2, 0.3), C(0, 2.3, -2.95), dark)
	add("RearWall", V(5.6, 2.2, 0.3), C(0, 2.3, 3.5), dark)
	-- קווי הגוף: חצי רוחב, גובה קו הכתף וגובה הקפל שמעל הדלתות, לפי המיקום לאורך הרכב
	local function width(z)
		local k = math.clamp((math.abs(z) - 3.05) / 3.45, 0, 1)
		return 3.08 - (z < 0 and 0.62 or 0.46) * k ^ 2.4
	end
	local shoulder = surface({ { V(0, 2.84, -6.5), V(0, 3.2, -4.9), V(0, 3.42, -3.05), V(0, 3.5, 0), V(0, 3.54, 3.05), V(0, 3.56, 4.9), V(0, 3.46, 6.5) },
		{ V(0, 2.84, -6.5), V(0, 3.2, -4.9), V(0, 3.42, -3.05), V(0, 3.5, 0), V(0, 3.54, 3.05), V(0, 3.56, 4.9), V(0, 3.46, 6.5) } })
	local function top(z)
		local lo, hi = 0, 1
		for _ = 1, 16 do
			local mid = (lo + hi) / 2
			if shoulder(0, mid).Z < z then
				lo = mid
			else
				hi = mid
			end
		end
		return shoulder(0, lo).Y
	end
	local function fold(z)
		return 2.95 - (z < -3.05 and 0.26 * (-3.05 - z) / 3.45 or 0)
	end
	skin(add, "Shoulder", function(u, v)
		local z = -6.4 + 12.8 * v
		return V(width(z) - 0.25 * u ^ 1.6, fold(z) + (top(z) - fold(z)) * u, z)
	end, 2, 12, BLACK, { far = 2 })
	-- כנפיים שנחתכות בקשת עגולה סביב הגלגל
	for _, wheel in { -4.6, 4.5 } do
		local out, inner = wheel < 0 and -6.4 or 6.4, wheel < 0 and -3.05 or 2.95
		local stops = { out }
		for i = 0, 6 do
			table.insert(stops, wheel + (wheel < 0 and -1 or 1) * math.cos(i * math.pi / 6) * 1.42)
		end
		table.insert(stops, inner)
		if not lite then
			skin(add, "Fender", function(u, v)
				local x = v * 8
				local i = math.min(math.floor(x + 0.0001), 7)
				local z = stops[i + 1] + (stops[i + 2] - stops[i + 1]) * (x - i)
				local dz = z - wheel
				local bottom = math.abs(dz) < 1.419 and 1.25 + math.sqrt(1.42 * 1.42 - dz * dz) or math.abs(z - out) < 0.01 and 0.8 or math.abs(z - inner) < 0.01 and 0.95 or 1.25
				return V(width(z), fold(z) + (bottom - fold(z)) * u, z)
			end, 1, 8, BLACK)
			for _, s in { -1, 1 } do
				for i = 0, 11 do -- שפה סביב הקשת ובית גלגל כהה
					local a, b = math.rad(-98 + i * 16.4), math.rad(-98 + (i + 1.08) * 16.4)
					local za, zb = wheel + math.sin(a) * 1.44, wheel + math.sin(b) * 1.44
					tube(add, "ArchLip", V(s * (width(za) - 0.01), 1.25 + math.cos(a) * 1.44, za), V(s * (width(zb) - 0.01), 1.25 + math.cos(b) * 1.44, zb), 0.08, BLACK, M.SmoothPlastic)
					if i % 2 == 0 then
						local m = math.rad(-90 + i * 16.4)
						add("Liner", V(0.95, 0.04, 0.9), C(s * 2.45, 1.25 + math.cos(m) * 1.46, wheel + math.sin(m) * 1.46) * CFrame.Angles(m, 0, 0), 0x0b0c0e, M.Rubber)
					end
				end
			end
		end
	end
	-- מכסה מנוע, מכסה תא מטען, חזית וזנב
	local function nose(u)
		return -7.1 + 0.7 * u ^ 2.8
	end
	local function rump(u)
		return 6.9 - 0.5 * u ^ 2.8
	end
	skin(add, "Hood", function(u, v)
		local z = nose(u) + (-3 - nose(u)) * v
		local ridge = 0.05 * math.max(1 - math.abs(u - 0.55) * 6, 0) * math.min(v * 4, 1)
		return V(u * (width(z) - 0.25), top(z) + 0.24 * (1 - u * u) * (0.5 + 0.5 * v) + ridge, z)
	end, 5, 4, BLACK, { wide = 1, far = 1 })
	skin(add, "Trunk", function(u, v)
		local z = 4.9 + (rump(u) - 4.9) * v
		return V(u * (width(z) - 0.25), top(z) + 0.12 * (1 - u * u) + 0.14 * v ^ 3, z)
	end, 3, 3, BLACK, { far = 1 })
	local function front(u, v) -- חזית אחת רציפה: מהמכסה, דרך הסורג, ועד תחתית הפגוש
		local high = top(-6.4) + 0.12 * (1 - u * u)
		return V(u * (2.21 + 0.25 * math.min(v * 5, 1)), high + (0.86 - high) * v, nose(u) - 0.2 * math.sin(math.min(v * 1.15, 1) * math.pi) * (1 - u ^ 8))
	end
	local function bumper(z0, u, v)
		return V(u * 2.62, 1.75 - 0.92 * v, z0(u) + 0.16 * math.sin(math.min(v + 0.25, 1) * math.pi) * (1 - u ^ 6))
	end
	local function back(u, v)
		local high = 3.6 + 0.12 * (1 - u * u)
		return V(u * (2.37 + 0.25 * math.min(v * 2, 1)), high + (1.75 - high) * v, rump(u) - 0.16 * v)
	end
	skin(add, "NoseF", front, 6, 6, BLACK, { wide = 1, far = 1 })
	skin(add, "TailR", back, 5, 2, BLACK, { wide = 1, far = 1 })
	skin(add, "BumperR", function(u, v) return bumper(rump, u, v) + V(0, 0, -0.16 * (1 - v)) end, 5, 2, BLACK, { wide = 1, far = 1 })
	local ahead, behind = V(0, 0, -1), V(0, 0, 1)
	-- סורג רחב במסגרת כרום, פנסים צרים, ופתחי אוויר בפגוש
	local chrome = 0xd5dae0
	local function at(u, v, s, out)
		local p = front(u, v)
		return V(p.X * s, p.Y, p.Z - (out or 0.03))
	end
	skin(add, "GrilleBack", front, 3, 2, 0x08090a, { area = { 0, 0.43, 0.13, 0.46 }, lift = 0.02, out = ahead, far = 1 })
	skin(add, "Intake", front, 4, 1, 0x08090a, { area = { 0, 0.6, 0.66, 0.86 }, lift = 0.02, out = ahead, far = 1 })
	skin(add, "Intake", front, 2, 1, 0x08090a, { area = { 0.7, 0.93, 0.6, 0.82 }, lift = 0.02, out = ahead, far = 1 })
	skin(add, "HeadLamp", front, 4, 1, 0x1a2027, { wide = 1, area = { 0.47, 0.995, 0.1, 0.28 }, lift = 0.025, out = ahead, far = 1 })
	skin(add, "LampStrip", front, 4, 1, 0xfff6e0, { area = { 0.47, 0.995, 0.245, 0.285 }, lift = 0.045, out = ahead, material = M.Neon, wide = 1, far = 1 })
	for _, s in { -1, 1 } do
		local frame = { { 0, 0.11 }, { 0.2, 0.11 }, { 0.42, 0.12 }, { 0.45, 0.2 }, { 0.38, 0.46 }, { 0.2, 0.48 }, { 0, 0.48 } }
		for i = 1, #frame - 1 do
			local a, b = frame[i], frame[i + 1]
			tube(add, "Chrome", at(a[1], a[2], s, 0.05), at(b[1], b[2], s, 0.05), 0.1, chrome)
			add("ChromeEnd", V(0.1, 0.1, 0.1), C(at(b[1], b[2], s, 0.05)), chrome, M.Metal, "Ball")
		end
		for i = 0, 6 do -- צלעות אנכיות
			local u = 0.03 + i * 0.056
			tube(add, "Slat", at(u, 0.14, s, 0.05), at(u * 0.94, 0.45, s, 0.05), 0.05, 0x30353c, M.SmoothPlastic)
		end
		tube(add, "FogLamp", at(0.74, 0.71, s, 0.05), at(0.9, 0.7, s, 0.05), 0.07, 0xfff6e0, M.Neon)
		for i = 0, 3 do
			tube(add, "Lip", at(i * 0.25, 0.95, s, 0.03), at(i * 0.25 + 0.25, 0.95, s, 0.03), 0.09, 0x3a3f47, M.SmoothPlastic)
			tube(add, "HoodGap", at(i * 0.25, 0.03, s, 0.02), at(i * 0.25 + 0.25, 0.03, s, 0.02), 0.03, 0x050506, M.SmoothPlastic)
		end
	end
	skin(add, "TailLamp", back, 4, 1, 0xff2b2b, { area = { 0.38, 0.99, 0.2, 0.34 }, lift = 0.03, out = behind, material = M.Neon, wide = 1, far = 1 })
	skin(add, "TailLine", back, 3, 1, 0x5a0f12, { area = { 0, 0.38, 0.22, 0.29 }, lift = 0.02, out = behind })
	skin(add, "Diffuser", function(u, v) return bumper(rump, u, v) end, 3, 1, 0x0b0c0e, { area = { 0, 0.7, 0.55, 0.95 }, lift = 0.03, out = behind })
	emblem(add, C(0, top(-4.7) + 0.215, -4.7) * R(-7) * R(0, 0, 90) * R(90), 1.1)

	-- תא הנוסעים: מעטפת אחת מעוקלת, מהשמשה הקדמית דרך הגג ועד החלון האחורי
	local low = 3.52
	local arcLine = surface({ { V(0, 3.46, -3.15), V(0, 4.32, -2.08), V(0, 5.04, -0.95), V(0, 5.3, 0.5), V(0, 5.2, 2), V(0, 4.55, 3.55), V(0, 3.62, 5.15) },
		{ V(0, 3.46, -3.15), V(0, 4.32, -2.08), V(0, 5.04, -0.95), V(0, 5.3, 0.5), V(0, 5.2, 2), V(0, 4.55, 3.55), V(0, 3.62, 5.15) } })
	local function inset(y) -- הצדדים נוטים פנימה ככל שעולים
		return 2.83 - 0.4 * (y - low)
	end
	local function shell(u, v)
		local p = arcLine(0, v)
		local k = v * 2 - 1
		return V(u * inset(p.Y), p.Y + 0.17 * (1 - u * u), p.Z + 0.32 * k ^ 3 * (1 - u * u))
	end
	skin(add, "Windshield", shell, 2, 2, glass, { area = { 0, 0.96, 0, 0.33 }, material = M.Glass, wide = 1, far = 1 })
	skin(add, "RearGlass", shell, 2, 2, glass, { area = { 0, 0.94, 0.67, 0.985 }, material = M.Glass, wide = 1, far = 1 })
	skin(add, "Roof", shell, 4, 6, BLACK, { area = { 0, 1, 0.33, 0.67 }, wide = 1, far = 1 })
	-- קו החלונות בצד: מתחתיו זכוכית, ומעליו עד הגג פח בצבע הרכב
	local glassLine = surface({ { V(0, 3.56, -2.72), V(0, 4.2, -1.95), V(0, 4.85, -0.85), V(0, 5.08, 0.5), V(0, 4.96, 1.75), V(0, 4.45, 2.85), V(0, 3.6, 3.75) },
		{ V(0, 3.56, -2.72), V(0, 4.2, -1.95), V(0, 4.85, -0.85), V(0, 5.08, 0.5), V(0, 4.96, 1.75), V(0, 4.45, 2.85), V(0, 3.6, 3.75) } })
	local function wall(y, z, s, out)
		return V(s * (inset(y) + (out or 0)), y, z)
	end
	skin(add, "Pillar", function(u, v)
		local a, b = glassLine(0, v), arcLine(0, v)
		local p = a:Lerp(b, u)
		return wall(p.Y, p.Z, 1, 0.03 * (1 - u))
	end, 1, 12, BLACK, { far = 3 })
	for _, s in { -1, 1 } do
		if lite then
			for _, z in { -4.6, 4.5 } do
				for i = 0, 5 do
					local dz = -1.45 + (i + 0.5) * 0.49
					local bottom = 1.25 + math.sqrt(math.max(1.42 * 1.42 - dz * dz, 0))
					add("Fender", V(0.3, fold(z + dz) - bottom, 0.5), C(s * (width(z + dz) - 0.15), (fold(z + dz) + bottom) / 2, z + dz), BLACK)
				end
			end
		end
		-- דלתות
		add("Door", V(0.4, 2, 6), C(s * 2.88, 2.3, -0.05), BLACK)
		tube(add, "DoorBottom", V(s * 2.88, 1.32, -3.05), V(s * 2.88, 1.32, 2.95), 0.4, BLACK, M.SmoothPlastic)
		rbeam(add, "Skirt", V(s * 2.98, 1.02, -3.05), V(s * 2.98, 1.02, 2.95), 0.34, 0.26, dark)
		word(add, outward(s * 3.09, 1.78, -1.45, s), 0.5, 2.3, "POLICE", WHITE)
		word(add, outward(s * 3.09, 1.78, 1.65, s), 0.5, 1.7, "شرطة", WHITE)
		add("DoorText", V(0.02, 0.6, 3.7), C(s * 3.115, 2.6, 0.75), WHITE, nil, nil, 1, { "משטרת אילת", BLACK, s < 0 and "Left" or "Right" })
		emblem(add, C(s * 3.12, 2.6, -2.2) * R(0, s < 0 and 180 or 0), 0.58)
		for _, z in { -3, 0.35, 2.92 } do
			add("Seam", V(0.02, 2, 0.035), C(s * 3.13, 2.3, z), dark)
		end
		for _, z in { -0.15, 2.45 } do
			rbeam(add, "Handle", V(s * 3.06, 3.18, z - 0.32), V(s * 3.06, 3.18, z + 0.12), 0.08, 0.13, steel, M.Metal)
		end
		-- מראות
		tube(add, "MirrorArm", V(s * 2.8, 3.5, -2.35), V(s * 3.25, 3.72, -2.4), 0.13, dark, M.SmoothPlastic)
		rbeam(add, "Mirror", V(s * 3.15, 3.8, -2.45), V(s * 3.7, 3.8, -2.35), 0.3, 0.42, BLACK)
		add("MirrorGlass", V(0.55, 0.32, 0.02), C(s * 3.42, 3.8, -2.23) * R(0, s * -10), 0xaec4d4, M.Metal)

		---- חלונות צד: זכוכית שלמה מאחורי הפח, כך שאין תפרים
		local a, b = wall(low, -0.95, s), wall(5.02, -0.95, s)
		local c, d = wall(low, 2, s), wall(4.98, 2, s)
		gore(add, "SideGlass", a, wall(low, -2.95, s), b, 0.04, glass, M.Glass)
		gore(add, "SideGlass", c, wall(low, 4.4, s), d, 0.04, glass, M.Glass)
		local mid, look = (a + d) / 2, b - a
		add("SideGlass", V(2.95, 0.04, look.Magnitude), B.lookAt(mid, mid + look, V(0, 0, 1)), glass, M.Glass)
		rbeam(add, "PillarB", wall(low, 0.45, s, 0.02), wall(5.08, 0.45, s, 0.02), 0.34, 0.08, 0x08090a, nil, V(0, 0, 1))
		rbeam(add, "PillarD", wall(low, 2.75, s, 0.02), wall(4.5, 2.75, s, 0.02), 0.12, 0.08, 0x08090a, nil, V(0, 0, 1))
		for i = 0, 11 do
			local p, q = glassLine(0, i / 12), glassLine(0, (i + 1.04) / 12)
			tube(add, "WindowTrim", wall(p.Y, p.Z, s, 0.05), wall(q.Y, q.Z, s, 0.05), 0.055, chrome)
			p, q = arcLine(0, i / 12), arcLine(0, (i + 1.04) / 12) -- קצה הגג מעוגל
			tube(add, "RoofRail", wall(p.Y, p.Z, s, -0.03), wall(q.Y, q.Z, s, -0.03), 0.13, BLACK, M.SmoothPlastic)
		end
		tube(add, "WindowTrim", wall(3.56, -2.75, s, 0.05), wall(3.6, 3.78, s, 0.05), 0.06, chrome)
	end
	-- פס לבן שזורם על כל הצד: גבוה בדלתות וצר מעל הגלגלים
	for _, s in lite and { -1, 1 } or {} do
		add("Livery", V(0.03, 0.68, 6), C(s * 3.09, 2.58, -0.05), WHITE)
	end
	skin(add, lite and "LiveryLine" or "Livery", function(u, v)
		local z = -6 + 12.1 * v
		local k = math.clamp((math.abs(z) - 2.9) / 0.7, 0, 1)
		k = k * k * (3 - 2 * k)
		local high = fold(z) - 0.02
		return V(width(z) + 0.012, high + (2.24 + 0.5 * k - high) * u, z)
	end, 1, 24, WHITE, { far = 3 })
	for _, x in { -1, 1 } do
		tube(add, "Wiper", V(x - 0.9, 3.62, -3.08), V(x + 0.5, 3.86, -2.76), 0.05, dark, M.SmoothPlastic)
	end

	---- פנסים, סורג ואגזוזים
	for _, s in { -1, 1 } do
		for i = 0, lite and -1 or 1 do
			local p = at(0.6 + i * 0.2, 0.17, s, 0.02)
			tube(add, "Lens", p, p + V(s * 0.01, 0, -0.06), 0.24, steel)
			tube(add, "LensGlass", p + V(s * 0.01, 0, -0.06), p + V(s * 0.012, 0, -0.08), 0.18, 0xfff6e0, M.Neon)
		end
		rbeam(add, "Exhaust", V(s * 1.55, 0.98, 6.6), V(s * 1.55, 0.98, 7), 0.5, 0.2, steel, M.Metal)
	end
	add("PlateF", V(1.5, 0.34, 0.04), C(0, 1.72, -7.33), 0xf2c230)
	add("PlateR", V(1.5, 0.36, 0.04), C(0, 2.0, 6.83), 0xf2c230)
	add("BackText", V(2.6, 0.36, 0.03), C(0, 2.42, 6.85), BLACK, nil, nil, nil, { "משטרת אילת", WHITE, "Back" })

	---- גשר אורות
	for _, x in { -1.3, 1.3 } do
		add("BarFoot", V(0.3, 0.3, 0.5), C(x, 5.52, 0.3), dark)
	end
	rbeam(add, "BarBase", V(-1.95, 5.66, 0.3), V(1.95, 5.66, 0.3), 0.72, 0.14, dark)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			rbeam(add, s < 0 and "SirenBlue" or "SirenRed", V(s * (0.36 + i * 0.4), 5.83, 0.3), V(s * (0.7 + i * 0.4), 5.83, 0.3), 0.66, 0.24, s < 0 and 0x2a6bff or 0xff2b2b, M.Neon)
		end
	end
	rbeam(add, "BarMid", V(-0.3, 5.83, 0.3), V(0.3, 5.83, 0.3), 0.66, 0.22, WHITE)
	tube(add, "Antenna", V(1.2, 5.3, 1.9), V(1.2, 6.5, 2.3), 0.04, dark, M.SmoothPlastic)

	---- פנים הרכב
	if lite then
		return
	end
	for _, x in { -1.35, 1.35 } do
		rbeam(add, "SeatBase", V(x, 1.45, -0.9), V(x, 1.45, 0.75), 1.6, 0.4, dark, M.Fabric)
		rbeam(add, "SeatBack", V(x, 1.7, 0.95), V(x, 3.7, 1.3), 1.5, 0.36, dark, M.Fabric, V(1, 0, 0))
		rbeam(add, "HeadRest", V(x - 0.3, 4.1, 1.35), V(x + 0.3, 4.1, 1.35), 0.24, 0.5, dark, M.Fabric)
	end
	rbeam(add, "BackSeat", V(-2.2, 1.6, 2.6), V(2.2, 1.6, 2.6), 1.2, 0.5, dark, M.Fabric)
	for i = 0, 8 do -- סורג הפרדה בין השוטרים לעצור
		tube(add, "Cage", V(-2 + i * 0.5, 3.4, 1.62), V(-1.9 + i * 0.475, 5.15, 1.5), 0.05, graphite)
	end
	rbeam(add, "Dashboard", V(-2.6, 3.05, -2.6), V(2.6, 3.05, -2.6), 0.9, 0.6, dark)
	add("Tablet", V(0.9, 0.6, 0.05), C(0, 3.5, -2.2) * R(-15), 0x7fe3e0, M.Neon)
	local hub = C(-1.35, 3.2, -2) * R(0, 90, 0) * R(0, 0, -25)
	ring(add, "Steer_Rim", hub, 0.5, 16, 0, 0.1, 0x1b1c20, M.Rubber, true)
	add("Steer_Hub", V(0.12, 0.32, 0.32), hub, graphite, nil, "Cylinder")
	for i = 0, 2 do
		add("Steer_Spoke", V(0.06, 0.4, 0.1), hub * R(90 + i * 90) * C(0, 0.28, 0), graphite)
	end
	for _, s in { -1, 1 } do
		word(add, outward(s * (width(4.5) + 0.02), 2.83, 4.75, s), 0.17, 1.1, "סיור 07", BLACK)
	end
end

local function policeBike(add)
	local sweep, line = kit(add)
	local graphite, steel, dark = 0x2f333b, 0xb7bcc4, 0x121317
	roadWheel(add, -3.05, { d = 2.1, w = 0.42, hubWidth = 0.7, road = true, accent = BLUE })
	roadWheel(add, 2.75, { d = 2.1, w = 0.52, hubWidth = 0.84, road = true, accent = BLUE })

	---- שלדה ומנוע שני צילינדרים
	for _, s in { -1, 1 } do
		line("Frame", V(s * 0.22, 2.75, -1.75), V(s * 0.5, 0.9, -1.4), V(s * 0.42, 0.8, 0.4), 8, 0.15, graphite)
		line("FrameBack", V(s * 0.42, 0.8, 0.35), V(s * 0.46, 1.1, 1), V(s * 0.4, 2.4, 1.1), 5, 0.15, graphite)
		rbeam(add, "SwingArm", V(s * 0.48, 1.15, 0.95), V(s * 0.5, 1.05, 2.75), 0.14, 0.26, graphite, M.Metal)
		tube(add, "Axle", V(s * 0.42, 1.05, 2.75), V(s * 0.6, 1.05, 2.75), 0.26, steel)
		-- אגזוז כפול
		line("Pipe", V(s * 0.3, 1.7, -0.9), V(s * 0.75, 0.6, -0.9), V(s * 0.66, 0.72, 0.9), 7, 0.15, steel)
		tube(add, "Muffler", V(s * 0.66, 0.72, 0.85), V(s * 0.7, 0.86, 3.1), 0.32, steel)
		tube(add, "MufflerTip", V(s * 0.7, 0.86, 3.08), V(s * 0.7, 0.87, 3.2), 0.25, dark)
		rbeam(add, "Board", V(s * 0.8, 0.95, -0.95), V(s * 0.8, 0.95, 0.3), 0.46, 0.1, graphite, M.Metal)
		for i = 0, 4 do
			add("BoardRib", V(0.38, 0.03, 0.08), C(s * 0.8, 1.01, -0.8 + i * 0.24), dark, M.Rubber)
		end
		line("CrashBar", V(s * 0.7, 1.6, -1.3), V(s * 1.4, 1.3, -1.3), V(s * 0.55, 0.85, -0.9), 7, 0.1, steel)
	end
	tube(add, "Crankcase", V(-0.44, 1.2, -0.1), V(0.44, 1.2, -0.1), 0.95, graphite)
	tube(add, "Gearbox", V(-0.42, 1.2, 0.55), V(0.42, 1.2, 0.55), 0.7, graphite)
	for _, s in { -1, 1 } do
		tube(add, "CaseCover", V(s * 0.44, 1.2, -0.1), V(s * 0.5, 1.2, -0.1), 0.66, steel)
		tube(add, "CaseCap", V(s * 0.5, 1.2, -0.1), V(s * 0.52, 1.2, -0.1), 0.3, BLUE, M.SmoothPlastic)
	end
	for _, lean in { -24, 24 } do
		for i = 0, 5 do
			local cf = C(0, 1.2, -0.1) * R(lean) * C(0, 0.56 + i * 0.13, 0)
			add("CylinderFin", V(0.68, 0.06, 0.62), cf, i == 5 and steel or 0x4a505a, M.Metal)
		end
		add("CylinderCore", V(0.72, 0.5, 0.5), C(0, 1.2, -0.1) * R(lean) * C(0, 0.85, 0) * R(0, 0, 90), graphite, M.Metal, "Cylinder")
	end

	---- לוחות הגוף: חזית, כנפי צד, מכל, מושב וזנב
	local edge = { V(0.64, 2.62, -3.02), V(0.82, 2.95, -2.82), V(0.88, 3.32, -2.42), V(0.74, 3.68, -1.98) }
	local waist = { V(0.72, 1.92, -2.2), V(0.88, 2.02, -1.86), V(0.96, 2.3, -1.42), V(0.8, 2.78, -1.02) }
	local cowl = surface({
		{ V(0, 2.56, -3.46), V(0, 2.98, -3.3), V(0, 3.38, -2.95), V(0, 3.72, -2.46) },
		{ V(0.36, 2.56, -3.34), V(0.44, 2.97, -3.17), V(0.5, 3.38, -2.8), V(0.46, 3.72, -2.32) },
		edge,
	})
	local wing = surface({ edge, { V(0.76, 2.3, -2.62), V(0.95, 2.5, -2.36), V(1.03, 2.86, -1.94), V(0.86, 3.3, -1.44) }, waist })
	local leg = surface({ waist,
		{ V(0.64, 1.36, -1.86), V(0.78, 1.32, -1.5), V(0.86, 1.46, -1.06), V(0.8, 1.86, -0.66) },
		{ V(0.4, 0.74, -1.6), V(0.52, 0.68, -1.2), V(0.6, 0.72, -0.7), V(0.62, 0.9, -0.2) } })
	local tank = surface({
		{ V(0, 3.14, -1.6), V(0, 3.32, -1.15), V(0, 3.2, -0.55), V(0, 2.8, 0.02) },
		{ V(0.4, 3.02, -1.56), V(0.44, 3.17, -1.1), V(0.4, 3.04, -0.5), V(0.26, 2.74, 0.04) },
		{ V(0.56, 2.74, -1.5), V(0.62, 2.84, -1.05), V(0.54, 2.74, -0.45), V(0.36, 2.58, 0.08) },
		{ V(0.4, 2.42, -1.4), V(0.42, 2.38, -0.95), V(0.4, 2.36, -0.4), V(0.36, 2.42, 0.1) },
	})
	local seatTop = surface({
		{ V(0, 2.66, -0.1), V(0, 2.82, 0.04), V(0, 2.8, 0.65), V(0, 2.94, 1.15), V(0, 3.24, 1.45), V(0, 3.24, 2.1), V(0, 3.28, 2.86) },
		{ V(0.28, 2.6, -0.04), V(0.36, 2.78, 0.08), V(0.48, 2.79, 0.65), V(0.5, 2.92, 1.15), V(0.46, 3.21, 1.48), V(0.44, 3.22, 2.1), V(0.4, 3.26, 2.86) },
		{ V(0.36, 2.5, 0.04), V(0.46, 2.58, 0.14), V(0.62, 2.6, 0.65), V(0.66, 2.7, 1.2), V(0.62, 2.88, 1.6), V(0.56, 2.96, 2.15), V(0.5, 3, 2.86) },
	})
	local tail = surface({
		{ V(0.46, 2.6, 0.2), V(0.62, 2.7, 1.2), V(0.56, 2.96, 2.15), V(0.46, 3.02, 3), V(0.32, 3.02, 3.7) },
		{ V(0.5, 2.36, 0.3), V(0.66, 2.38, 1.3), V(0.6, 2.62, 2.2), V(0.48, 2.78, 3), V(0.34, 2.84, 3.72) },
		{ V(0.38, 2.14, 0.45), V(0.42, 2.14, 1.4), V(0.36, 2.38, 2.25), V(0.3, 2.6, 3), V(0.2, 2.7, 3.6) },
	})
	local ahead = V(0, 0.2, -1)
	skin(add, "Cowl", cowl, 3, 4, WHITE)
	skin(add, "Wing", wing, 4, 4, WHITE, { wide = 1 })
	skin(add, "Leg", leg, 2, 3, BLACK, { far = 1 })
	skin(add, "Chin", surface({ { V(0, 2.56, -3.46), V(0.36, 2.56, -3.34), V(0.64, 2.62, -3.02) }, { V(0, 2.42, -2.9), V(0.36, 2.4, -2.8), V(0.74, 2.06, -2.36) } }), 1, 3, BLACK, { far = 1 })
	skin(add, "Tank", tank, 3, 4, WHITE, { wide = 1 })
	skin(add, "TankLine", tank, 1, 5, BLUE, { area = { 0.52, 0.62, 0.04, 0.96 }, lift = 0.02 })
	skin(add, "Saddle", seatTop, 2, 7, dark, { material = M.Fabric })
	skin(add, "Tail", tail, 2, 6, WHITE, { wide = 1 })
	skin(add, "TailLine", tail, 1, 5, BLUE, { area = { 0.36, 0.5, 0.14, 0.96 }, lift = 0.02 })
	skin(add, "HeadLamp", cowl, 2, 2, 0x0b0c0f, { area = { 0.22, 0.97, 0.1, 0.42 }, lift = 0.03, out = ahead, far = 1 })
	skin(add, "LightBar", cowl, 3, 1, 0xfff6e0, { area = { 0.25, 0.95, 0.37, 0.41 }, lift = 0.05, out = ahead, far = 1, material = M.Neon })
	-- פס משובץ לאורך הכנף
	for i = 0, 7 do
		for row = 0, 1 do
			skin(add, "Check", wing, 1, 1, (i + row) % 2 == 0 and BLUE or BLACK, { lift = 0.025, area = { 0.44 + row * 0.1, 0.54 + row * 0.1, 0.1 + i * 0.1, 0.2 + i * 0.1 } })
		end
	end
	for _, s in { -1, 1 } do
		for i = 0, lite and -1 or 1 do
			local p = cowl(0.42 + i * 0.28, 0.24)
			p = V(p.X * s, p.Y, p.Z)
			tube(add, "Lens", p, p + V(s * 0.02, 0.012, -0.06), 0.2, steel)
			tube(add, "LensGlass", p + V(s * 0.02, 0.012, -0.06), p + V(s * 0.025, 0.014, -0.075), 0.15, 0xfff6e0, M.Neon)
		end
		local e = wing(0.86, 0.12) -- פנסי הבהוב כחול ואדום בחזית
		tube(add, "SirenBody", V(e.X * s, e.Y, e.Z + 0.16), V(e.X * s, e.Y, e.Z - 0.12), 0.3, dark)
		tube(add, s < 0 and "SirenBlue" or "SirenRed", V(e.X * s, e.Y, e.Z - 0.11), V(e.X * s, e.Y, e.Z - 0.17), 0.25, s < 0 and 0x2a6bff or 0xff2b2b, M.Neon)
		for i = 0, 4 do -- שפה כהה בין החלקים
			local a, b = wing(1, i / 5), wing(1, (i + 1.05) / 5)
			tube(add, "WingEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.05, graphite)
			a, b = wing(i / 5, 1), wing((i + 1.05) / 5, 1)
			tube(add, "ShieldEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.08, dark, M.SmoothPlastic)
			a, b = leg(i / 5, 1), leg((i + 1.05) / 5, 1)
			tube(add, "ShieldEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.08, dark, M.SmoothPlastic)
		end
		local p = tank(0.56, 0.38)
		emblem(add, C((p.X + 0.05) * s, p.Y - 0.02, p.Z) * R(0, s < 0 and 180 or 0) * R(0, 0, 12), 0.42)
	end
	rbeam(add, "Dashboard", V(-0.68, 3.5, -1.98), V(0.68, 3.5, -1.98), 0.5, 0.3, graphite)
	tube(add, "TankCap", V(0, 3.3, -1.12), V(0, 3.37, -1.1), 0.24, steel)
	-- שמשה גבוהה מרצועות שמתעקלות לצדדים
	local screen = surface({
		{ V(0, 3.68, -2.54), V(0, 4.35, -2.26), V(0, 5.08, -1.86) },
		{ V(0.38, 3.68, -2.38), V(0.4, 4.3, -2.14), V(0.36, 4.98, -1.78) },
		{ V(0.7, 3.64, -2.0), V(0.66, 4.14, -1.84), V(0.52, 4.66, -1.6) },
	})
	skin(add, "Windshield", screen, 2, 3, 0xbfe3ea, { material = M.Glass, far = 1, wide = 1 }) -- שמשה אחת מעוקלת עם שפה
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local a, b = screen(1, i / 5), screen(1, (i + 1.05) / 5)
			tube(add, "ScreenEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.035, 0x30353c, M.SmoothPlastic)
			a, b = screen(i / 5, 1), screen((i + 1.05) / 5, 1)
			tube(add, "ScreenEdge", V(a.X * s, a.Y, a.Z), V(b.X * s, b.Y, b.Z), 0.035, 0x30353c, M.SmoothPlastic)
		end
	end
	skin(add, "ScreenBase", screen, 2, 1, BLACK, { area = { 0, 0.95, 0, 0.16 }, lift = 0.03, out = V(0, 0.3, -1) })
	local function guard(z, half) -- כנף מעוגלת מעל גלגל
		local rows = {}
		for i, x in { 0, half * 0.7, half } do
			rows[i] = {}
			for k = 0, 5 do
				local a = math.rad((z < 0 and -54 or -40) + k * 20)
				local reach = i == 3 and 1.04 or i == 2 and 1.16 or 1.19
				rows[i][k + 1] = V(x, 1.05 + math.cos(a) * reach, z + math.sin(a) * reach)
			end
		end
		return surface(rows)
	end
	skin(add, "Steer_Fender", guard(-3.05, 0.34), 2, 6, WHITE, { far = 3 })
	skin(add, "RearFender", guard(2.75, 0.4), 2, 6, BLACK, { far = 2 })

	---- ארגזי צד וארגז עליון: קופסאות עם פינות מעוגלות
	local function pod(cx, cy, cz, hx, hy, hz)
		local function bend(v)
			return math.sign(v) * math.abs(v) ^ 0.45
		end
		return function(u, v)
			local k = v * 2 - 1
			local shrink = (1 - math.abs(k) ^ 7 * 0.45)
			local a = math.rad(90 - u * 180)
			return V(cx + hx * bend(math.cos(a)) * shrink, cy + hy * bend(math.sin(a)) * shrink, cz + hz * k)
		end
	end
	local function caps(name, at, cx, cy, color) -- סוגר את הקדמי והאחורי
		for _, v in { 0, 1 } do
			skin(add, name, function(u, w)
				local p = at(u, v)
				return V(cx + (p.X - cx) * w, cy + (p.Y - cy) * w, p.Z)
			end, 4, 1, color)
		end
	end
	local case, box = pod(0.6, 1.86, 2.62, 0.54, 0.5, 1.02), pod(0, 3.52, 3.36, 0.52, 0.4, 0.47)
	if lite then -- מרחוק מספיקות קופסאות פשוטות
		for _, s in { -1, 1 } do
			add("Case", V(0.52, 0.72, 1.95), C(s * 0.87, 1.76, 2.62), WHITE)
			add("CaseLid", V(0.44, 0.2, 1.8), C(s * 0.83, 2.2, 2.62), BLACK)
		end
		add("TopBox", V(1, 0.55, 0.92), C(0, 3.42, 3.36), WHITE)
		add("TopLid", V(0.86, 0.2, 0.8), C(0, 3.78, 3.36), BLACK)
	else
		skin(add, "Case", case, 4, 4, WHITE, { area = { 0.24, 1, 0, 1 } })
		skin(add, "CaseLid", case, 2, 4, BLACK, { area = { 0, 0.24, 0, 1 } })
		caps("Case", case, 0.6, 1.86, WHITE)
		skin(add, "TopBox", box, 4, 4, WHITE, { area = { 0.3, 1, 0, 1 } })
		skin(add, "TopLid", box, 3, 4, BLACK, { area = { 0, 0.3, 0, 1 } })
		caps("TopBox", box, 0, 3.52, WHITE)
	end
	for _, s in { -1, 1 } do
		for i = 0, 5 do
			for row = 0, 1 do
				add("Check", V(0.03, 0.13, 0.27), C(s * 1.145, 2.0 - row * 0.13, 1.94 + i * 0.27), (i + row) % 2 == 0 and BLUE or BLACK)
			end
		end
		add("CaseLatch", V(0.05, 0.1, 0.3), C(s * 1.13, 2.17, 2.62), steel, M.Metal)
		line("CaseGuard", V(s * 0.6, 1.3, 1.7), V(s * 1.34, 1.26, 2.6), V(s * 0.7, 1.3, 3.6), 6, 0.08, steel)
		tube(add, "TailLamp", V(s * 0.72, 2, 3.67), V(s * 0.98, 2, 3.67), 0.13, 0xff2b2b, M.Neon)
	end
	add("BoxLamp", V(0.6, 0.1, 0.04), C(0, 3.72, 3.84), 0x5a0f12)
	add("BoxText", V(0.86, 0.24, 0.03), C(0, 3.46, 3.85), WHITE, nil, nil, nil, { "משטרת אילת", BLACK, "Back" })
	tube(add, "TailLamp", V(-0.3, 2.86, 3.8), V(0.3, 2.86, 3.8), 0.1, 0xff2b2b, M.Neon)
	add("Plate", V(0.62, 0.34, 0.03), C(0, 2.06, 4.02) * R(-14), 0xf2c230)
	rbeam(add, "PlateArm", V(0, 2.8, 3.62), V(0, 1.95, 3.98), 0.3, 0.06, dark, nil, V(1, 0, 0))
	-- סבל שמחזיק את הארגז
	for _, s in { -1, 1 } do
		tube(add, "Rack", V(s * 0.24, 2.7, 2.4), V(s * 0.24, 2.94, 3.1), 0.1, steel)
		tube(add, "Rack", V(s * 0.24, 2.94, 3.05), V(s * 0.24, 2.94, 3.82), 0.1, steel)
	end
	-- עמוד צ'קלקה
	tube(add, "SirenMount", V(-0.2, 2.96, 3.5), V(-0.6, 3.02, 3.5), 0.1, steel)
	tube(add, "SirenPole", V(-0.55, 3, 3.5), V(-0.55, 4.7, 3.6), 0.07, steel)
	tube(add, "SirenBase", V(-0.55, 4.68, 3.6), V(-0.55, 4.76, 3.6), 0.34, dark)
	tube(add, "SirenBlue", V(-0.55, 4.76, 3.6), V(-0.55, 5.02, 3.6), 0.28, 0x2a6bff, M.Neon)

	---- מזלג, כנף קדמית וחזית
	for _, s in { -1, 1 } do
		local x = s * 0.38
		tube(add, "Steer_ForkTop", V(x, 2.5, -2.4), V(x, 1.7, -2.76), 0.17, steel)
		tube(add, "Steer_ForkLow", V(x, 1.85, -2.7), V(x, 1.05, -3.05), 0.24, graphite)
		tube(add, "Steer_Axle", V(s * 0.31, 1.05, -3.05), V(s * 0.5, 1.05, -3.05), 0.26, graphite)
		tube(add, "MirrorArm", V(s * 0.74, 3.6, -2.05), V(s * 1.08, 4.05, -1.9), 0.09, dark)
		rbeam(add, "Mirror", V(s * 0.94, 4.14, -1.88), V(s * 1.44, 4.22, -1.8), 0.12, 0.28, WHITE)
		add("MirrorGlass", V(0.46, 0.22, 0.02), C(s * 1.19, 4.18, -1.77), 0xaec4d4, M.Metal)
	end
	rbeam(add, "Steer_Crown", V(-0.42, 2.62, -2.36), V(0.42, 2.62, -2.36), 0.32, 0.14, graphite, M.Metal)
	tube(add, "Steer_Column", V(0, 2.5, -2.4), V(0, 3.74, -1.7), 0.2, graphite)
	rbeam(add, "Steer_Caliper", V(-0.3, 1.42, -2.8), V(-0.3, 1.22, -2.66), 0.13, 0.2, BLUE)
	cockpit(function(name, size, cf, ...)
		if name ~= "Steer_Bell" and name ~= "Steer_Button" then
			add(name, size, C(0, -0.96, 0.22) * cf, ...)
		end
	end, { accent = BLUE, screen = 0x9fe8e4, wide = 0.08 })
	tube(add, "Stand", V(-0.45, 0.8, 0.3), V(-0.95, 0.08, 0.6), 0.1, steel)
	tube(add, "StandFoot", V(-1.05, 0.06, 0.56), V(-0.85, 0.06, 0.66), 0.13, dark, M.Rubber)
	for _, s in { -1, 1 } do
		word(add, outward(s * 1.15, 1.64, 2.62, s), 0.22, 1.5, "משטרת אילת", BLACK)
	end
end

-- החלקים שפונים עם הכידון, וציר ההיגוי שלהם
local function steering(pivot, handY, handZ, half, names)
	local set = {}
	for _, name in names do
		set[name] = true
	end
	return { pivot = pivot, names = set, hands = { V(-half, handY, handZ), V(half, handY, handZ) } }
end
local kickSteer = steering(C(0, 2, -2.1) * R(10), 4.8, -1.55, 1,
	{ "ArmFront", "StemBase", "Stem", "Clamp", "Bar", "Grip", "Lever", "Screen", "Lamp", "GuardF" })
local dirtSteer = steering(C(0, 2.4, -2.26) * R(25), 4.34, -1.34, 1.02,
	{ "Fork", "ForkLow", "FrontGuard", "Yoke", "Lamp", "Riser", "Bar", "Grip", "Lever" })
local tmaxaSteer = steering(C(0, 2, -2.63) * R(24), 3.86, -1.27, 1.02, {})
local carSteer = steering(C(-1.35, 3.2, -2) * R(65), 3.3, -1.95, 0.45, { "SteeringWheel", "SteeringSpoke" })
carSteer.hands = { V(-1.85, 3.3, -1.95), V(-0.85, 3.3, -1.95) }
local WHEEL = { RimEdge = true, RimWell = true, Spoke = true, Disc = true, Hub = true, Knob = true }

-- מתלים: travel כמה הגלגל עולה, rake זווית המזלג, pivot ציר הזרוע האחורית (גובה, אורך).
-- front/rear: החלקים שנשארים עם הגלגל כשהמרכב שוקע על הקפיצים
local function names(...)
	local set = {}
	for _, name in { ... } do
		set[name] = true
	end
	return set
end
local kickFront = { "Steer_Axle", "Steer_Nut", "Steer_Caliper", "Steer_Guard", "Steer_Arm", "Steer_ArmSlot", "Steer_Rod", "Steer_ForkLow", "Steer_Stay" }
local SUSPENSION = {
	inoko = { travel = 0.24, rake = 10, pivot = { 1, 1.72 }, front = names(table.unpack(kickFront)), rear = names("ArmRear", "ArmRearSlot", "Axle", "Nut", "Caliper", "Guard") },
	nami = { travel = 0.42, rake = 22, pivot = { 0.95, 1.55 }, front = names(table.unpack(kickFront)),
		rear = names("SwingArm", "Axle", "Nut", "Caliper", "Guard", "Stay", "RearRod", "TailLamp") },
	soron = { travel = 0.6, rake = 25, pivot = { 1.45, 0.7 }, front = names("Steer_Axle", "Steer_Nut", "Steer_Caliper", "Steer_ForkRod", "Steer_ForkGuard"),
		rear = names("SwingArm", "SwingBrace", "Axle", "Nut", "Caliper", "RearRod", "Chain", "ChainPin", "MudGuard") },
	tmaxa = { travel = 0.36, rake = 24, pivot = { 1.3, 0.95 }, front = names("Steer_Axle", "Steer_Nut", "Steer_Caliper", "Steer_ForkLow", "Steer_Fender"),
		rear = names("SwingRight", "Axle", "Nut", "Caliper", "RearRod", "Hugger", "GearCover", "GearCap", "Bolt") },
	police = { travel = 0.36, rake = 24, pivot = { 1.15, 0.95 }, front = names("Steer_Axle", "Steer_Nut", "Steer_Caliper", "Steer_ForkLow", "Steer_Fender"),
		rear = names("SwingArm", "Axle", "RearFender") },
	policecar = { travel = 0.42 },
}
B.suspension = SUSPENSION

B.vehicles = {
	inoko = { steer = kickSteer, seat = 2.75, draw = inoko },
	nami = { steer = kickSteer, seat = 2.75, draw = nami },
	soron = { steer = dirtSteer, seat = 3.15, draw = soron },
	tmaxa = { steer = tmaxaSteer, seat = 2.9, passenger = C(0, 3.2, 2.2), draw = tmaxa },
	police = { steer = tmaxaSteer, seat = 2.9, passenger = C(0, 3.2, 2.2), draw = policeBike },
	policecar = { steer = carSteer, seat = 1.95, driver = C(-1.35, 1.62, 0), passenger = C(1.35, 1.62, 0), draw = patrol,
		chassis = V(6, 2.4, 13.4), skids = { V(-2.2, 1, -5), V(2.2, 1, -5), V(-2.2, 1, 5), V(2.2, 1, 5) } },
}

-- מה נשאר בגרסה הפשוטה: אורות, גלגלים וחלקים שרואים גם מרחוק
local SKIP = { Steer_Weave = true, KickSlot = true, ChainPin = true, Vent = true, BatteryFin = true, SideStripe = true, Steer_FenderLine = true, NeckTrim = true, TankLine = true, SirenBody = true, BoxLamp = true, CaseLatch = true, CaseGuard = true, CylinderFin = true, RearFender = true, CrashBar = true, Rack = true, Frame = true,
	BoardRib = true, FrameBack = true, SirenMount = true, CaseCap = true, Intake = true, GrilleBack = true, TailLine = true, Diffuser = true, SeatBack = true, HeadRest = true, BackSeat = true, Skirt = true,
	Dashboard = true, Tablet = true, Firewall = true, RearWall = true, Joint = true, PillarFill = true, Exhaust = true, FloorMid = true,
	GrabRail = true, SeatPiping = true, Mat = true, FloorFront = true, MirrorGlass = true, Steer_Nut = true, Nut = true, MufflerRing = true,
	MufflerEnd = true, HeatShield = true, GearCap = true, Steer_Column = true, Steer_Axle = true, StandFoot = true, Gauge = true, GaugeFace = true,
	Sill = true, EngineFin = true, Shield = true, WindMount = true, GloveBox = true, Hugger = true, RearDamper = true,
	SillBlade = true, WingEdge = true, ShieldEdge = true, BellyLine = true, UnderTail = true, ScreenBase = true, TailEnd = true,
	WindowTrim = true, Lens = true, Handle = true, Emblem = true, EmblemRing = true, EmblemSun = true, LiveryLine = true,
	Wheel_Disc = true, BarFoot = true, Chrome = true, ChromeEnd = true, Slat = true, FogLamp = true, Lip = true, HoodGap = true, ScreenEdge = true, PillarD = true, RoofRail = true, Wheel_Motor = true, SideLampGlass = true, SideLampBase = true, ArmRearSlot = true, Steer_ArmSlot = true, Steer_LampArm = true, Steer_LampFin = true, ArchLip = true, HoodCrease = true, Cage = true, Seam = true, Check = true, Wheel_Spoke = true, Wheel_Cap = true,
	MatRib = true, Steer_Cable = true, LogoText = true, Steer_LogoText = true, Logo = true, LogoRing = true, LogoMark = true, Steer_Logo = true, Steer_LogoRing = true, Steer_LogoMark = true, Steer_Mount = true, Steer_GripRib = true, Steer_Rim = true, EmblemRay = true, EmblemWave = true }
local KEEP = { Tire = true, TailLamp = true, SirenBlue = true, SirenRed = true, SirenPole = true,
	Steer_LampGlass = true, LampStrip = true, LightBar = true, LensGlass = true, Steer_Bar = true }
local function worthDrawing(name, size)
	local d = { size.X, size.Y, size.Z }
	table.sort(d)
	return KEEP[name] or not SKIP[name] and d[2] >= 0.11 and d[3] >= 0.32
end

-- מצייר את הדגם. each מקבל כל חלק שנוצר
local function drawVehicle(model, id, cf, simple, each)
	lite = simple
	B.vehicles[id].draw(function(name, size, offset, color, material, shape, t, label)
		if simple and (SKIP[name] or shape == "Ball" and size.X < 0.3 or shape ~= "Wedge" and not worthDrawing(name, size)) then
			return
		end
		if material == M.Glass and not t then
			t = 0.5
		end
		local wedge = shape == "Wedge"
		local p = B.part(model, name, size, cf * offset, color, material, { shape = not wedge and shape or nil, wedge = wedge, t = t, collide = false })
		p.CanTouch = false -- לתצוגה בלבד; ההתנגשות והירי עובדים מול ה-Chassis
		p.CanQuery = false
		if p.Material == M.SmoothPlastic then -- צבע מבריק עם לכה; משטחים כהים מבריקים פחות
			p.Reflectance = wedge and 0.08 or (color == BLACK or math.max(p.Color.R, p.Color.G, p.Color.B) > 0.2) and 0.16 or 0.07
		elseif p.Material == M.Glass then
			p.Reflectance = 0.28
		end
		p.CastShadow = math.max(size.X, size.Y, size.Z) > 0.5
		if label then
			B.sign(p, label[1], label[2], label[3], nil, size.Y < 0.5 and 200 or 120) -- חד גם מקרוב
		end
		if each then
			each(p)
		end
	end)
	lite = false
end

-- חלקי תפאורה: בלי התנגשות, הכול נצבע לפי מיקום אחד
local function scenery(parent, at)
	return function(name, size, cf, color, material, shape, t)
		local wedge = shape == "Wedge"
		local p = B.part(parent, name, size, at * cf, color, material, { wedge = wedge, shape = not wedge and shape or nil, t = t, collide = false })
		p.CanQuery, p.CanTouch = false, false
		p.CastShadow = math.max(size.X, size.Y, size.Z) > 1.2
		return p
	end
end

-- מכונית אזרחית חונה: מרכב מעוקל קל, עיצוב כללי בלי יצרן
function B.civilCar(parent, at, color)
	local add = scenery(parent, at)
	local paint = function(name, ...)
		add(name, ...).Reflectance = 0.1
	end
	local glass = function(name, ...)
		add(name, ...).Reflectance = 0.3
	end
	local dark, tint = 0x15171a, 0x1c252c
	local side = surface({
		{ V(2.2, 2.72, -6.1), V(2.5, 2.98, -3.1), V(2.52, 3.08, 1.6), V(2.2, 3.08, 6.1) },
		{ V(2.35, 2.05, -6.3), V(2.7, 2.25, -3.1), V(2.72, 2.32, 1.6), V(2.38, 2.25, 6.35) },
		{ V(2.2, 0.95, -6.1), V(2.58, 0.85, -3.1), V(2.6, 0.85, 1.6), V(2.25, 1.05, 6.1) },
	})
	skin(paint, "CarSide", side, 2, 3, color, { thick = 0.05 })
	skin(paint, "CarHood", surface({ { V(0, 2.85, -6.55), V(0, 3.2, -4.8), V(0, 3.3, -2.9) }, { V(2.2, 2.72, -6.1), V(2.42, 2.9, -4.6), V(2.5, 2.99, -2.9) } }), 1, 2, color, { thick = 0.05 })
	skin(paint, "CarNose", surface({ { V(0, 2.85, -6.55), V(1.4, 2.82, -6.42), V(2.2, 2.72, -6.1) }, { V(0, 1.9, -6.8), V(1.4, 1.9, -6.7), V(2.35, 2.05, -6.3) }, { V(0, 0.9, -6.6), V(1.4, 0.9, -6.5), V(2.2, 0.95, -6.1) } }), 2, 2, color, { thick = 0.05 })
	skin(paint, "CarTrunk", surface({ { V(0, 3.32, 4.3), V(0, 3.24, 6.35) }, { V(2.48, 3.1, 4.2), V(2.2, 3.08, 6.1) } }), 1, 1, color, { thick = 0.05 })
	skin(paint, "CarTail", surface({ { V(0, 3.24, 6.35), V(2.2, 3.08, 6.1) }, { V(0, 2.2, 6.65), V(2.38, 2.25, 6.35) }, { V(0, 1, 6.4), V(2.25, 1.05, 6.1) } }), 2, 1, color, { thick = 0.05 })
	skin(paint, "CarRoof", surface({ { V(0, 4.72, -1.1), V(0, 4.8, 0.7), V(0, 4.68, 2.6) }, { V(1.78, 4.55, -1), V(1.82, 4.6, 0.7), V(1.76, 4.5, 2.5) } }), 1, 2, color, { thick = 0.06 })
	skin(glass, "CarGlass", surface({ { V(0, 4.7, -1.1), V(1.76, 4.54, -1) }, { V(0, 3.28, -3), V(2.34, 3, -2.8) } }), 1, 1, tint, { thick = 0.04 })
	skin(glass, "CarGlass", surface({ { V(0, 4.66, 2.6), V(1.74, 4.48, 2.5) }, { V(0, 3.32, 4.4), V(2.34, 3.1, 4.2) } }), 1, 1, tint, { thick = 0.04 })
	skin(glass, "CarGlass", surface({ { V(1.78, 4.54, -1), V(1.76, 4.5, 2.5) }, { V(2.44, 3, -2.8), V(2.44, 3.08, 4.2) } }), 1, 1, tint, { thick = 0.04 })
	add("CarFloor", V(4.6, 0.3, 12), C(0, 0.95, 0), dark)
	for _, s in { -1, 1 } do
		for _, l in { { V(1.78, 4.56, -1.02), V(2.44, 3.02, -2.84) }, { V(1.76, 4.52, 2.52), V(2.44, 3.1, 4.24) }, { V(1.8, 4.56, 0.8), V(2.46, 3.06, 0.95) } } do
			local a, b = V(l[1].X * s, l[1].Y, l[1].Z), V(l[2].X * s, l[2].Y, l[2].Z)
			add("CarPillar", V(0.16, 0.2, (b - a).Magnitude), B.lookAt((a + b) / 2, b), _ == 3 and dark or color)
		end
		add("CarLamp", V(1.15, 0.42, 0.12), C(s * 1.62, 2.42, -6.5) * R(0, s * -17), 0xe9eef0, M.Glass)
		add("CarTailLamp", V(1.1, 0.42, 0.12), C(s * 1.66, 2.62, 6.38) * R(0, s * 13), 0x8e1f1c, M.Glass)
		add("CarMirror", V(0.6, 0.38, 0.3), C(s * 2.72, 3.2, -2.1), color)
		for _, z in { -4, 3.95 } do
			add("CarArch", V(0.3, 2.75, 2.75), C(s * 2.54, 1.18, z), dark, nil, "Cylinder")
			add("CarTire", V(0.62, 2.3, 2.3), C(s * 2.45, 1.15, z), 0x1b1c1f, M.Rubber, "Cylinder")
			add("CarRim", V(0.66, 1.5, 1.5), C(s * 2.45, 1.15, z), 0xa9adb0, M.Metal, "Cylinder")
			add("CarHub", V(0.7, 0.5, 0.5), C(s * 2.45, 1.15, z), 0x4b4f54, M.Metal, "Cylinder")
		end
		add("CarHandle", V(0.06, 0.1, 0.6), C(s * 2.7, 2.72, 0.2), 0x4b4f54, M.Metal)
	end
	add("CarGrille", V(2.2, 0.5, 0.1), C(0, 1.75, -6.82), dark)
	for _, z in { -6.88, 6.7 } do
		add("CarPlate", V(1.7, 0.38, 0.06), C(0, z < 0 and 1.3 or 1.9, z), 0xd9b43a)
	end
	B.part(parent, "CarBody", V(5.3, 3.8, 13), at * C(0, 2.3, 0), 0xffffff, nil, { t = 1, shadow = false })
end

-- גוף סירה: דפנות שמתכנסות לחרטום, וסיפון עץ. החרטום לכיוון -Z
function B.hull(parent, at, trim)
	local add = scenery(parent, at)
	local side = surface({
		{ V(3.3, 1.5, 7.5), V(3.5, 1.6, 1), V(2.7, 1.9, -7), V(0, 2.5, -13.5) },
		{ V(3, -0.4, 7.5), V(3.1, -0.4, 1), V(1.8, -0.2, -7), V(0, 0.3, -11.8) },
	})
	skin(add, "Hull", side, 1, 5, 0xeceeed, { thick = 0.12 })
	skin(add, "HullTrim", side, 1, 3, trim, { area = { 0.14, 0.28, 0, 0.9 }, lift = 0.1, thick = 0.04 })
	skin(add, "HullDeck", surface({ { V(0, 1.4, 7.5), V(0, 1.45, 1), V(0, 1.7, -7), V(0, 2.3, -13.3) }, { V(3.3, 1.4, 7.5), V(3.5, 1.45, 1), V(2.7, 1.7, -7), V(0.02, 2.3, -13.3) } }), 1, 2, 0xb08a5c, { thick = 0.1, material = M.WoodPlanks })
	add("Transom", V(6.4, 2.1, 0.2), C(0, 0.5, 7.5), 0xeceeed)
	add("Motor", V(1.1, 2.4, 1.3), C(0, 1.4, 8.3), 0x24282c)
	for _, s in { -1, 1 } do
		add("BoatRail", V(0.12, 0.12, 9), C(s * 2.9, 2.9, -4) * R(0, s * 11), 0xc9ccd0, M.Metal)
	end
	B.part(parent, "HullBody", V(6, 2.4, 15), at * C(0, 0.3, 0), 0xffffff, nil, { t = 1, shadow = false })
end

-- תצוגה במפה: הצורה הפשוטה. הלקוח מוסיף את הפרטים כשמתקרבים
function B.displayVehicle(parent, id, cf)
	local model = B.folder(parent, "Display_" .. id, "Model")
	drawVehicle(B.folder(model, "Simple"), id, cf, true)
	model:SetAttribute("Detail", id)
	model:SetAttribute("At", cf)
	return model
end

-- לאן החלק מחובר: כידון, גלגל או שלדה
local function mountOf(spec, p)
	if WHEEL[p.Name] or string.sub(p.Name, 1, 6) == "Wheel_" then
		return "Wheel"
	end
	local spring = SUSPENSION[p.Parent.Name == "Simple" and p.Parent.Parent.Name or p.Parent.Name]
	if spring.front and spring.front[p.Name] then
		return "Front"
	elseif spring.rear and spring.rear[p.Name] then
		return "Rear"
	end
	return (spec.steer.names[p.Name] or string.sub(p.Name, 1, 6) == "Steer_") and "Steer" or "Body"
end

-- כל הפרטים של הרכב. כל שחקן מחבר אותם אצלו, ורק לרכבים שקרובים אליו
function B.vehicleDetails(parent, id, drive)
	local spec, tires = B.vehicles[id], {}
	for _, p in drive:GetChildren() do
		if p.Name == "Tire" then
			tires[p:GetAttribute("Wheel")] = p
		end
	end
	local folder = B.folder(parent, id)
	local wheel, rings = 0, {}
	drawVehicle(folder, id, C(0, 0, 0), false, function(p)
		if p.Name == "Tire" then -- הציר עצמו כבר נמצא ברכב
			wheel += 1
			p:Destroy()
			return
		end
		p.Massless = true
		p.Anchored = false
		local mount = mountOf(spec, p)
		local base = mount == "Wheel" and tires[wheel] or drive:FindFirstChild(mount)
		local weld = Instance.new("Weld")
		weld.C0 = base.CFrame:Inverse() * p.CFrame
		weld.Part1 = p
		weld.Parent = p
		p:SetAttribute("Mount", mount == "Wheel" and wheel or mount)
		-- קפיצים: כל טבעת זוזה לפי המקום שלה, 0 למעלה (מרכב) ו-1 למטה (גלגל)
		local ring = SUSPENSION[id].front and (p.Name == "Steer_Coil" or p.Name == "RearCoil" or p.Name == "Steer_Seat" or p.Name == "RearSeat")
		if ring then
			local index = rings[p.Name] or 0
			rings[p.Name] = index + 1
			p:SetAttribute("Flex", string.find(p.Name, "Coil") and 0.14 + index % 7 * 0.115 or index % 2 == 0 and 0.06 or 0.93)
		end
	end)
end

-- רכב שאפשר לנסוע בו
function B.driveVehicle(parent, id)
	local spec = B.vehicles[id]
	local model = B.folder(parent, id, "Model")
	local slick = PhysicalProperties.new(1, 0, 0, 100, 100)
	local chassis = B.part(model, "Chassis", spec.chassis or V(1.3, 1.6, 4.2), C(0, 2.2, 0), 0xffffff, nil, { t = 1, shadow = false })
	chassis.CustomPhysicalProperties = slick
	chassis.RootPriority = 100
	chassis.PivotOffset = C(0, -2.2, 0)
	model.PrimaryPart = chassis

	local function attach(p, to)
		to = to or chassis
		local weld = Instance.new("Weld")
		weld.C0 = to.CFrame:Inverse() * p.CFrame
		weld.Part0 = to
		weld.Part1 = p
		weld.Parent = p
	end
	for i, at in spec.skids or { V(0, 1, -2.4), V(0, 1, 2.3) } do -- כדורים חלקים במקום גלגלים, כדי לעלות על מדרכות
		local ball = B.part(model, "Skid" .. i, V(2, 2, 2), C(at), 0xffffff, nil, { t = 1, shape = "Ball", shadow = false })
		ball.CustomPhysicalProperties = slick
		attach(ball)
	end
	-- המרכב יושב על קפיצים: הלקוח מזיז רק את הריתוך של Body, וכל המרכב, הנהג והכידון שוקעים איתו
	local spring = SUSPENSION[id]
	local function joint(name, cf, to)
		local p = B.part(model, name, V(0.2, 0.2, 0.2), cf, 0xffffff, nil, { t = 1, collide = false, shadow = false })
		p.Massless = true
		p.CanQuery, p.CanTouch = false, false
		attach(p, to)
		p:SetAttribute("Rest", p.Weld.C0)
		return p
	end
	local body = joint("Body", chassis.CFrame, chassis)
	model:SetAttribute("Travel", spring.travel)
	-- ציר היגוי: הלקוח מסובב רק את הריתוך שלו, וכל הכידון, המזלג והגלגל פונים איתו
	local steer = B.part(model, "Steer", V(0.2, 0.2, 0.2), spec.steer.pivot, 0xffffff, nil, { t = 1, collide = false, shadow = false })
	steer.Massless = true
	attach(steer, body)
	local front, back = chassis, chassis -- ברכב כל גלגל זז לבד מול השלדה
	if spring.pivot then
		front = joint("Front", spec.steer.pivot, steer)
		local rake = math.rad(spring.rake)
		front:SetAttribute("Axis", steer.CFrame:VectorToObjectSpace(V(0, math.cos(rake), math.sin(rake))) / math.cos(rake))
		back = joint("Rear", C(0, spring.pivot[1], spring.pivot[2]), body)
	end
	for i, name in { "HandL", "HandR" } do
		local hand = Instance.new("Attachment")
		hand.Name = name
		hand.CFrame = steer.CFrame:Inverse() * C(spec.steer.hands[i])
		hand.Parent = steer
	end
	local tire
	local wheels = 0
	local simple = B.folder(model, "Simple")
	drawVehicle(simple, id, C(0, 0, 0), true, function(p)
		p.Massless = true
		if p.Name == "Tire" then
			tire = p
			wheels += 1
			local ahead = p.CFrame.Position.Z < 0
			p.Parent = model
			p:SetAttribute("Wheel", wheels)
			p:SetAttribute("Radius", p.CFrame.Position.Y) -- מרכז הגלגל בגובה הרדיוס
			p:SetAttribute("Front", ahead)
			p:SetAttribute("Center", p.CFrame.Position)
			attach(p, ahead and front or back)
			return
		end
		local mount = mountOf(spec, p)
		attach(p, mount == "Wheel" and tire or model[mount])
	end)
	local beamLight = Instance.new("SpotLight")
	beamLight.Name = "HeadLight"
	beamLight.Face = Enum.NormalId.Front
	beamLight.Range = 55
	beamLight.Angle = 65
	beamLight.Brightness = 3
	beamLight.Color = rgb(0xfff1d0)
	beamLight.Enabled = false
	beamLight.Parent = chassis
	local rear = Instance.new("Attachment")
	rear.Name = "Rear"
	rear.CFrame = C(0, -1.9, spec.chassis and 5.5 or 3)
	rear.Parent = chassis
	local spray = Instance.new("ParticleEmitter") -- מים שניתזים מהצמיג על כביש רטוב
	spray.Name = "Spray"
	spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
	spray.Color = roblox.ColorSequence.new(rgb(0xcfdcf0))
	spray.Transparency = roblox.NumberSequence.new({
		roblox.NumberSequenceKeypoint.new(0, 0.75), roblox.NumberSequenceKeypoint.new(1, 1) })
	spray.Size = roblox.NumberSequence.new({
		roblox.NumberSequenceKeypoint.new(0, 0.4), roblox.NumberSequenceKeypoint.new(1, 2.6) })
	spray.Lifetime = roblox.NumberRange.new(0.3, 0.7)
	spray.Speed = roblox.NumberRange.new(4, 8)
	spray.SpreadAngle = roblox.Vector2.new(25, 25)
	spray.Acceleration = V(0, -12, 0)
	spray.Rate = 45
	spray.Enabled = false
	spray.Parent = rear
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
		attach(s, body)
	end
	seat("VehicleSeat", "DriverSeat", spec.driver or C(0, spec.seat - 0.1, spec.passenger and 0.7 or 0.6))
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
	drive.MaxForce = spec.chassis and 90000 or 12000
	drive.Parent = chassis

	B.prompt(chassis, "ride", nil, "לעלות", 0)
	local space = spec.chassis or V(4, 4, 8)
	model:SetAttribute("Space", V(space.X + 1, 4, space.Z + 1))
	model:SetAttribute("Car", spec.chassis ~= nil)
	model:SetAttribute("Detail", id)
	model:SetAttribute("Wheels", wheels) -- הלקוח מחכה שכולם יגיעו לפני שהוא מוסיף פרטים
	return model
end

------------------------------------------------------------------ קסדה
-- קסדה מלאה סביב הראשית (מרכז הראש), הפנים ל--Z. השרת מרתך אותה לראש וצובע את Paint ואת Accent
function B.helmet(parent)
	local model = B.folder(parent, "Helmet", "Model")
	local function add(name, size, cf, color, material, shape)
		local p = B.part(model, name, size, cf, color, material, { shape = shape, collide = false })
		p.Anchored, p.Massless, p.CanQuery, p.CanTouch = false, true, false, false
		p.CastShadow = shape == "Ball" -- הצל של הכיפה מספיק
		p.Reflectance = (name == "Paint" or name == "Accent") and 0.12 or name == "Visor" and 0.3 or 0
		return p
	end
	-- קשת אופקית של מקטעים סביב הפנים
	local function band(name, y, r, from, to, n, h, thick, color, material, tilt)
		local step = (to - from) / n
		for i = 0, n - 1 do
			local a = from + (i + 0.5) * step
			add(name, V(2 * r * math.tan(math.rad(step / 2)) + 0.03, h, thick), C(0, y, 0) * R(0, a) * C(0, 0, -r) * R(tilt or 0), color, material)
		end
	end
	-- קשת מלפנים לאחור מעל הראש
	local function arch(name, x, r, from, to, n, w, thick, color)
		local step = (to - from) / n
		for i = 0, n - 1 do
			local a = from + (i + 0.5) * step
			add(name, V(w, thick, 2 * r * math.tan(math.rad(step / 2)) + 0.02), C(x, 0.12, 0) * R(-a) * C(0, r, 0), color)
		end
	end
	add("Paint", V(1.66, 1.66, 1.66), C(0, 0.12, 0), 0x15171b, nil, "Ball")
	add("Paint", V(1.5, 1.5, 1.5), C(0, 0.06, 0.12), 0x15171b, nil, "Ball")
	-- מגן פנים כהה ומבריק, עם מסגרת גומי
	band("Rubber", 0.14, 0.785, -74, 74, 12, 0.62, 0.05, 0x0a0b0d, M.Rubber)
	band("Visor", 0.15, 0.815, -68, 68, 12, 0.5, 0.05, 0x1a2430, nil, -4)
	-- סנטר בולט עם פתחי אוויר
	band("Paint", -0.34, 0.82, -78, 78, 12, 0.42, 0.16, 0x15171b)
	band("Paint", -0.56, 0.78, -66, 66, 10, 0.12, 0.2, 0x15171b)
	band("Accent", -0.17, 0.9, -46, 46, 8, 0.05, 0.03, 0xd8dce0)
	for _, s in { -1, 1 } do
		add("Vent", V(0.22, 0.08, 0.04), C(0, -0.36, 0) * R(0, s * 14) * C(0, 0, -0.905) * R(0, 0, s * 12), 0x08090a)
		add("Vent", V(0.16, 0.05, 0.2), C(s * 0.24, 0.87, -0.32) * R(-24), 0x08090a)
		add("Hinge", V(0.07, 0.3, 0.3), C(s * 0.815, 0.15, -0.08), 0x2b2e33, M.Metal, "Cylinder")
		add("HingeCap", V(0.09, 0.14, 0.14), C(s * 0.815, 0.15, -0.08), 0xb7bcc4, M.Metal, "Cylinder")
		arch("Accent", s * 0.2, 0.815, -30, 104, 11, 0.07, 0.03, 0xd8dce0)
		add("Strap", V(0.05, 0.4, 0.16), C(s * 0.5, -0.66, 0.02) * R(0, 0, s * 22), 0x111215, M.Fabric)
	end
	add("Spoiler", V(0.62, 0.05, 0.3), C(0, 0.62, 0.68) * R(-22), 0x0f1013)
	band("Rubber", -0.56, 0.62, 90, 270, 10, 0.1, 0.1, 0x0a0b0d, M.Rubber)
	return model
end

------------------------------------------------------------------ מדי משטרה
-- כל חלק שייך לאיבר (Limb) ומצויר סביב המרכז שלו, במידות של דמות רובלוקס רגילה. השרת מתאים לגודל של כל דמות.
B.limbs = {
	Head = V(1.2, 1.2, 1.2), UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1),
	UpperArm = V(1, 1.17, 1), LowerArm = V(1, 1.05, 1), UpperLeg = V(1, 1.22, 1), LowerLeg = V(1, 1.19, 1), Foot = V(1, 0.3, 1),
}
function B.uniform(parent)
	local model = B.folder(parent, "PoliceUniform", "Model")
	local vest, cloth, black, silver, lime = 0x161d2b, 0x1c2a4a, 0x0e0f12, 0xdfe5ea, 0xc7e23a
	local limb
	local function add(name, size, cf, color, material, shape, word)
		local p = B.part(model, name, size, cf, color, material, { shape = shape, collide = false, shadow = false })
		p.Anchored, p.Massless, p.CanQuery, p.CanTouch = false, true, false, false
		p:SetAttribute("Limb", limb)
		if word then
			B.sign(p, word[1], word[2], word[3], nil, 160)
		end
		return p
	end

	limb = "Head" -- כובע מצחייה
	local up = R(0, 0, 90)
	add("Cap", V(0.3, 1.36, 1.36), C(0, 0.56, 0) * up, cloth, M.Fabric, "Cylinder")
	add("CapBand", V(0.17, 1.4, 1.4), C(0, 0.5, 0) * up, black, M.Fabric, "Cylinder")
	add("CapPiping", V(0.04, 1.44, 1.44), C(0, 0.6, 0) * up, silver, nil, "Cylinder")
	add("CheckBand", V(0.14, 1.425, 1.425), C(0, 0.5, 0) * up, 0xf2f5f8, nil, "Cylinder")
	for i = 0, 23 do -- פס משבצות כחול לבן מסביב
		add("Check", V(0.185, 0.07, 0.03), C(0, 0.465 + i % 2 * 0.07, 0) * R(0, i * 15) * C(0, 0, -0.715), 0x2456b8)
	end
	add("CapCord", V(1.02, 0.05, 0.05), C(0, 0.42, -0.66), 0xf2b632, M.Metal, "Cylinder")
	for _, s in { -1, 1 } do
		add("CapButton", V(0.09, 0.09, 0.09), C(s * 0.5, 0.42, -0.6), 0xf2b632, M.Metal, "Ball")
	end
	add("Earpiece", V(0.08, 0.16, 0.14), C(0.62, 0.02, 0.02), black)
	for i = 0, 3 do
		add("EarCable", V(0.05, 0.14, 0.05), C(0.62, -0.12 - i * 0.12, 0.1 + i * 0.05) * R(20), 0xd8dce0, M.Rubber)
	end
	add("CapTop", V(0.12, 1.66, 1.66), C(0, 0.75, -0.04) * R(5) * up, cloth, M.Fabric, "Cylinder")
	add("CapTop", V(0.08, 1.5, 1.5), C(0, 0.83, -0.04) * R(5) * up, cloth, M.Fabric, "Cylinder")
	add("Brim", V(0.05, 1.2, 1.2), C(0, 0.4, -0.38) * R(-14) * up, black, nil, "Cylinder").Reflectance = 0.12
	emblem(add, C(0, 0.63, -0.75) * R(0, 90), 0.27)

	limb = "UpperTorso" -- אפוד על חולצה תכלת
	add("Collar", V(1.1, 0.14, 0.94), C(0, 0.8, 0), 0x86aede, M.Fabric)
	add("Tie", V(0.2, 0.2, 0.04), C(0, 0.72, -0.5), black, M.Fabric)
	add("Vest", V(2.1, 1.22, 1.2), C(0, -0.15, 0), vest, M.Fabric)
	for _, s in { -1, 1 } do
		add("Strap", V(0.46, 0.42, 1.18), C(s * 0.56, 0.62, 0), vest, M.Fabric)
		add("Epaulette", V(0.3, 0.05, 0.62), C(s * 0.84, 0.82, 0), cloth, M.Fabric)
		for i = -1, 1 do
			add("Rank", V(0.24, 0.03, 0.06), C(s * 0.84, 0.855, i * 0.12), 0xf2b632, M.Metal)
		end
		add("Side", V(0.03, 0.5, 0.7), C(s * 1.06, -0.05, 0), black, M.Fabric)
	end
	add("Stripe", V(2.12, 0.2, 1.22), C(0, -0.2, 0), lime)
	add("ReflectBand", V(2.13, 0.14, 1.23), C(0, -0.2, 0), 0xf4f7fa, M.Metal)
	for i = 0, 13 do -- משבצות מחזירות אור, מלפנים ומאחור
		for _, z in { -0.615, 0.615 } do
			add("Reflect", V(0.151, 0.07, 0.02), C(-0.98 + i * 0.151, -0.235 + i % 2 * 0.07, z), 0x2456b8)
		end
	end
	for i = 0, 1 do -- רצועות תפירה לציוד
		add("Webbing", V(2.12, 0.05, 1.21), C(0, -0.62 - i * 0.1, 0), 0x2a3346, M.Fabric)
	end
	add("Zip", V(0.05, 0.5, 0.03), C(0, 0.46, -0.61), silver, M.Metal)
	add("DragHandle", V(0.6, 0.12, 0.12), C(0, 0.52, 0.64), black, M.Fabric)
	add("BackUnit", V(1.1, 0.2, 0.03), C(0, -0.47, 0.62), lime, nil, nil, { "EILAT CITY", 0x15171b, "Back" })
	add("FrontPlate", V(1.24, 0.3, 0.04), C(0, 0.09, -0.61), black, M.Fabric, nil, { "משטרה", 0xffffff, "Front" })
	add("BackPlate", V(1.72, 0.46, 0.04), C(0, 0.14, 0.61), black, M.Fabric, nil, { "משטרה", 0xffffff, "Back" })
	emblem(add, C(-0.5, 0.45, -0.61) * R(0, 90), 0.24)
	add("NameStrip", V(0.44, 0.12, 0.04), C(0.52, 0.42, -0.61), 0xf2b632, M.Metal)
	for i = 0, 3 do -- אותות
		add("Ribbon", V(0.1, 0.07, 0.03), C(0.36 + i * 0.105, 0.53, -0.61), ({ 0xc8303a, 0x2f8f4e, 0xf2c21c, 0x2456b8 })[i + 1])
	end
	for i = 0, 4 do -- כבל מהמכשיר למיקרופון
		add("RadioCable", V(0.16, 0.05, 0.05), C(0.84 - i * 0.055, 0.44 + i * 0.05, -0.68 + i * 0.008) * R(0, 0, i % 2 == 0 and 50 or -30), 0x1c1e22, M.Rubber, "Cylinder")
	end
	for i = -1, 1 do
		add("Pouch", V(0.44, 0.38, 0.18), C(i * 0.5, -0.53, -0.67), cloth, M.Fabric)
		add("PouchFlap", V(0.47, 0.13, 0.2), C(i * 0.5, -0.38, -0.68), black, M.Fabric)
		add("PouchSnap", V(0.03, 0.06, 0.06), C(i * 0.5, -0.38, -0.79) * R(0, 90), silver, M.Metal, "Cylinder")
	end
	add("Radio", V(0.24, 0.44, 0.18), C(0.86, 0.2, -0.68), black)
	add("RadioScreen", V(0.14, 0.1, 0.02), C(0.86, 0.29, -0.78), 0x4fd0a0, M.Neon)
	add("Antenna", V(0.5, 0.05, 0.05), C(0.94, 0.64, -0.68) * up, black, nil, "Cylinder")
	add("Mic", V(0.17, 0.2, 0.12), C(0.56, 0.7, -0.63), black)
	add("BodyCam", V(0.2, 0.28, 0.1), C(-0.86, 0.12, -0.65), black)
	add("CamLens", V(0.04, 0.11, 0.11), C(-0.86, 0.17, -0.71) * R(0, 90), 0x35506e, M.Glass, "Cylinder")
	add("CamLight", V(0.03, 0.03, 0.02), C(-0.8, 0.05, -0.705), 0xff3030, M.Neon)

	limb = "LowerTorso" -- חגורת ציוד
	add("Belt", V(2.1, 0.22, 1.1), C(0, 0.06, 0), black, M.Leather)
	add("Buckle", V(0.34, 0.25, 0.05), C(0, 0.06, -0.57), silver, M.Metal)
	add("CuffPouch", V(0.34, 0.28, 0.16), C(-0.55, 0.05, 0.62), black, M.Leather)
	for _, s in { -1, 1 } do -- אזיקים מתכתיים
		for i = 0, 7 do
			add("CuffRing", V(0.1, 0.035, 0.035), C(-0.55 + s * 0.1, 0.05, 0.71) * R(0, 0, i * 45) * C(0, 0.1, 0), silver, M.Metal, "Cylinder")
		end
	end
	add("Baton", V(1.25, 0.13, 0.13), C(-1.12, -0.42, 0.22) * R(12) * up, 0x111317, M.Rubber, "Cylinder")
	add("BatonGrip", V(0.34, 0.16, 0.16), C(-1.12, 0.12, 0.335) * R(12) * up, 0x2a2d33, M.Rubber, "Cylinder")
	add("Spray", V(0.36, 0.17, 0.17), C(0.62, 0.1, -0.62) * up, 0x2a2d33, M.Metal, "Cylinder")
	add("SprayTop", V(0.07, 0.13, 0.13), C(0.62, 0.3, -0.62) * up, 0xe5342b, nil, "Cylinder")
	add("Keys", V(0.05, 0.24, 0.12), C(1.08, -0.1, -0.3), 0xd9b24a, M.Metal)
	for i = -3, 3 do
		if i ~= 0 then
			add("BeltLoop", V(0.09, 0.27, 1.13), C(i * 0.31, 0.06, 0), 0x23262c, M.Leather)
		end
	end
	add("Torch", V(0.46, 0.13, 0.13), C(-1.1, 0, -0.2) * up, 0x23262c, M.Metal, "Cylinder")
	add("TorchHead", V(0.12, 0.18, 0.18), C(-1.1, 0.25, -0.2) * up, 0x23262c, M.Metal, "Cylinder")

	for _, side in { "Left", "Right" } do
		local s = side == "Left" and -1 or 1
		limb = side .. "UpperArm" -- שרוול קצר עם תג
		add("Cuff", V(1.07, 0.12, 1.07), C(0, -0.42, 0), cloth, M.Fabric)
		add("CuffPiping", V(1.08, 0.035, 1.08), C(0, -0.35, 0), 0xf2b632, M.Fabric)
		add("ArmText", V(0.03, 0.15, 0.6), C(s * 0.515, 0.42, 0), cloth, M.Fabric, nil, { "משטרה", 0xf2b632, s > 0 and "Right" or "Left" })
		for i = 0, 1 do -- דרגה
			for _, k in { -1, 1 } do
				add("Chevron", V(0.03, 0.055, 0.24), C(s * 0.52, -0.2 - i * 0.075, k * 0.09) * R(k * 28), 0xf2b632, M.Metal)
			end
		end
		emblem(add, C(s * 0.51, 0.08, 0) * R(0, s > 0 and 0 or 180), 0.46)
		limb = side .. "LowerArm"
		add("Glove", V(1.06, 0.16, 1.06), C(0, -0.44, 0), black, M.Leather)
		add("GloveStrap", V(1.08, 0.06, 1.08), C(0, -0.38, 0), 0x3a4048, M.Fabric)
		if s < 0 then
			add("Watch", V(1.08, 0.14, 1.08), C(0, -0.22, 0), 0x2a2d33, M.Rubber)
			add("WatchFace", V(0.04, 0.24, 0.24), C(-0.55, -0.22, 0), 0x4fb4e0, M.Neon, "Cylinder")
		end
		limb = side .. "UpperLeg"
		add("LegStripe", V(0.03, 1.2, 0.13), C(s * 0.505, 0, 0), 0x86aede, M.Fabric)
		add("CargoPocket", V(0.1, 0.4, 0.52), C(s * 0.52, -0.2, 0), 0x24345a, M.Fabric)
		add("CargoFlap", V(0.12, 0.1, 0.55), C(s * 0.52, -0.03, 0), cloth, M.Fabric)
		if s > 0 then
			add("Holster", V(0.2, 0.56, 0.4), C(0.62, 0.22, -0.06), black, M.Leather)
			add("PistolGrip", V(0.13, 0.26, 0.17), C(0.64, 0.58, 0.05) * R(14), 0x23262c)
			add("ThighStrap", V(1.06, 0.1, 1.06), C(0, 0.1, 0), black, M.Fabric)
		end
		add("Seam", V(0.03, 1.1, 0.02), C(0, 0, -0.505), 0x111c35, M.Fabric)
		limb = side .. "LowerLeg" -- מגן ברך ומגפיים גבוהים
		add("KneePad", V(0.76, 0.42, 0.14), C(0, 0.36, -0.54), 0x15171b, M.Rubber)
		add("KneeCap", V(0.5, 0.24, 0.08), C(0, 0.37, -0.62), 0x2f343c)
		add("KneeStrap", V(1.05, 0.09, 1.05), C(0, 0.36, 0), black, M.Fabric)
		add("Boot", V(1.08, 0.66, 1.08), C(0, -0.28, 0), black, M.Leather)
		add("BootTop", V(1.11, 0.1, 1.11), C(0, 0.06, 0), 0x23262c, M.Leather)
		for i = 0, 3 do
			add("Lace", V(0.42, 0.04, 0.03), C(0, -0.48 + i * 0.14, -0.55), 0x4a4f58, M.Fabric)
		end
		limb = side .. "Foot"
		add("Shoe", V(1.08, 0.28, 1.2), C(0, 0.02, -0.06), black, M.Leather)
		add("ToeCap", V(1.1, 0.2, 0.34), C(0, 0.03, -0.52), 0x24272d, M.Leather).Reflectance = 0.1
		add("Sole", V(1.12, 0.09, 1.28), C(0, -0.12, -0.07), 0x2a2d33, M.Rubber)
	end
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
		local wedge = shape == "Wedge"
		local p = B.part(tool, partName, size, offset, color, material, { shape = not wedge and shape or nil, wedge = wedge, collide = false })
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

-- הנשקים. הידית קודם, הקנה לכיוון -Z, וקו הקנה בערך חצי סטאד מעל הידית
local STEEL, BLACK, GRAPHITE, RUBBER, BRASS = 0x5a6069, 0x17181b, 0x2a2d33, 0x1d1e21, 0xc9a24a

-- ידית, הדק ושמורת הדק: אותו מבנה בכל הנשקים
local function gunGrip(add, color)
	add("Handle", V(0.2, 0.72, 0.34), C(0, 0, 0) * R(-12), color)
	for _, s in { -1, 1 } do
		tube(add, "GripEdge", C(0, 0, 0) * R(-12) * V(0, -0.35, s * 0.17), C(0, 0, 0) * R(-12) * V(0, 0.34, s * 0.17), 0.2, color, M.SmoothPlastic)
		for i = 0, 5 do -- חריצים לאחיזה
			add("GripLine", V(0.012, 0.03, 0.27), C(0, 0, 0) * R(-12) * C(s * 0.102, -0.26 + i * 0.09, 0), 0x3a3e45, M.Rubber)
		end
	end
	local loop = { V(0, 0.3, -0.66), V(0, 0.08, -0.62), V(0, 0.02, -0.5), V(0, 0.04, -0.22) }
	for i = 1, 3 do
		tube(add, "Guard", loop[i], loop[i + 1], 0.055, color, M.Metal)
	end
	tube(add, "Trigger", V(0, 0.32, -0.36), V(0, 0.18, -0.42), 0.06, STEEL)
	tube(add, "Trigger", V(0, 0.18, -0.42), V(0, 0.1, -0.38), 0.05, STEEL)
end
-- מסילה עליונה עם שיניים
local function rail(add, y, z0, z1)
	add("Rail", V(0.16, 0.04, z1 - z0), C(0, y, (z0 + z1) / 2), GRAPHITE, M.Metal)
	local n = math.floor((z1 - z0) / 0.12)
	for i = 0, n - 1 do
		add("RailTooth", V(0.2, 0.035, 0.06), C(0, y + 0.035, z0 + 0.06 + i * 0.12), GRAPHITE, M.Metal)
	end
end
-- כוונת נקודה אדומה
local function redDot(add, y, z)
	add("SightBase", V(0.18, 0.07, 0.36), C(0, y, z), BLACK, M.Metal)
	for _, s in { -1, 1 } do
		add("SightFrame", V(0.03, 0.26, 0.16), C(s * 0.115, y + 0.16, z - 0.06), BLACK, M.Metal)
	end
	add("SightFrame", V(0.26, 0.03, 0.16), C(0, y + 0.29, z - 0.06), BLACK, M.Metal)
	add("SightDot", V(0.03, 0.03, 0.02), C(0, y + 0.16, z - 0.06), 0xff3030, M.Neon)
end
-- מחסנית מעוקלת
local function curvedMag(add, z, len, bend, color)
	local a, b, c = V(0, 0.34, z), V(0, 0.34 - len * 0.5, z - bend * 0.2), V(0, 0.34 - len, z - bend)
	for i = 0, 4 do
		rbeam(add, "Mag", curve(a, b, c, i / 5), curve(a, b, c, (i + 1.1) / 5), 0.15, 0.36, color, M.Metal, V(1, 0, 0))
	end
	for i = 1, 3 do
		local p = curve(a, b, c, i / 4)
		add("MagRib", V(0.17, 0.03, 0.3), C(p), GRAPHITE, M.Metal)
	end
	add("MagBase", V(0.2, 0.07, 0.42), C(c), RUBBER)
end

B.weapons = {
	bat = function(add)
		local wood, dark = 0xb9834b, 0x6e3f1f
		add("Handle", V(0.9, 0.2, 0.2), C(0, 0, 0) * R(0, 90, 0), RUBBER, M.Fabric, "Cylinder")
		for i = 0, 7 do -- סרט אחיזה מלופף
			tube(add, "Tape", V(0, 0, 0.42 - i * 0.12), V(0, 0, 0.38 - i * 0.12), 0.22, 0x33373e, M.Fabric)
		end
		tube(add, "Knob", V(0, 0, 0.45), V(0, 0, 0.55), 0.32, wood, M.Wood)
		add("KnobEnd", V(0.3, 0.3, 0.14), C(0, 0, 0.55), wood, M.Wood, "Ball")
		local profile = { { 0.45, 0.2 }, { 0.8, 0.22 }, { 1.1, 0.26 }, { 1.4, 0.31 }, { 1.7, 0.36 }, { 2, 0.4 }, { 2.9, 0.43 }, { 3.15, 0.41 } }
		for i = 1, #profile - 1 do
			tube(add, i == 6 and "Barrel" or "Shaft", V(0, 0, -profile[i][1]), V(0, 0, -profile[i + 1][1]), (profile[i][2] + profile[i + 1][2]) / 2, wood, M.Wood)
		end
		add("Tip", V(0.41, 0.41, 0.3), C(0, 0, -3.13), wood, M.Wood, "Ball")
		for _, z in { 2.05, 2.2, 2.75 } do
			tube(add, "Band", V(0, 0, -z), V(0, 0, -z - 0.05), 0.435, dark, M.SmoothPlastic)
		end
	end,

	pistol = function(add)
		gunGrip(add, BLACK)
		add("MagBase", V(0.23, 0.08, 0.42), C(0, 0, 0) * R(-12) * C(0, -0.39, -0.01), GRAPHITE)
		rbeam(add, "Frame", V(0, 0.36, 0.2), V(0, 0.36, -0.98), 0.2, 0.14, BLACK)
		rbeam(add, "Slide", V(0, 0.52, 0.26), V(0, 0.52, -1.06), 0.24, 0.24, STEEL, M.Metal)
		add("SlideTop", V(0.13, 0.03, 1.28), C(0, 0.645, -0.4), GRAPHITE, M.Metal)
		for _, s in { -1, 1 } do
			for i = 0, 5 do
				add("Serration", V(0.015, 0.17, 0.025), C(s * 0.121, 0.52, 0.18 - i * 0.055) * R(12), BLACK, M.Metal)
			end
			for i = 0, 2 do
				add("Serration", V(0.015, 0.17, 0.025), C(s * 0.121, 0.52, -0.82 - i * 0.055) * R(12), BLACK, M.Metal)
			end
			add("RearSight", V(0.05, 0.07, 0.07), C(s * 0.055, 0.69, 0.16), BLACK, M.Metal)
			add("SightDot", V(0.025, 0.025, 0.01), C(s * 0.055, 0.7, 0.2), 0x54e08a, M.Neon)
		end
		add("Port", V(0.02, 0.1, 0.3), C(0.118, 0.57, -0.3), BRASS, M.Metal)
		add("Sight", V(0.05, 0.08, 0.09), C(0, 0.69, -0.96), BLACK, M.Metal)
		add("SightDot", V(0.03, 0.03, 0.01), C(0, 0.7, -0.91), 0xff7a1a, M.Neon)
		tube(add, "Barrel", V(0, 0.53, -1.04), V(0, 0.53, -1.13), 0.13, 0x8b9096)
		tube(add, "Bore", V(0, 0.53, -1.1), V(0, 0.53, -1.135), 0.08, 0x050506, M.SmoothPlastic)
		tube(add, "Rod", V(0, 0.4, -0.95), V(0, 0.4, -1.08), 0.07, GRAPHITE)
		tube(add, "Hammer", V(0, 0.46, 0.27), V(0, 0.58, 0.34), 0.07, STEEL)
		add("Lever", V(0.26, 0.05, 0.2), C(0, 0.39, -0.12), GRAPHITE, M.Metal)
		tube(add, "Pin", V(-0.112, 0.33, -0.5), V(0.112, 0.33, -0.5), 0.05, STEEL)
	end,

	smg = function(add)
		gunGrip(add, BLACK)
		rbeam(add, "Body", V(0, 0.56, 0.5), V(0, 0.56, -1.15), 0.28, 0.4, GRAPHITE, M.Metal)
		add("Lower", V(0.24, 0.16, 0.95), C(0, 0.34, -0.3), BLACK)
		rail(add, 0.77, -1.1, 0.42)
		redDot(add, 0.86, -0.35)
		curvedMag(add, -0.88, 1.05, 0.22, BLACK)
		add("MagWell", V(0.25, 0.26, 0.44), C(0, 0.32, -0.87), BLACK)
		-- מגן קנה מחורר
		tube(add, "Shroud", V(0, 0.56, -1.12), V(0, 0.56, -1.85), 0.3, BLACK)
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				tube(add, "ShroudHole", V(s * 0.13, 0.56, -1.25 - i * 0.16), V(s * 0.155, 0.56, -1.25 - i * 0.16), 0.09, 0x050506, M.SmoothPlastic)
			end
			tube(add, "Stock", V(s * 0.1, 0.62, 0.48), V(s * 0.1, 0.62, 1.32), 0.07, STEEL)
			for i = 0, 3 do
				add("SideLine", V(0.015, 0.03, 0.5), C(s * 0.142, 0.66 - i * 0.055, 0.1), BLACK, M.Metal)
			end
		end
		rbeam(add, "StockPad", V(0, 0.76, 1.35), V(0, 0.2, 1.42), 0.26, 0.12, RUBBER, M.Rubber, V(1, 0, 0))
		tube(add, "Barrel", V(0, 0.56, -1.84), V(0, 0.56, -2.05), 0.15, STEEL)
		tube(add, "Bore", V(0, 0.56, -2.02), V(0, 0.56, -2.055), 0.09, 0x050506, M.SmoothPlastic)
		add("Port", V(0.02, 0.12, 0.34), C(0.142, 0.6, -0.45), BRASS, M.Metal)
		tube(add, "Bolt", V(-0.14, 0.66, -0.75), V(-0.28, 0.66, -0.75), 0.07, STEEL)
		tube(add, "ForeGrip", V(0, 0.42, -1.45), V(0, -0.06, -1.4), 0.17, RUBBER, M.Rubber)
	end,

	shotgun = function(add)
		local wood = 0x7a4a26
		gunGrip(add, wood)
		rbeam(add, "Body", V(0, 0.54, 0.42), V(0, 0.54, -0.95), 0.26, 0.42, GRAPHITE, M.Metal)
		add("Port", V(0.02, 0.15, 0.42), C(0.132, 0.58, -0.45), BLACK, M.Metal)
		add("Shell", V(0.022, 0.1, 0.2), C(0.134, 0.58, -0.45), 0xb3161b)
		tube(add, "Barrel", V(0, 0.64, -0.9), V(0, 0.64, -3.15), 0.17, STEEL)
		tube(add, "Bore", V(0, 0.64, -3.12), V(0, 0.64, -3.155), 0.12, 0x050506, M.SmoothPlastic)
		tube(add, "Tube", V(0, 0.44, -0.9), V(0, 0.44, -2.85), 0.17, GRAPHITE)
		tube(add, "TubeCap", V(0, 0.44, -2.83), V(0, 0.44, -2.95), 0.2, BLACK)
		add("Band", V(0.1, 0.34, 0.09), C(0, 0.54, -2.7), BLACK, M.Metal)
		add("RibTop", V(0.05, 0.03, 2.1), C(0, 0.74, -2.05), BLACK, M.Metal)
		add("SightDot", V(0.05, 0.05, 0.05), C(0, 0.78, -3.05), 0xff7a1a, M.Neon, "Ball")
		tube(add, "Pump", V(0, 0.44, -1.35), V(0, 0.44, -2.15), 0.3, wood, M.Wood)
		for i = 0, 7 do
			tube(add, "PumpRib", V(0, 0.44, -1.43 - i * 0.09), V(0, 0.44, -1.46 - i * 0.09), 0.32, 0x54301a, M.Wood)
		end
		rbeam(add, "Stock", V(0, 0.48, 0.36), V(0, 0.36, 0.9), 0.2, 0.3, wood, M.Wood)
		rbeam(add, "Stock", V(0, 0.37, 0.82), V(0, 0.28, 1.63), 0.23, 0.4, wood, M.Wood)
		rbeam(add, "Stock", V(0, 0.26, 0.98), V(0, 0.1, 1.63), 0.23, 0.36, wood, M.Wood)
		rbeam(add, "StockPad", V(0, 0.52, 1.62), V(0, -0.08, 1.67), 0.25, 0.12, RUBBER, M.Rubber, V(1, 0, 0))
		for i = 0, 4 do -- כדורים רזרביים בצד הקת
			local z = 0.72 + i * 0.13
			tube(add, "Spare", V(-0.15, 0.22 - i * 0.02, z), V(-0.15, 0.44 - i * 0.02, z), 0.1, 0xb3161b, M.SmoothPlastic)
			tube(add, "SpareCap", V(-0.15, 0.43 - i * 0.02, z), V(-0.15, 0.5 - i * 0.02, z), 0.105, BRASS)
		end
		add("SpareStrap", V(0.03, 0.12, 0.7), C(-0.13, 0.3, 0.98) * R(-8), RUBBER, M.Fabric)
	end,

	rifle = function(add)
		local tan, tanDark = 0x9a8760, 0x77684a
		gunGrip(add, tanDark)
		rbeam(add, "Body", V(0, 0.6, 0.45), V(0, 0.6, -1.1), 0.26, 0.3, tan, M.Metal)
		rbeam(add, "Lower", V(0, 0.4, 0.38), V(0, 0.4, -1), 0.23, 0.2, tan, M.Metal)
		add("MagWell", V(0.25, 0.34, 0.5), C(0, 0.32, -0.88), tan, M.Metal)
		curvedMag(add, -0.88, 1.05, 0.32, BLACK)
		rail(add, 0.77, -2.35, 0.4)
		redDot(add, 0.86, -0.45)
		-- מגן יד עם חריצי אוורור
		rbeam(add, "HandGuard", V(0, 0.58, -1.08), V(0, 0.58, -2.4), 0.29, 0.31, tan, M.Metal)
		for _, s in { -1, 1 } do
			for i = 0, 4 do
				rbeam(add, "Slot", V(s * 0.142, 0.6, -1.22 - i * 0.23), V(s * 0.142, 0.6, -1.37 - i * 0.23), 0.02, 0.09, 0x0b0c0e)
			end
			tube(add, "Pin", V(s * 0.1, 0.4, -0.52), V(s * 0.125, 0.4, -0.52), 0.06, BLACK)
			tube(add, "Pin", V(s * 0.1, 0.42, 0.2), V(s * 0.125, 0.42, 0.2), 0.06, BLACK)
		end
		add("Port", V(0.02, 0.13, 0.4), C(0.13, 0.62, -0.5), BLACK, M.Metal)
		add("PortShell", V(0.022, 0.06, 0.24), C(0.132, 0.62, -0.5), BRASS, M.Metal)
		add("Charge", V(0.24, 0.05, 0.12), C(0, 0.72, 0.46), BLACK, M.Metal)
		tube(add, "Barrel", V(0, 0.6, -2.38), V(0, 0.6, -3.05), 0.12, BLACK)
		add("GasBlock", V(0.16, 0.24, 0.16), C(0, 0.64, -2.55), BLACK, M.Metal)
		tube(add, "Brake", V(0, 0.6, -3), V(0, 0.6, -3.28), 0.18, BLACK)
		for i = 0, 2 do
			tube(add, "BrakeSlot", V(0, 0.6, -3.06 - i * 0.07), V(0, 0.6, -3.09 - i * 0.07), 0.185, STEEL)
		end
		tube(add, "Bore", V(0, 0.6, -3.25), V(0, 0.6, -3.285), 0.1, 0x050506, M.SmoothPlastic)
		tube(add, "ForeGrip", V(0, 0.44, -1.72), V(0, 0.02, -1.62), 0.17, tanDark, M.Rubber)
		-- קת מתכווננת
		tube(add, "Buffer", V(0, 0.56, 0.44), V(0, 0.56, 1.25), 0.18, BLACK)
		rbeam(add, "Stock", V(0, 0.58, 0.75), V(0, 0.56, 1.5), 0.22, 0.28, tan)
		rbeam(add, "StockLow", V(0, 0.4, 0.85), V(0, 0.14, 1.46), 0.16, 0.13, tan)
		rbeam(add, "StockPad", V(0, 0.76, 1.52), V(0, 0.02, 1.52), 0.24, 0.12, RUBBER, M.Rubber, V(1, 0, 0))
	end,

	sniper = function(add)
		local green = 0x4b5540
		gunGrip(add, BLACK)
		rbeam(add, "Body", V(0, 0.62, 0.5), V(0, 0.62, -1.2), 0.25, 0.26, BLACK, M.Metal)
		rbeam(add, "Chassis", V(0, 0.42, 0.45), V(0, 0.42, -2.2), 0.28, 0.24, green)
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				rbeam(add, "Slot", V(s * 0.138, 0.43, -1.3 - i * 0.22), V(s * 0.138, 0.43, -1.42 - i * 0.22), 0.02, 0.09, 0x0b0c0e)
			end
			-- רגליות מקופלות לאורך הקנה
			tube(add, "Bipod", V(s * 0.13, 0.27, -2.05), V(s * 0.09, 0.3, -3.1), 0.07, STEEL)
			tube(add, "BipodFoot", V(s * 0.09, 0.3, -3.08), V(s * 0.09, 0.3, -3.2), 0.1, RUBBER, M.Rubber)
		end
		add("BipodBase", V(0.32, 0.1, 0.16), C(0, 0.27, -2.05), BLACK, M.Metal)
		rbeam(add, "Mag", V(0, 0.34, -0.85), V(0, -0.12, -0.88), 0.18, 0.44, BLACK, M.Metal, V(1, 0, 0))
		add("MagBase", V(0.22, 0.06, 0.48), C(0, -0.14, -0.88), RUBBER)
		-- קנה כבד עם חריצים ובלם לוע
		tube(add, "Barrel", V(0, 0.64, -1.18), V(0, 0.64, -4.1), 0.17, GRAPHITE)
		for i = 0, 4 do
			local a = math.rad(i * 45)
			tube(add, "Flute", V(math.cos(a) * 0.08, 0.64 + math.sin(a) * 0.08, -2.3), V(math.cos(a) * 0.08, 0.64 + math.sin(a) * 0.08, -3.8), 0.03, BLACK)
		end
		add("Brake", V(0.3, 0.2, 0.34), C(0, 0.64, -4.2), BLACK, M.Metal)
		for i = 0, 1 do
			add("BrakeSlot", V(0.31, 0.1, 0.06), C(0, 0.64, -4.13 - i * 0.13), 0x050506)
		end
		tube(add, "Bore", V(0, 0.64, -4.34), V(0, 0.64, -4.375), 0.1, 0x050506, M.SmoothPlastic)
		-- בריח
		tube(add, "Bolt", V(0.1, 0.62, 0.08), V(0.32, 0.5, 0.14), 0.07, STEEL)
		add("BoltKnob", V(0.14, 0.14, 0.14), C(0.35, 0.48, 0.15), BLACK, nil, "Ball")
		add("Port", V(0.02, 0.12, 0.46), C(0.126, 0.64, -0.45), STEEL, M.Metal)
		-- כוונת טלסקופית
		rail(add, 0.77, -1.15, 0.4)
		for _, z in { -0.75, 0 } do
			add("ScopeRing", V(0.26, 0.3, 0.11), C(0, 0.93, z), BLACK, M.Metal)
		end
		tube(add, "Scope", V(0, 1.02, 0.45), V(0, 1.02, -1.15), 0.2, BLACK)
		tube(add, "ScopeBell", V(0, 1.02, -1.1), V(0, 1.02, -1.65), 0.34, BLACK)
		tube(add, "ScopeBell", V(0, 1.02, -1), V(0, 1.02, -1.12), 0.27, BLACK)
		tube(add, "ScopeEye", V(0, 1.02, 0.4), V(0, 1.02, 0.72), 0.29, BLACK)
		tube(add, "ScopeRim", V(0, 1.02, -1.62), V(0, 1.02, -1.68), 0.36, green)
		tube(add, "ScopeGlass", V(0, 1.02, -1.66), V(0, 1.02, -1.69), 0.3, 0x4f7fd0, M.Glass)
		tube(add, "ScopeGlass", V(0, 1.02, 0.7), V(0, 1.02, 0.73), 0.24, 0x35506e, M.Glass)
		tube(add, "Knob", V(0, 1.08, -0.38), V(0, 1.26, -0.38), 0.17, GRAPHITE)
		tube(add, "Knob", V(0.08, 1.02, -0.38), V(0.24, 1.02, -0.38), 0.17, GRAPHITE)
		-- קת עם לחי
		rbeam(add, "Stock", V(0, 0.5, 0.42), V(0, 0.52, 1.72), 0.2, 0.22, green)
		rbeam(add, "StockLow", V(0, 0.32, 0.7), V(0, 0.02, 1.68), 0.17, 0.16, green)
		rbeam(add, "Cheek", V(0, 0.7, 0.75), V(0, 0.7, 1.4), 0.2, 0.16, BLACK, M.Rubber)
		rbeam(add, "StockPad", V(0, 0.74, 1.76), V(0, -0.14, 1.76), 0.24, 0.13, RUBBER, M.Rubber, V(1, 0, 0))
	end,
}

-- הלוע, מקום פליטת התרמיל והיד השנייה. hold: זווית הנשק ביד
local GUN = {
	bat = { hold = 55 },
	pistol = { muzzle = V(0, 0.53, -1.15), eject = V(0.14, 0.58, -0.3) },
	smg = { muzzle = V(0, 0.56, -2.08), eject = V(0.16, 0.6, -0.45), left = V(0, 0.2, -1.42) },
	shotgun = { muzzle = V(0, 0.64, -3.18), eject = V(0.15, 0.58, -0.45), left = V(0, 0.3, -1.45) },
	rifle = { muzzle = V(0, 0.6, -3.3), eject = V(0.15, 0.62, -0.5), left = V(0, 0.2, -1.66) },
	sniper = { muzzle = V(0, 0.64, -4.4), eject = V(0.15, 0.64, -0.45), left = V(0, 0.28, -1.4) },
}
function B.gun(parent, id)
	local tool, at = B.tool(parent, id, "weapon", B.weapons[id]), GUN[id]
	tool:SetAttribute("Weapon", id)
	local handle = tool:FindFirstChild("Handle")
	-- הידית מסובבת בדגם, לכן מיישרים את האחיזה כדי שהקנה יפנה קדימה ולא לצד
	tool.Grip = (R(at.hold or 0) * handle.CFrame):Inverse()
	for name, spot in { Muzzle = at.muzzle, Eject = at.eject, LeftHand = at.left } do
		local mark = Instance.new("Attachment")
		mark.Name = name
		mark.CFrame = handle.CFrame:Inverse() * C(spot)
		mark.Parent = handle
	end
	return tool
end

return B
