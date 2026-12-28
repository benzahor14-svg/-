-- הגדרות: קפיצים, הרמת גלגל, היגוי, הטיה, מצלמה ומראה. וגם הרמת הגלגל עצמה
return function(kit)
	local UserInputService = game:GetService("UserInputService")
	local Config, player, gui, make, hex, style = kit.Config, kit.player, kit.gui, kit.make, kit.hex, kit.style
	local text, frame, corner = kit.text, kit.frame, kit.corner
	local WHITE, INK, GREY = hex(0xffffff), hex(0x17303a), hex(0x6c7d84)
	local ride = {}

	local function option(key, index)
		for _, item in Config.Settings do
			if item.Key == key then
				return item.Options[index or player:GetAttribute("Set_" .. key) or item.Default] or item.Options[item.Default]
			end
		end
		return nil
	end
	ride.option = option
	function ride.springs(model) -- הקפיצים של הרכב, כמו שבעל הרכב בחר. כולם רואים אותם
		return option("springs", model:GetAttribute("Springs"))
	end

	------------------------------------------------------------ חלון ההגדרות
	local win = kit.window("Settings", 600, 566, hex(0xf4f1fb))
	style.paint(frame(win, 0, 0, 600, 66, WHITE, 16), 0x7b5cff, 0xff5fa2, 15)
	style.emoji(win, 540, 8, 38, "⚙️", "spin")
	text(win, 220, 12, 310, 42, "הגדרות", 27, WHITE)
	kit.closeButton(win)
	local buttons = {}
	local function refresh()
		for key, list in buttons do
			local item = list.item
			local now = player:GetAttribute("Set_" .. key) or item.Default
			for i, b in list do
				if type(i) == "number" then
					local on = i == now
					style.paint(b, on and 0x7b5cff or 0xe9e6f2, on and 0xc04bff or 0xdcd8ea, 20)
					b.Label.TextColor3 = on and WHITE or INK
				end
			end
		end
	end
	for row, item in Config.Settings do
		local card = frame(win, 16, 78 + (row - 1) * 69, 568, 62, WHITE, 14)
		style.edge(card, 0xd9d3ee, 1.5)
		style.emoji(card, 522, 10, 30, item.Icon, item.Move)
		text(card, 350, 8, 166, 26, item.Name, 18, INK)
		text(card, 350, 34, 166, 20, item.About, 12, GREY, "Right", true)
		buttons[item.Key] = { item = item }
		local w = (336 - (#item.Options - 1) * 6) / #item.Options
		for i, choice in item.Options do
			local b = make("TextButton", {
				Name = item.Key .. i, Parent = card, Position = UDim2.fromOffset(10 + (#item.Options - i) * (w + 6), 12), Size = UDim2.fromOffset(w, 38), BackgroundColor3 = WHITE,
				BorderSizePixel = 0, Text = choice.Name, TextTransparency = 1, TextSize = 15,
			}, { corner(11) })
			local label = text(b, 0, 0, w, 38, choice.Name, 15, INK, "Center")
			label.Name = "Label"
			b.Activated:Connect(function()
				style.pop(b, 0.85)
				kit.ask("setting", { key = item.Key, index = i })
			end)
			buttons[item.Key][i] = b
		end
		player:GetAttributeChangedSignal("Set_" .. item.Key):Connect(refresh)
	end
	refresh()
	function ride.toggle()
		local open = not win.Visible
		if open then
			kit.onOpen()
		end
		win.Visible = open
	end
	style.tile(kit.status, 5, "⚙️", "spin", "הגדרות (O)", ride.toggle)

	------------------------------------------------------------ הרמת גלגל
	local held, current, pitch, up = false, nil, 0, 0
	local touch = UserInputService.TouchEnabled
	local pad = kit.scaled(make("TextButton", {
		Name = "Wheelie", Parent = gui, AnchorPoint = Vector2.new(touch and 1 or 0, 1), Position = touch and UDim2.new(1, -190, 1, -110) or UDim2.new(0.5, 168, 1, -96),
		Size = UDim2.fromOffset(92, 92), BackgroundColor3 = WHITE, BorderSizePixel = 0, Text = "להרים גלגל", TextTransparency = 1, Visible = false,
	}, { corner(26) }))
	style.paint(pad, 0xff8a4c, 0xf2426b, 60)
	style.edge(pad, 0xffffff, 2, 0.4)
	style.emoji(pad, 20, 4, 40, "🏍️", "bounce")
	local caption = text(pad, 0, 58, 92, 28, touch and "הרמת גלגל" or "להחזיק Q", 14, WHITE, "Center")
	local function hold(on)
		held = on
	end
	pad.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			hold(true)
			current = input
		end
	end)
	UserInputService.InputBegan:Connect(function(input, typing)
		if not typing and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonX) then
			hold(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonX or input == current then
			hold(false)
			current = nil
		end
	end)

	function ride.stop()
		pitch, up, pad.Visible = 0, 0, false
		held, current = false, nil
	end
	-- נקרא בכל פריים מהנהיגה. מחזיר את הזווית של הרכב (רדיאנים)
	function ride.lift(info, speed, throttle, dt)
		local most = option("wheelie").Angle
		local can = most > 0 and not info.NoLean -- ניידת לא מרימה גלגל
		pad.Visible = can and not kit.busy()
		if not touch then -- צמוד למד המהירות, שגדל וקטן עם המסך
			local scale = pad:FindFirstChildOfClass("UIScale")
			pad.Position = UDim2.new(0.5, 143 * (scale and scale.Scale or 1) + 10, 1, -96)
		end
		local goal = 0
		if held and can and speed > 7 and throttle >= 0 then
			-- קצת רעד, כמו שיווי משקל אמיתי
			goal = math.rad(most + math.sin(os.clock() * 3.1) * 2.5)
		end
		pitch += (goal - pitch) * math.min(dt * (goal > pitch and 4.5 or 7), 1)
		if goal == 0 and pitch < 0.004 then
			pitch = 0
		end
		if goal > 0 and pitch > math.rad(8) then
			up += dt
			caption.Text = string.format("%.1f שנ'", up)
		elseif goal == 0 and up > 0 then
			local best = math.max(player:GetAttribute("BestWheelie") or 0, up)
			if up >= 1.5 then
				kit.toast(string.format(best > up and "🤘 %.1f שניות על גלגל אחד. השיא: %.1f" or "🏆 שיא חדש! %.1f שניות על גלגל אחד", up, best))
			end
			player:SetAttribute("BestWheelie", best)
			up, caption.Text = 0, touch and "הרמת גלגל" or "להחזיק Q"
		end
		return pitch
	end
	return ride
end
