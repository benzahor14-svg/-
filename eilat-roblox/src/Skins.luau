-- חלון הסקינים (לרכב ולדמות) וחלון שרת הקהילה
return function(kit)
	local Config, player, hex, style = kit.Config, kit.player, kit.hex, kit.style
	local text, frame, button = kit.text, kit.frame, kit.button
	local WHITE, INK, GREY = hex(0xffffff), hex(0x17303a), hex(0x6c7d84)
	local skins = {}

	local function has(id)
		return table.find(string.split(player:GetAttribute("Skins") or "", ","), id) ~= nil
	end
	local function open(win, refresh)
		local show = not win.Visible
		if show then
			kit.onOpen()
			refresh()
		end
		win.Visible = show
	end

	------------------------------------------------------------ סקינים
	local win = kit.window("Skins", 720, 520, hex(0xf4f1fb))
	style.paint(frame(win, 0, 0, 720, 62, WHITE, 16), 0xff3f8e, 0x3d4bff, 15)
	style.emoji(win, 662, 9, 34, "🎨", "wiggle")
	text(win, 490, 12, 162, 38, "סקינים", 26, WHITE)
	kit.closeButton(win)
	local tab, ride = "ride", nil
	local tabs, chips = {}, frame(win, 16, 72, 688, 38, WHITE)
	local grid = kit.make("ScrollingFrame", {
		Name = "Scroll", Parent = win, Position = UDim2.fromOffset(16, 120), Size = UDim2.fromOffset(694, 386), BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(),
	})
	chips.BackgroundTransparency, grid.BackgroundTransparency = 1, 1

	-- כרטיס אחד: תצוגה מריבועים קטנים, שם ומחיר
	-- דמות מלאה: מרכיבים את הדגם בתוך חלון תלת ממד
	local PLACE = {
		Head = Vector3.new(0, 4.6, 0), UpperTorso = Vector3.new(0, 3.2, 0), LowerTorso = Vector3.new(0, 2.2, 0), UpperArm = Vector3.new(1.5, 3.42, 0), LowerArm = Vector3.new(1.5, 2.55, 0),
		Hand = Vector3.new(1.5, 2.02, 0), UpperLeg = Vector3.new(0.5, 1.45, 0), LowerLeg = Vector3.new(0.5, 0.75, 0), Foot = Vector3.new(0.5, 0.17, 0),
	}
	local stands = {} -- המצלמות של הדמויות שמוצגות עכשיו
	local function stand(view, id, i)
		local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Outfits")
		local look = folder and folder:FindFirstChild(id)
		if not look then
			return
		end
		local screen = kit.make("ViewportFrame", {
			Name = "Stand", Parent = view, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.fromRGB(255, 250, 240),
			LightDirection = Vector3.new(-1, -1.4, 1.6),
		})
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local skinColor = head and head.Color or Color3.fromRGB(217, 162, 122)
		for _, template in look:GetChildren() do
			local name = template:GetAttribute("Limb")
			local short = string.gsub(string.gsub(name, "^Left", ""), "^Right", "")
			local at = PLACE[short]
			local part = template:Clone()
			part.Anchored = true
			part.CFrame = CFrame.new(string.sub(name, 1, 4) == "Left" and -at.X or at.X, at.Y, 0) * template.CFrame
			if template:GetAttribute("Skin") then
				part.Color = skinColor
			end
			part.Parent = screen
		end
		kit.make("Part", {
			Parent = screen, Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.16, 1.16, 1.16), Color = skinColor, Material = Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		})
		for _, x in { -0.2, 0.2 } do -- עיניים
			kit.make("Part", {
				Parent = screen, Anchored = true, Shape = Enum.PartType.Ball, Size = Vector3.new(0.17, 0.17, 0.17), Color = Color3.fromRGB(20, 20, 24), Material = Enum.Material.SmoothPlastic,
				CFrame = CFrame.new(x, 4.68, -0.53),
			})
		end
		local camera = kit.make("Camera", { Parent = screen, FieldOfView = 32 })
		screen.CurrentCamera = camera
		table.insert(stands, { screen = screen, camera = camera, phase = i })
	end
	game:GetService("RunService").RenderStepped:Connect(function() -- הדמויות מסתובבות לאט
		if not win.Visible then
			return
		end
		for _, item in stands do
			local a = math.sin(os.clock() * 0.8 + item.phase) * 0.7
			item.camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 11, 4.2, -math.cos(a) * 11), Vector3.new(0, 2.85, 0))
		end
	end)
	local function card(i, name, icon, label, on, colorAt, onClick, outfit)
		local f = frame(grid, 516 - (i - 1) % 4 * 172, (i - 1) // 4 * 194, 166, 186, WHITE, 16)
		style.edge(f, on and 0x2fb35a or 0xd9d3ee, on and 3 or 1.5)
		local view = frame(f, 8, 8, 150, 92, hex(0x14121f), 12)
		view.ClipsDescendants = true
		if outfit then
			style.paint(view, outfit.Colors[1], outfit.Colors[2], 60)
			stand(view, outfit.id, i)
		end
		for x = 0, outfit and -1 or 5 do
			for y = 0, 3 do
				frame(view, 3 + x * 24, 2 + y * 22, 23, 21, colorAt(x, y), 4)
			end
		end
		style.emoji(f, outfit and 10 or 122, outfit and 66 or 62, outfit and 22 or 28, icon, i % 2 == 0 and "bounce" or "wiggle")
		text(f, 8, 104, 150, 26, name, 17, INK, "Center")
		local b = button(f, 10, 136, 146, 40, label, on and hex(0x2fb35a) or string.find(label, "₪") and hex(0xf2426b) or hex(0x6a55f0), onClick)
		b.TextSize = 16
		return f, b
	end
	local function owned()
		local list = {}
		for id, info in Config.Vehicles do
			if table.find(string.split(player:GetAttribute("Vehicles") or "", ","), id) then
				table.insert(list, { id = id, info = info })
			end
		end
		table.sort(list, function(a, b)
			return a.info.Order < b.info.Order
		end)
		return list
	end
	local function draw()
		kit.clear(chips)
		kit.clear(grid)
		table.clear(stands)
		grid.CanvasSize = UDim2.fromOffset(0, tab == "ride" and 380 or 576)
		for name, b in tabs do
			style.paint(b, name == tab and 0xffffff or 0x4a3fb8, name == tab and 0xe6e0ff or 0x3a3196)
			b.Label.TextColor3 = name == tab and INK or WHITE
		end
		if tab == "ride" then
			local list = owned()
			if #list == 0 then
				text(grid, 0, 120, 688, 60, "קודם קונים רכב בחנות הרכבים, ואז בוחרים לו סקין 🛵", 20, GREY, "Center", true)
				return
			end
			local mine = false
			for _, item in list do
				mine = mine or item.id == ride
			end
			ride = mine and ride or list[1].id
			for i, item in list do
				local b = button(chips, 688 - i * 138, 0, 132, 36, item.info.Name, item.id == ride and hex(0x7b5cff) or hex(0xa9a3c4), function()
					ride = item.id
					draw()
				end)
				b.TextSize = 16
				b.Name = "Ride_" .. item.id
			end
			local paint = tonumber(string.split(player:GetAttribute("Up_" .. ride) or "", ",")[5]) or 0
			local i = 0
			for n, color in Config.Upgrades.Colors do
				if color.Skin then
					i += 1
					local on = paint == n
					local _, b = card(i, color.Name, color.Icon, on and "✓ על הרכב" or has(color.Skin) and "לשים" or "₪" .. color.Price, on, function(x, y)
						return style.skin(color, Vector3.new(0, y * 0.5, x * 0.7), x * 7 + y * 3, 0)
					end, function()
						kit.ask("upgrade", { id = ride, kind = "paint", color = on and 0 or n })
					end)
					b.Name = "Skin_" .. color.Skin
				end
			end
		else
			text(chips, 0, 0, 688, 36, player:GetAttribute("IsPolice") and "במדי משטרה הסקין מחכה, והוא חוזר כשמפסיקים להיות שוטר" or "גוללים למטה לעוד. לחיצה נוספת מורידה את הדמות ומחזירה את הבגדים שלך", 14, GREY, "Center", true)
			for id, info in Config.Skins do
				local on = player:GetAttribute("Skin") == id
				local _, b = card(info.Order, info.Name, info.Icon, on and "✓ עליך" or has(id) and "ללבוש" or "₪" .. info.Price, on, function(x, y)
					return hex(info.Colors[(x + y) % #info.Colors + 1])
				end, function()
					kit.ask("skin", { id = id })
				end, info.Outfit and { id = id, Colors = info.Colors })
				b.Name = "Skin_" .. id
			end
		end
	end
	for i, item in { { "ride", "🏍️ לרכב" }, { "body", "🕺 לדמות" } } do
		local b = button(win, 330 - i * 134, 12, 126, 38, item[2], WHITE, function()
			tab = item[1]
			draw()
		end)
		b.Name, b.TextTransparency = "SkinTab_" .. item[1], 1
		text(b, 0, 0, 126, 38, item[2], 16, WHITE, "Center").Name = "Label"
		tabs[item[1]] = b
	end
	player.AttributeChanged:Connect(function(name)
		if win.Visible and (name == "Skins" or name == "Skin" or name == "Vehicles" or name == "IsPolice" or string.sub(name, 1, 3) == "Up_") then
			draw()
		end
	end)
	function skins.toggle()
		open(win, draw)
	end
	style.tile(kit.status, 6, "🎨", "wiggle", "סקינים (U)", skins.toggle)

	------------------------------------------------------------ שרת הקהילה
	-- רובלוקס אוסר קישור או קוד הזמנה בתוך המשחק. מותר להסביר שהקישור נמצא בעמוד המשחק
	local club = kit.window("Community", 520, 430, hex(0xf4f1fb))
	style.paint(frame(club, 0, 0, 520, 96, WHITE, 16), 0x5865f2, 0x9a3cff, 15)
	style.emoji(club, 440, 20, 48, "💬", "bounce")
	local heading = text(club, 60, 18, 366, 34, "", 25, WHITE)
	text(club, 60, 52, 366, 26, "עדכונים, הדלפות, אירועים והגרלות", 16, WHITE, "Right", true)
	kit.closeButton(club)
	for i, step in {
		{ "🏠", "יוצאים לעמוד של Eilat City ברובלוקס" }, { "👇", "גוללים למטה עד Social Links" }, { "🚀", "לוחצים על הקישור ונכנסים לשרת" },
	} do
		local row = frame(club, 20, 112 + (i - 1) * 76, 480, 66, WHITE, 16)
		style.edge(row, 0xd9d3ee, 1.5)
		style.emoji(row, 424, 11, 34, step[1], "bounce")
		text(row, 70, 0, 340, 66, step[2], 19, INK, "Right")
		text(frame(row, 14, 13, 40, 40, hex(0x5865f2), 20), 0, 0, 40, 40, tostring(i), 21, WHITE, "Center")
	end
	text(club, 20, 346, 480, 62, "רובלוקס מראה את הקישור רק למי שעשה אימות גיל, מגיל 13.", 15, GREY, "Center", true)
	local tile = style.tile(kit.status, 7, "💬", "bounce", "קהילה", function()
		open(club, function() end)
	end)
	local function rename(name)
		heading.Text, tile.Text = "שרת ה" .. name .. " שלנו", name
	end
	rename("קהילה")
	task.spawn(function() -- את השם דיסקורד מראים רק למי שרובלוקס מרשה
		local ok, policy = pcall(function()
			return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and policy and table.find(policy.AllowedExternalLinkReferences or {}, "Discord") then
			rename("דיסקורד")
		end
	end)
	return skins
end
