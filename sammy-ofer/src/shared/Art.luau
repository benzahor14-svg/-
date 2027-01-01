-- ציורים וקטוריים מקוריים לדגלים, לבאנרים וליריעות. הכול נבנה מצורות, בלי תמונות חיצוניות.
local Art = {}
Art.Font = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold)

local GREEN = Color3.fromRGB(0, 138, 70)
local DARK = Color3.fromRGB(0, 72, 40)
local LIGHT = Color3.fromRGB(46, 190, 104)
local WHITE = Color3.fromRGB(246, 250, 246)
local BLACK = Color3.fromRGB(14, 20, 17)
local GOLD = Color3.fromRGB(240, 200, 80)
Art.Colors = { Green = GREEN, Dark = DARK, Light = LIGHT, White = WHITE, Black = BLACK, Gold = GOLD }

-- צורות: {"r",x,y,w,h,color,radius?} מלבן, {"t",x,y,w,h,text,color} טקסט. הגובה תמיד 100 יחידות
-- הציורים עצמם נמצאים ב-FlagArt
local FlagArt = require(script.Parent.FlagArt)
local palette = {}
for i, c in FlagArt.colors do
	palette[i] = Color3.fromRGB(c[1], c[2], c[3])
end
local function picture(id, o)
	for item in string.gmatch(FlagArt[id], "[^;]+") do
		local n = string.split(item, ",")
		table.insert(o, { "r", tonumber(n[1]), tonumber(n[2]), tonumber(n[3]), tonumber(n[4]), palette[tonumber(n[5]) :: number] })
	end
end
local function T(o, x, y, w, h, text, color)
	table.insert(o, { "t", x, y, w, h, text, color })
end
local function R(o, x, y, w, h, color, rad)
	table.insert(o, { "r", x, y, w, h, color, rad })
end

Art.Designs = {
	roar = { w = 140, bg = BLACK, draw = function(o)
		picture("roar", o)
		T(o, 98, 8, 40, 20, "GREEN", WHITE)
		T(o, 102, 28, 36, 24, "APES", LIGHT)
		R(o, 104, 54, 33, 1.6, WHITE)
		T(o, 102, 57, 36, 14, "ON TOUR", WHITE)
		T(o, 102, 73, 36, 20, "חיפה", LIGHT)
	end },
	apes = { w = 140, bg = WHITE, draw = function(o)
		R(o, 0, 0, 140, 5, GREEN)
		R(o, 0, 95, 140, 5, GREEN)
		R(o, 0, 0, 5, 100, GREEN)
		R(o, 135, 0, 5, 100, GREEN)
		picture("apes", o)
		R(o, 12, 69, 116, 22, GREEN, 4)
		T(o, 15, 69, 110, 21, "הקופים הירוקים", WHITE)
		T(o, 9, 26, 30, 16, "GREEN", GREEN)
		T(o, 101, 26, 30, 16, "APES", GREEN)
	end },
	club = { w = 140, bg = GREEN, draw = function(o)
		R(o, 4, 4, 132, 1.5, WHITE)
		R(o, 4, 94.5, 132, 1.5, WHITE)
		picture("club", o)
		T(o, 48, 20, 44, 20, "חיפה", WHITE)
		T(o, 52, 39, 36, 16, "1913", LIGHT)
		T(o, 12, 70, 116, 24, "מכבי חיפה", WHITE)
	end },
	stripes = { w = 140, bg = WHITE, draw = function(o)
		for i = 0, 4 do
			R(o, 0, i * 20, 140, 10, GREEN)
		end
		R(o, 22, 29, 96, 42, WHITE, 4)
		R(o, 24, 31, 92, 38, DARK, 3)
		T(o, 27, 33, 86, 33, "ירוק בנשמה", WHITE)
	end },
	heart = { w = 140, bg = Color3.fromRGB(150, 214, 178), draw = function(o)
		picture("heart", o)
		T(o, 14, 78, 112, 20, "חיפה של הכרמל", WHITE)
	end },
	-- יריעה ענקית ביציע
	giant = { w = 190, bg = WHITE, draw = function(o)
		R(o, 2, 2, 186, 2.5, GREEN)
		R(o, 2, 95.5, 186, 2.5, GREEN)
		R(o, 2, 2, 2.5, 96, GREEN)
		R(o, 185.5, 2, 2.5, 96, GREEN)
		picture("giant", o)
		T(o, 7, 10, 38, 34, "GREEN", GREEN)
		T(o, 7, 44, 38, 34, "APES", GREEN)
		T(o, 145, 10, 38, 30, "הקופים", GREEN)
		T(o, 145, 40, 38, 30, "הירוקים", GREEN)
		T(o, 145, 74, 38, 15, "חיפה שלנו", DARK)
		T(o, 7, 78, 38, 13, "ON TOUR", DARK)
	end },
	-- סמל עיגול האמצע
	badge = { w = 140, bg = WHITE, draw = function(o)
		picture("badge", o)
		T(o, 2, 36, 24, 28, "19", GREEN)
		T(o, 114, 36, 24, 28, "13", GREEN)
	end },
	scarf = { w = 700, bg = GREEN, draw = function(o)
		for _, x in { 0, 50, 620, 670 } do
			R(o, x, 0, 28, 100, WHITE)
		end
		R(o, 84, 8, 532, 4, WHITE)
		R(o, 84, 88, 532, 4, WHITE)
		T(o, 100, 14, 500, 72, "מכבי חיפה", WHITE)
	end },
	dropA = { w = 40, bg = GREEN, draw = function(o)
		R(o, 1.5, 0, 1.5, 100, WHITE)
		R(o, 37, 0, 1.5, 100, WHITE)
		picture("dropA", o)
		for i, ch in { "ח", "י", "פ", "ה" } do
			T(o, 8, 28 + i * 13, 24, 15, ch, WHITE)
		end
	end },
	dropB = { w = 40, bg = WHITE, draw = function(o)
		R(o, 1.5, 0, 1.5, 100, GREEN)
		R(o, 37, 0, 1.5, 100, GREEN)
		for i, ch in { "מ", "כ", "ב", "י" } do
			T(o, 8, -8 + i * 17, 24, 18, ch, GREEN)
		end
		R(o, 8, 80, 24, 12, GREEN, 2)
		T(o, 9, 80, 22, 11, "1913", WHITE)
	end },
	fence = { w = 600, bg = BLACK, draw = function(o)
		picture("fence", o)
		T(o, 110, 4, 380, 60, "GREEN APES", WHITE)
		T(o, 110, 62, 380, 34, "הקופים הירוקים • חיפה", LIGHT)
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
