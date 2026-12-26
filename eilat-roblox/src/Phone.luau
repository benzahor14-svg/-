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
		{ 0x1b6f8f, 0xf28a4b }, { 0x101a3a, 0x5a3f9e }, { 0x0e5d57, 0x8fd8b0 },
		{ 0x7a2740, 0xf5b15c }, { 0x20242b, 0x59616d }, { 0x2b8bd6, 0xf6d9b0 },
	}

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
	}, { corner(46), make("UIStroke", { Color = hex(0x8f9aa3), Thickness = 3 }) }))
	box(shell, -5, 130, 3, 34, hex(0x8f9aa3), 1)
	box(shell, -5, 176, 3, 54, hex(0x8f9aa3), 1)
	box(shell, W + 2, 170, 3, 74, hex(0x8f9aa3), 1)
	local wall = box(shell, 10, 10, SW, SH, WHITE, 37)
	local gradient = make("UIGradient", { Parent = wall, Rotation = 65 })
	local content = make("Frame", {
		Name = "Content", Parent = shell, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(SW, SH), BackgroundTransparency = 1,
	})
	local bar = make("Frame", {
		Name = "Bar", Parent = shell, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(SW, 40), BackgroundTransparency = 1, ZIndex = 3,
	})
	local clock = text(bar, 22, 10, 60, 20, "", 14, WHITE, "Left")
	local signal = text(bar, 190, 10, 60, 20, "5G  🔋", 13, WHITE, "Right")
	box(bar, 97, 9, 76, 22, hex(0x000000), 11)
	local homeBar = make("TextButton", {
		Name = "Home", Parent = shell, Position = UDim2.fromOffset(70, H - 32), Size = UDim2.fromOffset(150, 24),
		BackgroundTransparency = 1, Text = "", ZIndex = 4,
	})
	local homeLine = box(homeBar, 15, 12, 120, 5, WHITE, 3)

	local function paintWall()
		local pair = wallpapers[player:GetAttribute("Wallpaper") or 1] or wallpapers[1]
		gradient.Color = ColorSequence.new(hex(pair[1]), hex(pair[2]))
	end

	local function show(draw, dark)
		clear(content)
		current = draw
		openChat = nil
		local ink = dark and INK or WHITE
		clock.TextColor3, signal.TextColor3, homeLine.BackgroundColor3 = ink, ink, ink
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
				text(item, 96, 8, 130, 26, info.Name, 17, INK)
				text(item, 96, 32, 130, 20, info.Speed .. " מהירות", 12, GREY, "Right", true)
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
		local card = box(sheet, 16, 90, SW - 32, 92, hex(0x15506b), 18)
		text(card, 16, 12, SW - 64, 20, "היתרה שלך", 13, hex(0xbfe0ea), "Right", true)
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
		text(sheet, 20, 88, SW - 40, 44, "הדיווח מגיע לכל השוטרים בעיר יחד עם המיקום שלך.", 14, GREY, "Center", true)
		for i, report in Config.Phone.Reports do
			tap(sheet, 16, 142 + (i - 1) * 60, SW - 32, 50, report, 17, WHITE, hex(0x1b3a8a), 16, function()
				if ask("report", { index = i }).ok then
					home()
				end
			end)
		end
	end

	local function walletApp()
		local sheet = page("ארנק")
		for i, card in { { "id", "תעודת זהות", 0x0f5e70 }, { "license", "רישיון נהיגה", 0xf2603f } } do
			local y = 94 + (i - 1) * 132
			local face = box(sheet, 16, y, SW - 32, 120, hex(card[3]), 18)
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
		text(sheet, 20, 120, SW - 40, 30, "אילת", 24, WHITE, "Center")
		text(sheet, 20, 156, SW - 40, 90, raining and "🌧️" or "☀️", 72, WHITE, "Center")
		text(sheet, 20, 256, SW - 40, 60, raining and "19°" or "34°", 54, WHITE, "Center")
		text(sheet, 20, 320, SW - 40, 30, raining and "גשום, כדאי לנהוג לאט" or "שמשי וחם", 17, WHITE, "Center", true)
		text(sheet, 20, 360, SW - 40, 26, "טמפרטורת הים 24°", 15, WHITE, "Center", true)
	end

	local function cameraApp()
		local sheet = page("מצלמה", hex(0x0c0d10))
		local preview = make("ImageLabel", {
			Parent = sheet, Position = UDim2.fromOffset(16, 92), Size = UDim2.fromOffset(SW - 32, 300),
			BackgroundColor3 = hex(0x1d2026), BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop,
		}, { corner(16) })
		local hint = text(preview, 10, 130, SW - 52, 40, "מכוונים את המבט ולוחצים על הכפתור", 14, GREY, "Center", true)
		local shot
		local save = tap(sheet, 60, 402, SW - 120, 34, "לשמור לגלריה", 14, WHITE, BLUE, 17, function()
			if shot then
				pcall(function()
					game:GetService("CaptureService"):PromptSaveCapturesToGallery({ shot }, function() end)
				end)
			end
		end)
		save.Visible = false
		local busy = false
		local shutter = tap(sheet, SW / 2 - 30, 446, 60, 60, "", 1, WHITE, WHITE, 30, function()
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
						shot, preview.Image, hint.Visible, save.Visible = id, id, false, true
					end
				end)
			end)
			if not ok then
				toast("המצלמה לא זמינה במכשיר הזה", true)
			end
			task.wait(ok and 3 or 0)
			kit.gui.Enabled, busy = true, false -- גם אם הצילום נתקע, הממשק חוזר
		end)
		make("UIStroke", { Parent = shutter, Color = GREY, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end

	local function settingsApp()
		local sheet = page("הגדרות")
		local about = box(sheet, 16, 90, SW - 32, 62, WHITE, 16)
		text(about, 14, 8, SW - 60, 24, Config.Phone.Name, 17, INK)
		text(about, 14, 33, SW - 60, 20, "הטלפון של " .. nameOf(player), 13, GREY, "Right", true)
		text(sheet, 16, 162, SW - 32, 22, "רקע", 14, GREY)
		for i, pair in wallpapers do
			local x, y = 16 + ((i - 1) % 3) * 82, 188 + (i - 1) // 3 * 84
			local b = tap(sheet, x, y, 74, 76, i == player:GetAttribute("Wallpaper") and "✓" or "", 24, WHITE, WHITE, 16, function()
				if ask("setWallpaper", { index = i }).ok then
					task.wait(0.1)
					paintWall()
					if current == settingsApp then
						show(settingsApp, true)
					end
				end
			end)
			make("UIGradient", { Parent = b, Rotation = 65, Color = ColorSequence.new(hex(pair[1]), hex(pair[2])) })
		end
		local box_ = box(sheet, 16, 368, SW - 32, 112, WHITE, 16)
		text(box_, 14, 8, SW - 60, 24, "שמירה אוטומטית", 16, INK)
		local at = player:GetAttribute("SavedAt")
		local state = text(box_, 14, 32, SW - 60, 20, at and "נשמר " .. ago(at) or "עוד לא נשמר בכניסה הזאת", 13, GREY, "Right", true)
		tap(box_, 12, 62, SW - 56, 38, "לשמור עכשיו", 15, WHITE, GREEN, 14, function()
			if ask("saveNow").ok then
				state.Text = "נשמר עכשיו"
			end
		end)
	end

	apps = {
		{ "מפה", "🗺️", 0x59b26b, mapApp }, { "בנק", "💳", 0x15506b, bankApp }, { "ארנק", "🪪", 0x2b2f38, walletApp }, { "מוקד 100", "🚨", 0x1b3a8a, policeApp },
		{ "מזג אוויר", "⛅", 0x3b93d6, weatherApp }, { "מצלמה", "📷", 0x5b626c, cameraApp }, { "הגדרות", "⚙️", 0x8a929b, settingsApp }, { "פנס", "🔦", 0x202329, "torch" },
	}

	local function icon(parent, x, y, info, label)
		local b = tap(parent, x, y, 52, 52, info[2], 27, WHITE, hex(info[3]), 14, function(...)
			if info[4] == "torch" then
				if ask("torch", { value = not torchOn }).ok then
					torchOn = not torchOn
					home()
				end
				return
			end
			show(info[4], info[4] ~= weatherApp and info[4] ~= cameraApp)
			local sheet = content:FindFirstChild("Page")
			if sheet then -- האפליקציה נפתחת מתוך האייקון
				local grow = make("UIScale", { Parent = sheet, Scale = 0.86 })
				TweenService:Create(grow, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
		b.Name = "App_" .. info[1]
		if label then
			text(parent, x - 8, y + 54, 68, 16, info[1], 11, WHITE, "Center", true)
		end
		if info[1] == "הודעות" and unread > 0 then
			local dot = box(b, 38, -6, 22, 22, RED, 11)
			text(dot, 0, 0, 22, 22, tostring(unread), 12, WHITE, "Center")
		end
		if info[4] == "torch" and torchOn then
			b.BackgroundColor3 = hex(0xf5c542)
		end
	end

	local function homeScreen()
		local raining = workspace:GetAttribute("Rain") == true
		for i, widget in { { raining and "🌧️  19°" or "☀️  34°", raining and "גשם באילת" or "שמש באילת" }, { money(player:GetAttribute("Money") or 0), "בחשבון" } } do
			local card = box(content, 14 + (i - 1) * 125, 52, 117, 92, hex(0x0c0d10), 20)
			card.BackgroundTransparency = 0.55
			text(card, 6, 20, 105, 32, widget[1], 20, WHITE, "Center")
			text(card, 6, 54, 105, 20, widget[2], 12, WHITE, "Center", true)
		end
		for i, info in apps do
			icon(content, 14 + (3 - (i - 1) % 4) * 63, 168 + (i - 1) // 4 * 86, info, true)
		end
		local dock = box(content, 12, SH - 104, SW - 24, 74, WHITE, 26)
		dock.BackgroundTransparency = 0.7
		for i, info in { { "הרכבים", "🛵", 0xf2603f, vehiclesApp }, { "הודעות", "💬", 0x2fb35a, messagesApp }, { "מפה", "🗺️", 0x59b26b, mapApp } } do
			icon(dock, 23 + (3 - i) * 74, 11, info)
		end
	end
	function home()
		show(homeScreen, false)
	end

	local function lockScreen()
		text(content, 0, 80, SW, 26, os.date("%d/%m/%Y"), 17, WHITE, "Center", true)
		text(content, 0, 106, SW, 80, os.date("%H:%M"), 68, WHITE, "Center")
		if unread > 0 then
			local last = data.inbox[#data.inbox]
			local card = box(content, 14, 220, SW - 28, 62, WHITE, 18)
			card.BackgroundTransparency = 0.15
			text(card, 12, 8, SW - 52, 22, last and last.name or "הודעות", 15, INK)
			text(card, 12, 31, SW - 52, 20, last and last.text or "", 13, INK, "Right", true)
		end
		text(content, 0, SH - 66, SW, 24, "לוחצים כדי לפתוח", 14, WHITE, "Center", true)
		tap(content, 0, 0, SW, SH, "", 1, WHITE, nil, 0, function()
			locked = false
			home()
		end).Name = "Unlock"
	end

	homeBar.Activated:Connect(function()
		if locked or current == homeScreen then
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
			toast("💬 " .. entry.name .. ": " .. entry.text)
		end
		if shell.Visible and (current == homeScreen or current == lockScreen or current == messagesApp or current == bankApp) then
			show(current, current == messagesApp or current == bankApp)
		end
	end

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
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if target and root then
			local far = (Vector3.new(target.x, root.Position.Y, target.z) - root.Position).Magnitude
			if far < 14 then
				toast("הגעת אל " .. target.name)
				stopRoute()
			else
				target.label.Text = target.name .. "\n" .. math.floor(far) .. " מטר"
			end
		end
	end)

	return phone
end
