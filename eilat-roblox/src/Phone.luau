-- הטלפון: מסך נעילה, מסך בית ואפליקציות (צד השחקן). עיצוב ושם מקוריים.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local W, H = 290, 580 -- גודל המכשיר
local SW, SH = 270, 560 -- גודל המסך

return function(kit)
	local Config, player, make, ask, toast, hex = kit.Config, kit.player, kit.make, kit.ask, kit.toast, kit.hex
	local WHITE, INK, GREY, PAPER, LINE = hex(0xffffff), hex(0x15181d), hex(0x7b838c), hex(0xf2f3f6), hex(0xe2e4e9)
	local BLUE, GREEN, RED = hex(0x2f7cf6), hex(0x2fb35a), hex(0xe5453b)

	local wallpapers = {
		{ 0x12688f, 0xe2577a, 0xffb25c }, { 0x0c1033, 0x4b2fae, 0xd05bd8 }, { 0x063f4a, 0x149a86, 0xa6ecbc }, { 0x4a123f, 0xd23c5a, 0xffbd63 },
		{ 0x0d0f14, 0x2d3442, 0x7a8698 }, { 0x1f73d0, 0x6cc2ee, 0xf7e0b4 }, { 0x2a0a5e, 0xff3f8e, 0xff9a3c }, { 0x001f54, 0x0aa3c2, 0x7dffcb },
		{ 0x3b2300, 0xc98a1e, 0xffe39a }, { 0x1a0033, 0x3d4bff, 0x35e0ff }, { 0x143601, 0x5fae2e, 0xe8f59a }, { 0x5a0014, 0xc8202a, 0x2a0a18 },
	}

	local style = kit.style
	local function blend(list)
		local points = {}
		for i, color in list do
			points[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), hex(color))
		end
		return ColorSequence.new(points)
	end

	local phone: any = {}
	local data = { inbox = {}, log = {} }
	local unread, torchOn, locked = 0, false, true
	local current -- הפונקציה שמציירת את המסך הפתוח
	local openChat -- userId של השיחה הפתוחה

	------------------------------------------------------------ עזרי ציור
	local function corner(radius)
		return make("UICorner", { CornerRadius = UDim.new(0, radius) })
	end
	local function box(parent, x, y, w, h, color, radius)
		return make("Frame", {
			Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = color, BorderSizePixel = 0,
		}, { corner(radius or 0) })
	end
	local function text(parent, x, y, w, h, value, size, color, align, light)
		return make("TextLabel", {
			Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
			Text = value, TextSize = size, TextColor3 = color or INK, TextWrapped = true,
			Font = light and Enum.Font.GothamMedium or Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment[align or "Right"],
		})
	end
	local function tap(parent, x, y, w, h, value, size, color, back, radius, onClick)
		local b = make("TextButton", {
			Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = back or WHITE, BackgroundTransparency = back and 0 or 1, BorderSizePixel = 0,
			Text = value, TextSize = size, TextColor3 = color or INK, Font = Enum.Font.GothamBold, TextWrapped = true,
			AutoButtonColor = back ~= nil,
		}, { corner(radius or 0) })
		b.Activated:Connect(onClick)
		return b
	end
	local function scroll(parent, x, y, w, h, gap)
		return make("ScrollingFrame", {
			Name = "Scroll", Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, { make("UIListLayout", { Padding = UDim.new(0, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local function clear(parent)
		for _, child in parent:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end
	local function money(n)
		local digits = tostring(math.abs(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		return (n < 0 and "-" or "") .. "₪" .. digits
	end
	local function ago(at)
		local seconds = math.max(os.time() - at, 0)
		if seconds < 60 then
			return "עכשיו"
		elseif seconds < 3600 then
			return "לפני " .. seconds // 60 .. " דק'"
		elseif seconds < 86400 then
			return "לפני " .. seconds // 3600 .. " שע'"
		end
		return "לפני " .. seconds // 86400 .. " ימים"
	end
	local function nameOf(other)
		return tostring(other:GetAttribute("RpName") or other.DisplayName)
	end
	local function others()
		local list = {}
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("IdNumber") then
				table.insert(list, other)
			end
		end
		return list
	end

	------------------------------------------------------------ גוף המכשיר
	local shell = kit.scaled(make("Frame", {
		Name = "Phone", Parent = kit.gui, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -10),
		Size = UDim2.fromOffset(W, H), BackgroundColor3 = hex(0x0c0d10), BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 6,
	}, { corner(46), make("UIStroke", { Color = WHITE, Thickness = 4 }, { -- מסגרת טיטניום
		make("UIGradient", { Rotation = 35, Color = blend({ 0xf1ede6, 0x8d8a86, 0xe3dcd2, 0x6f6c69, 0xd8d1c7 }) }),
	}) }))
	box(shell, -5, 130, 3, 34, hex(0xa9a49d), 1)
	box(shell, -5, 176, 3, 54, hex(0xa9a49d), 1)
	box(shell, W + 2, 170, 3, 74, hex(0xa9a49d), 1)
	local wall = box(shell, 10, 10, SW, SH, WHITE, 37)
	local gradient = make("UIGradient", { Parent = wall, Rotation = 65 })
	-- נוף מפרץ אילת: שמש, הרים בשלוש שכבות, ים והשתקפות. הצבעים נלקחים מהרקע שנבחר
	local scene: any = { hills = {}, glints = {} }
	for i, size in { 190, 136, 92 } do
		local halo = box(wall, 176 - size / 2, 218 - size / 2, size, size, WHITE, size // 2)
		halo.Name, halo.BackgroundTransparency = "Halo", 0.94 - i * 0.05
	end
	scene.sun = box(wall, 147, 189, 58, 58, WHITE, 29)
	for i, hill in { { -120, 270, 300, 1 }, { 110, 284, 300, 1 }, { -20, 308, 240, 2 }, { 170, 318, 240, 2 }, { -170, 326, 260, 2 }, { -90, 350, 260, 3 }, { 110, 358, 320, 3 } } do
		local shape = box(wall, hill[1], hill[2], hill[3], 170, WHITE, 85)
		shape.Name, shape.ZIndex = "Hill" .. i, hill[4] + 1
		scene.hills[i] = { shape = shape, layer = hill[4] }
	end
	local shore = 396 -- קו החוף. הים בשני חלקים, כדי שרק הפינות למטה יהיו עגולות
	scene.sea = box(wall, 0, shore, SW, SH - shore, WHITE, 37)
	scene.edge = box(wall, 0, shore, SW, 40, WHITE)
	scene.sea.Name, scene.sea.ZIndex, scene.edge.ZIndex = "Sea", 5, 5
	scene.water = make("UIGradient", { Parent = scene.sea, Rotation = 90 })
	scene.near = make("UIGradient", { Parent = scene.edge, Rotation = 90 })
	for i = 0, 6 do -- השתקפות השמש
		local wide = 74 - i * 8 + (i % 2) * 14
		local glint = box(wall, 176 - wide / 2 + (i % 2 == 0 and 4 or -4), 404 + i * 13, wide, 3, WHITE, 2)
		glint.Name, glint.ZIndex, glint.BackgroundTransparency = "Glint", 6, 0.25 + i * 0.09
		scene.glints[i + 1] = glint
	end
	wall.ClipsDescendants = true
	local content = make("Frame", {
		Name = "Content", Parent = shell, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(SW, SH), BackgroundTransparency = 1,
	})
	local bar = make("Frame", {
		Name = "Bar", Parent = shell, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(SW, 40), BackgroundTransparency = 1, ZIndex = 3,
	})
	local clock = text(bar, 22, 10, 60, 20, "", 14, WHITE, "Left")
	-- קליטה וסוללה מצוירות. הסוללה יורדת לאט ככל שמשחקים
	local signs, charge = {}, nil
	for i = 1, 4 do
		signs[i] = box(bar, 180 + i * 5, 25 - i * 3, 3, i * 3, WHITE, 1)
	end
	signs[5] = text(bar, 204, 10, 22, 20, "5G", 11, WHITE, "Center")
	local cell = box(bar, 228, 14, 24, 12, WHITE, 4)
	cell.BackgroundTransparency = 1
	local cellEdge = style.edge(cell, 0xffffff, 1.2, 0.35)
	charge = box(cell, 2, 2, 20, 8, WHITE, 2)
	signs[6], signs[7] = charge, box(bar, 254, 18, 2, 4, WHITE, 1)
	local started = os.clock()
	local function battery()
		return math.max(100 - (os.clock() - started) // 60, 12)
	end
	-- האי שלמעלה: נפתח כשמגיעה הודעה, ומראה מרחק בזמן ניווט
	local island = box(bar, 97, 9, 76, 22, hex(0x000000), 11)
	island.Name, island.ClipsDescendants = "Island", true
	local islandText = text(island, 8, 0, 60, 22, "", 12, WHITE, "Center")
	local islandFace = style.emoji(island, 200, 6, 22, "💬", "bounce")
	islandFace.Visible = false
	local islandUntil = 0
	local function islandSize(open)
		TweenService:Create(island, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(open and 14 or 97, 9), Size = UDim2.fromOffset(open and SW - 28 or 76, open and 42 or 22),
		}):Play()
		islandText.Size = open and UDim2.fromOffset(188, 42) or UDim2.fromOffset(60, 22)
		islandFace.Visible = open
	end
	local function announce(glyph, words)
		islandUntil = os.clock() + 4
		islandFace.Text, islandText.Text = glyph, words
		islandSize(true)
	end
	local homeBar = make("TextButton", {
		Name = "Home", Parent = shell, Position = UDim2.fromOffset(70, H - 32), Size = UDim2.fromOffset(150, 24),
		BackgroundTransparency = 1, Text = "", ZIndex = 4,
	})
	local homeLine = box(homeBar, 15, 12, 120, 5, WHITE, 3)

	local function paintWall()
		local colors = wallpapers[player:GetAttribute("Wallpaper") or 1] or wallpapers[1]
		local top, mid, low = hex(colors[1]), hex(colors[2]), hex(colors[3])
		gradient.Rotation, gradient.Color = 90, ColorSequence.new({
			ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.36, mid), ColorSequenceKeypoint.new(0.62, low), ColorSequenceKeypoint.new(1, low),
		})
		scene.sun.BackgroundColor3 = low:Lerp(WHITE, 0.65)
		for _, hill in scene.hills do
			hill.shape.BackgroundColor3 = mid:Lerp(top, hill.layer * 0.27):Lerp(hex(0x05060c), hill.layer * 0.17)
		end
		local bright1, deep = mid:Lerp(top, 0.6), top:Lerp(hex(0x05060c), 0.45)
		scene.water.Color, scene.near.Color = ColorSequence.new(bright1, deep), ColorSequence.new(bright1, bright1:Lerp(deep, 40 / (SH - shore)))
	end

	-- מצלמה: גוף המכשיר נהיה שקוף, ורואים דרכו את המשחק עצמו
	local bezel = box(shell, 10, 10, SW, SH, WHITE, 37)
	bezel.Name, bezel.BackgroundTransparency, bezel.Visible = "Bezel", 1, false
	style.edge(bezel, 0x0c0d10, 10)
	local zoom
	local function lens(level) -- 1 בלי זום, nil סוגר את המצלמה
		shell.BackgroundTransparency = level and 1 or 0
		wall.Visible, bezel.Visible = level == nil, level ~= nil
		local camera = workspace.CurrentCamera
		if camera and (level or zoom) then
			camera.FieldOfView = level and math.deg(2 * math.atan(math.tan(math.rad(35)) / level)) or 70
		end
		zoom = level
	end
	-- בהירות: שכבה כהה מעל המסך. אפשר לשנות במרכז השליטה
	local dim = box(shell, 10, 10, SW, SH, hex(0x000000), 37)
	dim.Name, dim.BackgroundTransparency, dim.ZIndex = "Dim", 1, 8
	local bright, quiet = 1, false

	local function show(draw, dark)
		clear(content)
		if zoom then
			lens()
		end
		current = draw
		openChat = nil
		local ink = dark and INK or WHITE
		clock.TextColor3, homeLine.BackgroundColor3, cellEdge.Color = ink, ink, ink
		for i, sign in signs do
			sign[i == 5 and "TextColor3" or "BackgroundColor3"] = ink
		end
		draw()
	end

	local home
	local function page(title, color)
		local sheet = box(content, 0, 0, SW, SH, color or PAPER, 37)
		sheet.Name = "Page"
		text(sheet, 60, 44, SW - 78, 34, title, 23, color and WHITE or INK)
		tap(sheet, 14, 44, 40, 34, "‹", 30, color and WHITE or BLUE, nil, 0, function()
			home()
		end)
		return sheet
	end
	local function row(list, height)
		local item = box(list, 0, 0, SW - 32, height, WHITE, 14)
		return item
	end
	local function empty(list, message)
		text(list, 0, 0, SW - 32, 90, message, 15, GREY, "Center", true)
	end
	local function pick(list, onPick)
		local people = others()
		for _, other in people do
			local b = tap(list, 0, 0, SW - 32, 46, nameOf(other), 16, INK, WHITE, 14, function()
				onPick(other)
			end)
			b.Name = "Person"
		end
		if #people == 0 then
			empty(list, "אין כרגע שחקנים אחרים בעיר")
		end
	end

	------------------------------------------------------------ ניווט: סימון בעולם
	local target
	local function stopRoute(name)
		if target and (not name or target.name == name) then
			target.part:Destroy()
			if islandUntil == 0 then
				islandText.Text = ""
			end
			target = nil
		end
	end
	local function routeTo(name, x, z)
		stopRoute()
		local part = make("Part", {
			Name = "RouteMark", Parent = workspace, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Size = Vector3.new(60, 1.6, 1.6), Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = BLUE, Transparency = 0.55,
			CFrame = CFrame.new(x, 30, z) * CFrame.Angles(0, 0, math.pi / 2),
		})
		local tag = make("BillboardGui", {
			Name = "Tag", Parent = part, Size = UDim2.fromOffset(190, 48), AlwaysOnTop = true, Adornee = part, MaxDistance = 5000,
		})
		local label = make("TextLabel", {
			Parent = tag, Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLUE, BackgroundTransparency = 0.15, BorderSizePixel = 0,
			Text = name, TextSize = 16, TextColor3 = WHITE, Font = Enum.Font.GothamBold,
		}, { corner(12) })
		target = { name = name, x = x, z = z, part = part, label = label }
		toast("ניווט אל " .. name)
	end

	------------------------------------------------------------ אפליקציות
	local apps = {}

	local function vehiclesApp()
		local sheet = page("הרכבים שלי")
		local list = scroll(sheet, 16, 92, SW - 32, SH - 130)
		local owned = string.split(player:GetAttribute("Vehicles") or "", ",")
		local count = 0
		for id, info in Config.Vehicles do
			if table.find(owned, id) or (info.PoliceOnly and player:GetAttribute("IsPolice")) then
				count += 1
				local item = row(list, 62)
				item.LayoutOrder = info.Order
				style.emoji(item, 194, 11, 30, style.VEHICLES[id] or "🛵", "drive")
				text(item, 92, 8, 98, 26, info.Name, 15, INK)
				text(item, 92, 32, 98, 20, info.Speed .. " מהירות", 12, GREY, "Right", true)
				tap(item, 12, 14, 76, 34, "להזמין", 15, WHITE, BLUE, 17, function()
					if ask("spawnVehicle", { id = id }).ok then
						phone.close()
					end
				end)
			end
		end
		if count == 0 then
			empty(list, "עוד אין לך רכב. אפשר לקנות בחנות הרכבים.")
		end
		local b = tap(list, 0, 0, SW - 32, 46, "⚙️ קפיצים, הרמת גלגל והיגוי", 14, WHITE, hex(0x7b5cff), 14, function()
			phone.close()
			kit.openSettings()
		end)
		b.LayoutOrder = 100
	end

	local function mapApp()
		local sheet = page("מפה")
		local scale = 0.27
		local function at(x, z)
			return 46 + (x + 330) * scale, 88 + (z + 620) * scale
		end
		local function land(x0, x1, z0, z1, color, radius)
			local x, y = at(x0, z0)
			return box(sheet, x, y, (x1 - x0) * scale, (z1 - z0) * scale, color, radius)
		end
		land(-330, 330, -620, 118, hex(0xf0e2c4), 10)
		land(-330, 330, 100, 260, hex(0x6ec6da), 10)
		land(-330, 330, 97, 118, hex(0xf7e7b8))
		for _, x in { -180, 0, 180 } do
			land(x - 11, x + 11, -550, 82, WHITE)
		end
		for _, z in { -540, -380, -220, -60, 70 } do
			land(-320, 320, z - 11, z + 11, WHITE)
		end
		land(-80, -20, 6, 50, hex(0xb9dda0), 3)
		land(-294, -198, -362, -238, hex(0xc9a06c), 3) -- חווה
		land(-162, -18, -362, -238, hex(0xf3c9a0), 3) -- שוק
		land(22, 158, -356, -266, hex(0xc9b3f0), 3) -- מגה אילת
		land(200, 292, -362, -246, hex(0xd9cfa8), 3)
		land(-294, -198, -522, -398, hex(0x9fd0ee), 3)
		land(-160, -20, -522, -398, hex(0xc4dfab), 3)
		land(34, 146, -496, -426, hex(0x8cc878), 3)
		land(76, 84, 97, 150, hex(0xc99a63))
		land(-234, -226, 97, 230, hex(0xc99a63))
		land(180, 188, 97, 220, hex(0xc99a63))
		for _, place in Config.Places do
			local x, y = at(place.X, place.Z)
			tap(sheet, x - 9, y - 9, 18, 18, place.Icon, 13, INK, nil, 9, function()
				routeTo(place.Name, place.X, place.Z)
			end)
		end
		local goal = box(sheet, 0, 0, 10, 10, RED, 5)
		local me = box(sheet, 0, 0, 12, 12, BLUE, 6)
		make("UIStroke", { Parent = me, Color = WHITE, Thickness = 2 })
		local function update()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			me.Visible = root ~= nil
			if root then
				local x, y = at(math.clamp(root.Position.X, -330, 330), math.clamp(root.Position.Z, -620, 250))
				me.Position = UDim2.fromOffset(x - 6, y - 6)
			end
			goal.Visible = target ~= nil
			if target then
				local x, y = at(target.x, target.z)
				goal.Position = UDim2.fromOffset(x - 5, y - 5)
			end
		end
		update()
		task.spawn(function()
			while sheet.Parent do
				update()
				task.wait(0.25)
			end
		end)
		local list = scroll(sheet, 16, 334, SW - 32, SH - 372, 6)
		if target then
			tap(list, 0, 0, SW - 32, 38, "להפסיק ניווט", 15, WHITE, RED, 12, function()
				stopRoute()
				show(mapApp, true)
			end)
		end
		for i, place in Config.Places do
			local b = tap(list, 0, 0, SW - 32, 38, place.Name .. "  " .. place.Icon, 15, INK, WHITE, 12, function()
				routeTo(place.Name, place.X, place.Z)
				phone.close()
			end)
			b.LayoutOrder = i
		end
	end

	local function bankApp()
		local sheet = page("בנק")
		local card = box(sheet, 16, 90, SW - 32, 92, WHITE, 18)
		style.paint(card, 0x7b5cff, 0x14b8c4, 25)
		style.emoji(card, 12, 12, 26, "💎", "pulse")
		text(card, 16, 12, SW - 64, 20, "היתרה שלך", 13, hex(0xf0ecff), "Right", true)
		text(card, 16, 34, SW - 64, 42, money(player:GetAttribute("Money") or 0), 32, WHITE)
		tap(sheet, 16, 192, SW - 32, 42, "להעביר כסף", 16, WHITE, BLUE, 14, function()
			show(function()
				local choose = page("למי להעביר?")
				pick(scroll(choose, 16, 92, SW - 32, SH - 130), function(other)
					show(function()
						local sums = page("כמה להעביר?")
						text(sums, 16, 86, SW - 32, 26, "ל: " .. nameOf(other), 16, GREY, "Center", true)
						for i, amount in Config.Phone.Transfers do
							tap(sums, 16, 122 + (i - 1) * 56, SW - 32, 48, money(amount), 19, WHITE, GREEN, 14, function()
								if ask("transfer", { userId = other.UserId, amount = amount }).ok then
									phone.refresh(bankApp)
								end
							end)
						end
					end, true)
				end)
			end, true)
		end)
		text(sheet, 16, 244, SW - 32, 22, "פעולות אחרונות", 14, GREY)
		local list = scroll(sheet, 16, 270, SW - 32, SH - 308, 6)
		for i = #data.log, 1, -1 do
			local entry = data.log[i]
			local item = row(list, 48)
			item.LayoutOrder = #data.log - i
			text(item, 90, 5, 136, 22, entry.text, 14, INK)
			text(item, 90, 26, 136, 16, ago(entry.at), 11, GREY, "Right", true)
			text(item, 10, 0, 80, 48, (entry.amount > 0 and "+" or "") .. money(entry.amount), 15, entry.amount > 0 and GREEN or INK, "Left")
		end
		if #data.log == 0 then
			empty(list, "עוד אין פעולות")
		end
	end

	local chatWith
	local function messagesApp()
		unread = 0
		phone.badge()
		local sheet = page("הודעות")
		tap(sheet, 16, 88, SW - 32, 40, "הודעה חדשה", 15, WHITE, GREEN, 14, function()
			show(function()
				local choose = page("למי לכתוב?")
				pick(scroll(choose, 16, 92, SW - 32, SH - 130), function(other)
					chatWith(other.UserId, nameOf(other))
				end)
			end, true)
		end)
		local list = scroll(sheet, 16, 138, SW - 32, SH - 176, 6)
		local seen = {}
		for i = #data.inbox, 1, -1 do
			local entry = data.inbox[i]
			if not seen[entry.id] then
				seen[entry.id] = true
				local item = row(list, 58)
				item.LayoutOrder = #data.inbox - i
				text(item, 74, 7, 152, 22, entry.name, 16, INK)
				text(item, 12, 30, 214, 20, (entry.mine and "אתה: " or "") .. entry.text, 13, GREY, "Right", true)
				text(item, 10, 8, 64, 18, ago(entry.at), 11, GREY, "Left", true)
				tap(item, 0, 0, SW - 32, 58, "", 1, INK, nil, 14, function()
					chatWith(entry.id, entry.name)
				end)
			end
		end
		if #data.inbox == 0 then
			empty(list, "עוד אין הודעות")
		end
	end
	function chatWith(id, name)
		local function draw()
			local sheet = page(name)
			openChat = id
			local answers = Players:GetPlayerByUserId(id) ~= nil
			local list = scroll(sheet, 12, 88, SW - 24, answers and 262 or SH - 126, 6)
			for i, entry in data.inbox do
				if entry.id == id then
					local line = make("Frame", { Parent = list, Size = UDim2.fromOffset(SW - 32, 44), BackgroundTransparency = 1, LayoutOrder = i })
					local wide = entry.x and 196 or math.clamp((utf8.len(entry.text) or 10) * 9 + 28, 60, 196)
					local bubble = box(line, entry.mine and SW - 32 - wide or 0, 0, wide, 42, entry.mine and BLUE or LINE, 16)
					local ink = entry.mine and WHITE or INK
					text(bubble, entry.x and 62 or 8, 0, wide - (entry.x and 70 or 16), 42, entry.text, 13, ink, "Center", true)
					if entry.x and not entry.mine then
						tap(bubble, 6, 7, 54, 28, "ניווט", 13, WHITE, GREEN, 12, function()
							routeTo(name, entry.x, entry.z)
							phone.close()
						end)
					end
				end
			end
			list.CanvasPosition = Vector2.new(0, 10000)
			if not answers then
				return
			end
			local options = scroll(sheet, 12, 358, SW - 24, SH - 392, 5)
			local function send(label, payload, order)
				local b = tap(options, 0, 0, SW - 32, 32, label, 14, INK, WHITE, 12, function()
					payload.userId = id
					if ask("message", payload).ok then
						phone.refresh(draw)
					end
				end)
				b.LayoutOrder = order
			end
			send("📍 לשלוח את המיקום שלי", { location = true }, 0)
			for i, message in Config.Phone.Messages do
				send(message, { index = i }, i)
			end
		end
		show(draw, true)
	end

	local function policeApp()
		local sheet = page("מוקד 100")
		style.emoji(sheet, SW / 2 - 33, 82, 50, "🚨", "alarm")
		text(sheet, 20, 156, SW - 40, 44, "הדיווח מגיע לכל השוטרים בעיר יחד עם המיקום שלך.", 14, GREY, "Center", true)
		for i, report in Config.Phone.Reports do
			tap(sheet, 16, 212 + (i - 1) * 60, SW - 32, 50, report, 17, WHITE, hex(0x1b3a8a), 16, function()
				if ask("report", { index = i }).ok then
					home()
				end
			end)
		end
	end

	local function walletApp()
		local sheet = page("ארנק")
		for i, card in { { "id", "תעודת זהות", 0x14b8c4, 0x1b4fae, "🪪" }, { "license", "רישיון נהיגה", 0xff9a3c, 0xd9366f, "🛵" } } do
			local y = 94 + (i - 1) * 132
			local face = box(sheet, 16, y, SW - 32, 120, WHITE, 18)
			style.paint(face, card[3], card[4], 30)
			style.emoji(face, 14, 10, 32, card[5], "wiggle")
			text(face, 16, 14, SW - 64, 26, card[2], 19, WHITE)
			text(face, 16, 46, SW - 64, 22, tostring(player:GetAttribute("RpName") or ""), 16, WHITE, "Right", true)
			text(face, 16, 84, SW - 64, 22, tostring(player:GetAttribute("IdNumber") or ""), 15, WHITE, "Left", true)
			tap(face, 0, 0, SW - 32, 120, "", 1, WHITE, nil, 18, function()
				phone.close()
				kit.showCard(player, card[1])
			end)
		end
	end

	local function weatherApp()
		local raining = workspace:GetAttribute("Rain") == true
		local sheet = page("מזג אוויר", raining and hex(0x4d6478) or hex(0x3b93d6))
		text(sheet, 20, 80, SW - 40, 30, "אילת", 24, WHITE, "Center")
		style.paint(sheet, raining and 0x2d3f57 or 0x1f6fd0, raining and 0x7d93a6 or 0xffc27a, 80)
		style.emoji(sheet, SW / 2 - 34, 108, 52, raining and "🌧️" or "☀️", raining and "float" or "spin")
		local base = raining and 19 or 34
		text(sheet, 20, 176, SW - 40, 58, base .. "°", 56, WHITE, "Center")
		text(sheet, 20, 234, SW - 40, 22, (raining and "גשום, כדאי לנהוג לאט" or "שמשי וחם") .. "  ·  הים 24°", 14, WHITE, "Center", true)
		local function pane(y, h)
			local p = box(sheet, 14, y, SW - 28, h, WHITE, 18)
			p.BackgroundTransparency = 0.82
			style.edge(p, 0xffffff, 1, 0.65)
			return p
		end
		local hours = pane(268, 84)
		local hour = tonumber(os.date("%H")) or 12
		for i = 0, 4 do -- השעות הקרובות. בלילה קר יותר
			local at = (hour + i) % 24
			local night = at < 6 or at >= 19
			local x = SW - 28 - 48 - i * 48
			text(hours, x, 7, 46, 16, i == 0 and "עכשיו" or string.format("%02d:00", at), 11, WHITE, "Center", true)
			style.emoji(hours, x + 11, 25, 19, raining and "🌧️" or night and "🌙" or "☀️", "float")
			text(hours, x, 57, 46, 20, base - i - (night and 6 or 0) .. "°", 15, WHITE, "Center")
		end
		local week = pane(360, 160)
		local names, today = { "ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שבת" }, tonumber(os.date("%w")) or 0
		for i = 0, 4 do
			local y, low, high = 6 + i * 30, 21 + (today + i) % 3, 32 + (today + i * 2) % 5
			text(week, 158, y, 74, 28, i == 0 and "היום" or names[(today + i) % 7 + 1], 14, WHITE)
			style.emoji(week, 134, y + 4, 15, "☀️", "spin")
			text(week, 102, y, 30, 28, low .. "°", 13, WHITE, "Center", true)
			local track = box(week, 42, y + 12, 58, 5, hex(0x0c0d10), 3)
			track.BackgroundTransparency = 0.7
			style.paint(box(track, 6, 0, (high - 24) * 4, 5, WHITE, 3), 0xff6a3c, 0xffd35c, 0)
			text(week, 8, y, 32, 28, high .. "°", 13, WHITE, "Center")
		end
	end

	local function cameraApp()
		lens(1)
		local sheet = make("Frame", { Name = "Page", Parent = content, Size = UDim2.fromOffset(SW, SH), BackgroundTransparency = 1 })
		local DARK = hex(0x0c0d10)
		for _, y in { 0, 412 } do -- פס שחור למעלה ולמטה, ובאמצע רואים את המשחק
			box(sheet, 0, y, SW, y == 0 and 84 or SH - 412, DARK, 37)
			box(sheet, 0, y == 0 and 42 or y, SW, 42, DARK)
		end
		tap(sheet, 14, 44, 40, 34, "‹", 30, WHITE, nil, 0, function()
			home()
		end)
		text(sheet, 60, 46, SW - 120, 30, "מצלמה", 17, hex(0xffd35c), "Center")
		for i = 1, 2 do -- קווי עזר
			box(sheet, SW * i / 3, 84, 1, 328, WHITE).BackgroundTransparency = 0.65
			box(sheet, 0, 84 + 328 * i / 3, SW, 1, WHITE).BackgroundTransparency = 0.65
		end
		local focus = box(sheet, SW / 2 - 30, 218, 60, 60, WHITE, 8)
		focus.BackgroundTransparency = 1
		style.edge(focus, 0xffd35c, 1.5, 0.2)
		local levels = {}
		local function pickZoom(level)
			lens(level)
			for value, b in levels do
				b.TextColor3 = value == level and hex(0xffd35c) or WHITE
				b.BackgroundTransparency = value == level and 0.25 or 0.55
			end
		end
		for i, level in { 0.5, 1, 2, 5 } do
			levels[level] = tap(sheet, 53 + (i - 1) * 42, 372, 34, 32, level .. "x", 12, WHITE, DARK, 16, function()
				pickZoom(level)
			end)
			levels[level].Name = "Zoom_" .. level
		end
		pickZoom(1)
		local preview = make("ImageLabel", {
			Name = "Shot", Parent = sheet, Position = UDim2.fromOffset(24, 440), Size = UDim2.fromOffset(52, 52),
			BackgroundColor3 = hex(0x23262d), BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop,
		}, { corner(12) })
		style.edge(preview, 0xffffff, 1, 0.6)
		local shot
		local save = tap(sheet, SW - 88, 448, 72, 36, "לשמור", 14, WHITE, BLUE, 18, function()
			if shot then
				pcall(function()
					game:GetService("CaptureService"):PromptSaveCapturesToGallery({ shot }, function() end)
				end)
			end
		end)
		save.Visible = false
		local busy = false
		local shutter = tap(sheet, SW / 2 - 29, 437, 58, 58, "", 1, WHITE, WHITE, 29, function()
			if busy then
				return
			end
			busy = true
			kit.gui.Enabled = false
			task.wait(0.15)
			local ok = pcall(function()
				game:GetService("CaptureService"):CaptureScreenshot(function(id)
					kit.gui.Enabled = true
					busy = false
					if preview.Parent then
						shot, preview.Image, save.Visible = id, id, true
					end
				end)
			end)
			if not ok then
				toast("המצלמה לא זמינה במכשיר הזה", true)
			end
			task.wait(ok and 3 or 0)
			kit.gui.Enabled, busy = true, false -- גם אם הצילום נתקע, הממשק חוזר
		end)
		shutter.Name = "Shutter"
		local ring = box(sheet, SW / 2 - 35, 431, 70, 70, WHITE, 35)
		ring.BackgroundTransparency = 1
		style.edge(ring, 0xffffff, 3)
		text(sheet, 20, 506, SW - 40, 18, "מה שרואים במסגרת זה מה שמצלמים", 11, GREY, "Center", true)
	end

	local function settingsApp()
		local sheet = page("הגדרות")
		local about = box(sheet, 16, 90, SW - 32, 62, WHITE, 16)
		text(about, 14, 8, SW - 60, 24, Config.Phone.Name, 17, INK)
		text(about, 14, 33, SW - 60, 20, "הטלפון של " .. nameOf(player), 13, GREY, "Right", true)
		text(sheet, 16, 162, SW - 32, 22, "רקע", 14, GREY)
		for i, pair in wallpapers do
			local x, y = 16 + ((i - 1) % 4) * 61, 188 + (i - 1) // 4 * 62
			local b = tap(sheet, x, y, 55, 56, i == player:GetAttribute("Wallpaper") and "✓" or "", 24, WHITE, WHITE, 16, function()
				if ask("setWallpaper", { index = i }).ok then
					task.wait(0.1)
					paintWall()
					if current == settingsApp then
						show(settingsApp, true)
					end
				end
			end)
			make("UIGradient", { Parent = b, Rotation = 65, Color = blend(pair) })
		end
		local box_ = box(sheet, 16, 382, SW - 32, 112, WHITE, 16)
		text(box_, 14, 8, SW - 60, 24, "שמירה אוטומטית", 16, INK)
		local at = player:GetAttribute("SavedAt")
		local state = text(box_, 14, 32, SW - 60, 20, at and "נשמר " .. ago(at) or "עוד לא נשמר בכניסה הזאת", 13, GREY, "Right", true)
		tap(box_, 12, 62, SW - 56, 38, "לשמור עכשיו", 15, WHITE, GREEN, 14, function()
			if ask("saveNow").ok then
				state.Text = "נשמר עכשיו"
			end
		end)
	end

	local function calcApp()
		local sheet = page("מחשבון", hex(0x0c0d10))
		local shown, before, sign, fresh = "0", nil, nil, true
		local display = text(sheet, 16, 88, SW - 32, 76, "0", 46, WHITE)
		display.Name = "Sum"
		local function solve()
			local a, b = before or 0, tonumber(shown) or 0
			local out = sign == "+" and a + b or sign == "-" and a - b or sign == "×" and a * b or sign == "÷" and (b ~= 0 and a / b or nil)
			return out and string.format("%.10g", out) or "אי אפשר"
		end
		local function press(key)
			if tonumber(key) or key == "." then
				if fresh then
					shown, fresh = key == "." and "0." or key, false
				elseif #shown < 10 and not (key == "." and string.find(shown, ".", 1, true)) then
					shown = shown == "0" and key ~= "." and key or shown .. key
				end
			elseif key == "C" then
				shown, before, sign, fresh = "0", nil, nil, true
			else
				if sign and not fresh then
					shown = solve()
				end
				before, sign, fresh = tonumber(shown), key ~= "=" and key or nil, true
			end
			display.Text = shown
		end
		for i, key in { "7", "8", "9", "÷", "4", "5", "6", "×", "1", "2", "3", "-", "C", "0", ".", "+" } do
			local sum = i % 4 == 0
			tap(sheet, 14 + (i - 1) % 4 * 62, 176 + (i - 1) // 4 * 64, 56, 56, key, 25, WHITE, sum and hex(0xff9a3c) or key == "C" and hex(0x7b5cff) or hex(0x2a2e37), 28, function()
				press(key)
			end)
		end
		tap(sheet, 14, 434, SW - 28, 54, "=", 28, WHITE, hex(0xf2426b), 27, function()
			press("=")
		end)
	end

	local watch: any = { total = 0 } -- הסטופר ממשיך לרוץ גם כשהטלפון סגור
	local function watchApp()
		local sheet = page("סטופר", hex(0x141030))
		style.paint(sheet, 0x141030, 0x46208c, 80)
		style.emoji(sheet, SW / 2 - 40, 96, 60, "⏱️", "wiggle")
		local face = text(sheet, 0, 190, SW, 70, "", 50, WHITE, "Center")
		local function tell()
			local time = watch.total + (watch.from and os.clock() - watch.from or 0)
			face.Text = string.format("%02d:%04.1f", time // 60, time % 60)
		end
		local go
		go = tap(sheet, 40, 290, SW - 80, 54, watch.from and "לעצור" or "להתחיל", 20, WHITE, watch.from and RED or GREEN, 27, function()
			if watch.from then
				watch.total += os.clock() - watch.from
				watch.from = nil
			else
				watch.from = os.clock()
			end
			go.Text, go.BackgroundColor3 = watch.from and "לעצור" or "להתחיל", watch.from and RED or GREEN
			tell()
		end)
		tap(sheet, 40, 354, SW - 80, 44, "לאפס", 16, WHITE, hex(0x5a4a96), 22, function()
			watch.total, watch.from = 0, watch.from and os.clock() or nil
			tell()
		end)
		text(sheet, 20, 424, SW - 40, 40, "🏍️ השיא שלך הפעם על גלגל אחד: " .. string.format("%.1f", player:GetAttribute("BestWheelie") or 0) .. " שניות", 14, WHITE, "Center", true)
		tell()
		task.spawn(function()
			while sheet.Parent do
				tell()
				task.wait(0.1)
			end
		end)
	end

	-- שם, סמיילי, שני צבעים, מה נפתח, איך הסמיילי זז
	apps = {
		{ "מפה", "🗺️", 0x7fdc8a, 0x1f9d63, mapApp, "wiggle" }, { "בנק", "💳", 0x7b5cff, 0x14b8c4, bankApp, "bounce" },
		{ "ארנק", "🪪", 0x4a5570, 0x171b26, walletApp, "wiggle" }, { "מוקד 100", "🚨", 0x3d6bff, 0xc8202a, policeApp, "alarm" },
		{ "הדברים", "🎒", 0xffb04d, 0xf2426b, "things", "bounce" }, { "רכב", "🏍️", 0x14d0c4, 0x3d6bff, "settings", "drive" },
		{ "מחשבון", "🧮", 0xff9a3c, 0xd9661a, calcApp, "wiggle" }, { "סטופר", "⏱️", 0xc04bff, 0x4a22a8, watchApp, "ring" },
		{ "מזג אוויר", "⛅", 0x6cc2ee, 0x1f73d0, weatherApp, "float" }, { "מצלמה", "📷", 0x9aa4b2, 0x3f4753, cameraApp, "pulse" },
		{ "הגדרות", "⚙️", 0xb9c0ca, 0x5d6673, settingsApp, "spin" }, { "פנס", "🔦", 0x3a4050, 0x101218, "torch", "wiggle" },
	}
	local FULL: any = { [weatherApp] = true, [cameraApp] = true, [calcApp] = true, [watchApp] = true } -- אפליקציות עם רקע משלהן

	local function flip() -- פנס
		if ask("torch", { value = not torchOn }).ok then
			torchOn = not torchOn
			return true
		end
		return false
	end
	local function icon(parent, x, y, info, label)
		local b = tap(parent, x, y, 54, 54, "", 27, WHITE, WHITE, 16, function()
			local act = info[5]
			if act == "torch" then
				if flip() then
					home()
				end
				return
			elseif act == "things" or act == "settings" then
				phone.close()
				kit[act == "things" and "openThings" or "openSettings"]()
				return
			end
			show(act, not FULL[act])
			local sheet = content:FindFirstChild("Page")
			if sheet then -- האפליקציה נפתחת מתוך האייקון
				local grow = make("UIScale", { Parent = sheet, Scale = 0.8 })
				TweenService:Create(grow, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
		b.Name = "App_" .. info[1]
		local on = info[5] == "torch" and torchOn
		style.paint(b, on and 0xffe27a or info[3], on and 0xf5a623 or info[4], 60)
		make("UIGradient", { Parent = style.edge(b, 0xffffff, 1.2, 0.2), Rotation = 60, Transparency = NumberSequence.new({ -- ברק על השפה
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.9), NumberSequenceKeypoint.new(1, 0.4),
		}) })
		local shine = box(b, 0, 0, 54, 54, WHITE, 16)
		shine.BackgroundTransparency = 0.6
		make("UIGradient", { Parent = shine, Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1),
		}) })
		style.emoji(b, 9, 9, 28, info[2], info[6])
		if label then
			text(parent, x - 8, y + 56, 70, 16, info[1], 11, WHITE, "Center", true)
		end
		if info[1] == "הודעות" and unread > 0 then
			local dot = box(b, 38, -6, 22, 22, RED, 11)
			text(dot, 0, 0, 22, 22, tostring(unread), 12, WHITE, "Center")
		end
	end

	local function glass(parent, x, y, w, h, radius) -- לוח זכוכית שקוף
		local pane = box(parent, x, y, w, h, hex(0x10131c), radius)
		pane.BackgroundTransparency = 0.58
		make("UIGradient", { Parent = style.edge(pane, 0xffffff, 1.2, 0.15), Rotation = 55, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.88), NumberSequenceKeypoint.new(1, 0.35),
		}) })
		return pane
	end
	local function homeScreen()
		local raining = workspace:GetAttribute("Rain") == true
		for i, widget in {
			{ raining and "19°" or "34°", raining and "גשם באילת" or "שמש באילת", raining and "🌧️" or "☀️", raining and "float" or "spin" },
			{ money(player:GetAttribute("Money") or 0), "בחשבון", "💰", "pulse" },
		} do
			local card = glass(content, 14 + (i - 1) * 125, 54, 117, 94, 22)
			style.emoji(card, 40, 6, 28, widget[3], widget[4])
			text(card, 6, 42, 105, 28, widget[1], 20, WHITE, "Center")
			text(card, 6, 68, 105, 18, widget[2], 12, WHITE, "Center", true)
		end
		for i, info in apps do
			icon(content, 13 + (3 - (i - 1) % 4) * 63, 162 + (i - 1) // 4 * 84, info, true)
		end
		local dock = glass(content, 12, SH - 112, SW - 24, 78, 28)
		dock.BackgroundColor3, dock.BackgroundTransparency = WHITE, 0.72
		for i, info in { { "הרכבים", "🛵", 0xffa34d, 0xf2426b, vehiclesApp, "drive" }, { "הודעות", "💬", 0x5fe08a, 0x1f9d4f, messagesApp, "bounce" }, { "מפה", "🗺️", 0x7fdc8a, 0x14918a, mapApp, "wiggle" } } do
			icon(dock, 22 + (3 - i) * 74, 12, info)
		end
	end
	function home()
		show(homeScreen, false)
	end

	local function lockScreen()
		style.emoji(content, SW / 2 - 12, 42, 18, "🔒", "ring")
		local days, months = { "ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שבת" },
			{ "ינואר", "פברואר", "מרץ", "אפריל", "מאי", "יוני", "יולי", "אוגוסט", "ספטמבר", "אוקטובר", "נובמבר", "דצמבר" }
		text(content, 0, 70, SW, 24, "יום " .. days[(tonumber(os.date("%w")) or 0) + 1] .. ", " .. (tonumber(os.date("%d")) or 1) .. " ב" .. months[tonumber(os.date("%m")) or 1], 17, WHITE, "Center")
		text(content, 0, 92, SW, 96, os.date("%H:%M"), 78, WHITE, "Center").Name = "Time"
		local pane = glass(content, 14, 198, SW - 28, 50, 18)
		local raining = workspace:GetAttribute("Rain") == true
		style.emoji(pane, 200, 8, 25, raining and "🌧️" or "☀️", raining and "float" or "spin")
		text(pane, 12, 0, 184, 50, (raining and "19° גשם" or "34° שמש") .. "  ·  " .. money(player:GetAttribute("Money") or 0), 15, WHITE)
		if unread > 0 then
			local last = data.inbox[#data.inbox]
			local card = box(content, 14, 258, SW - 28, 62, WHITE, 18)
			card.BackgroundTransparency = 0.15
			text(card, 12, 8, SW - 52, 22, last and last.name or "הודעות", 15, INK)
			text(card, 12, 31, SW - 52, 20, last and last.text or "", 13, INK, "Right", true)
		end
		text(content, 0, SH - 66, SW, 24, "לוחצים כדי לפתוח", 14, WHITE, "Center", true)
		tap(content, 0, 0, SW, SH, "", 1, WHITE, nil, 0, function()
			locked = false
			home()
		end).Name = "Unlock"
		for i, x in { 26, SW - 78 } do -- פנס ומצלמה בלי לפתוח
			local b
			b = tap(content, x, SH - 124, 52, 52, "", 1, WHITE, hex(0x0c0d10), 26, function()
				if i == 2 then
					locked = false
					show(cameraApp, false)
				elseif flip() then
					b.BackgroundColor3 = torchOn and hex(0xf5a623) or hex(0x0c0d10)
				end
			end)
			b.Name = i == 1 and "QuickTorch" or "QuickCamera"
			b.BackgroundTransparency = 0.4
			b.BackgroundColor3 = i == 1 and torchOn and hex(0xf5a623) or hex(0x0c0d10)
			style.emoji(b, 9, 9, 25, i == 1 and "🔦" or "📷", "wiggle")
		end
	end

	local function controls() -- מרכז השליטה: נוגעים בפינה עם הסוללה
		text(content, 20, 52, SW - 40, 30, "מרכז השליטה", 20, WHITE)
		text(content, 20, 52, 90, 30, battery() .. "%", 15, WHITE, "Left", true)
		local function toggle(i, name, glyph, label, on, color, act)
			local x, y = 14 + (i - 1) % 2 * 125, 92 + (i - 1) // 2 * 82
			local pane = glass(content, x, y, 117, 72, 24)
			local dot = box(pane, 72, 17, 38, 38, on and hex(color) or hex(0x4a5060), 19)
			style.emoji(dot, 7, 7, 19, glyph, "wiggle")
			text(pane, 6, 16, 62, 20, label, 13, WHITE)
			text(pane, 6, 36, 62, 18, on and "פועל" or "כבוי", 11, hex(0xd7dbe4), "Right", true)
			tap(pane, 0, 0, 117, 72, "", 1, WHITE, nil, 24, function()
				act()
				if current == controls then
					show(controls, false)
				end
			end).Name = "Control_" .. name
		end
		toggle(1, "quiet", "🌙", "שקט", quiet, 0x7b5cff, function()
			quiet = not quiet
		end)
		toggle(2, "torch", "🔦", "פנס", torchOn, 0xf5a623, flip)
		local pane = glass(content, 14, 176, SW - 28, 86, 24)
		text(pane, 14, 8, SW - 56, 22, "בהירות", 14, WHITE)
		style.emoji(pane, 12, 8, 17, "☀️", "spin")
		for i = 1, 5 do
			local value = 0.2 + i * 0.16
			local b = tap(pane, 12 + (i - 1) * 44, 40, 40, 32, "", 1, WHITE, bright >= value - 0.01 and WHITE or hex(0x4a5060), 10, function()
				bright = value
				dim.BackgroundTransparency = 0.25 + bright * 0.75
				show(controls, false)
			end)
			b.Name = "Bright_" .. i
		end
		for i, item in { { "📷", cameraApp }, { "🧮", calcApp }, { "⏱️", watchApp }, { "⚙️", settingsApp } } do
			local pane2 = glass(content, 14 + (i - 1) * 62, 274, 56, 56, 28)
			style.emoji(pane2, 12, 12, 24, item[1], "bounce")
			tap(pane2, 0, 0, 56, 56, "", 1, WHITE, nil, 28, function()
				locked = false
				show(item[2], item[2] == settingsApp)
			end)
		end
		text(content, 0, SH - 74, SW, 24, "הקו למטה חוזר לבית", 13, WHITE, "Center", true)
	end
	make("TextButton", {
		Name = "Controls", Parent = bar, Position = UDim2.fromOffset(178, 0), Size = UDim2.fromOffset(92, 38), BackgroundTransparency = 1, Text = "", ZIndex = 5,
	}).Activated:Connect(function()
		show(controls, false)
	end)

	homeBar.Activated:Connect(function()
		if current == controls and locked then
			show(lockScreen, false)
		elseif locked or current == homeScreen then
			phone.close()
		else
			home()
		end
	end)

	------------------------------------------------------------ פתיחה, סגירה ועדכון
	local function fetch()
		local ok, result = pcall(kit.request, "phoneData")
		if ok and type(result) == "table" and result.ok then
			data = result
		end
	end
	function phone.refresh(draw)
		fetch()
		if shell.Visible and draw then
			show(draw, true)
		end
	end
	function phone.badge()
		kit.onBadge(unread)
	end
	local function findTool()
		for _, holder in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } do
			for _, item in holder and holder:GetChildren() or {} do
				if item:IsA("Tool") and item:GetAttribute("Kind") == "phone" then
					return item
				end
			end
		end
		return nil
	end
	local function humanoid()
		return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	end
	function phone.open() -- מוציאים את הטלפון ליד, והמסך נפתח מהאירוע Equipped
		local tool, h = findTool(), humanoid()
		if not tool or not h or h.Health <= 0 then
			toast("אין לך טלפון כרגע", true)
			return
		end
		h:EquipTool(tool)
	end
	function phone.close()
		local h = humanoid()
		if h and shell.Visible then
			h:UnequipTools()
		end
		shell.Visible = false
	end
	phone.route, phone.stopRoute = routeTo, stopRoute
	function phone.toggle()
		if shell.Visible then
			phone.close()
		else
			phone.open()
		end
	end
	function phone.setup(tool)
		tool.Equipped:Connect(function()
			kit.onOpen()
			paintWall()
			torchOn = tool:GetAttribute("Torch") == true
			locked = true
			shell.Visible = true
			shell.Position = UDim2.new(1, -18, 1, 200) -- עולה מלמטה
			TweenService:Create(shell, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -18, 1, -10) }):Play()
			show(lockScreen, false)
			fetch()
		end)
		local function hide()
			shell.Visible = false
		end
		tool.Unequipped:Connect(hide)
		tool.Destroying:Connect(hide)
	end
	function phone.incoming(entry)
		fetch()
		if entry then
			if shell.Visible and openChat == entry.id then
				chatWith(entry.id, entry.name)
				return
			end
			unread += 1
			phone.badge()
			if shell.Visible then
				announce("💬", entry.name .. "\n" .. entry.text)
			elseif not quiet then
				toast("💬 " .. entry.name .. ": " .. entry.text)
			end
		end
		if shell.Visible and (current == homeScreen or current == lockScreen or current == messagesApp or current == bankApp) then
			show(current, current == messagesApp or current == bankApp)
		end
	end

	shell:GetPropertyChangedSignal("Visible"):Connect(function() -- סגירה תמיד מחזירה את המבט הרגיל
		if not shell.Visible and zoom then
			lens()
		end
	end)
	player:GetAttributeChangedSignal("Money"):Connect(function()
		if shell.Visible and (current == homeScreen or current == bankApp) then
			show(current, current == bankApp)
		end
	end)

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.3 then
			return
		end
		since = 0
		if shell.Visible then
			clock.Text = os.date("%H:%M")
			charge.Size = UDim2.fromOffset(20 * battery() / 100, 8)
			local now = content:FindFirstChild("Time")
			if now then
				now.Text = clock.Text
			end
			if islandUntil > 0 and os.clock() > islandUntil then
				islandUntil = 0
				islandText.Text = ""
				islandSize(false)
			end
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if target and root then
			local far = (Vector3.new(target.x, root.Position.Y, target.z) - root.Position).Magnitude
			if far < 14 then
				toast("הגעת אל " .. target.name)
				stopRoute()
			else
				target.label.Text = target.name .. "\n" .. math.floor(far) .. " מטר"
				if islandUntil == 0 then
					islandText.Text = "📍" .. math.floor(far)
				end
			end
		end
	end)

	return phone
end
