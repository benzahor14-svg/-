-- המראה של הממשק: סמיילים שזזים, מעברי צבע, והכפתורים שבצד
return function(kit)
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local make, hex, player, Config = kit.make, kit.hex, kit.player, kit.Config
	local WHITE = hex(0xffffff)
	local style = {}

	------------------------------------------------------------ סמיילים שזזים
	-- כל תנועה מחזירה סיבוב, תזוזה לצדדים, תזוזה למעלה וגודל
	local function burst(t, on, all) -- זז קצת ואז נח
		return t % all < on and 1 or 0
	end
	local MOVES = {
		spin = function(t)
			return t * 110 % 360, 0, 0, 1
		end,
		wiggle = function(t)
			return math.sin(t * 14) * 14 * burst(t, 0.9, 2.4), 0, 0, 1
		end,
		ring = function(t)
			return math.sin(t * 34) * 13 * burst(t, 0.7, 1.9), 0, 0, 1
		end,
		bounce = function(t)
			return 0, 0, -math.abs(math.sin(t * 3.6)) * 0.2, 1
		end,
		drive = function(t)
			return math.sin(t * 7) * 6, math.sin(t * 2.4) * 0.16, 0, 1
		end,
		pulse = function(t)
			return 0, 0, 0, 1 + math.sin(t * 4.5) * 0.12
		end,
		float = function(t)
			return math.sin(t * 1.7) * 9, 0, math.sin(t * 2.3) * 0.1, 1
		end,
		alarm = function(t)
			return math.sin(t * 22) * 16, 0, 0, 1 + math.abs(math.sin(t * 7)) * 0.16
		end,
	}
	local live = {}
	local function still()
		return player:GetAttribute("Set_motion") == 2
	end
	function style.emoji(parent, x, y, size, glyph, move)
		local label = make("TextLabel", {
			Name = "Emoji", Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size * 1.3, size * 1.3), BackgroundTransparency = 1,
			Visible = true, Text = glyph, TextSize = size, TextColor3 = WHITE, Font = Enum.Font.GothamBold,
		})
		table.insert(live, { label = label, x = x, y = y, size = size, move = MOVES[move or "wiggle"], at = #live * 0.37 % 2 })
		return label
	end
	local wasStill = false
	RunService.RenderStepped:Connect(function()
		local now, stop = os.clock(), still()
		if stop and wasStill then
			return
		end
		wasStill = stop
		for i = #live, 1, -1 do
			local item = live[i]
			if not item.label.Parent then
				live[i] = live[#live]
				live[#live] = nil
			elseif item.label.Visible then
				local turn, x, y, grow = item.move(now + item.at)
				if stop then
					turn, x, y, grow = 0, 0, 0, 1
				end
				item.label.Rotation = turn
				item.label.Position = UDim2.fromOffset(item.x + x * item.size, item.y + y * item.size)
				item.label.TextSize = item.size * grow
			end
		end
	end)

	-- הסמיילי שבתחילת הודעה, אם יש. אותיות, ספרות וסימן השקל לא נחשבים
	function style.split(message)
		local first = string.match(message, "^(%S+)%s")
		local ok, code = pcall(utf8.codepoint, first or "", 1)
		if first and ok and code and code >= 0x2190 then
			return first, string.sub(message, #first + 2)
		end
		return nil, message
	end
	local WORDS = {
		{ "חסרים", "💸", "wiggle" }, { "₪", "💰", "pulse" }, { "קסדה", "🪖", "wiggle" }, { "משלוח", "📦", "bounce" }, { "קטפת", "🧺", "bounce" }, { "ירקות", "🥕", "wiggle" }, { "ניווט", "🧭", "wiggle" },
		{ "הגעת", "📍", "bounce" }, { "נשמר", "💾", "pulse" }, { "משטרה", "🚓", "drive" }, { "שוטר", "👮", "wiggle" }, { "רכב", "🛵", "drive" }, { "תעוד", "🪪", "wiggle" },
		{ "חכה", "⏳", "wiggle" }, { "לאט", "🐢", "drive" },
	}
	function style.feel(message, bad) -- סמיילי שמתאים להודעה
		for _, item in WORDS do
			if string.find(message, item[1], 1, true) then
				return item[2], item[3]
			end
		end
		return bad and "😬" or "😎", bad and "ring" or "bounce"
	end

	------------------------------------------------------------ צבע ותנועה
	function style.paint(item, top, bottom, turn)
		item.BackgroundColor3 = WHITE
		local gradient = item:FindFirstChildOfClass("UIGradient") or make("UIGradient", { Parent = item })
		gradient.Rotation = turn or 90
		gradient.Color = ColorSequence.new(hex(top), hex(bottom))
		return gradient
	end
	function style.edge(item, color, thick, clear)
		return make("UIStroke", { Parent = item, Color = hex(color), Thickness = thick or 1.5, Transparency = clear or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end
	function style.pop(item, from) -- קופץ למקום. רק לפריט בלי UIScale משלו
		local scale = item:FindFirstChild("Pop") or make("UIScale", { Name = "Pop", Parent = item })
		scale.Scale = from or 0.6
		TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	-- הצבע של חלק אחד בסקין. at: המקום ברכב, i: מספר החלק, t: זמן
	function style.skin(info, at, i, t)
		local list, kind = info.Palette, info.Skin
		local function pick(n)
			return hex(list[math.floor(n) % #list + 1])
		end
		local function flow(n) -- מעבר רך בין הצבעים
			local a = math.floor(n)
			return pick(a):Lerp(pick(a + 1), n - a)
		end
		local luck = math.sin(i * 127.1 + 3.7) * 43758.5 % 1
		if kind == "camo" then
			return pick((math.noise(at.X * 0.5 + 7.3, at.Y * 1.1 + 2.1, at.Z * 0.9 + 0.7) + 1) * #list)
		elseif kind == "check" then
			return pick(math.floor(at.Y * 2) + math.floor(at.Z * 1.6))
		elseif kind == "candy" then
			return pick((at.Y + at.Z) * 1.7)
		elseif kind == "fire" then -- מקדימה צהוב, ואחורה נשרף לשחור
			return flow(math.clamp((at.Z + 3.4) * 0.5 + math.sin(t * 7 + i * 1.7) * 0.4 + luck * 0.5, 0, #list - 1.01))
		elseif kind == "sea" then
			return flow(at.Z * 0.55 + math.sin(at.Y * 2.2 + t * 1.6) * 0.7 - t * 0.6)
		elseif kind == "neon" then
			return flow(at.Z * 0.5 - t * 1.4)
		elseif kind == "galaxy" then
			local star = math.sin(t * 2.5 + luck * 40) > 0.94
			return star and WHITE or flow(at.Z * 0.45 + luck * 1.3 + t * 0.25)
		end
		return pick(luck * #list)
	end

	------------------------------------------------------------ הכפתורים שבצד
	style.W, style.H, style.STEP = 194, 38, 43
	local tiles = {}
	local function colors(slot)
		local theme = Config.Themes[player:GetAttribute("Set_theme") or 1] or Config.Themes[1]
		return theme.Colors[(slot - 1) % #theme.Colors + 1]
	end
	-- הטקסט של הכפתור נשאר על הכפתור עצמו (מוסתר), כי מעבר צבע צובע גם אותיות. התווית מראה אותו
	function style.tile(parent, slot, glyph, move, value, onClick)
		local b = make("TextButton", {
			Parent = parent, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(style.W, style.H), BackgroundColor3 = WHITE, BorderSizePixel = 0,
			Text = value, TextTransparency = 1, TextSize = 16, AutoButtonColor = true, LayoutOrder = slot,
		}, { make("UICorner", { CornerRadius = UDim.new(0, 14) }) })
		style.edge(b, 0xffffff, 1.5, 0.55)
		local shine = make("Frame", {
			Name = "Shine", Parent = b, Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(style.W - 10, 15), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0,
		}, { make("UICorner", { CornerRadius = UDim.new(0, 9) }) })
		shine.Active = false
		local label = make("TextLabel", {
			Name = "Label", Parent = b, Position = UDim2.fromOffset(34, 0), Size = UDim2.fromOffset(style.W - 80, style.H), BackgroundTransparency = 1, TextColor3 = WHITE,
			Font = Enum.Font.GothamBold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Text = "", TextStrokeTransparency = 0.75, TextScaled = false,
		})
		local chip = make("TextLabel", {
			Name = "Key", Parent = b, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = hex(0x000000), BackgroundTransparency = 0.65, TextColor3 = WHITE,
			Font = Enum.Font.GothamBold, TextSize = 13, Text = "", BorderSizePixel = 0,
		}, { make("UICorner", { CornerRadius = UDim.new(0, 7) }) })
		local plate = make("Frame", {
			Name = "Plate", Parent = b, Position = UDim2.fromOffset(style.W - 39, 2), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0,
		}, { make("UICorner", { CornerRadius = UDim.new(0, 17) }) })
		local face = style.emoji(plate, 1, 1, 24, glyph, move)
		face.Size = UDim2.fromOffset(32, 32)
		local function read()
			local words, key = string.match(b.Text, "^(.-) %((%a)%)$")
			label.Text, chip.Text, chip.Visible = words or b.Text, key or "", key ~= nil
		end
		b:GetPropertyChangedSignal("Text"):Connect(read)
		read()
		b.Activated:Connect(function()
			style.pop(b, 0.9)
			onClick(b)
		end)
		local pair = colors(slot)
		style.paint(b, pair[1], pair[2], 20)
		table.insert(tiles, { button = b, slot = slot })
		style.arrange(parent)
		return b
	end
	function style.arrange(parent) -- מסדר זה מתחת לזה בלי חורים
		local list = {}
		for _, item in tiles do
			if item.button.Parent == parent and item.button.Visible ~= false then
				table.insert(list, item)
			end
		end
		table.sort(list, function(a, b)
			return a.slot < b.slot
		end)
		for i, item in list do
			item.button.Position = UDim2.fromOffset(0, i * style.STEP)
		end
		parent.Size = UDim2.fromOffset(style.W, (#list + 1) * style.STEP - 5)
	end
	player:GetAttributeChangedSignal("Set_theme"):Connect(function()
		for _, item in tiles do
			local pair = colors(item.slot)
			style.paint(item.button, pair[1], pair[2], 20)
		end
	end)

	style.VEHICLES = { inoko = "🛴", nami = "🛴", soron = "🏍️", tmaxa = "🛵", police = "🏍️", policecar = "🚓" }
	return style
end
