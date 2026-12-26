-- אילת: ממשק, נהיגה, ירי ותעודות (צד השחקן)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local PromptService = game:GetService("ProximityPromptService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request") :: RemoteFunction
local Push = Remotes:WaitForChild("Push") :: RemoteEvent
local Shoot = Remotes:WaitForChild("Shoot") :: RemoteEvent
local Effect = Remotes:WaitForChild("Effect") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

------------------------------------------------------------------ בניית ממשק
local function hex(n)
	return Color3.fromRGB(n // 65536, n // 256 % 256, n % 256)
end
local SEA, SEA_DARK, CORAL, SAND, INK, WHITE = hex(0x1fa3b5), hex(0x0f5e70), hex(0xf2603f), hex(0xfbf3e2), hex(0x17303a), hex(0xffffff)
local NAVY, GREY = hex(0x1b3a8a), hex(0x6c7d84)

local function make(class, props, children)
	local item = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			item[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = item
	end
	item.Parent = props.Parent
	return item
end

local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function frame(parent, x, y, w, h, color, radius)
	return make("Frame", {
		Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color, BorderSizePixel = 0,
	}, { corner(radius or 0) })
end

local function text(parent, x, y, w, h, value, size, color, align, light)
	return make("TextLabel", {
		Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = value, TextSize = size, TextColor3 = color or INK,
		Font = light and Enum.Font.GothamMedium or Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment[align or "Right"], TextWrapped = true,
	})
end

local function button(parent, x, y, w, h, value, color, onClick)
	local b = make("TextButton", {
		Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color, Text = value, TextSize = 18, TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, BorderSizePixel = 0, AutoButtonColor = true,
	}, { corner(10) })
	b.Activated:Connect(function()
		onClick(b)
	end)
	return b
end

local gui = make("ScreenGui", {
	Name = "Eilat", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, Parent = playerGui,
})

-- כל החלונות מצוירים בפיקסלים קבועים ומוקטנים יחד לפי המסך, כדי שיתאימו גם לטלפון
local scales = {}
local function currentScale()
	local size = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(size.X / 900, size.Y / 600), 0.5, 1.3)
end
local function scaled(item)
	local s = make("UIScale", { Parent = item, Scale = currentScale() })
	table.insert(scales, s)
	return item
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for _, s in scales do
		s.Scale = currentScale()
	end
end)

local style = require(ReplicatedStorage:WaitForChild("Style"))({ make = make, hex = hex, player = player, Config = Config })
local skinShop: any
local ride: any -- הגדרות והרמת גלגל, נטען למטה

local windows = {} -- כל החלונות, כדי לדעת אם משהו פתוח
local function window(name, w, h, color)
	local f = make("Frame", {
		Name = name, Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or SAND, BorderSizePixel = 0, Visible = false,
		Active = true, ZIndex = 5,
	}, { corner(16) })
	style.edge(f, 0xffffff, 2, 0.35)
	table.insert(windows, f)
	return scaled(f)
end

local function closeButton(parent)
	return button(parent, 14, 14, 34, 34, "X", hex(0x8b3a2a), function()
		parent.Visible = false
	end)
end

local function clear(parent)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

------------------------------------------------------------------ הודעות
local toasts = scaled(make("Frame", {
	Name = "Toasts", Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(420, 200), BackgroundTransparency = 1, ZIndex = 20,
}, { make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }) }))

local function toast(message, bad)
	if not message or message == "" then
		return
	end
	local glyph, words = style.split(message)
	local feel, move = style.feel(message, bad)
	local item = make("Frame", {
		Name = "Toast", Parent = toasts, Size = UDim2.fromOffset(410, 48), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 20,
	}, { corner(16) })
	style.paint(item, bad and 0xff6a4d or 0x16a5b8, bad and 0xc21f4e or 0x3a4fc4, 15)
	style.edge(item, 0xffffff, 1.5, 0.5)
	text(item, 14, 0, 336, 48, words, 17, WHITE, "Center")
	style.emoji(item, 360, 4, 30, glyph or feel, move)
	style.pop(item, 0.5)
	Debris:AddItem(item, 4)
end

local function ask(action, payload)
	local ok, result = pcall(function()
		return Request:InvokeServer(action, payload)
	end)
	result = ok and result or { ok = false, message = "אין תקשורת עם השרת" }
	if result.message then
		toast(result.message, not result.ok)
	end
	return result
end

------------------------------------------------------------------ תעודות
local cardWindow = window("Card", 480, 290, WHITE)
-- בצד, כדי שאפשר יהיה ללחוץ על שחקנים בזמן שהתעודה פתוחה
cardWindow.AnchorPoint = Vector2.new(1, 0.5)
cardWindow.Position = UDim2.new(1, -16, 0.4, 0)
local cardOwner

local function showCard(owner, kind)
	clear(cardWindow)
	cardOwner = owner
	local isId = kind == "id"
	local main = isId and SEA_DARK or CORAL
	frame(cardWindow, 0, 0, 480, 290, isId and hex(0xe3f4f5) or hex(0xfdeae2), 16)
	frame(cardWindow, 0, 0, 480, 62, main, 16)
	frame(cardWindow, 0, 40, 480, 22, main)
	text(cardWindow, 60, 12, 400, 38, isId and "תעודת זהות · העיר אילת" or "רישיון נהיגה · העיר אילת", 23, WHITE)
	closeButton(cardWindow)
	local photo = make("ImageLabel", {
		Parent = cardWindow, Position = UDim2.fromOffset(22, 84), Size = UDim2.fromOffset(130, 150),
		BackgroundColor3 = WHITE, BorderSizePixel = 0,
		Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", owner.UserId),
		ScaleType = Enum.ScaleType.Crop,
	}, { corner(10) })
	photo.Name = "Photo"
	local rows = {
		{ "שם פרטי", owner:GetAttribute("First") },
		{ "שם משפחה", owner:GetAttribute("Last") },
		{ isId and "מספר תעודה" or "מספר רישיון", owner:GetAttribute("IdNumber") },
		{ "הונפק", owner:GetAttribute("Issued") },
		isId and { "עיסוק", owner:GetAttribute("IsPolice") and "שוטר" or "תושב אילת" } or { "דרגות", "קורקינט · אופנוע" },
	}
	for i, row in rows do
		local y = 76 + (i - 1) * 34
		text(cardWindow, 350, y, 110, 30, row[1], 15, GREY, "Right", true)
		text(cardWindow, 165, y, 180, 30, tostring(row[2] or "-"), 18, INK, "Right")
	end
	text(cardWindow, 20, 254, 440, 26, "מסמך של המשחק בלבד", 13, GREY, "Center", true)
	cardWindow.Visible = true
end

------------------------------------------------------------------ מסך יצירת תעודה
local intro = make("Frame", {
	Name = "Intro", Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = SEA_DARK,
	BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = true, ZIndex = 4,
})
local loading = scaled(make("TextLabel", {
	Parent = intro, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.83), Size = UDim2.fromOffset(500, 40),
	BackgroundTransparency = 1, Text = "טוענים את העיר...", TextSize = 22, TextColor3 = WHITE, Font = Enum.Font.GothamBold,
}))
-- הלוגו: במסך הפתיחה, ואחרי הכניסה אותו ציור עובר לשלט מעל הכיכר
local logo = make("Frame", {
	Name = "Logo", Parent = intro, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1,
})
local logoRatio
do
	local art = require(ReplicatedStorage:WaitForChild("Logo"))
	logoRatio = art.Height / art.Width
	local function draw()
		local w, h, count = art.Width, art.Height, 0
		for x, y, rw, rh, color in string.gmatch(art.Data, "(%x%x)(%x%x)(%x%x)(%x%x)(%l)") do
			local layer = string.byte(color) - 96
			local piece = Instance.new("Frame")
			piece.BorderSizePixel = 0
			piece.BackgroundColor3 = hex(art.Colors[layer])
			piece.Position = UDim2.fromScale(tonumber(x, 16) / w, tonumber(y, 16) / h)
			piece.Size = UDim2.new(tonumber(rw, 16) / w, 1, tonumber(rh, 16) / h, 1) -- פיקסל נוסף סוגר רווחים של עיגול
			piece.Parent = logo
			count += 1
			if count % 1500 == 0 then
				task.wait() -- לא לתקוע את הטלפון
			end
		end
	end
	local id = string.match(tostring(Config.Logo), "%d+")
	task.spawn(function()
		if id then
			local image = make("ImageLabel", {
				Name = "Image", Parent = logo, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. id,
			})
			for _ = 1, 20 do
				if image.IsLoaded then
					return
				end
				task.wait(0.25)
			end
			image:Destroy() -- התמונה לא נטענה או עוד לא אושרה
		end
		draw()
	end)
end

local idForm = window("IdForm", 500, 400)
do
	frame(idForm, 0, 0, 500, 76, SEA_DARK, 16)
	frame(idForm, 0, 50, 500, 26, SEA_DARK)
	text(idForm, 24, 10, 452, 34, "ברוכים הבאים לאילת", 26, WHITE, "Center")
	text(idForm, 24, 44, 452, 24, "ממלאים תעודת זהות ונכנסים לעיר", 16, hex(0xbfe6ec), "Center", true)

	local function field(y, label, placeholder)
		text(idForm, 40, y, 420, 24, label, 16, INK)
		return make("TextBox", {
			Parent = idForm, Position = UDim2.fromOffset(40, y + 26), Size = UDim2.fromOffset(420, 46),
			BackgroundColor3 = WHITE, Text = "", PlaceholderText = placeholder, PlaceholderColor3 = hex(0x9aa8ad),
			TextSize = 20, TextColor3 = INK, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Center, BorderSizePixel = 0,
		}, { corner(10), make("UIStroke", { Color = SEA, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	end
	local first = field(92, "שם פרטי", "השם הפרטי של הדמות")
	local last = field(176, "שם משפחה", "שם המשפחה של הדמות")
	text(idForm, 40, 256, 420, 24, "ממציאים שם לדמות. לא כותבים את השם האמיתי שלכם.", 14, GREY, "Center", true)
	local problem = text(idForm, 40, 282, 420, 24, "", 15, CORAL, "Center")
	local busy = false
	button(idForm, 40, 318, 420, 54, "להוציא תעודה ולהיכנס", CORAL, function()
		if busy then
			return
		end
		busy = true
		problem.Text = "בודקים את השם..."
		local ok, result = pcall(function()
			return Request:InvokeServer("createId", { first = first.Text, last = last.Text })
		end)
		busy = false
		if ok and result.ok then
			idForm.Visible = false
			problem.Text = ""
			showCard(player, "id")
			task.delay(8, function()
				if cardOwner == player then
					cardWindow.Visible = false
				end
			end)
		else
			problem.Text = ok and result.message or "אין תקשורת, נסו שוב"
		end
	end)
end

local function refreshIntro()
	local hasCharacter = player.Character ~= nil
	intro.Visible = not hasCharacter and not player:GetAttribute("IdNumber")
	local needs = player:GetAttribute("Ready") and player:GetAttribute("NeedId") and not player:GetAttribute("IdNumber")
	idForm.Visible = needs == true
	loading.Visible = not needs
	local s = currentScale()
	if logo.Parent == intro then
		-- הלוגו משמאל לטופס, או גדול באמצע בזמן הטעינה
		local w = needs and 330 * s or 480 * s
		logo.Size = UDim2.fromOffset(w, w * logoRatio)
		logo.Position = needs and UDim2.new(0.5, -265 * s, 0.5, 0) or UDim2.fromScale(0.5, 0.45)
		idForm.Position = UDim2.new(0.5, 175 * s, 0.5, 0)
		if hasCharacter then
			local at = Config.LogoSign
			local post = make("Part", {
				Name = "LogoSign", Parent = workspace, Size = Vector3.one, Position = Vector3.new(at.X, at.Y, at.Z), Transparency = 1,
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			})
			logo.Parent = make("BillboardGui", {
				Name = "LogoSign", Parent = playerGui, Adornee = post, ResetOnSpawn = false, MaxDistance = 320, LightInfluence = 0.15,
				Size = UDim2.fromScale(at.Width, at.Width * logoRatio),
			})
			logo.Size = UDim2.fromScale(1, 1)
			logo.Position = UDim2.fromScale(0.5, 0.5)
		end
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshIntro)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not player.Character then
		camera.CameraType = Enum.CameraType.Scriptable
		local angle = math.sin(os.clock() * 0.08) * 0.5
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * 330, 95, math.cos(angle) * 330), Vector3.new(0, 15, 0))
	elseif camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
end)

------------------------------------------------------------------ מסמך המעצר
local documentWindow = window("Document", 520, 560, hex(0xfffdf6))
local documentToken = 0

local function signaturePad(parent, x, y, w, h, onInk)
	-- החתימה מצוירת רק על המסך של מי שחותם ולא נשלחת לאף אחד
	local pad = make("TextButton", {
		Name = "Pad", Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = hex(0xf1ecdc), Text = "", AutoButtonColor = false, ClipsDescendants = true, BorderSizePixel = 0,
	}, { corner(8) })
	local hint = text(pad, 0, 0, w, h, "חותמים כאן עם האצבע או העכבר", 16, hex(0xa39b84), "Center", true)
	local last, ink, strokes, drawing = nil, 0, 0, nil
	local function draw(position)
		local scale = pad.AbsoluteSize.X / w
		local point = (Vector2.new(position.X, position.Y) - pad.AbsolutePosition) / scale
		point = Vector2.new(math.clamp(point.X, 0, w), math.clamp(point.Y, 0, h))
		if last then
			local delta = point - last
			if delta.Magnitude < 3 or strokes > 400 then
				return
			end
			local mid = (point + last) / 2
			make("Frame", {
				Name = "Ink", Parent = pad, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mid.X, mid.Y),
				Size = UDim2.fromOffset(delta.Magnitude + 2, 3), Rotation = math.deg(math.atan2(delta.Y, delta.X)),
				BackgroundColor3 = NAVY, BorderSizePixel = 0,
			})
			strokes += 1
			ink += delta.Magnitude
			onInk(ink)
		end
		last = point
	end
	pad.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drawing, last, hint.Visible = input, nil, false
			draw(input.Position)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if drawing and (input == drawing or (input.UserInputType == Enum.UserInputType.MouseMovement and drawing.UserInputType == Enum.UserInputType.MouseButton1)) then
			draw(input.Position)
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if input == drawing or input.UserInputType == Enum.UserInputType.MouseButton1 then
			drawing, last = nil, nil
		end
	end)
	pad.Destroying:Connect(function()
		moved:Disconnect()
		ended:Disconnect()
	end)
	return pad
end

local function showDocument(info)
	documentToken += 1
	local token = documentToken
	clear(documentWindow)
	frame(documentWindow, 0, 0, 520, 10, NAVY, 5)
	text(documentWindow, 30, 22, 460, 34, "משטרת אילת", 26, NAVY, "Center")
	text(documentWindow, 30, 56, 460, 26, "מסמך מעצר", 19, INK, "Center")
	frame(documentWindow, 30, 90, 460, 2, NAVY)
	local rows = {
		{ "שם העצור", info.name }, { "מספר תעודה", info.idNumber }, { "סיבת המעצר", info.charge },
		{ "זמן בתא", info.minutes == 1 and "דקה אחת" or info.minutes .. " דקות" }, { "שם השוטר", info.officer },
	}
	for i, row in rows do
		local y = 102 + (i - 1) * 36
		text(documentWindow, 360, y, 130, 30, row[1], 16, GREY, "Right", true)
		text(documentWindow, 30, y, 320, 30, tostring(row[2] or "-"), 19, INK, "Right")
		frame(documentWindow, 30, y + 32, 460, 1, hex(0xe2dcc8))
	end
	text(documentWindow, 30, 288, 460, 26, "קראתי את המסמך ואני חותם עליו:", 16, INK)
	local signed = false
	local sign
	signaturePad(documentWindow, 30, 318, 460, 130, function(ink)
		if ink > 90 and not signed then
			signed = true
			sign.BackgroundColor3 = NAVY
			sign.Text = "לשלוח את המסמך החתום"
		end
	end)
	sign = button(documentWindow, 30, 462, 460, 52, "קודם חותמים למעלה", hex(0xa9b2bd), function()
		if signed then
			documentWindow.Visible = false
			ask("sign")
		end
	end)
	local timer = text(documentWindow, 30, 520, 460, 26, "", 14, GREY, "Center", true)
	documentWindow.Visible = true
	task.spawn(function()
		for left = info.seconds, 0, -1 do
			if token ~= documentToken or not documentWindow.Visible then
				return
			end
			timer.Text = "בלי חתימה, המעצר מתבצע לבד בעוד " .. left .. " שניות"
			task.wait(1)
		end
	end)
end

------------------------------------------------------------------ חלון השוטר
local arrestWindow = window("Arrest", 420, 430)

local function showArrest(target)
	clear(arrestWindow)
	text(arrestWindow, 60, 14, 340, 34, "מסמך מעצר", 23, NAVY)
	text(arrestWindow, 20, 50, 380, 26, "ל: " .. tostring(target:GetAttribute("RpName") or target.DisplayName), 17, INK)
	closeButton(arrestWindow)
	for i, charge in Config.Charges do
		button(arrestWindow, 20, 84 + (i - 1) * 54, 380, 46, charge.Text .. "  ·  " .. charge.Minutes .. " דק'", NAVY, function()
			if ask("sendDocument", { userId = target.UserId, charge = i }).ok then
				arrestWindow.Visible = false
			end
		end)
	end
	button(arrestWindow, 20, 366, 380, 46, "לשחרר בלי מעצר", GREY, function()
		arrestWindow.Visible = false
		ask("uncuff", { userId = target.UserId })
	end)
	arrestWindow.Visible = true
end

------------------------------------------------------------------ רשימות: רכבים ואדמין
local function listWindow(name, title, w, h)
	local win = window(name, w, h)
	style.paint(frame(win, 0, 0, w, 56, WHITE, 16), 0x14b8c4, 0x7b5cff, 10)
	text(win, 60, 11, w - 80, 34, title, 23, WHITE)
	closeButton(win)
	local list = make("ScrollingFrame", {
		Name = "List", Parent = win, Position = UDim2.fromOffset(16, 62), Size = UDim2.fromOffset(w - 32, h - 78),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	return win, list
end

---- שדרוג רכבים
local upgradeWindow, upgradeList = listWindow("Upgrade", "שדרוג רכב", 480, 500)
local upgradeTitle = upgradeWindow:FindFirstChildOfClass("TextLabel")
local upgradeId
-- הטקסט שהשרת שולח: מנוע,האצה,בלמים,צמיגים,צבע,תאורה
local function readTune(value)
	local list = string.split(value or "", ",")
	local tune = { paint = tonumber(list[5]) or 0, glow = tonumber(list[6]) or 0 }
	for i, kind in Config.Upgrades.Order do
		tune[kind] = tonumber(list[i]) or 0
	end
	return tune
end
local function refreshUpgrade()
	clear(upgradeList)
	local shop, id = Config.Upgrades, upgradeId
	local info, tune = Config.Vehicles[id], readTune(player:GetAttribute("Up_" .. id))
	upgradeTitle.Text = "שדרוג: " .. info.Name
	local function row(order, height)
		local f = frame(upgradeList, 0, 0, 430, height, WHITE, 10)
		f.LayoutOrder = order
		return f
	end
	for i, kind in shop.Order do
		local item, level = shop[kind], tune[kind]
		local f = row(i, 66)
		text(f, 170, 6, 248, 24, item.Name, 18, INK)
		text(f, 256, 32, 162, 24, item.About, 13, GREY, "Right", true)
		for n = 1, #shop.Levels do
			frame(f, 170 + (n - 1) * 28, 42, 24, 8, n <= level and SEA or hex(0xd8dcdd), 4)
		end
		local price = shop.Levels[level + 1] and math.floor(info.Price * shop.Levels[level + 1])
		button(f, 10, 12, 148, 42, price and item.Name .. " ₪" .. price or "מקסימום", price and CORAL or GREY, function()
			if price then
				ask("upgrade", { id = id, kind = kind })
			end
		end).TextSize = 16
	end
	for i, kind in { "paint", "glow" } do
		local f = row(10 + i, 142)
		text(f, 130, 8, 288, 26, kind == "paint" and "🎨 צבע · ₪" .. shop.PaintPrice or "💡 תאורה · ₪" .. shop.GlowPrice, 17, INK)
		text(f, 130, 28, 288, 16, "שורה שנייה: מיוחדים · ₪" .. shop.SpecialPrice, 12, GREY, "Right", true)
		if kind == "paint" then
			button(f, 128, 8, 96, 30, "🎨 סקינים", hex(0x7b5cff), function()
				skinShop.toggle()
			end).TextSize = 14
		end
		button(f, 10, 8, 110, 30, kind == "paint" and "צבע מקורי" or "בלי תאורה", tune[kind] == 0 and SEA or GREY, function()
			ask("upgrade", { id = id, kind = kind, color = 0 })
		end).TextSize = 14
		for n, color in shop.Colors do
			if color.Skin or kind == "glow" and color.NoGlow then
				continue
			end
			local swatch = button(f, 10 + (n - 1) % 8 * 52, 48 + (n - 1) // 8 * 46, 44, 40, tune[kind] == n and "✓" or "", hex(color.Hex), function()
				ask("upgrade", { id = id, kind = kind, color = n })
			end)
			swatch.Name = kind .. n
			if color.Finish then
				style.emoji(swatch, 26, -8, 15, color.Finish == "rainbow" and "🌈" or color.Finish == "neon" and "⚡" or "✨", "wiggle")
			end
			swatch.TextColor3 = color.Name == "לבן" and INK or WHITE
			make("UIStroke", { Parent = swatch, Color = GREY, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		end
	end
end

local garageWindow, garageList = listWindow("Garage", "🛵 הרכבים שלי", 490, 470)
local function refreshGarage()
	clear(garageList)
	local owned = string.split(player:GetAttribute("Vehicles") or "", ",")
	local count = 0
	for id, info in Config.Vehicles do
		if table.find(owned, id) or (info.PoliceOnly and player:GetAttribute("IsPolice")) then
			count += 1
			local row = frame(garageList, 0, 0, 440, 96, WHITE, 16)
			row.LayoutOrder = info.Order
			style.edge(row, 0xe3d6f7, 1.5)
			local plate = frame(row, 356, 10, 76, 76, WHITE, 18)
			style.paint(plate, 0xffe2b8, 0xffb0c8, 45)
			style.emoji(plate, 7, 6, 46, style.VEHICLES[id] or "🛵", "drive")
			text(row, 200, 8, 148, 28, info.Name, 20, INK)
			for n, stat in { { "מהירות", info.Speed / 125, 0x14b8c4, 0x3d6bff }, { "האצה", info.Accel / 70, 0xff9a3c, 0xf2426b } } do
				local y = 24 + n * 18
				text(row, 298, y, 50, 14, stat[1], 12, GREY, "Right", true)
				frame(row, 200, y + 4, 94, 7, hex(0xe6e2ee), 4)
				style.paint(frame(row, 200, y + 4, 94 * math.min(stat[2], 1), 7, WHITE, 4), stat[3], stat[4], 0)
			end
			local function act(y, h, value, slot, onClick)
				local b = button(row, 10, y, 176, h, value, WHITE, onClick)
				b.TextTransparency = 1
				b.Name = (y > 10 and "Tune_" or "Spawn_") .. id
				style.paint(b, slot[1], slot[2], 20)
				text(b, 0, 0, 176, h, value, 16, WHITE, "Center")
			end
			local upgradable = not info.PoliceOnly
			act(10, upgradable and 36 or 76, "🚀 להזמין", { 0x14b8c4, 0x3d6bff }, function()
				if ask("spawnVehicle", { id = id }).ok then
					garageWindow.Visible = false
				end
			end)
			if upgradable then
				act(50, 36, "🔧 לשדרג ולצבוע", { 0xff9a3c, 0xf2426b }, function()
					upgradeId = id
					refreshUpgrade()
					garageWindow.Visible = false
					upgradeWindow.Visible = true
				end)
			end
		end
	end
	if count == 0 then
		text(garageList, 0, 0, 440, 80, "עוד אין לך רכב. החנות נמצאת מאחורי נקודת הכניסה.", 17, GREY, "Center", true)
	end
end

---- פאנל הניהול. נבנה רק אצל מי שה-ID שלו ברשימה Config.Admins, וגם השרת בודק כל פעולה
local adminPanel: any = {}
function adminPanel.hide()
	if adminPanel.window then
		adminPanel.window.Visible = false
	end
end
function adminPanel.build()
	local LINE, GREEN, RED, ORANGE = hex(0xe6dcc6), hex(0x2f9e5b), hex(0xc8202a), hex(0xd9822b)
	local win = window("Admin", 720, 500)
	adminPanel.window = win
	frame(win, 0, 0, 720, 58, NAVY, 16)
	frame(win, 0, 30, 720, 28, NAVY)
	text(win, 440, 10, 262, 38, "פאנל ניהול", 25, WHITE)
	closeButton(win)
	local pages, tabs = {}, {}
	local function openPage(name)
		for id, page in pages do
			page.Visible = id == name
			tabs[id].BackgroundColor3 = id == name and SEA or hex(0x2c4fa8)
		end
	end
	for i, tab in { { "players", "שחקנים" }, { "server", "שרת" } } do
		local page = frame(win, 0, 58, 720, 442, SAND)
		page.Name, page.BackgroundTransparency = "Page_" .. tab[1], 1
		pages[tab[1]] = page
		tabs[tab[1]] = button(win, 66 + (i - 1) * 128, 11, 120, 36, tab[2], NAVY, function()
			openPage(tab[1])
		end)
		tabs[tab[1]].Name = "Tab_" .. tab[1]
	end
	openPage("players")

	local selected -- השחקן שבחרו
	local gift = Config.AdminMoney.Quick[1]
	local watch -- מאזין לשינויים אצל השחקן שבחרו
	local side = frame(pages.players, 488, 12, 218, 418, WHITE, 12)
	local search = make("TextBox", {
		Name = "Search", Parent = side, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(202, 36), BackgroundColor3 = SAND,
		BorderSizePixel = 0, Text = "", PlaceholderText = "🔎 חיפוש שחקן", TextSize = 16, TextColor3 = INK, Font = Enum.Font.GothamMedium,
		ClearTextOnFocus = false,
	}, { corner(8) })
	local list = make("ScrollingFrame", {
		Name = "List", Parent = side, Position = UDim2.fromOffset(8, 52), Size = UDim2.fromOffset(202, 358), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local detail = frame(pages.players, 14, 12, 462, 418, SAND)
	detail.Name, detail.BackgroundTransparency = "Detail", 1

	local function stateOf(other)
		local jail = other:GetAttribute("Jail") or 0
		return not other:GetAttribute("IdNumber") and "עוד בלי תעודה" or jail > 0 and string.format("במעצר %d:%02d", jail // 60, jail % 60)
			or other:GetAttribute("Cuffed") and "אזוק" or other:GetAttribute("Frozen") and "קפוא" or other:GetAttribute("IsPolice") and "שוטר" or "אזרח"
	end

	local function showDetail()
		clear(detail)
		if watch then
			watch:Disconnect()
			watch = nil
		end
		local other = selected
		if not other or other.Parent == nil then
			text(detail, 0, 180, 462, 40, "בוחרים שחקן מהרשימה", 20, GREY, "Center")
			return
		end
		local id = other.UserId
		local function act(name, extra)
			local payload = extra or {}
			payload.act, payload.userId = name, id
			return ask("manage", payload)
		end
		-- מי זה
		local head = frame(detail, 0, 0, 462, 68, WHITE, 12)
		text(head, 190, 7, 260, 30, tostring(other:GetAttribute("RpName") or other.DisplayName), 21, INK)
		text(head, 190, 38, 260, 22, "@" .. other.Name .. " · " .. id, 13, GREY, "Right", true)
		local balance = text(head, 12, 7, 170, 30, "", 21, SEA_DARK, "Left")
		local state = text(head, 12, 38, 170, 22, "", 14, NAVY, "Left")
		-- כסף
		local money = frame(detail, 0, 76, 462, 98, WHITE, 12)
		local amountBox = make("TextBox", {
			Name = "Amount", Parent = money, Position = UDim2.fromOffset(302, 8), Size = UDim2.fromOffset(150, 38),
			BackgroundColor3 = SAND, BorderSizePixel = 0, Text = tostring(gift), PlaceholderText = "סכום", ClearTextOnFocus = false,
			TextSize = 19, TextColor3 = INK, Font = Enum.Font.GothamBold,
		}, { corner(8) })
		amountBox:GetPropertyChangedSignal("Text"):Connect(function()
			gift = tonumber((string.gsub(amountBox.Text, "[^%d]", ""))) or 0
		end)
		button(money, 156, 8, 138, 38, "➕ להוסיף כסף", GREEN, function()
			ask("giveMoney", { userId = id, amount = gift })
		end)
		button(money, 10, 8, 138, 38, "➖ להוריד כסף", RED, function()
			act("takeMoney", { amount = gift })
		end)
		for i, amount in Config.AdminMoney.Quick do
			button(money, 10 + (i - 1) * 149, 53, 144, 36, "₪" .. amount, SEA_DARK, function()
				amountBox.Text = tostring(amount)
			end)
		end
		-- פעולות
		local toggles = {}
		local function cell(i, name, color, onClick)
			local b = button(detail, (i - 1) % 3 * 156, 182 + (i - 1) // 3 * 46, 150, 40, name, color, onClick)
			b.TextSize = 16
			return b
		end
		toggles.police = cell(1, "", NAVY, function()
			ask("setPolice", { userId = id, value = other:GetAttribute("IsPolice") ~= true })
		end)
		cell(2, "🧲 להביא אליי", SEA, function()
			act("bring")
		end)
		cell(3, "🏃 ללכת אליו", SEA, function()
			act("goto")
		end)
		toggles.jail = cell(4, "", ORANGE, function()
			act("jail")
		end)
		toggles.freeze = cell(5, "", ORANGE, function()
			act("freeze")
		end)
		toggles.speed = cell(6, "", SEA, function()
			act("speed")
		end)
		cell(7, "❤️ לרפא", GREEN, function()
			act("heal")
		end)
		cell(8, "🔄 להחזיר להתחלה", SEA_DARK, function()
			act("respawn")
		end)
		cell(9, "🔫 כל הנשקים", SEA_DARK, function()
			act("weapons")
		end)
		-- לתת רכב
		local bar = frame(detail, 0, 322, 462, 46, WHITE, 12)
		text(bar, 380, 8, 74, 30, "לתת רכב", 14, INK)
		local ids = {}
		for vehicle, info in Config.Vehicles do
			if not info.PoliceOnly then
				table.insert(ids, vehicle)
			end
		end
		table.sort(ids, function(a, b)
			return Config.Vehicles[a].Order < Config.Vehicles[b].Order
		end)
		local cars = {}
		for i, vehicle in ids do
			local b = button(bar, 6 + (#ids - i) * 93, 6, 89, 34, Config.Vehicles[vehicle].Name, NAVY, function()
				act("vehicle", { id = vehicle })
			end)
			b.TextSize = 13
			cars[vehicle] = b
		end
		-- הוצאה מהשרת: רק בלחיצה שנייה, כדי שלא יקרה בטעות
		local sure = false
		button(detail, 0, 376, 462, 40, "⛔ להוציא מהשרת", hex(0x8b2a2a), function(b)
			if sure then
				act("kick")
				return
			end
			sure = true
			b.Text = "בטוח? לחיצה נוספת מוציאה את " .. other.Name
			task.delay(3, function()
				sure = false
				b.Text = "⛔ להוציא מהשרת"
			end)
		end)

		local function paint()
			local police, frozen, boost = other:GetAttribute("IsPolice") == true, other:GetAttribute("Frozen") == true, other:GetAttribute("Boost") == true
			local held = (other:GetAttribute("Jail") or 0) > 0 or other:GetAttribute("Cuffed") == true
			balance.Text = "₪" .. tostring(other:GetAttribute("Money") or 0)
			state.Text = stateOf(other)
			toggles.police.Text = police and "👮 להוריד משוטר" or "👮 למנות לשוטר"
			toggles.police.BackgroundColor3 = police and GREY or NAVY
			toggles.jail.Text = held and "🔓 לשחרר" or "🔒 למעצר"
			toggles.jail.BackgroundColor3 = held and GREEN or ORANGE
			toggles.freeze.Text = frozen and "☀️ להפשיר" or "❄️ להקפיא"
			toggles.freeze.BackgroundColor3 = frozen and GREEN or ORANGE
			toggles.speed.Text = boost and "⚡ מהירות רגילה" or "⚡ ריצה מהירה"
			toggles.speed.BackgroundColor3 = boost and GREY or SEA
			local owned = string.split(other:GetAttribute("Vehicles") or "", ",")
			for vehicle, b in cars do
				b.BackgroundColor3 = table.find(owned, vehicle) and GREY or NAVY
			end
		end
		paint()
		watch = other.AttributeChanged:Connect(paint)
	end

	local function showList()
		clear(list)
		local wanted = string.lower(search.Text)
		for i, other in Players:GetPlayers() do
			local name = tostring(other:GetAttribute("RpName") or other.DisplayName)
			if wanted == "" or string.find(string.lower(name .. " " .. other.Name), wanted, 1, true) then
				local on = other == selected
				local row = button(list, 0, 0, 194, 50, "", on and SEA or LINE, function()
					selected = other
					showList()
					showDetail()
				end)
				row.Name, row.LayoutOrder = "Pick_" .. other.UserId, i
				text(row, 8, 4, 178, 24, (other:GetAttribute("IsPolice") and "👮 " or "") .. name, 16, on and WHITE or INK)
				text(row, 8, 27, 178, 18, "@" .. other.Name, 12, on and WHITE or GREY, "Right", true)
			end
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(showList)

	-- השרת כולו
	local server = pages.server
	local weather = frame(server, 14, 12, 692, 92, WHITE, 12)
	text(weather, 440, 8, 240, 28, "מזג אוויר ושעה", 18, INK)
	local rainButton = button(weather, 10, 44, 160, 40, "", SEA, function()
		ask("setRain", { value = workspace:GetAttribute("Rain") ~= true })
	end)
	local parts = {}
	for i, part in { { "auto", "🔁 לבד" }, { "day", "☀️ יום" }, { "sunset", "🌇 שקיעה" }, { "night", "🌙 לילה" } } do
		parts[part[1]] = button(weather, 178 + (4 - i) * 127, 44, 121, 40, part[2], NAVY, function()
			ask("server", { act = "time", value = part[1] })
		end)
		parts[part[1]].Name = "Time_" .. part[1]
	end
	local function paintServer()
		rainButton.Text = workspace:GetAttribute("Rain") and "🌤️ להפסיק גשם" or "🌧️ להוריד גשם"
		for id, b in parts do
			b.BackgroundColor3 = (workspace:GetAttribute("DayPart") or "auto") == id and SEA or NAVY
		end
	end
	paintServer()
	workspace:GetAttributeChangedSignal("Rain"):Connect(paintServer)
	workspace:GetAttributeChangedSignal("DayPart"):Connect(paintServer)

	local news = frame(server, 14, 114, 692, 100, WHITE, 12)
	text(news, 380, 8, 300, 28, "הודעה לכל השחקנים", 18, INK)
	local words = make("TextBox", {
		Name = "Words", Parent = news, Position = UDim2.fromOffset(140, 46), Size = UDim2.fromOffset(540, 42), BackgroundColor3 = SAND,
		BorderSizePixel = 0, Text = "", PlaceholderText = "מה לכתוב לכולם?", TextSize = 17, TextColor3 = INK, Font = Enum.Font.GothamMedium,
		ClearTextOnFocus = false,
	}, { corner(8) })
	button(news, 10, 46, 122, 42, "📣 לשלוח", CORAL, function()
		if ask("server", { act = "announce", text = words.Text }).ok then
			words.Text = ""
		end
	end)
	button(server, 366, 224, 340, 50, "❤️ לרפא את כולם", GREEN, function()
		ask("server", { act = "healAll" })
	end)
	button(server, 14, 224, 340, 50, "🧹 לנקות רכבים ריקים", SEA_DARK, function()
		ask("server", { act = "clearCars" })
	end)
	local count = text(server, 14, 290, 692, 28, "", 16, GREY, "Center")

	local function refresh()
		count.Text = "שחקנים בשרת: " .. #Players:GetPlayers()
		if not selected or selected.Parent == nil then
			selected = player
			showDetail()
		end
		showList()
	end
	Players.PlayerAdded:Connect(refresh)
	Players.PlayerRemoving:Connect(function(gone)
		if selected == gone then
			selected = nil
		end
		task.defer(refresh)
	end)
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible then
			cardWindow.Visible = false
			refresh()
		end
	end)
	refresh()
end

------------------------------------------------------------------ פאנל המשטרה: קריאות ודוחות, לכל מי שבמשטרה
local policePanel: any = {}
local phone: any
do
	local LINE, GREEN, RED = hex(0xe6dcc6), hex(0x2f9e5b), hex(0xc8202a)
	local list, onCall, onName = {}, nil, nil -- הקריאות הפתוחות, והקריאה שאני בדרך אליה
	local win = window("Police", 720, 500)
	policePanel.window = win
	frame(win, 0, 0, 720, 58, NAVY, 16)
	frame(win, 0, 30, 720, 28, NAVY)
	text(win, 440, 10, 262, 38, "👮 פאנל משטרה", 24, WHITE)
	closeButton(win)
	local pages, tabs = {}, {}
	local function openPage(name)
		for id, page in pages do
			page.Visible = id == name
			tabs[id].BackgroundColor3 = id == name and SEA or hex(0x2c4fa8)
		end
	end
	for i, tab in { { "calls", "קריאות" }, { "fines", "דוחות" } } do
		local page = frame(win, 0, 58, 720, 442, SAND)
		page.Name, page.BackgroundTransparency = "Page_" .. tab[1], 1
		pages[tab[1]] = page
		tabs[tab[1]] = button(win, 66 + (i - 1) * 138, 11, 130, 36, tab[2], NAVY, function()
			openPage(tab[1])
		end)
		tabs[tab[1]].Name = "Police_" .. tab[1]
	end
	openPage("calls")

	local function distanceTo(x, z)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return root and math.floor((Vector3.new(x, root.Position.Y, z) - root.Position).Magnitude) or 0
	end
	local function scroller(parent, x, y, w, h)
		return make("ScrollingFrame", {
			Name = "List", Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end

	---- קריאות
	local summary = text(pages.calls, 290, 10, 416, 38, "", 17, INK)
	button(pages.calls, 14, 10, 250, 38, "🆘 לקרוא לתגבורת", RED, function()
		ask("backup")
	end)
	local callRows = scroller(pages.calls, 14, 58, 692, 374)
	local meters = {} -- תוויות המרחק והזמן, מתעדכנות בלי לבנות את הרשימה מחדש
	local function tellMeters()
		for _, item in meters do
			local minutes = math.floor((workspace:GetServerTimeNow() - item.call.at) / 60)
			item.label.Text = "📍 " .. distanceTo(item.call.x, item.call.z) .. " מטר  ·  " .. (minutes < 1 and "עכשיו" or "לפני " .. minutes .. " דק'") .. "  ·  " .. item.call.by
		end
	end
	local function take(call)
		if ask("call", { id = call.id, act = "take" }).ok then
			onCall, onName = call.id, call.text
			phone.route(call.text, call.x, call.z)
			win.Visible = false
		end
	end
	local function drop()
		if onCall then
			onCall = nil
			phone.stopRoute(onName) -- רק אם הניווט עדיין לקריאה הזאת
		end
	end
	local function showCalls()
		clear(callRows)
		table.clear(meters)
		summary.Text = #list == 0 and "אין קריאות פתוחות" or "קריאות פתוחות: " .. #list
		tabs.calls.Text = #list == 0 and "קריאות" or "קריאות (" .. #list .. ")"
		for i, call in list do
			local mine = table.find(call.units, player.UserId) ~= nil
			local row = frame(callRows, 0, 0, 680, 76, mine and hex(0xdff3e6) or WHITE, 12)
			row.LayoutOrder, row.Name = -i, "Call_" .. call.id -- החדשה למעלה
			frame(row, 672, 12, 4, 52, #call.units > 0 and GREEN or RED, 2)
			text(row, 300, 6, 362, 28, call.text, 19, INK)
			table.insert(meters, { call = call, label = text(row, 260, 33, 402, 20, "", 13, GREY, "Right", true) })
			local names = {}
			for _, id in call.units do
				local officer = Players:GetPlayerByUserId(id)
				table.insert(names, officer and tostring(officer:GetAttribute("RpName") or officer.DisplayName) or "שוטר")
			end
			text(row, 260, 52, 402, 20, #names > 0 and "בדרך: " .. table.concat(names, ", ") or "עוד אף אחד לא בדרך", 13, #names > 0 and GREEN or RED)
			if mine then
				button(row, 10, 16, 116, 44, "✓ טופל", GREEN, function()
					ask("call", { id = call.id, act = "done" })
				end)
				button(row, 134, 16, 100, 44, "לבטל", GREY, function()
					ask("call", { id = call.id, act = "leave" })
				end)
			else
				button(row, 10, 16, 224, 44, "🚓 אני בדרך", NAVY, function()
					take(call)
				end)
			end
		end
		if #list == 0 then
			text(callRows, 0, 0, 680, 120, "הכול שקט בעיר. כשמישהו יתקשר למוקד 100 או יהיה ירי, תקפוץ לך התראה.", 17, GREY, "Center", true)
		end
		tellMeters()
	end

	---- התראה על קריאה חדשה: כרטיס גדול, קצוות המסך מהבהבים כחול אדום, ועמוד אור במקום עצמו
	local FACES = { ["ירי באזור"] = "🔫", ["תקיפה"] = "🥊", ["נהיגה מסוכנת"] = "🏎️", ["צריך שוטר במקום"] = "🙋", [Config.Calls.Backup] = "🆘" }
	local ALERT = 18 -- כמה שניות היא נשארת
	local alert
	local function ring(call)
		if alert then
			alert:Destroy()
		end
		local box = scaled(make("Frame", {
			Name = "CallAlert", Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(580, 148),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 25, Active = true,
		}, { corner(22) }))
		alert = box
		style.paint(box, 0x1c3fae, 0x0b1747, 20)
		local edge = style.edge(box, 0xff3040, 4)
		local plate = frame(box, 456, 16, 108, 96, WHITE, 24)
		style.paint(plate, 0xff5a4d, 0xa3102f, 60)
		style.emoji(plate, 11, 4, 66, "🚨", "alarm")
		text(box, 150, 12, 294, 24, "קריאה חדשה!", 17, hex(0xffd35c))
		style.emoji(box, 296, 9, 22, FACES[call.text] or "🚓", "wiggle")
		text(box, 16, 34, 428, 36, call.text, 28, WHITE)
		local where = text(box, 190, 70, 254, 22, "", 16, hex(0xcfdcff), "Right", true)
		text(box, 190, 92, 254, 20, "📞 " .. call.by, 14, hex(0xcfdcff), "Right", true)
		local arrow = text(box, 146, 70, 40, 40, "⬆", 32, hex(0xffd35c), "Center")
		local function answer(yes)
			box:Destroy()
			if yes then
				take(call)
			end
		end
		policePanel.answer = answer
		local touch = UserInputService.TouchEnabled
		local go = button(box, 16, 84, 124, 42, touch and "🚓 אני בדרך" or "🚓 אני בדרך (Y)", GREEN, function()
			answer(true)
		end)
		go.TextSize = 15
		button(box, 16, 16, 34, 34, "X", GREY, function()
			answer(false)
		end)
		frame(box, 16, 134, 548, 6, hex(0x2c4fa8), 3)
		local left = frame(box, 16, 134, 548, 6, hex(0xffd35c), 3)
		-- קצוות המסך
		local sides = {}
		for i, x in { 0, 1 } do
			sides[i] = make("Frame", {
				Name = "AlertSide", Parent = gui, AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.new(0, 70, 1, 0), BackgroundColor3 = WHITE,
				BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = -1,
			}, { make("UIGradient", { Rotation = i == 1 and 0 or 180, Transparency = NumberSequence.new(0.1, 1) }) })
		end
		-- עמוד אור במקום הקריאה, נראה גם דרך קירות
		local mark = make("Part", {
			Name = "CallMark", Parent = workspace, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(160, 4, 4), Material = Enum.Material.Neon, Color = RED, Transparency = 0.45, CFrame = CFrame.new(call.x, 80, call.z) * CFrame.Angles(0, 0, math.pi / 2),
		})
		local spot = make("Attachment", { Parent = mark, CFrame = CFrame.new(-68, 0, 0) })
		local tag = make("BillboardGui", { Parent = mark, Adornee = spot, Size = UDim2.fromOffset(60, 60), AlwaysOnTop = true, MaxDistance = 5000 })
		make("TextLabel", { Parent = tag, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = FACES[call.text] or "🚨", TextSize = 42, TextColor3 = WHITE })
		local began = os.clock()
		local function update()
			local time = os.clock() - began
			local blue = time * 3 % 1 < 0.5
			local fade = time < 6 and 0.25 or 1 -- הקצוות מהבהבים רק בהתחלה
			for i, side in sides do
				side.BackgroundColor3 = (blue == (i == 1)) and hex(0x2f6bff) or hex(0xff2838)
				side.BackgroundTransparency = fade
			end
			edge.Color = blue and hex(0x4d8bff) or hex(0xff3040)
			mark.Color = blue and hex(0x2f6bff) or hex(0xff2838)
			left.Size = UDim2.fromOffset(548 * math.clamp(1 - time / ALERT, 0, 1), 6)
			where.Text = "📍 " .. distanceTo(call.x, call.z) .. " מטר ממך"
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local look, x, z = workspace.CurrentCamera.CFrame.LookVector, call.x - root.Position.X, call.z - root.Position.Z
				arrow.Rotation = math.deg(math.atan2(look.X * z - look.Z * x, look.X * x + look.Z * z))
			end
		end
		update()
		local loop = RunService.RenderStepped:Connect(update)
		toasts.Position = UDim2.new(0.5, 0, 0, 60 + 158 * currentScale()) -- ההודעות הקטנות יורדות מתחת להתראה
		box.Destroying:Connect(function()
			loop:Disconnect()
			mark:Destroy()
			for _, side in sides do
				side:Destroy()
			end
			if alert == box then
				alert, policePanel.answer = nil, nil
				toasts.Position = UDim2.new(0.5, 0, 0, 64)
			end
		end)
		Debris:AddItem(box, ALERT)
		-- צפצוף קשר: שלושה צלילים
		for i, pitch in { 1.5, 2, 1.5 } do
			task.delay((i - 1) * 0.16, function()
				local beep = make("Sound", { Name = "CallBeep", Parent = gui, SoundId = "rbxasset://sounds/volume_slider.ogg", Volume = 0.8, PlaybackSpeed = pitch })
				beep:Play()
				Debris:AddItem(beep, 1)
			end)
		end
	end

	function policePanel.calls(data)
		list = data.list
		local still = false
		for _, call in list do
			still = still or call.id == onCall and table.find(call.units, player.UserId) ~= nil
			if call.id == data.new then
				ring(call)
			end
		end
		if not still then
			drop()
		end
		showCalls()
	end

	---- דוחות
	local side = frame(pages.fines, 488, 12, 218, 418, WHITE, 12)
	text(side, 8, 6, 202, 28, "אזרחים קרובים", 17, INK, "Center")
	local people = scroller(side, 8, 40, 202, 370)
	local detail = frame(pages.fines, 14, 12, 462, 418, SAND)
	detail.Name, detail.BackgroundTransparency = "FineDetail", 1
	local selected, shownPeople, distances = nil, "", {}

	local function showDetail()
		clear(detail)
		local other = selected
		if not other or other.Parent == nil then
			text(detail, 0, 170, 462, 60, "מתקרבים לאזרח ובוחרים אותו מהרשימה", 19, GREY, "Center")
			return
		end
		local head = frame(detail, 0, 0, 462, 62, WHITE, 12)
		text(head, 170, 5, 280, 28, tostring(other:GetAttribute("RpName") or other.DisplayName), 20, INK)
		text(head, 170, 34, 280, 22, "ת״ז " .. tostring(other:GetAttribute("IdNumber") or "-"), 14, GREY, "Right", true)
		button(head, 10, 10, 140, 42, "🔗 לעצור", CORAL, function()
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			for _, holder in { player:FindFirstChildOfClass("Backpack") or false, player.Character or false } do
				for _, tool in holder and holder:GetChildren() or {} do
					if humanoid and tool:IsA("Tool") and tool:GetAttribute("Kind") == "cuffs" and tool.Parent ~= player.Character then
						humanoid:EquipTool(tool)
						task.wait(0.25) -- שהשרת יראה את האזיקים ביד
					end
				end
			end
			if ask("cuff", { userId = other.UserId }).ok then
				win.Visible = false
				policePanel.arrest(other)
			end
		end)
		text(detail, 6, 66, 450, 24, "על מה הדוח? לחיצה אחת והוא נשלח", 15, INK)
		for i, fine in Config.Fines do
			local b = button(detail, (i % 2) * 234, 94 + (i - 1) // 2 * 50, 228, 44, fine.Text .. " · ₪" .. fine.Amount, NAVY, function()
				if ask("fine", { userId = other.UserId, fine = i }).ok and selected == other then
					showDetail() -- התיק התעדכן
				end
			end)
			b.Name, b.TextSize = "Fine_" .. i, 15
		end
		local history = frame(detail, 0, 298, 462, 120, WHITE, 12)
		text(history, 12, 4, 438, 24, "התיק שלו", 15, INK)
		local lines = text(history, 12, 28, 438, 88, "בודקים...", 14, GREY, "Right", true)
		lines.TextYAlignment = Enum.TextYAlignment.Top
		task.spawn(function()
			local ok, answer = pcall(function()
				return Request:InvokeServer("record", { userId = other.UserId })
			end)
			local record = ok and answer.ok and answer.record or {}
			local rows = {}
			for i = #record, math.max(#record - 3, 1), -1 do
				local item = record[i]
				table.insert(rows, item.text .. (item.amount and " · ₪" .. item.amount or item.minutes and " · " .. item.minutes .. " דק'" or ""))
			end
			lines.Text = #rows == 0 and "נקי. אין דוחות ואין מעצרים" or "סה״כ " .. #record .. "\n" .. table.concat(rows, "\n")
		end)
	end

	local function showPeople()
		local close = {}
		for _, other in Players:GetPlayers() do
			local root = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if root and other:GetAttribute("IdNumber") and not other:GetAttribute("IsPolice") then
				local far = distanceTo(root.Position.X, root.Position.Z)
				if far <= Config.FineRange then
					table.insert(close, { player = other, far = far })
				end
			end
		end
		table.sort(close, function(a, b)
			return a.player.UserId < b.player.UserId -- סדר קבוע, שהכפתורים לא יקפצו מתחת לאצבע
		end)
		local key = tostring(selected and selected.UserId)
		for _, item in close do
			key ..= "," .. item.player.UserId
		end
		if key ~= shownPeople then
			shownPeople = key
			clear(people)
			table.clear(distances)
			for i, item in close do
				local other, on = item.player, item.player == selected
				local row = button(people, 0, 0, 194, 50, "", on and SEA or LINE, function()
					selected = other
					showPeople()
					showDetail()
				end)
				row.Name, row.LayoutOrder = "Near_" .. other.UserId, i
				text(row, 8, 4, 178, 24, tostring(other:GetAttribute("RpName") or other.DisplayName), 16, on and WHITE or INK)
				distances[other] = text(row, 8, 27, 178, 18, "", 12, on and WHITE or GREY, "Right", true)
			end
			if #close == 0 then
				text(people, 0, 0, 194, 90, "אין אף אחד קרוב", 15, GREY, "Center", true)
			end
		end
		for _, item in close do
			distances[item.player].Text = item.far .. " מטר ממך"
		end
	end

	function policePanel.hide()
		win.Visible = false
	end
	function policePanel.toggle()
		win.Visible = not win.Visible
	end
	local police
	local opener
	function policePanel.refresh() -- נקרא כשמשהו אצל השחקן משתנה
		local now = player:GetAttribute("IsPolice") == true
		if now == police then
			return
		end
		police = now
		if not opener then
			opener = style.tile(policePanel.status, 9, "🚨", "alarm", "משטרה (K)", policePanel.toggle)
			opener.Name = "PoliceButton"
		end
		opener.Visible = now
		style.arrange(policePanel.status)
		if not now then
			win.Visible = false
			list = {}
			drop()
			if alert then
				alert:Destroy()
			end
		else
			task.spawn(function() -- קריאות שנפתחו לפני שנכנסתי
				local ok, answer = pcall(function()
					return Request:InvokeServer("policeData")
				end)
				if ok and answer.ok then
					policePanel.calls({ list = answer.calls })
				end
			end)
		end
	end
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible then
			for _, other in windows do
				if other ~= win and (other.Name == "Admin" or policePanel.PANELS[other.Name]) then
					other.Visible = false
				end
			end
			phone.close()
			showCalls()
			showPeople()
			showDetail()
		end
	end)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited > 0.5 then
			waited = 0
			if win.Visible then
				tellMeters()
				showPeople()
			end
		end
	end)
	showCalls()
end
policePanel.arrest = showArrest

---- הדוח שהאזרח מקבל
local ticketWindow = window("Ticket", 400, 372, hex(0xfffdf6))
local function showTicket(info)
	clear(ticketWindow)
	frame(ticketWindow, 0, 0, 400, 70, NAVY, 16)
	frame(ticketWindow, 0, 40, 400, 30, NAVY)
	text(ticketWindow, 20, 8, 360, 32, "דוח · משטרת אילת", 23, WHITE, "Center")
	text(ticketWindow, 20, 40, 360, 22, "מסמך של המשחק בלבד", 13, hex(0xbfd0f5), "Center", true)
	for i, row in { { "שם", info.name }, { "מספר תעודה", info.idNumber }, { "סיבה", info.text }, { "שוטר", info.officer } } do
		local y = 78 + (i - 1) * 38
		text(ticketWindow, 270, y, 110, 32, row[1], 15, GREY, "Right", true)
		text(ticketWindow, 20, y, 245, 32, tostring(row[2] or "-"), 18, INK)
		frame(ticketWindow, 20, y + 34, 360, 1, hex(0xe2dcc8))
	end
	text(ticketWindow, 20, 234, 360, 38, "₪" .. info.amount, 32, hex(0xc8202a), "Center")
	text(ticketWindow, 20, 272, 360, 24, info.paid < info.amount and "ירדו ₪" .. info.paid .. ", כל מה שהיה בחשבון" or "ירד מהחשבון", 14, GREY, "Center", true)
	button(ticketWindow, 20, 304, 360, 50, "הבנתי", NAVY, function()
		ticketWindow.Visible = false
	end)
	ticketWindow.Visible = true
end

------------------------------------------------------------------ תצוגה קבועה
local status = scaled(make("Frame", {
	Name = "Status", Parent = gui, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.42, 0),
	Size = UDim2.fromOffset(194, 380), BackgroundTransparency = 1, Visible = false,
}))
if not UserInputService.TouchEnabled then -- במחשב הצ'אט של רובלוקס יושב למעלה משמאל, אז הכפתורים למטה
	status.AnchorPoint, status.Position = Vector2.new(0, 1), UDim2.new(0, 14, 1, -14)
end
policePanel.status = status
local moneyLabel
do
	local purse = frame(status, 0, 0, 194, 38, WHITE, 14)
	style.paint(purse, 0x2b2350, 0x12203f, 15)
	style.edge(purse, 0xffd35c, 2, 0.15)
	style.emoji(purse, 156, 2, 26, "💰", "pulse")
	moneyLabel = text(purse, 8, 0, 142, 38, "", 23, hex(0xffd35c), "Center")
end
style.tile(status, 1, "🛵", "drive", "הרכבים שלי", function()
	local open = not garageWindow.Visible
	policePanel.closeAll()
	garageWindow.Visible = open
	refreshGarage()
end)
local phoneButton = style.tile(status, 2, "📱", "ring", "טלפון (P)", function()
	phone.toggle()
end)
local helmetButton = style.tile(status, 4, "🪖", "wiggle", "לשים קסדה (G)", function()
	ask("helmet")
end)

local banner = scaled(make("TextLabel", {
	Name = "Banner", Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(360, 44), BackgroundColor3 = NAVY, TextColor3 = WHITE, TextSize = 20, Text = "",
	Font = Enum.Font.GothamBold, BorderSizePixel = 0, Visible = false,
}, { corner(12) }))

-- פאנל הנשק: שם, כדורים ופס טעינה. לחיצה עליו טוענת
local things: any
local ammoLabel = scaled(make("TextButton", {
	Name = "Ammo", Parent = gui, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 0.62, 0),
	Size = UDim2.fromOffset(170, 74), BackgroundColor3 = INK, BackgroundTransparency = 0.15, TextColor3 = WHITE, Text = "",
	BorderSizePixel = 0, Visible = false,
}, { corner(12) }))
ammoLabel.Activated:Connect(function()
	Shoot:FireServer("reload")
end)

-- לוח הסירנה מופיע רק לשוטר שנוהג ברכב משטרה. H מדליק ומכבה, J מחליף צליל, N צופר
local sirenPanel = scaled(make("Frame", {
	Name = "SirenPanel", Parent = gui, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 0.52, 0),
	Size = UDim2.fromOffset(196, 164), BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false,
}, { corner(14) }))
local sirenModel -- הרכב שהשחקן נוהג בו עכשיו
local sirenModes = {}
local function toggleSiren()
	ask("siren")
end
local function soundHorn()
	ask("siren", { mode = "horn" })
end
local sirenButton = button(sirenPanel, 8, 8, 180, 44, "🚨 סירנה", NAVY, toggleSiren)
sirenButton.Name = "Siren"
for i, siren in Config.Sirens do
	local b = button(sirenPanel, 8 + (i - 1) * 61, 60, 58, 42, siren.Name, NAVY, function()
		ask("siren", { mode = siren.Id })
	end)
	b.Name, b.TextSize = "Siren_" .. siren.Id, 15
	sirenModes[siren.Id] = b
end
button(sirenPanel, 8, 110, 180, 44, "📢 צופר", CORAL, soundHorn).Name = "Horn"
local function refreshSiren()
	local mode = sirenModel and sirenModel:GetAttribute("Siren")
	sirenButton.BackgroundColor3 = mode and hex(0xc8202a) or NAVY
	sirenButton.Text = mode and "🚨 לכבות" or "🚨 סירנה"
	for id, b in sirenModes do
		b.BackgroundColor3 = mode == id and SEA or NAVY
	end
end
local function nextSiren()
	local mode, following = sirenModel and sirenModel:GetAttribute("Siren"), 1
	for i, siren in Config.Sirens do
		if siren.Id == mode then
			following = i % #Config.Sirens + 1
		end
	end
	ask("siren", { mode = Config.Sirens[following].Id })
end

local function refreshStatus()
	status.Visible = player:GetAttribute("IdNumber") ~= nil
	moneyLabel.Text = "₪" .. tostring(player:GetAttribute("Money") or 0)
	if player:GetAttribute("IsAdmin") and not adminPanel.window then
		adminPanel.build()
		style.tile(status, 8, "🛠️", "wiggle", "פאנל ניהול", function()
			policePanel.hide()
			adminPanel.window.Visible = not adminPanel.window.Visible
		end)
	end
	policePanel.refresh()
	helmetButton.Text = player:GetAttribute("Helmet") and "להוריד קסדה (G)" or "לשים קסדה (G)"
	local jail = player:GetAttribute("Jail") or 0
	banner.Visible = not documentWindow.Visible and (jail > 0 or player:GetAttribute("Cuffed") == true)
	banner.Text = jail > 0 and string.format("בתא מעצר · נשארו %d:%02d", jail // 60, jail % 60) or "אתה אזוק, השוטר מטפל בך"
end

documentWindow:GetPropertyChangedSignal("Visible"):Connect(refreshStatus)
for _, win in { garageWindow, arrestWindow, upgradeWindow } do
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible then
			cardWindow.Visible = false
		end
	end)
end
player.AttributeChanged:Connect(function(name)
	refreshStatus()
	refreshIntro()
	if garageWindow.Visible and (name == "Vehicles" or name == "IsPolice") then
		refreshGarage()
	end
	if upgradeWindow.Visible and name == "Up_" .. upgradeId then
		refreshUpgrade()
	end
end)
refreshStatus()
refreshIntro()

phone = require(ReplicatedStorage:WaitForChild("Phone"))({
	Config = Config, player = player, gui = gui, make = make, scaled = scaled, hex = hex, ask = ask, toast = toast, showCard = showCard, style = style,
	openSettings = function()
		ride.toggle()
	end,
	openThings = function()
		things.toggle()
	end,
	request = function(action, payload)
		return Request:InvokeServer(action, payload)
	end,
	onBadge = function(count)
		phoneButton.Text = count > 0 and count .. " הודעות חדשות" or "טלפון (P)"
	end,
	onOpen = function()
		policePanel.closeAll()
	end,
})

-- לפני שפותחים חלון סוגרים את האחרים, כדי שלא יעלו זה על זה
local PANELS = { Card = true, Garage = true, Upgrade = true, Things = true, Settings = true, Skins = true, Community = true }
policePanel.PANELS = PANELS
function policePanel.closeAll()
	for _, win in windows do
		if PANELS[win.Name] then
			win.Visible = false
		end
	end
	adminPanel.hide()
	policePanel.hide()
	if gui.Phone.Visible then
		phone.close()
	end
end

function policePanel.busy(cardToo) -- משהו גדול פתוח על המסך
	for _, win in windows do
		if win.Visible and (cardToo or win ~= cardWindow) then -- התעודה לא מסתירה את מד המהירות
			return true
		end
	end
	return gui.Phone.Visible
end

ride = require(ReplicatedStorage:WaitForChild("Ride"))({
	busy = policePanel.busy,
	Config = Config, player = player, gui = gui, make = make, scaled = scaled, hex = hex, ask = ask, toast = toast, corner = corner, style = style,
	window = window, closeButton = closeButton, text = text, frame = frame, status = status,
	onOpen = policePanel.closeAll,
})

skinShop = require(ReplicatedStorage:WaitForChild("Skins"))({
	Config = Config, player = player, make = make, hex = hex, ask = ask, style = style, window = window, closeButton = closeButton, button = button,
	text = text, frame = frame, clear = clear, status = status, onOpen = policePanel.closeAll,
})

things = require(ReplicatedStorage:WaitForChild("Play"))({
	style = style,
	busy = function()
		return policePanel.busy(true) or gui:FindFirstChild("CallAlert") ~= nil
	end,
	Config = Config, player = player, gui = gui, make = make, scaled = scaled, hex = hex, ask = ask, toast = toast, toasts = toasts, corner = corner,
	window = window, closeButton = closeButton, button = button, text = text, frame = frame, clear = clear, status = status,
	onOpen = policePanel.closeAll,
})

-- טבלת השחקנים של רובלוקס עולה על חלונות פתוחים, אז מסתירים אותה כל עוד משהו פתוח
do
	local shown = true
	local handset = gui:WaitForChild("Phone") :: GuiObject
	RunService.Heartbeat:Connect(function()
		local open = intro.Visible or handset.Visible
		for _, win in windows do
			open = open or win.Visible
		end
		if shown == open then
			shown = not open
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, shown)
			end)
		end
	end)
end

------------------------------------------------------------------ כלים: תעודות, אזיקים, נשקים
local function aimAt(): (Vector3, BasePart?)
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	return hit and hit.Position or ray.Origin + ray.Direction * 600, hit and hit.Instance
end

-- השחקן שלחצו עליו, ואם פספסו: הכי קרוב
local function pickPlayer(range): Player?
	local _, part = aimAt()
	local node: Instance? = part
	while node and node ~= workspace do
		local found = Players:GetPlayerFromCharacter(node)
		if found then
			return found
		end
		node = node.Parent
	end
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local best, distance = nil, range
	for _, other in Players:GetPlayers() do
		local root = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if root and mine and (root.Position - mine.Position).Magnitude < distance then
			best, distance = other, (root.Position - mine.Position).Magnitude
		end
	end
	return best
end

local function setupCard(tool, title)
	local kind = tool:GetAttribute("Card")
	tool.Equipped:Connect(function()
		showCard(player, kind)
		toast(title .. ": לחצו על שחקן קרוב כדי להראות לו")
	end)
	tool.Unequipped:Connect(function()
		if cardOwner == player then
			cardWindow.Visible = false
		end
	end)
	tool.Activated:Connect(function()
		local target = pickPlayer(Config.CardRange)
		if target then
			ask("showCard", { userId = target.UserId, card = kind })
		end
	end)
end

local function setupCuffs(tool)
	tool.Activated:Connect(function()
		local target = pickPlayer(Config.CuffRange)
		if not target then
			toast("אין אף אחד קרוב", true)
		elseif ask("cuff", { userId = target.UserId }).ok then
			showArrest(target)
		end
	end)
end

-- הכול על הנשק ביד: כוונת, רתיעה, זום, כדורים ותגובה לפגיעה
local gunfire = {}
do
	local held, weapon -- הנשק שביד עכשיו
	local aiming, firing, kick, back, bloom = false, false, 0, 0, 0
	local zoomed, scoped, oldZoom = false, false, 12
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

	local function text(props)
		props.BackgroundTransparency, props.Font, props.TextColor3 = 1, Enum.Font.GothamBold, props.TextColor3 or WHITE
		return make("TextLabel", props)
	end
	local title = text({ Name = "WeaponName", Parent = ammoLabel, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 18), TextSize = 14, TextTransparency = 0.25, Text = "" })
	local count = text({ Name = "Count", Parent = ammoLabel, Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 32), TextSize = 26, Text = "" })
	local bar = make("Frame", { Name = "Bar", Parent = ammoLabel, Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -24, 0, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, BorderSizePixel = 0 }, { corner(2) })
	local fill = make("Frame", { Name = "Fill", Parent = bar, Size = UDim2.fromScale(1, 1), BackgroundColor3 = SEA, BorderSizePixel = 0 }, { corner(2) })

	-- כוונת: ארבעה קווים שנפתחים בירי ונסגרים בכיוון
	local cross = make("Frame", { Name = "Crosshair", Parent = gui, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 3 })
	local lines = {}
	for i, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		lines[i] = { x = d[1], y = d[2], frame = make("Frame", {
			Parent = cross, AnchorPoint = Vector2.new(0.5, 0.5), Size = d[1] ~= 0 and UDim2.fromOffset(10, 2) or UDim2.fromOffset(2, 10),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3,
		}, { make("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5, Thickness = 1 }) }) }
	end
	make("Frame", { Name = "Dot", Parent = cross, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, { corner(2) })
	local mark = make("TextLabel", {
		Name = "Hit", Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), ZIndex = 4,
		BackgroundTransparency = 1, Text = "✕", TextSize = 26, TextColor3 = WHITE, Font = Enum.Font.GothamBold, Visible = false,
	})

	-- כוונת טלסקופית: עיגול שקוף עם מסגרת שחורה עבה, ופסים שחורים בצדדים
	local black = Color3.new(0, 0, 0)
	local scope = make("Frame", { Name = "Scope", Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 })
	local lens = make("Frame", { Name = "Lens", Parent = scope, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 }, {
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
	})
	local rim = make("UIStroke", { Parent = lens, Color = black, Thickness = 100 })
	local sides = {}
	for i = 0, 1 do
		sides[i + 1] = make("Frame", { Parent = scope, AnchorPoint = Vector2.new(i, 0), Position = UDim2.fromScale(i, 0), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2 })
	end
	make("Frame", { Parent = lens, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2 })
	make("Frame", { Parent = lens, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2 })
	make("Frame", { Parent = lens, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = hex(0xff3030), BorderSizePixel = 0, ZIndex = 2 }, { corner(3) })
	local function fitScope()
		local view = workspace.CurrentCamera.ViewportSize
		local size = math.min(view.X, view.Y) * 0.86
		lens.Size = UDim2.fromOffset(size, size)
		rim.Thickness = size * 0.25 -- מכסה גם את פינות הריבוע שסביב העיגול
		for _, side in sides do
			side.Size = UDim2.new(0, math.max(0, view.X / 2 - size * 0.7), 1, 0)
		end
	end

	-- מסך אדום בקצוות כשנפגעים, וחץ לכיוון של היורה
	local pain = make("Frame", { Name = "Pain", Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 })
	local edges = {}
	for i, e in { { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 }, { 0, 0, 1, 0.2, 90 }, { 0, 0.8, 1, 0.2, 270 } } do
		edges[i] = make("Frame", { Parent = pain, Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(e[3], e[4]), BackgroundColor3 = hex(0xc01818), BorderSizePixel = 0, ZIndex = 2 }, {
			make("UIGradient", { Rotation = e[5], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	local arrow = make("Frame", { Name = "From", Parent = pain, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, ZIndex = 2 }, {
		make("Frame", { Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(70, 8), BackgroundColor3 = hex(0xff4040), BorderSizePixel = 0, ZIndex = 2 }, { corner(4) }),
	})
	local ache, attacker = 0, nil :: Vector3?

	local aimButton, runButton
	local function setAim(on)
		aiming = on and held ~= nil and not weapon.Melee
		if aimButton then
			aimButton.BackgroundColor3 = aiming and CORAL or INK
		end
	end
	local function show()
		local ammo = held:GetAttribute("Ammo") or 0
		ammoLabel.Visible = not weapon.Melee
		title.Text = weapon.Name .. (touch and "" or " · R לטעינה")
		count.Text = held:GetAttribute("Reloading") and "טוען..." or string.format("%d / %d", ammo, weapon.Mag or 0)
		count.TextColor3 = ammo <= (weapon.Mag or 0) * 0.25 and CORAL or WHITE
		fill.Size = UDim2.fromScale(ammo / (weapon.Mag or 1), 1)
	end
	local function drop(tool)
		if held ~= tool then
			return
		end
		setAim(false)
		held, firing = nil, false
		ammoLabel.Visible = false
		if aimButton then
			aimButton.Visible = false
		end
	end

	-- בכוונת טלסקופית עוברים לגוף ראשון, ואחר כך חוזרים למרחק הקודם
	local function setScope(on)
		if scoped == on then
			return
		end
		scoped = on
		scope.Visible = on
		local head = player.Character and player.Character:FindFirstChild("Head")
		if on then
			fitScope()
			oldZoom = head and (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude or 12
			player.CameraMode = Enum.CameraMode.LockFirstPerson
		else
			local closest = player.CameraMinZoomDistance
			player.CameraMode = Enum.CameraMode.Classic
			if oldZoom > 2 then
				player.CameraMinZoomDistance = math.clamp(oldZoom, closest, player.CameraMaxZoomDistance)
				task.delay(0.1, function()
					player.CameraMinZoomDistance = closest
				end)
			end
		end
	end

	function gunfire.setup(tool)
		local info = Config.Weapons[tool:GetAttribute("Weapon")]
		tool.Equipped:Connect(function()
			cardWindow.Visible = false
			held, weapon, bloom = tool, info, 0
			show()
			if aimButton then
				aimButton.Visible = not info.Melee
			end
		end)
		tool.AttributeChanged:Connect(function(name)
			if held ~= tool then
				return
			end
			show()
			if name == "Reloading" and tool:GetAttribute("Reloading") then
				setAim(false)
				fill.Size = UDim2.fromScale(0, 1)
				TweenService:Create(fill, TweenInfo.new(info.Reload), { Size = UDim2.fromScale(1, 1) }):Play()
			end
		end)
		tool.Unequipped:Connect(function()
			drop(tool)
		end)
		tool.Destroying:Connect(function()
			drop(tool)
		end)
		tool.Deactivated:Connect(function()
			firing = false
		end)
		tool.Activated:Connect(function()
			if firing then
				return
			end
			firing = true
			repeat
				local ready = info.Melee or (tool:GetAttribute("Ammo") or 0) > 0 and not tool:GetAttribute("Reloading")
				Shoot:FireServer(aimAt(), aiming)
				if ready and info.Melee then
					make("StringValue", { Name = "toolanim", Value = "Slash", Parent = tool }) -- הסקריפט של רובלוקס מנגן את התנופה ומוחק
				elseif ready then
					kick += info.Kick * (aiming and 0.6 or 1)
					bloom = math.min(bloom + 5 + info.Kick * 3, 26)
				end
				task.wait(info.Rate)
			until not firing or not info.Auto or held ~= tool
			firing = false
		end)
	end

	function gunfire.hit(data)
		local mouse = UserInputService:GetMouseLocation()
		mark.Position = UDim2.fromOffset(mouse.X, mouse.Y)
		mark.TextColor3 = data.kill and hex(0xff3030) or data.head and hex(0xffd23d) or WHITE
		mark.Visible = true
		task.delay(0.15, function()
			mark.Visible = false
		end)
		if data.at then -- מספר הנזק עולה מהפגיעה
			local spot = make("Attachment", { Name = "Damage", Parent = workspace.Terrain, Position = data.at })
			local board = make("BillboardGui", { Parent = spot, Adornee = spot, Size = UDim2.fromOffset(90, 40), StudsOffsetWorldSpace = Vector3.new(0, 1, 0), AlwaysOnTop = true }, {
				text({ Size = UDim2.fromScale(1, 1), Text = (data.head and "ראש! " or "") .. data.damage, TextSize = data.head and 22 or 18, TextColor3 = data.head and hex(0xffd23d) or WHITE, TextStrokeTransparency = 0.4 }),
			})
			TweenService:Create(board, TweenInfo.new(0.8), { StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0) }):Play()
			Debris:AddItem(spot, 0.8)
		end
	end
	function gunfire.hurt(from)
		ache, attacker = 1, from
	end

	-- מי הרג את מי, בצד ימין למעלה
	local feed = scaled(make("Frame", { Name = "KillFeed", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0.24, 0), Size = UDim2.fromOffset(300, 130), BackgroundTransparency = 1 }, {
		make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	}))
	function gunfire.kill(data)
		local old = {}
		for _, item in feed:GetChildren() do
			if item:IsA("TextLabel") then
				table.insert(old, item)
			end
		end
		if #old >= 4 then
			old[1]:Destroy()
		end
		Debris:AddItem(make("TextLabel", {
			Name = "Kill", Parent = feed, Size = UDim2.fromOffset(300, 28), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, TextColor3 = WHITE,
			TextSize = 14, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, Text = data.by .. " הרג את " .. data.who .. " · " .. data.weapon .. (data.head and " · בראש" or ""),
		}, { corner(8) }), 7)
	end

	---- ריצה
	local function run(on)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.WalkSpeed > 0 and not player:GetAttribute("Boost") then -- לא נוגעים במי שאזוק, קפוא או עם מהירות של מנהל
			local energy = (player:GetAttribute("Energy") or 0) > workspace:GetServerTimeNow() and Config.EnergySpeed or 1
			humanoid.WalkSpeed = on and Config.RunSpeed * energy or 16
		end
		if runButton then
			runButton.BackgroundColor3 = on and SEA or INK
		end
	end
	if touch then
		local running = false
		runButton = scaled(button(gui, 0, 0, 64, 64, "🏃", INK, function()
			running = not running
			run(running)
		end))
		runButton.Name, runButton.AnchorPoint, runButton.Position = "Run", Vector2.new(1, 1), UDim2.new(1, -190, 1, -30)
		aimButton = scaled(button(gui, 0, 0, 64, 64, "🎯", INK, function()
			setAim(not aiming)
		end))
		aimButton.Name, aimButton.AnchorPoint, aimButton.Position, aimButton.Visible = "Aim", Vector2.new(1, 1), UDim2.new(1, -190, 1, -110), false
		player.CharacterAdded:Connect(function()
			running = false
			run(false)
		end)
	end
	UserInputService.InputBegan:Connect(function(input, typing)
		if input.KeyCode == Enum.KeyCode.LeftShift and not typing then
			run(true)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and not typing or input.KeyCode == Enum.KeyCode.ButtonL2 then
			setAim(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			run(false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
			setAim(false)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		local gun = held ~= nil and not weapon.Melee
		local open = false
		for _, win in windows do
			open = open or win.Visible
		end
		if aiming and open then
			setAim(false)
		end
		setScope(aiming and weapon.Scope == true)
		-- זום. כשלא מכוונים לא נוגעים, כי גם הנהיגה משנה את שדה הראייה
		if aiming then
			zoomed = true
			camera.FieldOfView += (weapon.Zoom - camera.FieldOfView) * math.min(1, dt * 14)
		elseif zoomed then
			camera.FieldOfView += (70 - camera.FieldOfView) * math.min(1, dt * 14)
			if math.abs(camera.FieldOfView - 70) < 0.5 then
				camera.FieldOfView, zoomed = 70, false
			end
		end
		-- רתיעה: המצלמה קופצת למעלה ואז חוזרת בחלקה
		if kick > 0.01 or back > 0.01 then
			local up, down = kick * math.min(1, dt * 25), back * math.min(1, dt * 7)
			kick -= up
			back += up * 0.6 - down
			camera.CFrame *= CFrame.Angles(math.rad(up - down), 0, 0)
		end
		-- הכוונת
		local pointer = gun and not open and not touch
		cross.Visible = pointer and not scoped
		UserInputService.MouseIconEnabled = not pointer
		if pointer then
			bloom += ((aiming and 0 or 4) - bloom) * math.min(1, dt * 9)
			local mouse = UserInputService:GetMouseLocation()
			cross.Position = UDim2.fromOffset(mouse.X, mouse.Y)
			local gap = 7 + bloom + weapon.Spread * (aiming and 0 or 2.5)
			for _, line in lines do
				line.frame.Position = UDim2.fromOffset(line.x * gap, line.y * gap)
			end
		end
		-- פגיעה
		if ache > 0 then
			ache = math.max(0, ache - dt * 1.1)
			pain.Visible = ache > 0
			for _, edge in edges do
				edge.BackgroundTransparency = 1 - ache * 0.55
			end
			arrow.Visible = attacker ~= nil
			if attacker then
				local to = camera.CFrame:PointToObjectSpace(attacker)
				arrow.Rotation = math.deg(math.atan2(to.X, -to.Z))
				arrow.Tip.BackgroundTransparency = 1 - ache
			end
		end
	end)
end

local ready = setmetatable({}, { __mode = "k" })
local function setupTool(tool)
	if not tool:IsA("Tool") or ready[tool] then
		return
	end
	ready[tool] = true
	local kind = tool:GetAttribute("Kind")
	if kind == "card" then
		setupCard(tool, tool:GetAttribute("Title"))
	elseif kind == "cuffs" then
		setupCuffs(tool)
	elseif kind == "weapon" then
		gunfire.setup(tool)
	elseif kind == "phone" then
		phone.setup(tool)
	end
end

UserInputService.InputBegan:Connect(function(input, typing)
	if not typing and input.KeyCode == Enum.KeyCode.R and ammoLabel.Visible then
		Shoot:FireServer("reload")
	elseif not typing and input.KeyCode == Enum.KeyCode.P and status.Visible then
		phone.toggle()
	elseif not typing and input.KeyCode == Enum.KeyCode.G and status.Visible then
		ask("helmet")
	elseif not typing and input.KeyCode == Enum.KeyCode.B and status.Visible then
		things.toggle()
	elseif not typing and input.KeyCode == Enum.KeyCode.U and status.Visible then
		skinShop.toggle()
	elseif not typing and input.KeyCode == Enum.KeyCode.O and status.Visible then
		ride.toggle()
	elseif not typing and policePanel.answer and (input.KeyCode == Enum.KeyCode.Y or input.KeyCode == Enum.KeyCode.X) then
		policePanel.answer(input.KeyCode == Enum.KeyCode.Y)
	elseif not typing and input.KeyCode == Enum.KeyCode.K and player:GetAttribute("IsPolice") then
		policePanel.toggle()
	elseif not typing and sirenPanel.Visible and input.KeyCode == Enum.KeyCode.H then
		toggleSiren()
	elseif not typing and sirenPanel.Visible and input.KeyCode == Enum.KeyCode.J then
		nextSiren()
	elseif not typing and sirenPanel.Visible and input.KeyCode == Enum.KeyCode.N then
		soundHorn()
	end
end)

------------------------------------------------------------------ מד מהירות
local dash = scaled(make("Frame", {
	Name = "Dash", Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96),
	Size = UDim2.fromOffset(286, 92), BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false,
}, { corner(20) }))
style.paint(dash, 0x2b2350, 0x0e1c38, 20)
style.edge(dash, 0x8f7bff, 2, 0.25)
local dashFace = style.emoji(dash, 14, 10, 38, "🙂", "bounce")
local dashSpeed = make("TextLabel", {
	Name = "Speed", Parent = dash, Position = UDim2.fromOffset(66, 8), Size = UDim2.fromOffset(110, 50), BackgroundTransparency = 1,
	Text = "0", TextSize = 44, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
})
local dashGear = make("TextLabel", {
	Name = "Gear", Parent = dash, Position = UDim2.fromOffset(186, 14), Size = UDim2.fromOffset(92, 40), BackgroundTransparency = 1,
	Text = "קמ״ש", TextSize = 16, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
})
local dashBars = {}
for i = 1, 20 do -- פס סל"ד (או הספק בחשמליים)
	dashBars[i] = make("Frame", {
		Parent = dash, Position = UDim2.fromOffset(14 + (i - 1) * 13, 70), Size = UDim2.fromOffset(10, 11),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0,
	}, { corner(2) })
end
local function showSpeed(rig, speed)
	local sounds, part = rig.sounds, math.abs(speed) / rig.info.Speed
	dash.Visible = not policePanel.busy()
	dashFace.Text = part > 0.9 and "🔥" or part > 0.6 and "🤩" or part > 0.3 and "😎" or part > 0.02 and "🙂" or "😴"
	dashSpeed.Text = tostring(math.floor(math.abs(speed) + 0.5))
	dashGear.Text = sounds.engine.Gears and "קמ״ש\nהילוך " .. sounds.gear or "קמ״ש"
	local power = sounds.engine.Electric and sounds.load or sounds.rpm / (sounds.engine.Top or 1)
	for i, bar in dashBars do
		local on = i <= power * #dashBars + 0.3
		bar.BackgroundTransparency = on and 0 or 0.8
		bar.BackgroundColor3 = on and Color3.fromHSV(0.5 - 0.5 * (i - 1) / 19, 0.8, 1) or WHITE -- מטורקיז לאדום
	end
	-- שדה הראייה נפתח קצת כשנוסעים מהר
	local camera = workspace.CurrentCamera
	camera.FieldOfView += (70 + math.min(part, 1) * 13 * ride.option("camera").Value - camera.FieldOfView) * 0.08
end

------------------------------------------------------------------ נהיגה
-- הנתונים של הרכב אחרי השדרוגים. אותה טבלה מתעדכנת במקום, גם באמצע נסיעה
local tunes = setmetatable({}, { __mode = "k" }) -- [model] = info
local function tuned(model)
	local info, value = tunes[model], model:GetAttribute("Tune") or ""
	if info and info.Text == value then
		return info
	end
	local base, shop, tune = Config.Vehicles[model.Name], Config.Upgrades, readTune(value)
	info = info or table.clone(base)
	info.Text, info.Tune = value, tune
	info.Speed = base.Speed * (1 + tune.engine * shop.engine.Step)
	info.Accel = base.Accel * (1 + tune.accel * shop.accel.Step)
	info.Brake = base.Accel * 1.4 * (1 + tune.brakes * shop.brakes.Step)
	info.Turn = base.Turn * (1 + tune.tires * shop.tires.Step)
	tunes[model] = info
	return info
end

local driving -- { chassis, info, speed, yaw, lean, track }

local function stopDriving()
	if driving then
		if driving.track then
			driving.track:Stop(0.1)
		end
		if driving.siren then
			driving.siren:Disconnect()
		end
		if driving.chassis.Parent then
			driving.chassis.Drive.PlaneVelocity = Vector2.zero -- שהרכב לא ימשיך לבד
			driving.chassis.Align.CFrame = CFrame.Angles(0, driving.yaw, 0)
		end
	end
	if driving then
		dash.Visible = false
		workspace.CurrentCamera.FieldOfView = 70
	end
	driving = nil
	ride.stop()
	sirenPanel.Visible = false
	sirenModel = nil
end

local function startDriving(character, humanoid, seat)
	local model = seat.Parent
	local chassis = model and model:FindFirstChild("Chassis")
	if not model or not Config.Vehicles[model.Name] or not chassis then
		return
	end
	local info = tuned(model)
	local _, yaw = chassis.CFrame:ToOrientation()
	driving = { chassis = chassis, seat = seat, info = info, speed = 0, yaw = yaw, lean = 0 }
	if Config.Engines[model.Name].Siren then
		sirenModel = model
		sirenPanel.Visible = true
		refreshSiren()
		driving.siren = model:GetAttributeChangedSignal("Siren"):Connect(refreshSiren)
	end
	if info.Standing then
		-- על קורקינט עומדים: מנגנים את אנימציית העמידה של הדמות במקום הישיבה
		local animate = character:FindFirstChild("Animate")
		local idle = animate and animate:FindFirstChild("idle")
		local source = idle and idle:FindFirstChildOfClass("Animation")
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if source and animator then
			local track = animator:LoadAnimation(source)
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			track:Play(0.1)
			driving.track = track
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	local d = driving
	if not d then
		return
	end
	if not d.chassis.Parent then
		stopDriving()
		return
	end
	local info = tuned(d.seat.Parent)
	local throttle, steer = d.seat.ThrottleFloat, d.seat.SteerFloat
	local look = CFrame.Angles(0, d.yaw, 0).LookVector
	local actual = d.chassis.AssemblyLinearVelocity:Dot(look)
	if math.abs(d.speed) > 15 and math.abs(actual) < math.abs(d.speed) * 0.3 then
		d.speed = actual -- נתקענו במשהו
	end
	local target = throttle > 0 and info.Speed * throttle or info.Speed * 0.3 * throttle
	local braking = throttle == 0 or target * d.speed < 0
	local step = (braking and info.Brake or info.Accel) * dt
	local change = math.clamp(target - d.speed, -step, step)
	d.speed += change
	local grip = math.clamp(math.abs(d.speed) / 12, 0, 1) * (1 - 0.45 * math.clamp(math.abs(d.speed) / info.Speed, 0, 1))
	local pitch = ride.lift(info, d.speed, throttle, dt)
	d.yaw -= steer * info.Turn * ride.option("steer").Value * grip * (1 - math.min(pitch, 0.6)) * dt * (d.speed < 0 and -1 or 1)
	d.lean = info.NoLean and 0 or d.lean + (-steer * math.clamp(d.speed / info.Speed, 0, 1) * 0.42 * ride.option("lean").Value - d.lean) * math.min(dt * 8, 1)
	look = CFrame.Angles(0, d.yaw, 0).LookVector
	d.chassis.Drive.PlaneVelocity = Vector2.new(look.X * d.speed, look.Z * d.speed)
	d.chassis.Align.CFrame = CFrame.Angles(0, d.yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, d.lean)
end)

------------------------------------------------------------------ תנועת הרכבים
-- כל שחקן מנפיש אצלו את כל הרכבים שקרובים אליו, לפי המהירות האמיתית שלהם
do
	local rigs = {} -- [model] = rig

	-- החלקים שנצבעים כשקונים צבע. כל השאר (מתכת, גומי, מושב) נשאר כמו שהוא
	local PAINTED: any = {
		inoko = { Neck = true, Body = true, Guard = true, Steer_Guard = true, SidePanel = true },
		nami = { NeckPlate = true, SwingArm = true, Guard = true, Steer_Guard = true },
		soron = { Tank = true, Shroud = true, SidePanel = true, Steer_Fender = true, TailFender = true, Steer_Plate = true },
		tmaxa = { Wing = true, Tail = true, Cowl = true, Steer_Fender = true },
	}

	local function addLamps(rig, folder)
		for _, part in folder and folder:GetChildren() or {} do
			local list = part.Name == "TailLamp" and rig.tails or part.Name == "SirenBlue" and rig.blue or part.Name == "SirenRed" and rig.red
				or (part.Name == "Stand" or part.Name == "StandFoot") and rig.stands
			if list then
				table.insert(list, part)
			end
			local flex, weld = part:GetAttribute("Flex"), part:FindFirstChildOfClass("Weld")
			if flex and weld then
				table.insert(rig.coils, { part = part, weld = weld, base = weld.C0, flex = flex, rear = string.sub(part.Name, 1, 4) == "Rear" })
				rig.spring.feel = nil -- הפרטים שנוספו עכשיו יתאימו לסוג הקפיצים
			end
			if PAINTED[rig.model.Name] and PAINTED[rig.model.Name][part.Name] then
				table.insert(rig.painted, { part = part, color = part.Color, material = part.Material, shine = part.Reflectance })
				rig.look = nil
			end
			if part.Name == "LampStrip" or part.Name == "LightBar" or part.Name == "Steer_LampGlass" or part.Name == "LensGlass" then
				table.insert(rig.lamps, { part = part, material = part.Material, color = part.Color })
				rig.lit = nil
			end
		end
	end

	-- מרחוק רואים את הדגם הפשוט שהגיע מהשרת. לרכבים הקרובים מוסיפים כאן את כל הפרטים,
	-- כמה חלקים בכל פריים, ורק כשהכול מוכן מסתירים את הפשוט
	local templates = ReplicatedStorage:WaitForChild("VehicleDetails")
	local mobile = UserInputService.TouchEnabled
	local reach = mobile and Config.Detail.RangeMobile or Config.Detail.Range
	local most = mobile and Config.Detail.MaxMobile or Config.Detail.Max
	local batch = mobile and 60 or 150
	local details = {} -- [model] = { folder, parts, bases, built, shown }
	local sinceCheck = math.huge

	local function showSimple(model, visible)
		local simple = model:FindFirstChild("Simple")
		for _, part in simple and simple:GetChildren() or {} do
			part.LocalTransparencyModifier = visible and 0 or 1
		end
	end

	-- הרכב מגיע מהשרת בחלקים. עד שכל הגלגלים והכיסא כאן לא נוגעים בו, אחרת חלקים הולכים לאיבוד
	local function arrived(model)
		local count = 0
		for _, part in model:GetChildren() do
			if part.Name == "Tire" then
				count += 1
			end
		end
		return count == model:GetAttribute("Wheels") and model:FindFirstChild("DriverSeat") ~= nil
	end
	local function baseOf(model, look, name)
		local base = look.bases[name]
		if not base and type(name) == "string" then
			base = model:FindFirstChild(name)
		elseif not base then
			for _, part in model:GetChildren() do
				if part.Name == "Tire" and part:GetAttribute("Wheel") == name then
					base = part
				end
			end
		end
		look.bases[name] = base
		return base
	end

	local function chooseDetailed(eye)
		if not game:IsLoaded() then
			return
		end
		for model, look in details do
			if not model.Parent then
				look.folder:Destroy()
				details[model] = nil
			end
		end
		local near = {}
		for _, name in { "ActiveVehicles", "DisplayVehicles" } do
			local folder = workspace:FindFirstChild(name)
			for _, model in folder and folder:GetChildren() or {} do
				local at, chassis = model:GetAttribute("At"), model:FindFirstChild("Chassis")
				local position = at and at.Position or chassis and chassis.Position
				if position and templates:FindFirstChild(model:GetAttribute("Detail") or "") and (at or arrived(model)) then
					local distance = (position - eye).Magnitude
					if details[model] and details[model].shown then
						distance *= 0.8 -- מי שכבר מפורט נשאר קצת יותר, כדי שלא יהבהב על הגבול
					end
					if distance < reach then
						table.insert(near, { model = model, distance = distance })
					end
				end
			end
		end
		table.sort(near, function(a, b)
			return a.distance < b.distance
		end)
		local wanted = {}
		for i = 1, math.min(#near, most) do
			wanted[near[i].model] = true
		end
		for model, look in details do
			if look.shown and not wanted[model] then
				look.shown = false
				showSimple(model, true)
				look.folder.Parent = nil
			end
		end
		for model in wanted do
			local look = details[model]
			if not look then
				look = {
					folder = make("Folder", { Name = "Details" }), bases = {}, at = model:GetAttribute("At"),
					parts = templates[model:GetAttribute("Detail")]:GetChildren(), built = 0,
				}
				details[model] = look
			end
			if not look.shown then
				look.shown = true
				look.folder.Parent = model
				showSimple(model, look.built < #look.parts)
			end
		end
	end

	local function buildDetails()
		local budget = batch
		for model, look in details do
			if not look.shown or look.built >= #look.parts then
				continue
			end
			while budget > 0 and look.built < #look.parts do
				budget -= 1
				local template = look.parts[look.built + 1]
				local base = not look.at and baseOf(model, look, template:GetAttribute("Mount"))
				if not look.at and not base then
					break -- עוד לא הגיע: מנסים שוב בפריים הבא, והדגם הפשוט נשאר
				end
				look.built += 1
				local part = template:Clone()
				local weld = part:FindFirstChildOfClass("Weld")
				if look.at then -- רכב תצוגה: מעוגן במקום
					part.CFrame = look.at * part.CFrame
					part.Anchored = true
					weld:Destroy()
				else
					part.CFrame = base.CFrame * weld.C0
					weld.Part0, weld.Part1 = base, part
				end
				part.Parent = look.folder
			end
			if look.built >= #look.parts then
				showSimple(model, false)
				if rigs[model] then
					addLamps(rigs[model], look.folder)
				end
			end
			if budget <= 0 then
				return
			end
		end
	end

	-- כל עוד לא העלו את הקבצים, משתמשים בקולות שכבר נמצאים בכל משחק רובלוקס
	local basic = {} -- [sound] = { chug, siren, store, wait }
	local function builtIn(name)
		if string.find(name, "siren") then
			return "rbxasset://sounds/volume_slider.ogg" -- צפצוף קצר. הרשימה המלאה של הקבצים שקיימים: BUILT_IN ב-tests/sim
		end
		local hit = name == "suspension" or string.find(name, "start") ~= nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local sound = root and root:FindFirstChild(hit and "Landing" or "FreeFalling")
		if sound and sound:IsA("Sound") and sound.SoundId ~= "" then
			return sound.SoundId
		end
		return hit and "rbxasset://sounds/action_jump_land.mp3" or "rbxasset://sounds/action_falling.ogg"
	end

	-- הקול הזמני של מנוע, בלי הקלטה
	local function roughen(sound)
		local name = sound.Name
		if string.find(name, "_run") or string.find(name, "_idle") then
			-- רעש רוח שהופך לנהמה של מנוע: בס, עיוות ורטט בקצב הבוכנות
			local electric = Config.Engines[string.gsub(name, "_run", "")]
			electric = electric and electric.Electric
			make("EqualizerSoundEffect", { Parent = sound, LowGain = electric and -12 or 8, MidGain = electric and 6 or 2, HighGain = electric and 4 or -14, Priority = 1 })
			if not electric then
				make("DistortionSoundEffect", { Parent = sound, Level = 0.55, Priority = 2 })
			end
			basic[sound].chug = make("TremoloSoundEffect", { Parent = sound, Depth = electric and 0.35 or 0.85, Duty = 0.5, Frequency = 12, Priority = 3 })
		end
	end

	-- קולות: כל שחקן שומע את הרכבים שקרובים אליו, לפי המהירות והגז שלהם
	local function newSound(chassis, name, looped, reach)
		local id = string.match(tostring(Config.Sounds[name] or ""), "%d+")
		local own = id ~= nil and tonumber(id) ~= 0
		local sound = make("Sound", {
			Name = name, Parent = chassis, SoundId = own and "rbxassetid://" .. id or builtIn(name), Looped = looped, Volume = 0,
			RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 14, RollOffMaxDistance = reach,
		})
		if not own then
			local kind = string.match(name, "^siren_(%a+)")
			local store = kind and Config.SirenSounds[kind] or Config.EngineSounds[name]
			basic[sound] = { siren = kind, store = store, wait = 0 }
			if store then
				sound.SoundId = "rbxassetid://" .. store.Id
				sound.PlaybackRegionsEnabled = true
				sound.PlaybackRegion = NumberRange.new(store.From, store.To)
				sound.LoopRegion = NumberRange.new(store.From, store.To)
			end
			if not store then
				roughen(sound)
			end
			sound.Destroying:Connect(function()
				basic[sound] = nil
			end)
		end
		return sound
	end

	local function buildSounds(model, chassis)
		local engine = Config.Engines[model.Name]
		local sirens
		if engine.Siren then
			sirens = { horn = newSound(chassis, "siren_horn", true, 260) }
			for _, siren in Config.Sirens do
				sirens[siren.Id] = newSound(chassis, "siren_" .. siren.Id, true, 260)
			end
		end
		return {
			engine = engine, gear = 1, rpm = 0, load = 0, cut = 0, since = 0, on = false,
			run = newSound(chassis, model.Name .. "_run", true, 170),
			idle = engine.Idle and newSound(chassis, engine.Idle, true, 110),
			start = newSound(chassis, engine.Electric and "start_electric" or "start_petrol", false, 110),
			sirens = sirens,
			skid = newSound(chassis, "skid", true, 130), bump = newSound(chassis, "suspension", false, 90), bumpAt = 0,
		}
	end

	-- ההקלטה מהחנות לא נטענה: עוברים לצפצוף שנמצא בכל משחק, כדי שהרכב לא ישתוק
	local function rescue(sound, dt)
		local plain = basic[sound]
		if not plain or not plain.store or sound.IsLoaded then
			return
		end
		plain.wait += dt
		if plain.wait > 4 then
			plain.store = nil
			sound:Stop()
			sound.PlaybackRegionsEnabled = false
			sound.SoundId = builtIn(sound.Name)
			if plain.siren then
				make("DistortionSoundEffect", { Parent = sound, Level = 0.6, Priority = 1 })
				make("EqualizerSoundEffect", { Parent = sound, LowGain = -10, MidGain = 8, HighGain = 2, Priority = 2 })
			elseif sound.Name ~= "skid" then
				roughen(sound)
			end
		end
	end

	local SWEEP = { wail = 4, yelp = 0.33, phaser = 0.1 } -- שניות לעלייה וירידה
	local function setSound(sound, volume, pitch)
		if not sound then
			return
		end
		local plain = basic[sound]
		sound.Volume = volume * (plain and plain.store and plain.store.Gain or 1)
		if plain and plain.store then
			sound.PlaybackSpeed = math.clamp((pitch or 1) * (plain.store.Speed or 1), 0.2, 2.6)
		elseif plain and plain.siren then
			-- הקול הזמני: צליל אחד שהגובה שלו עולה ויורד בקצב של הסירנה
			local sweep = SWEEP[plain.siren]
			sound.PlaybackSpeed = (pitch or 1) * (sweep and 1.2 + 1.3 * math.sin(math.pi * (os.clock() / sweep % 1)) or 0.7)
		elseif plain and pitch then
			sound.PlaybackSpeed = math.clamp(0.3 + pitch * 0.55, 0.2, 2)
			if plain.chug then
				plain.chug.Frequency = math.clamp(7 + pitch * 11, 1, 20)
			end
		elseif pitch then
			sound.PlaybackSpeed = math.clamp(pitch, 0.1, 3)
		end
		local on = volume > 0.004
		if on and not sound.IsPlaying then
			sound:Play()
		elseif not on and sound.IsPlaying then
			sound:Stop()
		end
	end

	local function silence(sounds)
		sounds.on = false
		for _, name in { "run", "idle", "skid" } do
			setSound(sounds[name], 0)
		end
		for _, siren in sounds.sirens or {} do
			setSound(siren, 0)
		end
	end

	local function updateSounds(sounds, model, rider, speed, gain, info, dt)
		local engine, volume = sounds.engine, Config.SoundVolume.Engine
		if sounds.sirens then
			local mode = rider and (model:GetAttribute("Horn") and "horn" or model:GetAttribute("Siren"))
			-- אפקט דופלר: גבוה יותר כשהניידת מתקרבת, נמוך יותר כשהיא מתרחקת
			local chassis, camera = model.Chassis, workspace.CurrentCamera.CFrame.Position
			local away = chassis.Position - camera
			local shift = 1
			if away.Magnitude > 12 and not (driving and driving.chassis == chassis) then
				shift = math.clamp(1 - chassis.AssemblyLinearVelocity:Dot(away.Unit) / 1000, 0.88, 1.12)
			end
			for name, siren in sounds.sirens do
				if name == mode then
					rescue(siren, dt)
				end
				setSound(siren, name == mode and Config.SoundVolume.Siren or 0, shift)
			end
		end
		if rider then
			rescue(sounds.run, dt)
			if sounds.idle then
				rescue(sounds.idle, dt)
			end
		end
		if not rider then
			sounds.on = false
			setSound(sounds.run, 0)
			setSound(sounds.idle, 0)
			return
		end
		local part = math.clamp(math.abs(speed) / info.Speed, 0, 1.2) -- חלק מהמהירות המרבית
		if not sounds.on then
			sounds.on, sounds.since, sounds.gear, sounds.rpm, sounds.load = true, 0, 1, 0, 0
			if sounds.start and part < 0.1 then
				sounds.start.Volume = volume
				sounds.start:Play()
			else
				sounds.since = 2 -- כבר נוסע: בלי התנעה
			end
		end
		sounds.since += dt
		-- גז: לפי התאוצה בפועל, כדי שיישמע נכון גם אצל שחקנים אחרים
		local load = math.clamp(gain / info.Accel, 0, 1) * 0.7 + math.min(part, 1) * 0.3
		sounds.load += (load - sounds.load) * math.min(dt * 8, 1)
		if engine.Electric then
			local loud = math.min(part * 8, 1) * (0.35 + 0.65 * sounds.load) * (0.5 + 0.5 * part)
			setSound(sounds.run, volume * loud, 0.12 + part * 1.3)
			return
		end
		local rpm
		if engine.Gears then
			local gears = engine.Gears
			if part > gears[sounds.gear] * 0.97 and sounds.gear < #gears then
				sounds.gear += 1
				sounds.cut = 0.14
			elseif sounds.gear > 1 and part < gears[sounds.gear - 1] * 0.78 then
				sounds.gear -= 1
			end
			rpm = engine.Top * part / gears[sounds.gear]
			if sounds.gear == 1 then
				rpm = math.max(rpm, engine.IdleRpm + sounds.load * engine.Top * 0.35)
			end
		else
			rpm = engine.IdleRpm + math.min(sounds.load * 2 + part * 3, 1) * (engine.Top * 0.55) + part * engine.Top * 0.27
		end
		rpm = math.max(rpm, engine.IdleRpm)
		sounds.cut = math.max(sounds.cut - dt, 0)
		sounds.rpm += (rpm - sounds.rpm) * math.min(dt * 12, 1)
		local ready = math.clamp((sounds.since - 0.9) / 0.6, 0, 1) -- נכנס בעדינות אחרי ההתנעה
		local high = math.clamp((sounds.rpm / engine.IdleRpm - 1.15) / 0.9, 0, 1)
		local power = (0.4 + 0.6 * sounds.load) * (sounds.cut > 0 and 0.4 or 1)
		if part > 0.03 then
			ready = 1
		end
		setSound(sounds.run, volume * high * power * ready, sounds.rpm / engine.Rpm)
		setSound(sounds.idle, volume * 0.6 * (1 - high) * ready, sounds.rpm / engine.IdleRpm)
	end

	---- מתלים: קפיץ ובולם לכל סרן. compress הוא כמה הקפיץ מכווץ, במידות של רובלוקס
	local rayParams = RaycastParams.new()
	rayParams.RespectCanCollide = true

	local function newAxle(z)
		return { z = z, drop = 0, speed = 0, lift = 0, fall = nil, material = nil }
	end

	-- כמה הקרקע מתחת לגלגל גבוהה או נמוכה ביחס לשלדה
	local function groundLift(rig, wheel, travel)
		local center = rig.chassis.CFrame:PointToWorldSpace(wheel.center)
		local hit = workspace:Raycast(center + Vector3.new(0, 1.2, 0), Vector3.new(0, -3.5 - wheel.radius, 0), rayParams)
		if not hit then
			return -travel * 0.6, nil
		end
		local lift = hit.Position.Y + wheel.radius - center.Y
		return math.abs(lift) < 0.04 and 0 or math.clamp(lift, -travel * 0.6, travel * 0.8), hit.Material
	end

	local function bumpSound(sounds, power)
		if sounds.bump and power > 0.12 and os.clock() - sounds.bumpAt > 0.18 then
			sounds.bumpAt = os.clock()
			sounds.bump.Volume = math.min(power, 1) * Config.SoundVolume.Suspension
			sounds.bump.PlaybackSpeed = 1.15 - math.min(power, 1) * 0.3
			sounds.bump:Play()
		end
	end

	local function updateSprings(rig, rider, speed, dt, near)
		local spring, chassis = rig.spring, rig.chassis
		local travel, feel = spring.travel, ride.springs(rig.model)
		if spring.feel ~= feel then -- "בלי קפיצים": גם רואים שאין
			spring.feel = feel
			for _, coil in rig.coils do
				if string.find(coil.part.Name, "Coil", 1, true) then
					coil.part.Transparency = feel.Off and 1 or 0
				end
			end
		end
		if feel.Off then
			for _, axle in { spring.front, spring.rear } do
				axle.drop, axle.speed, axle.lift = 0, 0, 0
			end
			for _, wheel in rig.wheels do
				wheel.lift = 0
			end
			spring.roll, spring.rollSpeed, spring.squeeze, spring.raise = 0, 0, 0, 0
			spring.body.C0 = spring.bodyBase
			if spring.fork then
				spring.fork.C0, spring.swing.C0 = spring.forkBase, spring.swingBase
				for _, coil in rig.coils do
					coil.weld.C0 = coil.base
				end
			end
			return
		end
		dt = math.min(dt, 0.05)
		-- גובה הקרקע מתחת לכל גלגל
		if near then
			rayParams.FilterDescendantsInstances = { rig.chassis.Parent, rider and rider.Parent or chassis }
		end
		for _, axle in { spring.front, spring.rear } do
			axle.goal, axle.count = 0, 0
		end
		for _, wheel in rig.wheels do
			local axle = wheel.front and spring.front or spring.rear
			local lift = 0
			if near then
				lift, axle.material = groundLift(rig, wheel, travel)
			end
			wheel.lift += (lift - wheel.lift) * math.min(dt * 25, 1)
			axle.goal += wheel.lift
			axle.count += 1
		end
		local load = math.clamp(rig.gain / rig.info.Accel, -1.5, 1.2) * travel * 0.38 * feel.Load -- משקל עובר אחורה בהאצה וקדימה בבלימה
		local sag = rider and travel * 0.25 or travel * 0.06
		local velocity, turn = chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity
		local position = chassis.Position
		for i, axle in { spring.front, spring.rear } do
			axle.lift = axle.goal / math.max(axle.count, 1)
			-- מכה מהשלדה: מדרכה, נחיתה או נפילה
			local fall = velocity.Y + turn:Cross(chassis.CFrame:VectorToWorldSpace(Vector3.new(0, 0, axle.z))).Y
			local kick = math.clamp(fall - (axle.fall or fall), -40, 40)
			axle.fall = fall
			if math.abs(kick) > 1 then
				axle.speed += kick * 0.35
			end
			-- חספוס הדרך: חזק יותר בחול
			local rough = math.min(math.abs(speed) / 45, 1) * (axle.material == Enum.Material.Sand and 85 or 24) * travel
			local shake = math.noise(position.X * 0.16 + i * 9, position.Z * 0.16, i * 5) * rough * 2
			local target = sag + (i == 1 and -load or load) - axle.lift
			local steps = math.max(math.ceil(dt * 120), 1)
			for _ = 1, steps do
				local h = dt / steps
				axle.speed += (feel.Stiff * (target - axle.drop) - feel.Damp * axle.speed + shake) * h
				axle.drop += axle.speed * h
			end
			local low, high = -travel * 0.6 - axle.lift, travel - axle.lift
			if axle.drop > high or axle.drop < low then
				bumpSound(rig.sounds, math.abs(axle.speed) / 9)
				axle.drop = math.clamp(axle.drop, low, high)
				axle.speed *= -0.2
			elseif math.abs(kick) > 5 then
				bumpSound(rig.sounds, math.abs(kick) / 30)
			end
		end
		-- גלגול של ניידת בסיבובים
		local lean = rig.car and math.clamp(-speed * turn.Y * 0.0011 * feel.Load, -0.13, 0.13) or 0
		spring.rollSpeed += (90 * (lean - spring.roll) - 9 * spring.rollSpeed) * dt
		spring.roll += spring.rollSpeed * dt

		local front, rear = spring.front, spring.rear
		local slope = (rear.drop - front.drop) / (rear.z - front.z)
		spring.body.C0 = spring.bodyBase * CFrame.new(0, -(front.drop - front.z * slope), 0) * CFrame.Angles(math.atan(slope), 0, spring.roll)
		local squeeze, raise = front.drop + front.lift, rear.drop + rear.lift
		spring.squeeze, spring.raise = squeeze, raise
		if spring.fork then
			local shift = spring.axis * squeeze
			local swing = CFrame.Angles(-math.asin(math.clamp(raise / spring.arm, -0.9, 0.9)), 0, 0)
			spring.fork.C0 = spring.forkBase * CFrame.new(shift)
			spring.swing.C0 = spring.swingBase * swing
			if near then
				local pivot = spring.swingBase.Position
				for _, coil in rig.coils do
					local move = shift
					if coil.rear then
						local from = coil.base.Position - pivot
						move = swing * from - from
					end
					coil.weld.C0 = CFrame.new(move * coil.flex) * coil.base
				end
			end
		end
	end

	---- עשן מהאגזוז, אבק וסימני צמיגים
	local EXHAUST = {
		tmaxa = { Vector3.new(0.8, 1.45, 3.5) }, police = { Vector3.new(-0.7, 0.87, 3.3), Vector3.new(0.7, 0.87, 3.3) },
		policecar = { Vector3.new(-1.55, 0.98, 6.95), Vector3.new(1.55, 0.98, 6.95) },
	}
	local function cloud(parent, color, size, clear, rate)
		return make("ParticleEmitter", {
			Parent = parent, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(hex(color)), Enabled = false,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(1, 1) }),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(1, size) }),
			Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(1.5, 4), SpreadAngle = Vector2.new(18, 18),
			Acceleration = Vector3.new(0, 2, 0), Rate = rate, LightInfluence = 1,
		})
	end
	local function buildEffects(model, chassis, wheels, info)
		local effects = { smoke = {}, trails = {} }
		local origin = Vector3.new(0, 2.2, 0) -- מרכז השלדה מעל הקרקע
		for _, at in EXHAUST[model.Name] or {} do
			local spot = make("Attachment", { Name = "Exhaust", Parent = chassis, CFrame = CFrame.new(at - origin) * CFrame.Angles(math.pi / 2, 0, 0) })
			table.insert(effects.smoke, cloud(spot, 0xb9bcc0, 1.6, 0.82, 14))
		end
		local z = 0
		for _, wheel in wheels do
			if not wheel.front then
				z = wheel.center.Z
				local width = info.NoLean and 0.36 or 0.2
				local marks = {}
				for i, side in { -1, 1 } do
					marks[i] = make("Attachment", { Name = "Mark", Parent = chassis, Position = Vector3.new(wheel.center.X + side * width, -2.13, z) })
				end
				table.insert(effects.trails, make("Trail", {
					Parent = chassis, Attachment0 = marks[1], Attachment1 = marks[2], Color = ColorSequence.new(hex(0x101114)), Lifetime = 7,
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
					FaceCamera = false, LightInfluence = 1, MinLength = 0.3, Enabled = false,
				}))
			end
		end
		effects.dust = cloud(make("Attachment", { Name = "Dust", Parent = chassis, Position = Vector3.new(0, -1.9, z) }), 0xcdb48c, 4, 0.7, 30)
		return effects
	end

	local function updateEffects(rig, rider, speed, raining)
		local effects, fast = rig.effects, math.abs(speed)
		local material = rig.spring.rear.material
		local sand = material == Enum.Material.Sand
		-- בלימה חזקה או זינוק מהמקום
		local sliding = rider ~= nil and material ~= nil and not sand and (rig.gain < -rig.info.Brake * 0.75 and fast > 14 or rig.gain > rig.info.Accel * 0.8 and fast > 1 and fast < 13)
		for _, trail in effects.trails do
			trail.Enabled = sliding and not raining
		end
		if sliding then
			rescue(rig.sounds.skid, 1 / 60)
		end
		local skid = sliding and Config.SoundVolume.Skid * (raining and 0.3 or 1) * math.clamp(fast / 40, 0.35, 1) or 0
		rig.skid += (skid - rig.skid) * 0.3
		setSound(rig.sounds.skid, rig.skid > 0.02 and rig.skid or 0, 0.9 + math.min(fast / 200, 0.4))
		effects.dust.Enabled = rider ~= nil and sand and fast > 8
		for _, smoke in effects.smoke do
			smoke.Enabled = rider ~= nil and fast < 45
			smoke.Rate = 8 + rig.sounds.load * 30
		end
	end

	-- צבע ותאורה שנקנו. נבדק בכל פריים, אבל עובד רק כשמשהו השתנה
	local function dress(rig)
		local info = tuned(rig.model)
		if rig.look == info.Text then
			return
		end
		rig.look = info.Text
		local paint, glow = Config.Upgrades.Colors[info.Tune.paint], Config.Upgrades.Colors[info.Tune.glow]
		for i, item in rig.painted do
			local finish = paint and paint.Finish
			if paint and paint.Skin then
				item.at = item.at or rig.chassis.CFrame:PointToObjectSpace(item.part.Position)
				item.part.Color = style.skin(paint, item.at, i, 0)
			else
				item.part.Color = paint and hex(paint.Hex) or item.color
			end
			item.part.Material = finish == "metal" and Enum.Material.Metal or (finish == "neon" or paint and paint.Glow) and Enum.Material.Neon or item.material
			item.part.Reflectance = finish == "metal" and 0.32 or item.shine
		end
		if glow and not rig.glow then
			rig.glow = {}
			for i, z in { -1.8, 1.8 } do
				rig.glow[i] = make("PointLight", {
					Name = "Glow", Range = 9, Brightness = 5, Shadows = false,
					Parent = make("Attachment", { Name = "GlowSpot", Parent = rig.chassis, Position = Vector3.new(0, -1.5, z) }),
				})
			end
		end
		for _, light in rig.glow or {} do
			light.Enabled = glow ~= nil
			light.Color = glow and hex(glow.Hex) or WHITE
		end
		rig.rainbow = paint and paint.Finish == "rainbow"
		rig.moving = if paint and paint.Moves then paint else nil
		rig.glowbow = glow and glow.Finish == "rainbow"
	end
	local function rainbow(rig) -- הצבע רץ לאורך הרכב
		if not (rig.rainbow or rig.glowbow or rig.moving) or os.clock() - (rig.paintedAt or 0) < 0.06 then
			return -- 16 פעמים בשנייה מספיק לעין, וקל לטלפון
		end
		rig.paintedAt = os.clock()
		local now = os.clock() * 0.12
		if rig.moving then
			for i, item in rig.painted do
				item.part.Color = style.skin(rig.moving, item.at, i, os.clock())
			end
		end
		if rig.rainbow then
			for i, item in rig.painted do
				item.part.Color = Color3.fromHSV((now + i * 0.035) % 1, 0.85, 1)
			end
		end
		if rig.glowbow then
			for i, light in rig.glow or {} do
				light.Color = Color3.fromHSV((now * 2 + i * 0.3) % 1, 0.9, 1)
			end
		end
	end

	local function buildRig(model)
		local chassis, steer = model:FindFirstChild("Chassis"), model:FindFirstChild("Steer")
		local seat, info = model:FindFirstChild("DriverSeat"), Config.Vehicles[model.Name] and tuned(model)
		local steerWeld = steer and steer:FindFirstChildOfClass("Weld")
		local body, front, rear = model:FindFirstChild("Body"), model:FindFirstChild("Front"), model:FindFirstChild("Rear")
		if not chassis or not body or not steerWeld or not seat or not info or not arrived(model) then
			return nil
		end
		local rig = {
			model = model, painted = {}, chassis = chassis, seat = seat, steer = steer, steerWeld = steerWeld, steerBase = steerWeld.C0, info = info,
			car = model:GetAttribute("Car") == true, wheels = {}, tails = {}, blue = {}, red = {}, stands = {}, lamps = {}, coils = {}, skid = 0, angle = 0, lastSpeed = 0, brake = 0,
			light = chassis:FindFirstChild("HeadLight"), spray = chassis:FindFirstChild("Spray", true), hands = {},
			sounds = buildSounds(model, chassis), gain = 0,
		}
		for _, part in model:GetChildren() do
			local weld = part:FindFirstChildOfClass("Weld")
			if part.Name == "Tire" and weld then
				table.insert(rig.wheels, {
					weld = weld, base = weld.C0, radius = part:GetAttribute("Radius"), front = part:GetAttribute("Front"), spin = 0,
					center = part:GetAttribute("Center") - Vector3.new(0, 2.2, 0), lift = 0,
				})
			end
		end
		local ends = { 0, 0 }
		for _, wheel in rig.wheels do
			ends[wheel.front and 1 or 2] = wheel.center.Z
		end
		rig.spring = {
			travel = model:GetAttribute("Travel"), body = body.Weld, bodyBase = body:GetAttribute("Rest"), roll = 0, rollSpeed = 0,
			front = newAxle(ends[1]), rear = newAxle(ends[2]), squeeze = 0, raise = 0,
		}
		if front and rear then
			local spring = rig.spring
			spring.fork, spring.forkBase, spring.axis = front.Weld, front:GetAttribute("Rest"), front:GetAttribute("Axis")
			spring.swing, spring.swingBase = rear.Weld, rear:GetAttribute("Rest")
			spring.arm = ends[2] - spring.swingBase.Position.Z
		end
		rig.effects = buildEffects(model, chassis, rig.wheels, info)
		if rig.sounds.sirens then -- אור מהבהב שצובע את הכביש והקירות
			rig.beacon = make("PointLight", {
				Name = "Beacon", Range = 30, Brightness = 0, Shadows = false,
				Parent = make("Attachment", { Name = "BeaconSpot", Parent = chassis, Position = Vector3.new(0, rig.car and 5 or 3.4, rig.car and 0 or 2) }),
			})
		end
		addLamps(rig, model:FindFirstChild("Simple"))
		if details[model] and details[model].built >= #details[model].parts then
			addLamps(rig, details[model].folder)
		end
		return rig
	end

	local function dropHands(rig)
		for _, control in rig.hands do
			control:Destroy()
		end
		rig.hands, rig.rider = {}, nil
	end

	-- הידיים של הנהג אוחזות בכידון או בהגה (בדמויות R15)
	local function holdBar(rig, humanoid)
		rig.rider = humanoid
		local character = humanoid.Parent
		for _, side in { "Left", "Right" } do
			local arm = character and character:FindFirstChild(side .. "UpperArm")
			local hand = character and character:FindFirstChild(side .. "Hand")
			local grip = rig.steer:FindFirstChild(side == "Left" and "HandL" or "HandR")
			if arm and hand and grip then
				table.insert(rig.hands, make("IKControl", {
					Name = "Hold" .. side, Type = Enum.IKControlType.Position, ChainRoot = arm, EndEffector = hand,
					Target = grip, SmoothTime = 0.08, Weight = 1, Parent = humanoid,
				}))
			end
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		sinceCheck += dt
		if sinceCheck > 0.25 then
			sinceCheck = 0
			chooseDetailed(workspace.CurrentCamera.CFrame.Position)
		end
		buildDetails()
		local folder = workspace:FindFirstChild("ActiveVehicles")
		if not folder then
			return
		end
		for model, rig in rigs do
			if model.Parent ~= folder then
				dropHands(rig)
				rigs[model] = nil
			end
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local raining = workspace:GetAttribute("Rain") == true
		for _, model in folder:GetChildren() do
			local rig = rigs[model]
			if not rig then
				rig = buildRig(model)
				rigs[model] = rig
			end
			if not rig then
				continue
			elseif (rig.chassis.Position - eye).Magnitude > 250 then
				silence(rig.sounds)
				continue
			end
			local rider = rig.seat.Occupant
			if rider ~= rig.rider then
				dropHands(rig)
				if rider then
					holdBar(rig, rider)
				end
			end

			local ahead = rig.chassis.CFrame.LookVector -- בלי הגובה, כדי שהרמת גלגל לא תוריד את המהירות
			local speed = rig.chassis.AssemblyLinearVelocity:Dot(Vector3.new(ahead.X, 0, ahead.Z).Unit)
			-- זווית ההיגוי: אצל הנהג מהמקשים, אצל אחרים מחושבת מקצב הפנייה
			local goal
			if driving and driving.chassis == rig.chassis then
				goal = -rig.seat.SteerFloat * 0.5 * (1 - 0.7 * math.clamp(math.abs(speed) / rig.info.Speed, 0, 1))
			else
				goal = math.clamp(math.atan(rig.chassis.AssemblyAngularVelocity.Y * 5 / math.max(math.abs(speed), 8)), -0.5, 0.5)
			end
			rig.angle += (goal - rig.angle) * math.min(dt * 10, 1)
			rig.steerWeld.C0 = rig.steerBase * CFrame.Angles(0, rig.angle * (rig.car and 3 or 1), 0)
			for _, wheel in rig.wheels do
				wheel.spin = (wheel.spin - speed * dt / wheel.radius) % (math.pi * 2)
				local turn = rig.car and wheel.front and rig.angle or 0
				local bounce = rig.car and CFrame.new(0, wheel.lift, 0) or CFrame.identity -- באופנוע הגלגל זז עם המזלג והזרוע
				wheel.weld.C0 = bounce * wheel.base * CFrame.Angles(0, turn, 0) * CFrame.Angles(wheel.spin, 0, 0)
			end

			-- אור בלם, פנסים, צ'קלקה והתזה
			local gain = (math.abs(speed) - math.abs(rig.lastSpeed)) / math.max(dt, 0.001)
			local slowing = gain < -12
			rig.gain += (gain - rig.gain) * math.min(dt * 10, 1)
			dress(rig)
			if (rig.chassis.Position - eye).Magnitude < 130 then
				rainbow(rig)
			end
			updateSounds(rig.sounds, model, rider, speed, rig.gain, rig.info, dt)
			updateSprings(rig, rider, speed, dt, (rig.chassis.Position - eye).Magnitude < 110)
			updateEffects(rig, rider, speed, raining)
			if driving and driving.chassis == rig.chassis then
				showSpeed(rig, speed)
			end
			rig.lastSpeed = speed
			rig.brake = slowing and 0.2 or math.max(rig.brake - dt, 0)
			for _, tail in rig.tails do
				tail.Color = rig.brake > 0 and hex(0xff2020) or hex(0x7a1414)
			end
			for _, stand in rig.stands do -- רגלית העמידה מתקפלת כשרוכבים
				stand.Transparency = rider and 1 or 0
			end
			local lit = rider ~= nil and (raining or workspace:GetAttribute("Night") == true)
			if rig.lit ~= lit then
				rig.lit = lit
				if rig.light then
					rig.light.Enabled = lit
				end
				for _, lamp in rig.lamps do -- הפנסים עצמם זוהרים
					lamp.part.Material = lit and Enum.Material.Neon or lamp.material
					lamp.part.Color = lit and hex(0xfff4dc) or lamp.color
				end
			end
			if rig.spray then
				rig.spray.Enabled = raining and math.abs(speed) > 18
			end
			if #rig.blue > 0 then
				-- בסיור: כחול ואדום מתחלפים בעדינות. עם סירנה: הבזקים כפולים ומהירים, צד מול צד
				local now, blue, red = os.clock(), 0.5, 0.5
				local alarm = rider ~= nil and (model:GetAttribute("Siren") or model:GetAttribute("Horn"))
				if alarm then
					local beat = now * 2.2 % 1
					local flash = beat % 0.5 % 0.17 < 0.1 and beat % 0.5 < 0.34 and 1 or 0
					blue, red = beat < 0.5 and flash or 0, beat >= 0.5 and flash or 0
				elseif rider then
					blue = 0.5 + 0.5 * math.sin(now * 6)
					red = 1 - blue
				end
				if rig.beacon then
					rig.beacon.Brightness = alarm and math.max(blue, red) * 4 or 0
					rig.beacon.Color = blue >= red and hex(0x3d7dff) or hex(0xff3030)
				end
				for _, part in rig.blue do
					part.Color = hex(0x0a1c4a):Lerp(hex(0x3d7dff), blue)
				end
				for _, part in rig.red do
					part.Color = hex(0x4a0a0a):Lerp(hex(0xff3030), red)
				end
			end
		end
	end)
end

------------------------------------------------------------------ גשם
-- כל שחקן מצייר גשם רק סביב המצלמה שלו. כל טיפה נעצרת בגג או ברצפה, ולכן בתוך מבנים יבש.
do
	local FALL = Vector3.new(-0.26, -1, 0.08).Unit -- כיוון הנפילה; הרוח משנה אותו לאט
	local count = UserInputService.TouchEnabled and Config.Rain.DropsMobile or Config.Rain.Drops
	local folder = make("Folder", { Name = "LocalRain", Parent = workspace })
	local HIDDEN = CFrame.new(0, -5000, 0)
	local drops, parts, frames = {}, {}, {}
	local strength = 0 -- 0 בהיר, 1 גשם מלא
	local alive = false -- יש עוד טיפות באוויר

	local function rainPart(size, transparency)
		return make("Part", {
			Parent = folder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = hex(0xaebfd8), Size = size, Transparency = transparency, CFrame = HIDDEN,
		})
	end
	for i = 1, count do
		-- רוב הפסים דקים, וכמה עבים ורכים כדי לתת עומק
		local thick = i % 9 == 0
		local width = thick and 0.07 or 0.02 + math.random() * 0.012
		local length = thick and 9 or 2.5 + math.random() * 4
		local splash = rainPart(Vector3.new(0.5, 0.03, 0.5), 0.6)
		drops[i] = {
			length = length, speed = thick and 75 or 90 + math.random() * 35, travelled = 0, reach = 0,
			delay = math.random() * 0.8, splashFor = 0, ground = Vector3.zero, active = false,
		}
		parts[i] = rainPart(Vector3.new(width, width, length), thick and 0.86 or 0.62 + math.random() * 0.2)
		parts[count + i] = splash
	end

	local params = RaycastParams.new()
	local function restart(drop)
		local camera = workspace.CurrentCamera.CFrame
		-- יותר טיפות לפני המצלמה מאשר מאחוריה
		local center = camera.Position + camera.LookVector * 18
		local angle, radius = math.random() * math.pi * 2, 3 + math.sqrt(math.random()) * 38
		local target = Vector3.new(center.X + math.cos(angle) * radius, camera.Position.Y, center.Z + math.sin(angle) * radius)
		drop.fall = FALL
		drop.from = target - FALL * (45 + math.random() * 10)
		params.FilterDescendantsInstances = { folder }
		local hit = workspace:Raycast(drop.from, FALL * 110, params)
		drop.reach = hit and (hit.Position - drop.from).Magnitude or 110
		drop.ground = hit and hit.Position or nil
		drop.travelled, drop.splashFor = 0, 0
		drop.active = true
	end

	-- אד דק ליד הקרקע, שזז עם המצלמה
	local mistPart = make("Part", {
		Name = "Mist", Parent = folder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = Vector3.new(90, 1, 90), CFrame = HIDDEN,
	})
	local mist = make("ParticleEmitter", {
		Name = "Mist", Parent = mistPart, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(hex(0xb4c2da)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.95), NumberSequenceKeypoint.new(1, 1),
		}),
		Size = NumberSequence.new(9), Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.5, 1.5), Rate = 14, Enabled = false,
	})
	local tint = make("ColorCorrectionEffect", { Name = "RainTint", Parent = Lighting })
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local clouds = make("Clouds", { Name = "RainClouds", Cover = 0.45, Density = 0.4, Parent = workspace.Terrain })
	local roads = {}
	for _, item in workspace:WaitForChild("Map"):WaitForChild("Ground"):GetChildren() do
		if item.Name == "Road" then
			table.insert(roads, item)
		end
	end
	-- פנסי הרחוב, וקומות שבהן מישהו בבית: נדלקים בלילה
	local streetLights, homes = {}, {}
	local floors = 0
	for _, item in workspace:WaitForChild("Map"):WaitForChild("City"):GetDescendants() do
		if item.Name == "LampHead" then
			table.insert(streetLights, item)
		elseif item.Name == "Windows" or item.Name == "SideWindows" then
			floors += 1
			if floors * 7 % 5 < 2 then -- בערך 40% מהקומות
				table.insert(homes, { part = item, color = item.Color, material = item.Material, clear = item.Transparency, warm = floors % 3 > 0 })
			end
		end
	end
	local function setNight(night)
		workspace:SetAttribute("Night", night)
		for _, head in streetLights do
			local light = head:FindFirstChildOfClass("PointLight")
			head.Material = night and Enum.Material.Neon or Enum.Material.SmoothPlastic
			if light then
				light.Enabled = night
				light.Brightness, light.Range = 2.2, 34
			end
		end
		for _, home in homes do
			home.part.Material = night and Enum.Material.Neon or home.material
			home.part.Color = night and hex(home.warm and 0xb98a4e or 0x8d8672) or home.color
			home.part.Transparency = night and 0.15 or home.clear
		end
	end

	-- יום, שקיעה ולילה מתחלפים לבד, באותו זמן אצל כולם
	local DAY = {
		day = { clock = 15.7, bright = 2.9, outdoor = 0x7a7e86, ambient = 0x5c5c62, tint = 0xffffff, air = 0xccd2da, decay = 0xdeb896, haze = 1.2, sat = 0.06, contrast = 0.1 },
		sunset = { clock = 17.75, bright = 2.5, outdoor = 0x86757a, ambient = 0x5e5358, tint = 0xffeedd, air = 0xe9bfa0, decay = 0xe0794a, haze = 1.7, sat = 0.12, contrast = 0.12 },
		night = { clock = 20.6, bright = 1.4, outdoor = 0x3b4668, ambient = 0x2b3044, tint = 0xdfe6ff, air = 0x2c3856, decay = 0x141b30, haze = 0.8, sat = 0.08, contrast = 0.12 },
	}
	local function partOfDay()
		local chosen = workspace:GetAttribute("DayPart") -- נבחר בפאנל הניהול
		if chosen and chosen ~= "auto" then
			return chosen
		end
		local minutes = workspace:GetServerTimeNow() / 60 % (Config.Day.DayMinutes + Config.Day.SunsetMinutes + Config.Day.NightMinutes)
		return minutes < Config.Day.DayMinutes and "day" or minutes < Config.Day.DayMinutes + Config.Day.SunsetMinutes and "sunset" or "night"
	end
	local current
	local function refreshWeather(instant)
		local rain = workspace:GetAttribute("Rain") == true
		current = partOfDay()
		local look = DAY[current]
		local night = current == "night"
		setNight(night)
		local info = TweenInfo.new(instant and 0.1 or 8)
		local function go(item, goal)
			if item then
				TweenService:Create(item, info, goal):Play()
			end
		end
		go(Lighting, {
			ClockTime = rain and not night and 17.4 or look.clock, Brightness = rain and 1.3 or look.bright,
			OutdoorAmbient = hex(rain and not night and 0x5f6d8c or look.outdoor), Ambient = hex(rain and not night and 0x4d566e or look.ambient),
		})
		go(tint, {
			TintColor = hex(rain and 0xc8d6ff or look.tint), Saturation = rain and -0.15 or look.sat, Contrast = rain and 0.08 or look.contrast,
		})
		go(atmosphere, {
			Color = hex(rain and not night and 0x7f90b8 or look.air), Decay = hex(rain and not night and 0x2c3a63 or look.decay),
			Density = rain and 0.36 or 0.3, Haze = rain and 2.2 or look.haze,
		})
		go(clouds, { Cover = rain and 0.92 or 0.45, Density = rain and 0.85 or 0.4, Color = rain and hex(0x59658a) or WHITE })
		for _, road in roads do
			go(road, { Reflectance = rain and 0.14 or 0 }) -- כביש רטוב
		end
	end
	workspace:GetAttributeChangedSignal("Rain"):Connect(function()
		refreshWeather(false)
	end)
	refreshWeather(true)
	task.spawn(function()
		while task.wait(5) do
			if partOfDay() ~= current then
				refreshWeather(false)
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local goal = workspace:GetAttribute("Rain") and 1 or 0
		if goal == 0 and strength == 0 and not alive then
			return
		end
		-- משבי רוח איטיים משנים את זווית הגשם
		local time = os.clock()
		FALL = Vector3.new(-0.2 + math.sin(time * 0.21) * 0.12, -1, 0.06 + math.sin(time * 0.13 + 1) * 0.1).Unit
		mist.Enabled = goal == 1
		local eye = workspace.CurrentCamera.CFrame.Position
		mistPart.CFrame = CFrame.new(eye.X, 1, eye.Z)
		strength = math.clamp(strength + (goal > strength and dt or -dt) / 4, 0, 1)
		alive = false
		for i, drop in drops do
			local splash = parts[count + i]
			if drop.active then
				drop.travelled += drop.speed * dt
				if drop.travelled >= drop.reach then
					drop.active = false
					drop.delay = 0.2 + math.random() * 0.2
					drop.splashFor = drop.ground and 0.2 or 0
				end
			else
				drop.delay -= dt
				if drop.delay <= 0 and strength > 0 and i <= strength * count then
					restart(drop)
				end
			end
			alive = alive or drop.active or drop.splashFor > 0
			if drop.active then
				-- קצה הפס לא חודר דרך גג או רצפה
				local at = drop.from + drop.fall * math.min(drop.travelled, drop.reach - drop.length / 2)
				frames[i] = CFrame.lookAt(at, at + drop.fall)
			else
				frames[i] = HIDDEN
			end
			if drop.splashFor > 0 then
				drop.splashFor -= dt
				local grow = 1 - math.max(drop.splashFor, 0) / 0.2
				splash.Size = Vector3.new(0.15 + grow * 0.7, 0.03, 0.15 + grow * 0.7)
				splash.Transparency = 0.45 + grow * 0.5
				frames[count + i] = CFrame.new(drop.ground + Vector3.new(0, 0.06, 0))
			else
				frames[count + i] = HIDDEN
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

------------------------------------------------------------------ מפה חיה: גלגל ענק ורמזורים
do
	local city = workspace:WaitForChild("Map"):WaitForChild("City")
	local wheel = city:WaitForChild("Fair"):WaitForChild("Wheel")
	local hub = CFrame.new(wheel:GetAttribute("Hub"))
	local parts, rest = {}, {}
	for _, part in wheel:GetChildren() do
		table.insert(parts, part)
		table.insert(rest, part:GetAttribute("Cabin") and part or hub:Inverse() * part.CFrame)
	end
	local lamps = city:WaitForChild("TrafficLights"):GetChildren()
	local foam, foamParts, foamFrames = {}, {}, {}
	for i, part in workspace:WaitForChild("Map"):WaitForChild("Beach"):WaitForChild("Foam"):GetChildren() do
		foam[i] = { base = part.CFrame, phase = part:GetAttribute("Phase") }
		foamParts[i], foamFrames[i] = part, part.CFrame
	end
	local shown
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		local far = (workspace.CurrentCamera.CFrame.Position - hub.Position).Magnitude
		if waited < (far < 200 and 0 or 0.1) then -- מרחוק מספיק לעדכן 10 פעמים בשנייה
			return
		end
		waited = 0
		local now = workspace:GetServerTimeNow()
		local turn = hub * CFrame.Angles(0, 0, now * 0.12 % (math.pi * 2))
		local frames = {}
		for i, item in rest do
			if typeof(item) == "Instance" then -- התאים נשארים ישרים
				frames[i] = CFrame.new((turn * CFrame.Angles(0, 0, item:GetAttribute("Cabin") :: number) * CFrame.new(0, 25, 0)).Position + Vector3.new(0, item:GetAttribute("Drop") :: number, 0))
			else
				frames[i] = turn * item
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

		-- קצף שעולה ויורד על החוף
		if math.abs(workspace.CurrentCamera.CFrame.Position.Z - 126) < 160 then
			for i, wave in foam do
				local swing = math.sin(now * 0.9 + wave.phase)
				foamFrames[i] = wave.base + Vector3.new(0, -swing * 0.42, swing * 1.7)
			end
			workspace:BulkMoveTo(foamParts, foamFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end

		-- מחזור של 20 שניות: ירוק 8, צהוב 2, ואז הכביש השני
		local phase = now % 20
		local state = phase < 8 and "ZGreen" or phase < 10 and "ZYellow" or phase < 18 and "XGreen" or "XYellow"
		if state ~= shown then
			shown = state
			for _, lamp in lamps do
				local axis = lamp:GetAttribute("Axis")
				if axis then
					local color = string.sub(state, 1, 1) == axis and string.sub(state, 2) or "Red"
					local on = lamp.Name == color
					lamp.Transparency = on and 0 or 0.75
					lamp.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
				end
			end
		end
	end)
end

------------------------------------------------------------------ דמות
-- אחרי מוות מגיע תיק חדש, לפעמים רק אחרי הדמות. לכן מקשיבים גם לשחקן עצמו
local watched = setmetatable({}, { __mode = "k" })
local function watchTools(holder)
	if watched[holder] then
		return
	end
	watched[holder] = true
	holder.ChildAdded:Connect(setupTool)
	for _, item in holder:GetChildren() do
		setupTool(item)
	end
end
player.ChildAdded:Connect(function(item)
	if item:IsA("Backpack") then
		watchTools(item)
	end
end)

local function onCharacter(character)
	refreshIntro()
	stopDriving()
	ammoLabel.Visible = false
	PromptService.Enabled = true
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	watchTools(character)
	watchTools(player:WaitForChild("Backpack"))
	humanoid.Seated:Connect(function(active, seat)
		stopDriving()
		PromptService.Enabled = not active
		if active and seat and seat:IsA("VehicleSeat") then
			startDriving(character, humanoid, seat)
		end
	end)
	local seat = humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") then -- חזר למשחק ישר על הרכב
		PromptService.Enabled = false
		startDriving(character, humanoid, seat)
	end
	humanoid.Died:Connect(stopDriving)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

------------------------------------------------------------------ אירועים מהשרת
Push.OnClientEvent:Connect(function(kind, data)
	if kind == "toast" then
		toast(data.text, data.bad)
	elseif kind == "card" then
		local owner = Players:GetPlayerByUserId(data.userId)
		if owner then
			showCard(owner, data.card)
		end
	elseif kind == "phone" then
		phone.incoming(data)
	elseif kind == "document" then
		cardWindow.Visible = false
		garageWindow.Visible = false
		upgradeWindow.Visible = false
		adminPanel.hide()
		policePanel.hide()
		showDocument(data)
	elseif kind == "calls" then
		policePanel.calls(data)
	elseif kind == "ticket" then
		showTicket(data)
	elseif kind == "announce" then
		local old = gui:FindFirstChild("News")
		if old then
			old:Destroy()
		end
		local news = scaled(make("TextLabel", {
			Name = "News", Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(560, 74),
			BackgroundColor3 = CORAL, TextColor3 = WHITE, TextSize = 20, Text = "📣 " .. data.text, TextWrapped = true, Font = Enum.Font.GothamBold,
			BorderSizePixel = 0, ZIndex = 30,
		}, { corner(14) }))
		Debris:AddItem(news, 9)
	elseif kind == "closeDocument" then
		documentToken += 1
		documentWindow.Visible = false
	elseif kind == "hit" then
		gunfire.hit(data)
	elseif kind == "hurt" then
		gunfire.hurt(data.from)
	elseif kind == "kill" then
		gunfire.kill(data)
	else
		things.event(kind, data)
	end
end)

-- מה שכל השחקנים רואים ושומעים כשמישהו יורה
do
	local ContentProvider = game:GetService("ContentProvider")
	local loaded, marks = {}, {}
	task.spawn(function() -- טוענים מראש, כדי שהירייה הראשונה לא תישמע באיחור
		for name, info in Config.WeaponSounds do
			loaded[name] = make("Sound", { Name = "Load_" .. name, Parent = gui, SoundId = "rbxassetid://" .. info.Id, Volume = 0 })
		end
		pcall(function()
			local list = {}
			for _, sound in loaded do
				table.insert(list, sound)
			end
			ContentProvider:PreloadAsync(list)
		end)
	end)
	local function play(name, parent, volume)
		local info = Config.WeaponSounds[name]
		local sound = make("Sound", { Name = "Gun_" .. name, Parent = parent, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 18, RollOffMaxDistance = 420 })
		if loaded[name] and loaded[name].IsLoaded then
			sound.SoundId, sound.Volume, sound.PlaybackSpeed = "rbxassetid://" .. info.Id, volume * info.Gain, info.Speed * (0.97 + math.random() * 0.06)
			sound.PlaybackRegionsEnabled, sound.PlaybackRegion = true, NumberRange.new(info.From, info.To)
		else -- ההקלטה לא נטענה: קול שנמצא בכל משחק
			local shot = Config.Weapons[name] and not Config.Weapons[name].Melee
			sound.SoundId = shot and "rbxasset://sounds/impact_explosion_03.mp3" or "rbxasset://sounds/action_jump.mp3"
			sound.Volume, sound.PlaybackSpeed = shot and volume * 0.6 or volume * 0.3, shot and 2.4 or 1.5
		end
		sound:Play()
		Debris:AddItem(sound, 3)
	end
	local function bit(size, color, cf, life, props)
		local p = make("Part", {
			Parent = workspace, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = hex(color), Size = size, CFrame = cf,
		})
		for key, value in props or {} do
			p[key] = value
		end
		Debris:AddItem(p, life)
		return p
	end
	local function puff(at, color, size, amount)
		local spot = make("Attachment", { Name = "Puff", Parent = workspace.Terrain, Position = at })
		local smoke = make("ParticleEmitter", {
			Parent = spot, Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(hex(color)), Enabled = false, Rate = 0,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(1, size) }),
			Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180), LightInfluence = 1,
		})
		smoke:Emit(amount)
		Debris:AddItem(spot, 1)
	end

	Effect.OnClientEvent:Connect(function(kind, tool, data)
		local handle = tool and tool:FindFirstChild("Handle")
		local id = tool and tool:GetAttribute("Weapon")
		if not handle or not id then
			return
		end
		if kind == "swing" then
			play("bat", handle, 0.7)
			if data then
				play("body", handle, 0.8)
			end
			return
		end
		play(id, handle, 0.9)
		local muzzle = handle:FindFirstChild("Muzzle")
		local from = muzzle and muzzle.WorldPosition or handle.Position
		if (from - workspace.CurrentCamera.CFrame.Position).Magnitude > 500 then
			return -- רחוק מדי בשביל לראות משהו
		end
		-- הבזק ועשן מהלוע
		if muzzle then
			local light = make("PointLight", { Parent = muzzle, Color = hex(0xffc46b), Brightness = 5, Range = 14 })
			Debris:AddItem(light, 0.06)
			local spin = muzzle.WorldCFrame * CFrame.Angles(0, 0, math.random() * math.pi)
			bit(Vector3.new(0.5, 0.12, 0.5), 0xffe2a0, spin, 0.05)
			bit(Vector3.new(0.12, 0.5, 0.5), 0xffe2a0, spin, 0.05)
			bit(Vector3.new(0.16, 0.16, 1), 0xfff6dc, spin * CFrame.new(0, 0, -0.35), 0.05)
			puff(from, 0xc9ccd1, 1.3, id == "shotgun" and 6 or 2)
		end
		-- תרמיל שעף הצידה
		local eject = handle:FindFirstChild("Eject")
		if eject then
			local side = eject.WorldCFrame.RightVector
			local shell = bit(id == "shotgun" and Vector3.new(0.1, 0.1, 0.26) or Vector3.new(0.06, 0.06, 0.18), id == "shotgun" and 0xb3161b or 0xc9a24a, eject.WorldCFrame, 1.2, { Material = Enum.Material.Metal, Anchored = false })
			shell.AssemblyLinearVelocity = side * (7 + math.random() * 4) + Vector3.new(0, 9, 0)
			shell.AssemblyAngularVelocity = Vector3.new(math.random() * 30, 20, math.random() * 30)
		end
		if id == "shotgun" or id == "sniper" then
			task.delay(0.35, function()
				if handle.Parent then
					play(id == "shotgun" and "pump" or "bolt", handle, 0.7)
				end
			end)
		end
		local heard = false
		for _, shot in data do
			local length = (shot.at - from).Magnitude
			if length > 1 then
				local tracer = bit(Vector3.new(0.05, 0.05, length), 0xffd97a, CFrame.lookAt(from, shot.at) * CFrame.new(0, 0, -length / 2), 0.1, { Transparency = 0.35 })
				TweenService:Create(tracer, TweenInfo.new(0.08), { Transparency = 1 }):Play()
			end
			if shot.hit then
				puff(shot.at, shot.body and 0xf2f4f7 or 0xb8ab94, shot.body and 0.7 or 1.4, 4)
				if not shot.body and shot.normal then -- חור בקיר
					local hole = bit(Vector3.new(0.14, 0.14, 0.02), 0x17181b, CFrame.lookAt(shot.at, shot.at + shot.normal), 12, { Material = Enum.Material.SmoothPlastic })
					table.insert(marks, hole)
					if #marks > 60 then
						local oldest = table.remove(marks, 1) :: BasePart
						oldest:Destroy()
					end
				end
				if not heard then
					heard = true
					local spot = make("Attachment", { Name = "Impact", Parent = workspace.Terrain, Position = shot.at })
					play(shot.body and "body" or "impact", spot, 0.6)
					Debris:AddItem(spot, 2)
				end
			end
		end
	end)

	-- קולות טעינה, לכל מי שקרוב
	local function listen(tool)
		if not tool:IsA("Tool") or not tool:GetAttribute("Weapon") or tool:GetAttribute("Heard") then
			return
		end
		tool:SetAttribute("Heard", true)
		tool:GetAttributeChangedSignal("Reloading"):Connect(function()
			local handle = tool:FindFirstChild("Handle")
			if handle and handle:IsDescendantOf(workspace) then
				play(tool:GetAttribute("Reloading") and "mag" or "bolt", handle, 0.6)
			end
		end)
	end
	-- היד השמאלית תומכת בנשק ארוך
	local function hold(character, tool)
		local handle = tool:IsA("Tool") and tool:FindFirstChild("Handle")
		local grip = handle and handle:FindFirstChild("LeftHand")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local arm, hand = character:FindFirstChild("LeftUpperArm"), character:FindFirstChild("LeftHand")
		if grip and humanoid and arm and hand then
			make("IKControl", { Name = "GunHold", Parent = humanoid, Type = Enum.IKControlType.Position, ChainRoot = arm, EndEffector = hand, Target = grip, SmoothTime = 0.08 })
		end
	end
	local function watch(character)
		local function added(item)
			listen(item)
			hold(character, item)
		end
		character.ChildAdded:Connect(added)
		character.ChildRemoved:Connect(function(item)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local ik = item:IsA("Tool") and humanoid and humanoid:FindFirstChild("GunHold")
			if ik then
				ik:Destroy()
			end
		end)
		for _, item in character:GetChildren() do
			added(item)
		end
	end
	local function meet(other)
		other.CharacterAdded:Connect(watch)
		if other.Character then
			watch(other.Character)
		end
	end
	Players.PlayerAdded:Connect(meet)
	for _, other in Players:GetPlayers() do
		meet(other)
	end
end
