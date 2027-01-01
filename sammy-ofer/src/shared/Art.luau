-- ציורים וקטוריים מקוריים לדגלים, לבאנרים וליריעות. הכול נבנה מצורות, בלי תמונות חיצוניות.
local Art = {}
Art.Font = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold)

local GREEN = Color3.fromRGB(0, 138, 70)
local DARK = Color3.fromRGB(0, 72, 40)
local LIGHT = Color3.fromRGB(46, 190, 104)
local WHITE = Color3.fromRGB(246, 250, 246)
local BLACK = Color3.fromRGB(14, 20, 17)
local PINK = Color3.fromRGB(214, 96, 138)
local GOLD = Color3.fromRGB(240, 200, 80)
Art.Colors = { Green = GREEN, Dark = DARK, Light = LIGHT, White = WHITE, Black = BLACK, Gold = GOLD }

-- צורות: {"r",x,y,w,h,color,radius?} מלבן, {"c",cx,cy,r,color} עיגול, {"t",x,y,w,h,text,color} טקסט
-- הקואורדינטות ביחידות: הגובה תמיד 100, הרוחב לפי הדגל
local function ape(x, y, s, out)
	local function c(cx, cy, r, col)
		table.insert(out, { "c", x + cx * s, y + cy * s, r * s, col })
	end
	local function r(rx, ry, w, h, col, rad)
		table.insert(out, { "r", x + rx * s, y + ry * s, w * s, h * s, col, rad and rad * s })
	end
	-- אוזניים
	c(-35, -4, 11, DARK)
	c(35, -4, 11, DARK)
	c(-35, -4, 6, LIGHT)
	c(35, -4, 6, LIGHT)
	-- ראש
	c(0, -12, 32, GREEN)
	c(0, -22, 26, GREEN)
	r(-15, -47, 30, 10, DARK, 5)
	-- פנים
	c(-12, -10, 13, LIGHT)
	c(12, -10, 13, LIGHT)
	c(0, 16, 27, LIGHT)
	-- גבות ועיניים
	r(-25, -21, 21, 7, DARK, 3)
	r(4, -21, 21, 7, DARK, 3)
	c(-12, -9, 6, WHITE)
	c(12, -9, 6, WHITE)
	c(-10, -8, 3, BLACK)
	c(10, -8, 3, BLACK)
	r(-21, -18, 15, 5, DARK, 2)
	r(6, -18, 15, 5, DARK, 2)
	c(-4, 3, 2.4, DARK)
	c(4, 3, 2.4, DARK)
	-- פה שואג
	r(-20, 9, 40, 27, BLACK, 11)
	r(-11, 24, 22, 11, PINK, 5)
	r(-15, 9, 30, 5, WHITE, 1)
	r(-16, 9, 6, 12, WHITE, 2)
	r(10, 9, 6, 12, WHITE, 2)
	r(-13, 31, 5, 5, WHITE, 1)
	r(8, 31, 5, 5, WHITE, 1)
end

local function wreath(x, y, rad, col, out)
	for i = -6, 6 do
		if i ~= 0 then
			for _, side in { -1, 1 } do
				local a = math.rad(90 + side * (18 + math.abs(i) * 17))
				local rr = rad + (if i > 0 then 3 else -2)
				table.insert(out, { "c", x + math.cos(a) * rr, y + math.sin(a) * rr, 3.1, col })
			end
		end
	end
end

Art.Designs = {
	roar = { w = 140, bg = BLACK, draw = function(o)
		ape(48, 55, 0.95, o)
		table.insert(o, { "t", 86, 12, 52, 24, "GREEN", WHITE })
		table.insert(o, { "t", 86, 36, 52, 24, "APES", LIGHT })
		table.insert(o, { "t", 86, 64, 52, 18, "חיפה", WHITE })
		table.insert(o, { "r", 88, 60, 48, 2.5, LIGHT })
	end },
	apes = { w = 140, bg = GREEN, draw = function(o)
		table.insert(o, { "r", 0, 0, 140, 7, WHITE })
		table.insert(o, { "r", 0, 93, 140, 7, WHITE })
		table.insert(o, { "c", 70, 41, 31, WHITE })
		ape(70, 43, 0.58, o)
		table.insert(o, { "t", 6, 72, 128, 20, "הקופים הירוקים", WHITE })
	end },
	club = { w = 140, bg = WHITE, draw = function(o)
		table.insert(o, { "r", 0, 0, 12, 100, GREEN })
		table.insert(o, { "r", 128, 0, 12, 100, GREEN })
		table.insert(o, { "c", 70, 38, 33, GREEN })
		table.insert(o, { "c", 70, 38, 28, WHITE })
		wreath(70, 38, 22, GREEN, o)
		table.insert(o, { "t", 50, 24, 40, 28, "1913", DARK })
		table.insert(o, { "t", 14, 73, 112, 24, "מכבי חיפה", GREEN })
	end },
	stripes = { w = 140, bg = WHITE, draw = function(o)
		for i = 0, 3 do
			table.insert(o, { "r", i * 40, 0, 20, 100, GREEN })
		end
	end },
	heart = { w = 140, bg = DARK, draw = function(o)
		table.insert(o, { "c", 58, 34, 15, LIGHT })
		table.insert(o, { "c", 82, 34, 15, LIGHT })
		for i = 0, 15 do
			local h = 27.5 * (1 - (i / 16) ^ 1.25)
			table.insert(o, { "r", 70 - h, 36 + i * 1.9, h * 2, 2.3, LIGHT })
		end
		table.insert(o, { "t", 20, 70, 100, 24, "חיפה בלב", WHITE })
	end },
	-- יריעה ענקית ביציע
	giant = { w = 190, bg = WHITE, draw = function(o)
		table.insert(o, { "r", 3, 3, 184, 94, GREEN, 4 })
		table.insert(o, { "r", 6, 6, 178, 88, WHITE, 3 })
		table.insert(o, { "c", 95, 48, 41, GREEN })
		table.insert(o, { "c", 95, 48, 38, BLACK })
		ape(95, 50, 0.74, o)
		table.insert(o, { "t", 10, 12, 46, 30, "הקופים", GREEN })
		table.insert(o, { "t", 10, 42, 46, 30, "הירוקים", GREEN })
		table.insert(o, { "t", 134, 12, 46, 30, "GREEN", GREEN })
		table.insert(o, { "t", 134, 42, 46, 30, "APES", GREEN })
		table.insert(o, { "t", 12, 74, 44, 15, "חיפה שלנו", DARK })
		table.insert(o, { "t", 134, 74, 44, 15, "ON TOUR", DARK })
	end },
	-- סמל עיגול האמצע
	badge = { w = 140, bg = WHITE, draw = function(o)
		table.insert(o, { "c", 70, 50, 46, GREEN })
		table.insert(o, { "c", 70, 50, 42, WHITE })
		wreath(70, 50, 36, GREEN, o)
		ape(70, 52, 0.55, o)
		table.insert(o, { "t", 2, 36, 22, 28, "19", GREEN })
		table.insert(o, { "t", 116, 36, 22, 28, "13", GREEN })
	end },
	scarf = { w = 700, bg = GREEN, draw = function(o)
		for _, x in { 0, 50, 620, 670 } do
			table.insert(o, { "r", x, 0, 28, 100, WHITE })
		end
		table.insert(o, { "t", 100, 8, 500, 84, "מכבי חיפה", WHITE })
	end },
	dropA = { w = 40, bg = GREEN, draw = function(o)
		table.insert(o, { "r", 3, 0, 3, 100, WHITE })
		table.insert(o, { "r", 34, 0, 3, 100, WHITE })
		ape(20, 24, 0.33, o)
		for i, ch in { "ח", "י", "פ", "ה" } do
			table.insert(o, { "t", 8, 32 + i * 13, 24, 15, ch, WHITE })
		end
	end },
	dropB = { w = 40, bg = WHITE, draw = function(o)
		table.insert(o, { "r", 3, 0, 3, 100, GREEN })
		table.insert(o, { "r", 34, 0, 3, 100, GREEN })
		for i, ch in { "מ", "כ", "ב", "י" } do
			table.insert(o, { "t", 8, -4 + i * 17, 24, 18, ch, GREEN })
		end
		table.insert(o, { "t", 8, 82, 24, 11, "1913", DARK })
	end },
	fence = { w = 600, bg = BLACK, draw = function(o)
		ape(60, 50, 0.85, o)
		ape(540, 50, 0.85, o)
		table.insert(o, { "t", 110, 4, 380, 60, "GREEN APES", WHITE })
		table.insert(o, { "t", 110, 62, 380, 34, "הקופים הירוקים • חיפה", LIGHT })
	end },
}

local cache = {}
function Art.shapes(id: string)
	if not cache[id] then
		local o = {}
		Art.Designs[id].draw(o)
		cache[id] = o
	end
	return cache[id]
end

-- מצייר פרוסה [x0..x0+w, y0..y0+h] של הציור לתוך SurfaceGui. px = פיקסלים ליחידה
function Art.paint(gui: Instance, id: string, px: number, x0: number, y0: number, w: number, h: number)
	local design = Art.Designs[id]
	local bg = Instance.new("Frame")
	bg.Name = "Cloth"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = design.bg
	bg.ClipsDescendants = true
	bg.Parent = gui
	for z, s in Art.shapes(id) do
		local kind = s[1]
		local sx, sy, sw, sh
		if kind == "c" then
			sx, sy, sw, sh = s[2] - s[4], s[3] - s[4], s[4] * 2, s[4] * 2
		else
			sx, sy, sw, sh = s[2], s[3], s[4], s[5]
		end
		if sx + sw <= x0 or sx >= x0 + w or sy + sh <= y0 or sy >= y0 + h then
			continue
		end
		local g
		if kind == "t" then
			g = Instance.new("TextLabel")
			g.BackgroundTransparency = 1
			g.Text = s[6]
			g.TextColor3 = s[7]
			g.FontFace = Art.Font
			g.TextScaled = true
		else
			g = Instance.new("Frame")
			g.BackgroundColor3 = if kind == "c" then s[5] else s[6]
			local rad = if kind == "c" then s[4] else s[7]
			if rad then
				local cr = Instance.new("UICorner")
				cr.CornerRadius = if kind == "c" then UDim.new(0.5, 0) else UDim.new(0, rad * px)
				cr.Parent = g
			end
		end
		g.BorderSizePixel = 0
		g.Position = UDim2.fromOffset((sx - x0) * px, (sy - y0) * px)
		g.Size = UDim2.fromOffset(sw * px, sh * px)
		g.ZIndex = z + 1
		g.Parent = bg
	end
	return bg
end

-- שם ציור שלם על פאה של חלק
function Art.surface(part: Instance, face: Enum.NormalId, id: string, px: number, x0: number?, y0: number?, w: number?, h: number?)
	local sw, sh = w or Art.Designs[id].w, h or 100
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Art" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(math.floor(sw * px + 0.5), math.floor(sh * px + 0.5))
	gui.LightInfluence = 0.55
	gui.ClipsDescendants = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.MaxDistance = 1200
	Art.paint(gui, id, px, x0 or 0, y0 or 0, sw, sh)
	gui.Parent = part
	return gui
end

return Art
