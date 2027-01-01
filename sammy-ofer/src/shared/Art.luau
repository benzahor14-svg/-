-- הציורים שעל הבד: צילומי הדגלים והתפאורות, ושלטי טקסט פשוטים. הכול בתוך הקובץ, בלי העלאות.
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
-- הדגלים והתפאורות הם הצילומים עצמם: ראו Art.photo
local function T(o, x, y, w, h, text, color)
	table.insert(o, { "t", x, y, w, h, text, color })
end
local function R(o, x, y, w, h, color, rad)
	table.insert(o, { "r", x, y, w, h, color, rad })
end

Art.Designs = {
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
		for i, ch in { "ח", "י", "פ", "ה" } do
			T(o, 6, -8 + i * 20, 28, 22, ch, WHITE)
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
		T(o, 60, 8, 480, 84, "GREEN APES", WHITE)
	end },
}

-- צילומים של דגלים ותפאורות אמיתיים
for id, p in require(script.Parent.PhotoIndex) do
	Art.Designs[id] = { w = p.w, bg = p.bg, photo = true }
end
local function hexColors(s: string)
	local out = {}
	for i = 1, #s, 6 do
		table.insert(out, { tonumber(string.sub(s, i, i + 1), 16), tonumber(string.sub(s, i + 2, i + 3), 16), tonumber(string.sub(s, i + 4, i + 5), 16) })
	end
	return out
end
local photos = {}
-- יוצר פעם אחת תמונה בזיכרון מתוך הפיקסלים שבקובץ. אם Roblox לא מאפשר, מוחזר nil והציור נעשה במלבנים
local function photo(id: string): any
	local p = photos[id]
	if p then
		return p
	end
	p = require(script.Parent.Pictures:FindFirstChild(id))
	photos[id] = p
	local ok, content = pcall(function()
		local img = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(p.w, p.h) })
		local buf = buffer.create(p.w * p.h * 4)
		local colors = {}
		for i, c in hexColors(p.palette) do
			colors[i - 1] = c[1] + c[2] * 256 + c[3] * 65536 + 255 * 16777216
		end
		for i = 1, #p.pixels do
			buffer.writeu32(buf, (i - 1) * 4, colors[string.byte(p.pixels, i) - 35])
		end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(p.w, p.h), buf)
		return Content.fromObject(img)
	end)
	p.content = if ok then content else nil
	p.pixels = nil
	return p
end

local DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local digit = {}
for i = 1, #DIGITS do
	digit[string.byte(DIGITS, i)] = i - 1
end
local function photoRects(id: string)
	local p = photo(id)
	local k = 100 / p.rows
	local colors, o, d = hexColors(p.colors), {}, p.rects
	for i = 1, #d, 9 do
		local a, b, c, e, f, g, h, j, n = string.byte(d, i, i + 8)
		local col = colors[digit[n] + 1]
		table.insert(o, { "r", (digit[a] * 64 + digit[b]) * k, (digit[c] * 64 + digit[e]) * k, (digit[f] * 64 + digit[g]) * k, (digit[h] * 64 + digit[j]) * k, Color3.fromRGB(col[1], col[2], col[3]) })
	end
	return o
end

local cache = {}
function Art.shapes(id: string)
	if not cache[id] then
		local o = {}
		if Art.Designs[id].photo then
			o = photoRects(id)
		else
			Art.Designs[id].draw(o)
		end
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
	local content = design.photo and photo(id).content
	if content then
		local img = Instance.new("ImageLabel")
		img.Name = "Photo"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Position = UDim2.fromOffset(math.floor(-x0 * px + 0.5), math.floor(-y0 * px + 0.5))
		img.Size = UDim2.fromOffset(math.floor(design.w * px + 0.5), math.floor(100 * px + 0.5))
		img.ImageContent = content
		img.Parent = bg
		return bg
	end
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
		-- מעגלים לפיקסלים שלמים, כדי שלא יישארו חריצים בין המלבנים
		local ax, ay = math.floor((sx - x0) * px + 0.3), math.floor((sy - y0) * px + 0.3)
		local bx, by = math.floor((sx + sw - x0) * px + 0.7), math.floor((sy + sh - y0) * px + 0.7)
		g.Position = UDim2.fromOffset(ax, ay)
		g.Size = UDim2.fromOffset(math.max(1, bx - ax), math.max(1, by - ay))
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
