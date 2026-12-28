--!strict
-- ציורים מקוריים לכל קבוצה, בלי תמונות: משמשים לתפאורת הענק.
-- הסמלים עצמם הם תמונות לפי Config.Logos.
local Art = {}

local rgb = Color3.fromRGB

local function shape(parent: any, x: number, y: number, w: number, h: number, color: Color3, radius: number?, rotation: number?): any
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
local function circle(p: any, cx: number, cy: number, r: number, color: Color3)
	shape(p, cx - r, cy - r, r * 2, r * 2, color, 0.5)
end
-- מעוין שהקודקוד העליון שלו ב-(cx, top)
local function peak(p: any, cx: number, top: number, size: number, color: Color3)
	local side = size * math.sqrt(2)
	shape(p, cx - side / 2, top + size - side / 2, side, side, color, nil, 45)
end
local function waves(p: any, W: number, H: number, top: number, colors: { Color3 })
	local r = W / 14
	for row, color in colors do
		for i = -1, 8 do
			circle(p, i * r * 2 + (row % 2) * r, top + row * r * 0.9, r * 1.05, color)
		end
		shape(p, 0, top + row * r * 0.9 + r * 0.6, W, H, color)
	end
end

-- כל ציור ממלא את החלק שמתחת ל-55% מהגובה
local SCENES: { [string]: (any, number, number, any) -> () } = {
	Haifa = function(p, W, H, c)
		circle(p, W * 0.78, H * 1.02, W * 0.42, rgb(0, 84, 44))
		circle(p, W * 0.42, H * 1.02, W * 0.34, rgb(0, 100, 52))
		waves(p, W, H, H * 0.8, { c.Secondary, c.Primary, c.Secondary })
	end,
	BeerSheva = function(p, W, H, c)
		for i = 0, 11 do
			shape(p, W / 2 - W, H * 0.82 - H * 0.02, W * 2, H * 0.04, rgb(236, 84, 72), nil, i * 15)
		end
		circle(p, W / 2, H * 0.82, math.min(W, H) * 0.25, c.Secondary)
		circle(p, W * 0.2, H * 1.3, H * 0.45, rgb(120, 8, 16))
		circle(p, W * 0.8, H * 1.32, H * 0.45, rgb(150, 12, 22))
	end,
	Beitar = function(p, W, H, c)
		shape(p, 0, H * 0.8, W, H * 0.3, c.Secondary)
		for i = 0, 8 do
			shape(p, i * W / 8.5, H * 0.74, W / 17, H * 0.08, c.Secondary)
		end
		shape(p, W * 0.38, H * 0.62, W * 0.24, H * 0.4, c.Secondary)
		for k = 0, 2 do
			shape(p, W * (0.36 + k * 0.105), H * 0.56, W * 0.07, H * 0.08, c.Secondary)
		end
		shape(p, W * 0.45, H * 0.72, W * 0.1, H * 0.5, c.Primary, 0.5)
	end,
	MaccabiTA = function(p, W, H, c)
		for i, h in { 0.2, 0.3, 0.24, 0.4, 0.34, 0.44, 0.26, 0.36, 0.22 } do
			local x = (i - 1) * W / 9
			shape(p, x + W * 0.008, H * (1 - h), W / 9 - W * 0.016, H * h, c.Secondary)
			for k = 0, 3 do
				if 0.05 + k * 0.08 < h - 0.05 then
					shape(p, x + W * 0.035, H * (1 - h + 0.04 + k * 0.08), W * 0.045, H * 0.03, c.Primary)
				end
			end
		end
	end,
	HapoelTA = function(p, W, H, c)
		for i = 0, 5 do
			shape(p, W / 2 - W, H * 0.88 - H * 0.025, W * 2, H * 0.05, rgb(240, 92, 88), nil, 15 + i * 30)
		end
		circle(p, W / 2, H * 0.88, math.min(W, H) * 0.24, c.Secondary)
		shape(p, 0, H * 0.88, W, H * 0.3, rgb(140, 10, 20))
		for k = 0, 2 do
			shape(p, W * (0.3 + k * 0.05), H * (0.9 + k * 0.035), W * (0.4 - k * 0.1), H * 0.014, c.Secondary)
		end
	end,
	Netanya = function(p, W, H, c)
		local s = math.min(W, H)
		for _, d in { { 0.5, 0.56, 0.2 }, { 0.17, 0.7, 0.11 }, { 0.83, 0.7, 0.11 } } do
			peak(p, W * d[1], H * d[2], s * d[3], c.Secondary)
			peak(p, W * d[1], H * d[2] + s * d[3] * 0.25, s * d[3] * 0.75, rgb(255, 255, 255))
			peak(p, W * d[1], H * d[2] + s * d[3] * 0.6, s * d[3] * 0.4, c.Primary)
		end
	end,
	HapoelHaifa = function(p, W, H, c)
		local s = math.min(W, H)
		for _, d in { { 0.5, 0.56, 0.34 }, { 0.17, 0.68, 0.2 }, { 0.83, 0.68, 0.2 } } do
			shape(p, W * d[1] - s * d[3] * 0.35, H * d[2], s * d[3], s * d[3] * 1.4, c.Secondary, 0.4, 28)
		end
		waves(p, W, H, H * 0.84, { rgb(255, 255, 255), c.Primary })
	end,
	Sakhnin = function(p, W, H, c)
		local s = math.min(W, H)
		circle(p, W / 2, H * 1.5, H * 0.6, c.Secondary)
		shape(p, W / 2 - s * 0.03, H * 0.74, s * 0.06, H * 0.22, rgb(110, 74, 40))
		for _, d in { { 0, 0.64, 0.12 }, { -0.12, 0.7, 0.1 }, { 0.12, 0.7, 0.1 }, { 0, 0.74, 0.1 } } do
			circle(p, W / 2 + s * d[1], H * d[2], s * d[3], rgb(28, 110, 56))
		end
	end,
	KiryatShmona = function(p, W, H, c)
		for _, d in { { 0.2, 0.68, 0.5 }, { 0.82, 0.66, 0.5 }, { 0.5, 0.56, 0.6 } } do
			local s = H * d[3]
			peak(p, W * d[1], H * d[2], s, if d[1] == 0.5 then rgb(120, 170, 235) else rgb(74, 128, 210))
			peak(p, W * d[1], H * d[2], s * 0.22, c.Secondary)
		end
	end,
	Tiberias = function(p, W, H, c)
		local s = math.min(W, H)
		peak(p, W / 2, H * 0.55, s * 0.18, c.Secondary)
		shape(p, W / 2 - s * 0.2, H * 0.55 + s * 0.18, s * 0.4, s * 0.3, c.Primary)
		shape(p, W / 2 - s * 0.015, H * 0.55, s * 0.03, s * 0.28, rgb(240, 240, 240))
		shape(p, W / 2 - s * 0.17, H * 0.55 + s * 0.22, s * 0.34, s * 0.12, rgb(120, 70, 36), 0.4)
		waves(p, W, H, H * 0.86, { rgb(120, 190, 240), c.Secondary })
	end,
	HapoelPT = function(p, W, H, c)
		local s = math.min(W, H)
		for _, x in { 0.5, 0.5 - 0.3 * s / W, 0.5 + 0.3 * s / W } do
			local r = s * (if x == 0.5 then 0.15 else 0.11)
			local top = H * (if x == 0.5 then 0.6 else 0.7)
			shape(p, W * x - r, top, r * 2, H, c.Secondary, 0.5)
			shape(p, W * x - r, top + r, r * 2, H, c.Secondary)
			shape(p, W * x - r * 0.6, top + r * 0.5, r * 1.2, H, c.Primary, 0.5)
			shape(p, W * x - r * 0.6, top + r * 1.1, r * 1.2, H, c.Primary)
		end
	end,
	MaccabiPT = function(p, W, H, c)
		local s = math.min(W, H)
		shape(p, 0, H * 0.9, W, H * 0.2, c.Secondary)
		for i = -1, 1 do
			local cx = W / 2 + i * s * 0.33
			shape(p, cx - s * 0.02, H * 0.8, s * 0.04, H * 0.12, rgb(110, 74, 40))
			circle(p, cx, H * 0.7, s * 0.14, rgb(34, 124, 62))
			for _, o in { { -0.06, -0.04 }, { 0.06, -0.02 }, { 0, 0.06 } } do
				circle(p, cx + s * o[1], H * 0.7 + s * o[2], s * 0.028, rgb(255, 150, 20))
			end
		end
	end,
	RamatGan = function(p, W, H, c)
		local s = math.min(W, H)
		shape(p, 0, H * 0.92, W, H * 0.2, rgb(34, 120, 60))
		for i = -1, 1 do
			local cx, cy, r = W / 2 + i * s * 0.32, H * (if i == 0 then 0.68 else 0.74), s * (if i == 0 then 0.07 else 0.05)
			shape(p, cx - s * 0.012, cy, s * 0.024, H * 0.3, rgb(34, 120, 60))
			for k = 0, 5 do
				local a = k * math.pi / 3
				circle(p, cx + math.cos(a) * r, cy + math.sin(a) * r, r * 0.75, c.Secondary)
			end
			circle(p, cx, cy, r * 0.7, rgb(255, 200, 40))
		end
	end,
	HapoelJLM = function(p, W, H, c)
		shape(p, 0, H * 0.66, W, H * 0.4, c.Secondary)
		for i = 0, 3 do
			local x = W * (0.05 + i * 0.24)
			shape(p, x, H * 0.72, W * 0.18, H * 0.5, c.Primary, 0.5)
		end
		shape(p, 0, H * 0.62, W, H * 0.025, rgb(255, 255, 255))
	end,
}

local function text(parent: any, value: string, x: number, y: number, w: number, h: number, color: Color3)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.BackgroundTransparency = 1
	l.Text = value
	l.TextColor3 = color
	l.TextScaled = true
	l.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	l.Parent = parent
end

local function group(parent: any, x: number, y: number, w: number, h: number, color: Color3): any
	local g = Instance.new("CanvasGroup") -- חותך גם צורות מסובבות
	g.Position = UDim2.fromOffset(x, y)
	g.Size = UDim2.fromOffset(w, h)
	g.BackgroundColor3 = color
	g.BorderSizePixel = 0
	g.ClipsDescendants = true
	g.Parent = parent
	return g
end

function Art.tifo(parent: any, id: string, club: any, W: number, H: number)
	local g = group(parent, 0, 0, W, H, club.Primary)
	SCENES[id](g, W, H, club)
	shape(g, 0, H * 0.05, W, H * 0.42, club.Secondary)
	text(g, club.Tifo, W * 0.05, H * 0.08, W * 0.9, H * 0.36, club.Primary)
end

-- הסמל הרשמי לפי מספר תמונה. rbxthumb מקבל גם Decal וגם Image
-- תפאורה שנייה: סמל ענק על קרניים בצבעי הקבוצה
function Art.tifoCrest(parent: any, club: any, logoId: number, W: number, H: number, crop: { number }?): any
	local g = group(parent, 0, 0, W, H, club.Primary)
	g.Name = "Crest"
	local cy = H * 0.52
	local size = math.min(W, H)
	for i = 0, 5 do
		shape(g, W / 2 - W, cy - H * 0.045, W * 2, H * 0.09, club.Secondary, nil, i * 30 + 15)
	end
	circle(g, W / 2, cy, size * 0.36, club.Primary)
	circle(g, W / 2, cy, size * 0.34, Color3.fromRGB(255, 255, 255))
	Art.emblem(g, club, logoId, W / 2 - size * 0.27, cy - size * 0.27, size * 0.54, crop)
	shape(g, 0, 0, W, H * 0.15, club.Secondary)
	text(g, club.Name, W * 0.05, H * 0.015, W * 0.9, H * 0.12, club.Primary)
	shape(g, 0, H * 0.88, W, H * 0.12, club.Secondary)
	text(g, club.Org, W * 0.05, H * 0.89, W * 0.9, H * 0.1, club.Primary)
	return g
end

-- ארבעה עיצובים למדבקה, על משטח של 200 על 200
Art.StickerDesigns = 4
function Art.sticker(parent: any, club: any, logoId: number, crop: { number }?, design: number)
	if design == 2 then
		circle(parent, 100, 100, 98, club.Secondary)
		circle(parent, 100, 100, 90, club.Primary)
		circle(parent, 100, 84, 62, Color3.fromRGB(255, 255, 255))
		Art.emblem(parent, club, logoId, 52, 36, 96, crop)
		text(parent, club.Short, 54, 149, 92, 28, club.OnPrimary)
	elseif design == 3 then
		shape(parent, 0, 30, 200, 140, club.Secondary, 0.08)
		shape(parent, 6, 36, 188, 128, club.Primary, 0.08)
		shape(parent, 6, 104, 188, 6, club.Secondary)
		text(parent, club.Signs[1], 14, 42, 172, 56, club.OnPrimary)
		text(parent, club.Name, 14, 116, 172, 40, club.OnPrimary)
	elseif design == 4 then
		shape(parent, 20, 0, 160, 200, Color3.fromRGB(18, 18, 20), 0.08)
		shape(parent, 20, 150, 160, 8, club.Primary)
		shape(parent, 20, 158, 160, 6, Color3.fromRGB(255, 255, 255))
		text(parent, club.Org, 26, 6, 148, 34, Color3.fromRGB(255, 255, 255))
		circle(parent, 100, 94, 52, Color3.fromRGB(255, 255, 255))
		Art.emblem(parent, club, logoId, 58, 52, 84, crop)
		text(parent, club.Short, 30, 166, 140, 30, Color3.fromRGB(255, 255, 255))
	else
		Art.emblem(parent, club, logoId, 10, 10, 180, crop)
	end
end

function Art.logoImage(logoId: number): string
	return string.format("rbxthumb://type=Asset&id=%d&w=420&h=420", logoId)
end

function Art.emblem(parent: any, club: any, logoId: number, x: number, y: number, S: number, crop: { number }?): any
	local holder = Instance.new("Frame")
	holder.Name = "Emblem"
	holder.Position = UDim2.fromOffset(x, y)
	holder.Size = UDim2.fromOffset(S, S)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	if logoId == 0 then
		-- מוצג רק אם הסמל לא נטען
		shape(holder, 0, 0, S, S, club.Secondary, 0.5)
		text(holder, club.Short, S * 0.12, S * 0.34, S * 0.76, S * 0.32, club.Primary)
	end
	local image = Instance.new("ImageLabel")
	image.Name = "Logo"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = 5
	if logoId ~= 0 then
		image.Image = Art.logoImage(logoId)
		if crop then
			image.ImageRectOffset = Vector2.new(crop[1], crop[2])
			image.ImageRectSize = Vector2.new(crop[3], crop[4])
		end
	end
	image:SetAttribute("LogoClub", club.Id)
	image:AddTag("ClubLogo") -- Logos.client מחליף לסמל ששמור בקובץ, אם יש
	image.Parent = holder
	return holder
end

return Art
