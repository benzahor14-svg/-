-- EGG EMPIRE - screens and buttons.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Fly = require(script.Parent.Fly)
local Visuals = require(script.Parent.Visuals)

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C = Ui.Colors

local gui = Ui.make("ScreenGui", { Name = "EggEmpire", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

-- everything lives in groups that shrink on small screens
local scales: { UIScale } = {}
local function scaled(inst: Instance)
	table.insert(scales, Ui.make("UIScale", {}, inst))
end
local camera = workspace.CurrentCamera :: Camera
local function rescale()
	local v = camera.ViewportSize
	local s = math.clamp(math.min(v.Y / 640, v.X / 900), 0.5, 1.4)
	for _, scale in scales do
		scale.Scale = s
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local function sound(id: string, volume: number, speed: number)
	local s = Ui.make("Sound", { SoundId = id, Volume = volume, PlaybackSpeed = speed }, SoundService) :: Sound
	return s
end
local sounds = {
	good = sound("rbxasset://sounds/electronicpingshort.wav", 0.5, 1.2),
	bad = sound("rbxasset://sounds/bass.wav", 0.5, 0.8),
	danger = sound("rbxasset://sounds/bass.wav", 0.7, 1.4),
}

-- ===== left side: stats and buttons =====
local left = Ui.make("Frame", {
	Name = "Left", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.45, 0),
	Size = UDim2.fromOffset(190, 330), BackgroundTransparency = 1,
}, gui)
scaled(left)

local function pill(y: number, color: Color3): TextLabel
	local label = Ui.text(left, {
		Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(190, 44),
		BackgroundTransparency = 0, BackgroundColor3 = color,
	})
	Ui.round(label, 14, C.Dark)
	Ui.make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, label)
	return label
end
local cashPill = pill(0, C.Green)
local incomePill = pill(52, Color3.fromRGB(45, 150, 85))
local speedPill = pill(104, C.Blue)

local windows: { Frame } = {}
local function toggle(window: Frame)
	local open = not window.Visible
	for _, w in windows do
		w.Visible = false
	end
	window.Visible = open
end

local shop, shopContent = Ui.window(gui, "🛒 חנות", Vector2.new(620, 440), C.Yellow)
local admin, adminContent = Ui.window(gui, "👑 אדמין", Vector2.new(620, 460), C.Purple)
scaled(shop)
scaled(admin)
windows = { shop, admin }

local function sideButton(x: number, y: number, icon: string, name: string, color: Color3, onClick: () -> ()): TextButton
	return Ui.button(left, {
		Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(91, 74),
		Text = icon .. "\n" .. name, BackgroundColor3 = color,
	}, onClick)
end
sideButton(0, 162, "🛒", "חנות", C.Yellow, function()
	toggle(shop)
end)
sideButton(99, 162, "🏠", "בסיס", C.Red, function()
	Remotes.Action:FireServer("home")
end)
local flyButton = sideButton(0, 244, "🕊️", "תעופה", C.Blue, Fly.toggle)
local adminButton = sideButton(99, 244, "👑", "אדמין", C.Purple, function()
	toggle(admin)
end)

-- up / down buttons, shown while flying (needed on phones)
local flyPad = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.42, 0),
	Size = UDim2.fromOffset(70, 150), BackgroundTransparency = 1, Visible = false,
}, gui)
scaled(flyPad)
for i, key in { "Up", "Down" } do
	local b = Ui.button(flyPad, {
		Position = UDim2.fromOffset(0, (i - 1) * 78), Size = UDim2.fromOffset(70, 70),
		Text = if key == "Up" then "▲" else "▼", BackgroundColor3 = C.Blue,
	}, function() end)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			(Fly :: any)[key] = true
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			(Fly :: any)[key] = false
		end
	end)
end
Fly.Changed = function()
	flyPad.Visible = Fly.Active
	flyButton.BackgroundColor3 = if Fly.Active then C.Green else C.Blue
end

-- ===== top: what to do now / danger =====
local top = Ui.make("Frame", {
	Name = "Top", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(440, 300), BackgroundTransparency = 1,
}, gui)
scaled(top)
local hint = Ui.text(top, { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 0.1, BackgroundColor3 = C.Dark })
Ui.round(hint, 16)
Ui.make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, hint)

local toasts = Ui.make("Frame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1 }, top)
Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, toasts)

local toastCount = 0
local function toast(text: string, kind: string)
	toastCount += 1
	local color = if kind == "good" then C.Green elseif kind == "bad" or kind == "danger" then C.Red else C.Blue
	local label = Ui.text(toasts, {
		Size = UDim2.new(1, 0, 0, 40), Text = text, LayoutOrder = -toastCount,
		BackgroundTransparency = 0, BackgroundColor3 = color,
	})
	Ui.round(label, 14)
	Ui.make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, label)
	local s = (sounds :: any)[kind]
	if s then
		s:Play()
	end
	local shown = {}
	for _, child in toasts:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(shown, child)
		end
	end
	table.sort(shown, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 4, #shown do
		shown[i]:Destroy()
	end
	task.delay(3.5, function()
		if label.Parent then
			TweenService:Create(label, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.4)
			label:Destroy()
		end
	end)
end
Remotes.Notify.OnClientEvent:Connect(toast)

local function currentHint(): string
	if not player:GetAttribute("Loaded") then
		return "טוען..."
	end
	local danger = Visuals.danger()
	if danger then
		return "🏃 רוץ לבסיס! המפלצת במרחק " .. math.floor(danger)
	end
	if player:GetAttribute("Carrying") then
		return "🥚 שים את הביצה בבסיס שלך"
	end
	if player:GetAttribute("Training") then
		return if player:GetAttribute("AtMax")
			then "⚡ הגעת למקסימום! שדרג את ההליכון"
			else "⚡ מתאמן... עד מהירות " .. tostring(player:GetAttribute("TrainMax"))
	end
	if (player:GetAttribute("EggCount") or 0) == 0 then
		return "🥚 צא מהשער, קח ביצה וברח לבסיס!"
	end
	local speed = player:GetAttribute("Speed") or 0
	local best = 1
	for i, stage in Config.Stages do
		if speed > stage.MonsterSpeed then
			best = i
		end
	end
	if best == #Config.Stages then
		return "👑 אתה מהיר מהדרקון! אסוף את כל הביצים"
	end
	return "אתה מוכן לשלב " .. best .. "! לשלב הבא צריך מהירות " .. (Config.Stages[best + 1].MonsterSpeed + 1)
end

local red = Ui.make("Frame", { Name = "Danger", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Red, BackgroundTransparency = 1, ZIndex = 0, Active = false }, gui)

local function refresh()
	cashPill.Text = "💰 " .. Config.short(player:GetAttribute("Cash") or 0)
	incomePill.Text = "+" .. Config.short(player:GetAttribute("Income") or 0) .. " לשנייה"
	speedPill.Text = "⚡ " .. string.format("%.1f", player:GetAttribute("Speed") or 0) .. "   🛡️ " .. tostring(player:GetAttribute("Shields") or 0)
	flyButton.Visible = player:GetAttribute("CanFly") == true
	adminButton.Visible = player:GetAttribute("IsAdmin") == true
	if not adminButton.Visible then
		admin.Visible = false
	end
end

-- ===== shop =====
local isStudio = RunService:IsStudio()
local list = Ui.make("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 8,
	ScrollBarImageColor3 = C.Dark, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, shopContent)
Ui.make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
Ui.make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 4) }, list)

local emptyShop = Ui.text(list, { Size = UDim2.new(1, 0, 0, 60), Text = "החנות תיפתח בקרוב!", TextColor3 = C.Dark, Visible = false })
local anyItem = false

local function shopRow(item: any, isPass: boolean, order: number)
	local missing = item.Id == 0
	local row = Ui.make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 72), BackgroundColor3 = if isPass then C.Purple else C.Blue }, list)
	Ui.round(row, 14)
	Ui.text(row, { Position = UDim2.new(1, -66, 0, 8), Size = UDim2.fromOffset(56, 56), Text = item.Icon })
	Ui.text(row, { Position = UDim2.fromOffset(170, 7), Size = UDim2.new(1, -245, 0, 31), Text = item.Name })
	Ui.text(row, { Position = UDim2.fromOffset(170, 40), Size = UDim2.new(1, -245, 0, 23), Text = item.Desc })
	local buy = Ui.button(row, { Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(150, 50), Text = "R$ " .. item.Price }, function()
		if missing then
			if isStudio then
				Remotes.Action:FireServer("testbuy", item.Key)
			else
				toast("צריך להדביק את ה-Id של המוצר בקובץ Config", "bad")
			end
		elseif isPass then
			if player:GetAttribute(item.Key) then
				toast("כבר יש לך את זה!", "good")
			else
				MarketplaceService:PromptGamePassPurchase(player, item.Id)
			end
		else
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	end)

	local function update()
		row.Visible = not missing or isStudio or player:GetAttribute("IsAdmin") == true
		anyItem = anyItem or row.Visible
		emptyShop.Visible = not anyItem
		if isPass and player:GetAttribute(item.Key) then
			buy.Text = "✅ שלך"
		elseif missing then
			buy.Text = if isStudio then "🧪 בדיקה חינם" else "חסר Id"
		end
	end
	update()
	player:GetAttributeChangedSignal("IsAdmin"):Connect(update)
	if isPass then
		player:GetAttributeChangedSignal(item.Key):Connect(update)
	end
	if not missing then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(item.Id, if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				buy.Text = "R$ " .. info.PriceInRobux
				update()
			end
		end)
	end
end
for i, item in Config.Passes do
	shopRow(item, true, i)
end
for i, item in Config.Products do
	shopRow(item, false, 100 + i)
end

-- ===== admin panel =====
local target: any = player.UserId
local eggStage, eggVariant = 1, 1

local people = Ui.make("ScrollingFrame", {
	Position = UDim2.new(1, -180, 0, 0), Size = UDim2.new(0, 180, 1, 0), BackgroundColor3 = Color3.fromRGB(232, 222, 250),
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, adminContent)
Ui.round(people, 12)
Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, people)
Ui.make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) }, people)

local function drawPeople()
	for _, child in people:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local function entry(id: any, name: string, order: number)
		Ui.button(people, {
			Size = UDim2.new(1, 0, 0, 42), Text = name, LayoutOrder = order,
			BackgroundColor3 = if target == id then C.Green else C.Gray,
		}, function()
			target = id
			drawPeople()
		end)
	end
	entry(player.UserId, "אני", 1)
	entry("all", "כולם", 2)
	for i, other in Players:GetPlayers() do
		if other ~= player then
			entry(other.UserId, other.DisplayName, 2 + i)
		end
	end
end
Players.PlayerAdded:Connect(drawPeople)
Players.PlayerRemoving:Connect(function(gone)
	if target == gone.UserId then
		target = player.UserId
	end
	task.defer(drawPeople)
end)
drawPeople()

local function send(request: any)
	request.Target = target
	Remotes.Admin:FireServer(request)
end

local function amountRow(y: number, title: string, default: string, op: string)
	local box = Ui.make("TextBox", {
		Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(200, 48), Text = default,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = C.Dark, BackgroundColor3 = C.White, ClearTextOnFocus = true,
	}, adminContent) :: TextBox
	Ui.round(box, 12, C.Dark)
	Ui.make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	Ui.button(adminContent, { Position = UDim2.fromOffset(212, y), Size = UDim2.fromOffset(182, 48), Text = title }, function()
		local amount = tonumber((box.Text:gsub("[,%s]", "")))
		if amount then
			send({ Op = op, Amount = amount })
		else
			toast("צריך לכתוב מספר", "bad")
		end
	end)
end
amountRow(4, "💰 תן כסף", "10000", "cash")
amountRow(64, "⚡ קבע מהירות", "50", "speed")

local function label(parent: Instance, x: number, y: number, w: number): TextLabel
	return Ui.text(parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 48), TextColor3 = C.Dark })
end
local stageLabel = label(adminContent, 54, 136, 286)
local variantLabel = label(adminContent, 54, 192, 286)
local function drawEgg()
	stageLabel.Text = eggStage .. ". " .. Config.Stages[eggStage].Egg
	local name = Config.Variants[Config.VariantOrder[eggVariant]].Name
	variantLabel.Text = if name == "" then "רגילה" else name
end
drawEgg()
local function arrow(x: number, y: number, text: string, onClick: () -> ())
	Ui.button(adminContent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(48, 48), Text = text, BackgroundColor3 = C.Blue }, function()
		onClick()
		drawEgg()
	end)
end
for _, side in { { x = 0, text = "<", by = -1 }, { x = 346, text = ">", by = 1 } } do
	arrow(side.x, 136, side.text, function()
		eggStage = (eggStage - 1 + side.by) % #Config.Stages + 1
	end)
	arrow(side.x, 192, side.text, function()
		eggVariant = (eggVariant - 1 + side.by) % #Config.VariantOrder + 1
	end)
end
Ui.button(adminContent, { Position = UDim2.fromOffset(0, 250), Size = UDim2.fromOffset(394, 52), Text = "🥚 תן ביצה", BackgroundColor3 = C.Yellow }, function()
	send({ Op = "egg", Stage = eggStage, Variant = Config.VariantOrder[eggVariant] })
end)
Ui.button(adminContent, { Position = UDim2.fromOffset(0, 316), Size = UDim2.fromOffset(191, 52), Text = "🕊️ תן / קח תעופה", BackgroundColor3 = C.Blue }, function()
	send({ Op = "fly" })
end)
Ui.button(adminContent, { Position = UDim2.fromOffset(203, 316), Size = UDim2.fromOffset(191, 52), Text = "🛡️ תן מגן", BackgroundColor3 = C.Purple }, function()
	send({ Op = "shield" })
end)

-- ===== keep it fresh =====
rescale()
refresh()
player.AttributeChanged:Connect(refresh)
RunService.Heartbeat:Connect(function()
	local text = currentHint()
	if hint.Text ~= text then
		hint.Text = text
	end
	local danger = Visuals.danger()
	hint.BackgroundColor3 = if danger then C.Red else C.Dark
	red.BackgroundTransparency = if danger then math.clamp(0.75 + danger / 120, 0.75, 1) else 1
end)
