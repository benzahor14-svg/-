-- הצד של השחקן: פס משימה עם חץ, "הדברים שלי", קוד מתנה, ג'טפק ורחפן, זיקוקים
return function(kit)
	local RunService = game:GetService("RunService")
	local Config, player, gui, make, hex = kit.Config, kit.player, kit.gui, kit.make, kit.hex
	local text, button, frame, corner = kit.text, kit.button, kit.frame, kit.corner
	local WHITE, INK, SEA, CORAL, GOLD = hex(0xffffff), hex(0x17303a), hex(0x1fa3b5), hex(0xf2603f), hex(0xffd35c)
	local play = {}

	------------------------------------------------------------ פס המשימה
	local hud = kit.scaled(make("Frame", {
		Name = "Mission", Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(420, 78),
		BackgroundColor3 = INK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false,
	}, { corner(14) }))
	local title = text(hud, 60, 8, 270, 28, "", 19, GOLD)
	local line = text(hud, 60, 38, 270, 32, "", 15, WHITE, "Right", true)
	local clock = text(hud, 336, 8, 74, 34, "", 21, WHITE, "Center")
	local far = text(hud, 336, 42, 74, 26, "", 14, hex(0xbfe3e8), "Center", true)
	button(hud, 12, 22, 34, 34, "X", hex(0x8b3a2a), function()
		kit.ask("stopGame")
	end)
	local arrow = text(hud, 188, 80, 44, 44, "⬆", 36, GOLD, "Center")
	local pull = button(hud, 100, 86, 220, 56, "🎣 למשוך!", CORAL, function()
		kit.ask("pull")
	end)
	pull.TextSize = 24
	local mission, beam
	local function clearBeam()
		if beam then
			beam:Destroy()
			beam = nil
		end
	end
	local hideAt
	local function setMission(info)
		clearBeam()
		mission = not info.done and info or nil
		hud.Visible = info.text ~= nil
		title.Text = info.title or title.Text
		line.Text = info.text or ""
		line.TextColor3 = info.bad and hex(0xffb09a) or WHITE
		clock.Text, far.Text = "", ""
		pull.Visible, arrow.Visible = info.bite == true, false
		kit.toasts.Position = UDim2.new(0.5, 0, 0, hud.Visible and (info.bite and 222 or info.at and 196 or 152) or 64)
		hideAt = info.done and os.clock() + 5 or nil
		if info.at and not info.done then
			beam = make("Part", {
				Name = "Beacon", Parent = workspace, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Shape = Enum.PartType.Cylinder, Size = Vector3.new(220, 5, 5), CFrame = CFrame.new(info.at + Vector3.new(0, 105, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.55,
			})
		end
	end
	RunService.RenderStepped:Connect(function()
		if hideAt and os.clock() > hideAt then
			hideAt, hud.Visible = nil, false
			kit.toasts.Position = UDim2.new(0.5, 0, 0, 64)
		end
		if not mission then
			return
		end
		local now = workspace:GetServerTimeNow()
		if mission.ends then
			clock.Text = tostring(math.max(0, math.ceil(mission.ends - now)))
		elseif mission.since then
			clock.Text = string.format("%.1f", math.max(0, now - mission.since))
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if mission.at and root then
			local to = mission.at - root.Position
			local look = workspace.CurrentCamera.CFrame.LookVector
			far.Text = math.floor(Vector3.new(to.X, 0, to.Z).Magnitude * 0.28) .. " מ'"
			arrow.Visible = true
			arrow.Rotation = math.deg(math.atan2(look.X * to.Z - look.Z * to.X, look.X * to.X + look.Z * to.Z))
		end
	end)

	------------------------------------------------------------ הדברים שלי
	local win = kit.window("Things", 720, 500)
	kit.style.paint(frame(win, 0, 0, 720, 58, WHITE, 16), 0xff9a3c, 0xd93a8a, 12)
	text(win, 250, 10, 402, 38, "הדברים שלי", 25, WHITE)
	kit.style.emoji(win, 660, 7, 34, "🎒", "bounce")
	kit.closeButton(win)
	local bagLabel = text(win, 60, 16, 300, 28, "", 16, WHITE, "Left")
	local grid = frame(win, 16, 72, 688, 300, WHITE)
	grid.BackgroundTransparency = 1
	local order = {}
	for id, info in Config.Items do
		order[info.Order] = id
	end
	local function has(attribute, id)
		return table.find(string.split(player:GetAttribute(attribute) or "", ","), id) ~= nil
	end
	local function draw()
		kit.clear(grid)
		bagLabel.Text = "🥕 בשק: " .. (player:GetAttribute("Bag") or 0) .. "/" .. Config.Farm.Bag
		for i, id in order do
			local info = Config.Items[id]
			local card = frame(grid, 516 - (i - 1) % 4 * 172, (i - 1) // 4 * 100, 166, 94, WHITE, 12)
			text(card, 8, 6, 118, 26, info.Name, 16, INK)
			kit.style.emoji(card, 128, 3, 24, info.Icon, i % 3 == 0 and "bounce" or i % 3 == 1 and "wiggle" or "float")
			if id == "fireworks" then
				local left = player:GetAttribute("Rockets") or 0
				text(card, 8, 30, 150, 22, "נשארו: " .. left, 14, hex(0x6c7d84), "Right", true)
				button(card, 8, 54, 150, 34, "🎆 להדליק", left > 0 and SEA or hex(0xb9c3c7), function()
					kit.ask("rocket")
				end)
			elseif has("Items", id) then
				local on = has("Worn", id)
				text(card, 8, 30, 150, 22, on and "עליך עכשיו" or "שלך", 14, on and hex(0x2f9e5b) or hex(0x6c7d84), "Right", true)
				button(card, 8, 54, 150, 34, on and "להוריד" or "ללבוש", on and hex(0x6c7d84) or SEA, function()
					kit.ask("wear", { id = id })
				end)
			else
				card.BackgroundTransparency = 0.45
				text(card, 8, 34, 150, 24, "₪" .. info.Price, 17, INK)
				text(card, 8, 58, 150, 24, "מוכרים במגה אילת", 13, hex(0x6c7d84), "Right", true)
			end
		end
	end
	local gift = frame(win, 16, 384, 688, 100, hex(0x3b3f9e), 14)
	text(gift, 330, 10, 344, 30, "🎁 קוד מתנה · ₪" .. Config.Gift.Amount, 20, GOLD)
	local help = text(gift, 330, 40, 344, 52, "", 14, WHITE, "Right", true)
	local box = make("TextBox", {
		Name = "GiftCode", Parent = gift, Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(300, 36), BackgroundColor3 = WHITE, TextColor3 = INK,
		PlaceholderText = "EILAT-XXXXX-XXXXX", Text = "", TextSize = 18, Font = Enum.Font.GothamBold, ClearTextOnFocus = false, BorderSizePixel = 0,
	}, { corner(8) })
	local sending = false
	local function claim(from)
		if sending or from.Text == "" then
			return
		end
		sending = true
		kit.ask("gift", { code = from.Text })
		sending = false
	end
	local send
	send = button(gift, 14, 54, 300, 36, "לקבל את המתנה", CORAL, function()
		claim(box)
	end)
	local function refresh()
		local done = player:GetAttribute("Gift") == true
		help.Text = done and "כבר קיבלת את המתנה. תהנה!" or "הקוד שלך: " .. (player:GetAttribute("GiftCode") or "") .. "\nמקלידים אותו כאן, פעם אחת."
		box.Visible, send.Visible = not done, not done
		if win.Visible then
			draw()
		end
	end
	function play.toggle()
		local open = not win.Visible
		if open then
			kit.onOpen()
		end
		win.Visible = open
		refresh()
	end
	kit.style.tile(kit.status, 3, "🎒", "bounce", "הדברים שלי (B)", play.toggle)
	for _, name in { "Items", "Worn", "Rockets", "Bag", "Gift", "GiftCode" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	------------------------------------------------------------ הודעות קופצות: קוד המתנה וטיפים
	local function notice(name, height, color)
		local f = kit.scaled(make("Frame", {
			Name = name, Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -108), Size = UDim2.fromOffset(470, height),
			BackgroundColor3 = color, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 4,
		}, { corner(16) }))
		button(f, 12, 12, 30, 30, "X", hex(0x8b3a2a), function()
			f.Visible = false
		end)
		return f
	end
	local card = notice("GiftCard", 176, hex(0x3b3f9e))
	kit.style.paint(card, 0x7b3cf0, 0x2b2f9e, 25)
	text(card, 50, 10, 356, 30, "מתנה בשבילך: ₪" .. Config.Gift.Amount, 22, GOLD)
	kit.style.emoji(card, 414, 6, 36, "🎁", "bounce")
	text(card, 50, 42, 356, 22, "מקלידים את הקוד ומקבלים את הכסף. פעם אחת.", 15, WHITE, "Right", true)
	local code = text(frame(card, 16, 72, 438, 42, INK, 10), 0, 0, 438, 42, "", 25, GOLD, "Center")
	local typed = make("TextBox", {
		Name = "GiftType", Parent = card, Position = UDim2.fromOffset(154, 124), Size = UDim2.fromOffset(300, 40), BackgroundColor3 = WHITE, TextColor3 = INK,
		PlaceholderText = "כותבים כאן את הקוד", Text = "", TextSize = 18, Font = Enum.Font.GothamBold, ClearTextOnFocus = false, BorderSizePixel = 0,
	}, { corner(8) })
	button(card, 16, 124, 128, 40, "לקבל", CORAL, function()
		claim(typed)
	end)
	local tip = notice("Tip", 104, hex(0x0f5e70))
	kit.style.paint(tip, 0x12a0b4, 0x3b3f9e, 20)
	local tipIcon = kit.style.emoji(tip, 402, 22, 44, "💡", "bounce")
	local tipTitle = text(tip, 50, 10, 346, 28, "", 20, GOLD)
	local tipText = text(tip, 16, 40, 380, 58, "", 15, WHITE, "Right", true)

	local parked = {} -- כשפותחים טלפון או חלון, ההודעות מחכות בצד
	RunService.Heartbeat:Connect(function()
		local busy = kit.busy()
		for _, f in { card, tip } do
			if busy and f.Visible then
				f.Visible, parked[f] = false, true
			elseif not busy and parked[f] then
				f.Visible, parked[f] = f == tip or player:GetAttribute("Gift") == false, nil
			end
		end
	end)

	local function empty(attribute)
		return (player:GetAttribute(attribute) or "") == ""
	end
	local wants = {
		always = function()
			return true
		end,
		noVehicle = function()
			return empty("Vehicles")
		end,
		noItems = function()
			return empty("Items")
		end,
		poor = function()
			return (player:GetAttribute("Money") or 0) < 1500
		end,
		noVoice = function() -- רק למי שבטוח שאין לו קול. אם רובלוקס לא ענתה, לא מציגים
			local ok, enabled = pcall(function()
				return game:GetService("VoiceChatService"):IsVoiceEnabledForUserIdAsync(player.UserId)
			end)
			return ok and enabled == false
		end,
	}
	local function showGift()
		code.Text = player:GetAttribute("GiftCode") or ""
		card.Visible = player:GetAttribute("Gift") == false and code.Text ~= ""
	end
	player:GetAttributeChangedSignal("Gift"):Connect(function()
		if player:GetAttribute("Gift") then
			card.Visible = false
		end
	end)
	task.spawn(function()
		local tips = Config.Tips
		while not player:GetAttribute("IdNumber") do
			task.wait(1)
		end
		task.wait(tips.First)
		showGift()
		for _, item in tips.List do
			repeat -- לא מפריעים באמצע משחק, חלון פתוח, או כשהמתנה עוד על המסך
				task.wait(tips.Every)
			until not kit.busy() and not card.Visible and not hud.Visible and not win.Visible and (player:GetAttribute("Jail") or 0) <= 0
			if wants[item.When]() then
				tipIcon.Text, tipTitle.Text, tipText.Text = item.Icon, item.Title, item.Text
				tip.Visible = true
				task.wait(tips.Stay)
				tip.Visible = false
			end
		end
	end)

	------------------------------------------------------------ ג'טפק ורחפן: מחזיקים קפיצה באוויר
	local gauge = kit.scaled(make("Frame", {
		Name = "Fuel", Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -86), Size = UDim2.fromOffset(200, 14),
		BackgroundColor3 = INK, BorderSizePixel = 0, Visible = false,
	}, { corner(7) }))
	local level = frame(gauge, 2, 2, 196, 10, hex(0xffa53a), 5)
	local jet, fuel, held = Config.Jet, Config.Jet.Fuel, 0
	RunService.Heartbeat:Connect(function(dt)
		local worn = player:GetAttribute("Worn") or ""
		local flying, gliding = string.find(worn, "jet", 1, true) ~= nil, string.find(worn, "glider", 1, true) ~= nil
		gauge.Visible = flying and fuel < jet.Fuel
		if not flying and not gliding then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			return
		end
		local ground = humanoid.FloorMaterial ~= Enum.Material.Air
		held = humanoid.Jump and not ground and humanoid.WalkSpeed > 0 and not humanoid.SeatPart and held + dt or 0
		local up = held > 0.3 -- קפיצה רגילה לא מפעילה
		local burning = flying and up and fuel > 0
		if ground then
			fuel = math.min(jet.Fuel, fuel + dt * jet.Refill * jet.Fuel)
		end
		local speed = root.AssemblyLinearVelocity
		if burning then
			fuel = math.max(0, fuel - dt)
			local rise = root.Position.Y < jet.MaxHeight and jet.Rise or 0
			root.AssemblyLinearVelocity = Vector3.new(speed.X, speed.Y + (rise - speed.Y) * math.min(1, dt * 6), speed.Z)
		elseif gliding and up and speed.Y < -jet.GlideFall then
			local ahead = root.CFrame.LookVector * 34
			root.AssemblyLinearVelocity = Vector3.new(ahead.X, -jet.GlideFall, ahead.Z)
		end
		level.Size = UDim2.fromOffset(196 * fuel / jet.Fuel, 10)
		local gear = flying and character:FindFirstChild("RoleGear")
		for _, part in gear and gear:GetChildren() or {} do
			if part.Name == "Flame" then
				part.Transparency = burning and 0.1 + math.random() * 0.4 or 1
			end
		end
	end)

	------------------------------------------------------------ זיקוקים
	local COLORS = { 0xf2603f, 0xffd35c, 0x26d9ff, 0xff3f8e, 0x9b4bff, 0x6be36b }
	local shows = 0
	local function spark(at, size, color)
		return make("Part", {
			Name = "Spark", Parent = workspace, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), CFrame = CFrame.new(at), Color = color, Material = Enum.Material.Neon,
		})
	end
	local function firework(at)
		if shows >= 6 or (workspace.CurrentCamera.CFrame.Position - at).Magnitude > 700 then -- שלא יכביד
			return
		end
		shows += 1
		local rocket = spark(at, 1.2, hex(0xfff0c0))
		for i = 1, 30 do
			task.wait(0.03)
			rocket.CFrame = CFrame.new(at + Vector3.new(math.sin(i) * 0.4, 70 * (1 - (1 - i / 30) ^ 2), 0))
		end
		local top = at + Vector3.new(0, 70, 0)
		rocket:Destroy()
		local flash = spark(top, 3, WHITE)
		make("PointLight", { Parent = flash, Range = 60, Brightness = 6, Color = GOLD })
		local bits = {}
		local first, second = COLORS[math.random(#COLORS)], COLORS[math.random(#COLORS)]
		for i = 1, 44 do -- פיזור אחיד על כדור
			local y = 1 - 2 * (i - 0.5) / 44
			local r, a = math.sqrt(1 - y * y), i * 2.39996
			bits[i] = { part = spark(top, 1.3, hex(i % 2 == 0 and first or second)), way = Vector3.new(math.cos(a) * r, y, math.sin(a) * r) * (i % 3 == 0 and 26 or 38) }
		end
		for i = 1, 45 do
			task.wait(0.03)
			local t = i / 45
			for _, bit in bits do
				bit.part.CFrame = CFrame.new(top + bit.way * (1 - (1 - t) ^ 3) - Vector3.new(0, 16 * t * t, 0))
				bit.part.Transparency = math.max(0, t * 1.6 - 0.6)
			end
			flash.Transparency = math.min(1, t * 4)
			if i == 12 then
				flash:ClearAllChildren()
			end
		end
		flash:Destroy()
		for _, bit in bits do
			bit.part:Destroy()
		end
		shows -= 1
	end

	function play.event(kind, data)
		if kind == "game" then
			setMission(data)
		elseif kind == "firework" then
			task.spawn(firework, data.at)
		end
	end
	return play
end
