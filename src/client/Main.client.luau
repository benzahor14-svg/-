--!strict
-- תפריט כניסה, כפתורי משחק, לוח מיקרופון ולוח אדמין
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TextChatService = game:GetService("TextChatService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChooseEvent = Remotes:WaitForChild("Choose") :: RemoteEvent
local ChantEvent = Remotes:WaitForChild("Chant") :: RemoteEvent
local AdminEvent = Remotes:WaitForChild("Admin") :: RemoteEvent
local NoticeEvent = Remotes:WaitForChild("Notice") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local INK = Color3.fromRGB(16, 22, 34)
local PANEL = Color3.fromRGB(28, 36, 52)
local BUTTON = Color3.fromRGB(48, 60, 84)
local TEXT = Color3.fromRGB(244, 246, 250)
local MUTED = Color3.fromRGB(176, 186, 204)
local ACCENT = Color3.fromRGB(58, 134, 255)

-------------------------------------------------------------------- בניית ממשק
local function make(class: string, props: { [string]: any }, parent: Instance): any
	local obj = Instance.new(class) :: any
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end
local function round(obj: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, obj)
end
local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): Frame
	local f = make("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, parent)
	return f
end
local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, size: number, color: Color3?, bold: boolean?): TextLabel
	return make("TextLabel", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color or TEXT,
		TextWrapped = true,
		Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium,
	}, parent)
end
local function button(parent: Instance, text: string, x: number, y: number, w: number, h: number, color: Color3, textColor: Color3?, size: number?): TextButton
	local b = make("TextButton", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = text,
		TextSize = size or 20,
		TextColor3 = textColor or TEXT,
		TextWrapped = true,
		Font = Enum.Font.GothamBold,
	}, parent)
	round(b, 10)
	return b
end
local function screen(name: string, order: number): ScreenGui
	return make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = order,
	}, playerGui)
end

-- כל לוח מתוכנן בפיקסלים ומוקטן אוטומטית לטלפון
local scales: { { Obj: any, W: number, H: number } } = {}
local function fit(obj: Instance, w: number, h: number)
	table.insert(scales, { Obj = make("UIScale", { Scale = 1 }, obj), W = w, H = h })
end
local function rescale()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local v = camera.ViewportSize
	for _, s in scales do
		s.Obj.Scale = math.clamp(math.min(v.X / s.W, v.Y / s.H), 0.35, 1.4)
	end
end

-------------------------------------------------------------------- תפריט בחירה
local menu = screen("Menu", 10)
local shade = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = INK,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Active = true,
}, menu)
local canvas = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(960, 540),
	BackgroundTransparency = 1,
}, shade)
fit(canvas, 1040, 600)

local clubPage = make("Frame", { Name = "ClubPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, canvas)
local rolePage = make("Frame", { Name = "RolePage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, canvas)
label(clubPage, "אצטדיון סמי עופר", 0, 8, 960, 60, 52, TEXT, true)
label(clubPage, "בחר קבוצה", 0, 74, 960, 40, 30, MUTED)

local closeMenu = button(clubPage, "חזרה למשחק", 380, 486, 200, 44, BUTTON)
closeMenu.Visible = false

local chosen: string = Config.ClubOrder[1]
local waiting = false
local roleTitle = label(rolePage, "", 0, 8, 960, 60, 48, TEXT, true)
label(rolePage, "איך נכנסים לאצטדיון?", 0, 74, 960, 40, 30, MUTED)
local status = label(rolePage, "", 0, 440, 960, 34, 22, MUTED)

local function roleCard(x: number, title: string, lines: string): (Frame, TextButton)
	local card = box(rolePage, x, 140, 380, 285, PANEL)
	round(card, 16)
	label(card, title, 20, 22, 340, 44, 36, TEXT, true)
	label(card, lines, 24, 76, 332, 110, 21, MUTED)
	return card, button(card, "כניסה", 40, 206, 300, 56, ACCENT, nil, 26)
end
local _, orgButton = roleCard(80, "ארגון", "עמדה מול היציע, מיקרופון, דגל, דגל ענק ומדי הקבוצה")
local _, fanButton = roleCard(500, "אוהד", "מקום ביציע של הקבוצה עם צעיף. ציוד נוסף מקבלים מהאדמין")
local back = button(rolePage, "החלף קבוצה", 380, 486, 200, 44, BUTTON)

local function organizers(clubId: string): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("Club") == clubId and p:GetAttribute("Role") == "Org" then
			n += 1
		end
	end
	return n
end

local function showRoles(clubId: string)
	chosen = clubId
	local club = Config.Clubs[clubId]
	roleTitle.Text = club.Name
	local full = organizers(clubId) >= Config.MaxOrganizers
	orgButton.Text = if full then "הארגון מלא" else "כניסה לארגון"
	fanButton.Text = "כניסה ליציע"
	for _, b in { orgButton, fanButton } do
		b.BackgroundColor3 = club.Primary
		b.TextColor3 = club.OnPrimary
	end
	status.Text = ""
	clubPage.Visible = false
	rolePage.Visible = true
end

for i, id in Config.ClubOrder do
	local club = Config.Clubs[id]
	-- מימין לשמאל
	local card = make("TextButton", {
		Name = id,
		Position = UDim2.fromOffset((3 - i) * 324, 136),
		Size = UDim2.fromOffset(312, 330),
		BackgroundColor3 = club.Primary,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, clubPage)
	round(card, 16)
	-- סמל מקורי: דגל פסים בצבעי הקבוצה
	for s = 0, 4 do
		box(card, 66 + s * 36, 44, 36, 120, if s % 2 == 0 then club.Secondary else club.Primary)
	end
	box(card, 58, 34, 8, 160, club.OnPrimary)
	label(card, club.Name, 12, 206, 288, 50, 34, club.OnPrimary, true)
	label(card, "לחץ לכניסה", 12, 264, 288, 34, 22, club.OnPrimary)
	card.Activated:Connect(function()
		showRoles(id)
	end)
end

local menuOpen = true
local function openMenu(open: boolean)
	menuOpen = open
	menu.Enabled = open
	clubPage.Visible = true
	rolePage.Visible = false
	closeMenu.Visible = player.Character ~= nil
end
back.Activated:Connect(function()
	clubPage.Visible = true
	rolePage.Visible = false
end)
closeMenu.Activated:Connect(function()
	openMenu(false)
end)
local function choose(role: string)
	if waiting then
		return
	end
	waiting = true
	status.Text = "נכנסים לאצטדיון..."
	ChooseEvent:FireServer(chosen, role)
	task.delay(5, function()
		if waiting then
			waiting = false
			status.Text = "הכניסה לא הצליחה. נסה שוב"
		end
	end)
end
fanButton.Activated:Connect(function()
	choose("Fan")
end)
orgButton.Activated:Connect(function()
	choose("Org")
end)

-------------------------------------------------------------------- מצלמה מאחורי התפריט
RunService.RenderStepped:Connect(function()
	if player.Character then
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		local a = os.clock() * 0.06
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(Vector3.new(math.cos(a) * 130, 62, math.sin(a) * 80), Vector3.new(math.cos(a) * -90, 22, math.sin(a) * -70))
	end
end)

-------------------------------------------------------------------- כרזה עליונה
local hud = screen("HUD", 5)
hud.Enabled = false
local banner = make("Frame", {
	Name = "Banner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(620, 92),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Visible = false,
}, screen("Notices", 20))
round(banner, 14)
fit(banner, 1000, 560)
local bannerFrom = label(banner, "", 16, 8, 588, 24, 18, TEXT)
local bannerText = label(banner, "", 16, 32, 588, 50, 32, TEXT, true)
local bannerId = 0

local function showBanner(text: string, from: string?, clubId: string?)
	local club = clubId and Config.Clubs[clubId]
	banner.BackgroundColor3 = if club then club.Primary else PANEL
	local color = if club then club.OnPrimary else TEXT
	bannerText.TextColor3 = color
	bannerFrom.TextColor3 = color
	bannerText.Text = text
	bannerText.TextSize = if utf8.len(text) and utf8.len(text) :: number > 34 then 22 else 32
	bannerFrom.Text = from or ""
	banner.Visible = true
	bannerId += 1
	local id = bannerId
	task.delay(4, function()
		if bannerId == id then
			banner.Visible = false
		end
	end)
end

-------------------------------------------------------------------- עידוד
local function cheer()
	local character = player.Character
	local animate = character and character:FindFirstChild("Animate")
	local emote = animate and animate:FindFirstChild("PlayEmote")
	if emote and emote:IsA("BindableFunction") then
		task.spawn(function()
			pcall(emote.Invoke, emote, "cheer")
		end)
	end
end
local function jumpAlong()
	task.spawn(function()
		for _ = 1, 5 do
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Jump = true
			end
			task.wait(0.8)
		end
	end)
end

-- שיר: קצב תופים אצל כל שחקן, והמילים מתחלפות בכרזה
local drumSound = make("Sound", { Name = "SongDrum", SoundId = "rbxasset://sounds/bass.wav" }, SoundService)
local songRun = 0
local function playSong(data: any)
	songRun += 1
	local run = songRun
	local from = "🎵 " .. data.Name
	if #data.Lines == 0 then
		showBanner(Config.Clubs[data.Club].Name, from, data.Club)
	end
	local mine = data.Club == player:GetAttribute("Club")
	local done = false
	if data.Beat then
		task.spawn(function()
			local i = 0
			while songRun == run and not done do
				local hit = string.sub(data.Beat, i % #data.Beat + 1, i % #data.Beat + 1)
				if hit ~= "-" then
					drumSound.PlaybackSpeed = if hit == "x" then 1 else 1.7
					drumSound.Volume = if hit == "x" then 1.4 else 0.8
					drumSound:Play()
				end
				i += 1
				task.wait(0.2)
			end
		end)
	end
	task.spawn(function()
		for _ = 1, 2 do
			for n, text in data.Lines do
				if songRun ~= run then
					return
				end
				showBanner(text, from, data.Club)
				if mine and n % 2 == 1 then
					cheer()
				end
				task.wait(Config.LineSeconds)
			end
		end
		done = true
	end)
end

NoticeEvent.OnClientEvent:Connect(function(data: any)
	if data.Kind == "song" then
		playSong(data)
		return
	elseif data.Kind == "songStop" then
		songRun += 1
		return
	end
	if data.Kind == "chant" then
		showBanner(data.Text, "📢 " .. data.From, data.Club)
		if data.Club == player:GetAttribute("Club") then
			if data.Jump then
				jumpAlong()
			elseif data.Cheer then
				cheer()
			end
		end
	else
		showBanner(data.Text, nil, data.Club)
		if waiting then
			waiting = false
			status.Text = data.Text
		end
	end
end)

-- מה שמחזיק המיקרופון כותב בצ'אט (אחרי הסינון של רובלוקס) מופיע לכולם בגדול
TextChatService.MessageReceived:Connect(function(message: TextChatMessage)
	local source = message.TextSource
	local sender = source and Players:GetPlayerByUserId(source.UserId)
	if sender and sender:GetAttribute("MicOn") and message.Status == Enum.TextChatMessageStatus.Success then
		showBanner(message.Text, "📢 " .. sender.DisplayName, sender:GetAttribute("Club") :: string)
	end
end)

-------------------------------------------------------------------- כפתורי צד
local side = make("Frame", {
	Name = "Side",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(136, 156),
	BackgroundTransparency = 1,
}, hud)
fit(side, 1000, 560)
local cheerButton = button(side, "עידוד", 0, 0, 136, 46, BUTTON)
local switchButton = button(side, "החלף קבוצה", 0, 54, 136, 46, BUTTON, nil, 18)
local adminButton = button(side, "אדמין", 0, 108, 136, 46, ACCENT)
cheerButton.Activated:Connect(cheer)
switchButton.Activated:Connect(function()
	openMenu(true)
end)

-------------------------------------------------------------------- לוח מיקרופון
local micPanel = make("Frame", {
	Name = "MicPanel",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.4, 0),
	Size = UDim2.fromOffset(200, 54 + #Config.Chants * 46),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Visible = false,
}, hud)
round(micPanel, 14)
fit(micPanel, 1000, 640)
label(micPanel, "מיקרופון פועל", 10, 8, 180, 34, 20, TEXT, true)
for i, chant in Config.Chants do
	local b = button(micPanel, chant.Label, 10, 46 + (i - 1) * 46, 180, 40, BUTTON, nil, 17)
	b.Activated:Connect(function()
		ChantEvent:FireServer(i)
	end)
end

-------------------------------------------------------------------- לוח אדמין
local admin = make("Frame", {
	Name = "Admin",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(700, 440),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
}, hud)
round(admin, 16)
fit(admin, 760, 500)
label(admin, "לוח אדמין", 200, 12, 300, 40, 28, TEXT, true)
local closeAdmin = button(admin, "X", 16, 12, 44, 40, BUTTON)
label(admin, "1. למי?", 460, 62, 220, 28, 20, MUTED)
label(admin, "2. מה לתת?", 20, 62, 420, 28, 20, MUTED)

local target: string | number = "all"
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(460, 96),
	Size = UDim2.fromOffset(220, 326),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, admin)
round(list, 10)
local targetButtons: { [any]: TextButton } = {}
local function paint()
	for key, b in targetButtons do
		b.BackgroundColor3 = if key == target then ACCENT else BUTTON
	end
end
local function refreshTargets()
	for _, b in targetButtons do
		b:Destroy()
	end
	table.clear(targetButtons)
	local rows: { { Key: any, Text: string } } = { { Key = "all", Text = "כולם" } }
	for _, id in Config.ClubOrder do
		table.insert(rows, { Key = id, Text = Config.Clubs[id].Name })
	end
	for _, p in Players:GetPlayers() do
		table.insert(rows, { Key = p.UserId, Text = p.DisplayName })
	end
	local found = false
	for i, row in rows do
		local b = button(list, row.Text, 8, 8 + (i - 1) * 44, 196, 38, BUTTON, nil, 17)
		targetButtons[row.Key] = b
		found = found or row.Key == target
		b.Activated:Connect(function()
			target = row.Key
			paint()
		end)
	end
	if not found then
		target = "all"
	end
	paint()
end
Players.PlayerAdded:Connect(refreshTargets)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshTargets)
end)

for i, item in Config.Items do
	local col, row = (i - 1) % 2, (i - 1) // 2
	local b = button(admin, item.Label, 236 - col * 216, 96 + row * 60, 204, 52, BUTTON, nil, 22)
	b.Activated:Connect(function()
		AdminEvent:FireServer("give", target, item.Id)
	end)
end
local tifoButton = button(admin, "תפאורה: הרם / הורד", 236, 284, 204, 58, ACCENT, nil, 18)
tifoButton.Activated:Connect(function()
	AdminEvent:FireServer("tifo", target)
end)
local songsButton = button(admin, "שירים", 20, 284, 204, 58, ACCENT, nil, 21)

-- עמוד השירים נפתח מעל כל הלוח
local songPage = box(admin, 0, 0, 700, 440, PANEL)
songPage.Name = "Songs"
songPage.ZIndex = 5
songPage.Visible = false
songPage.Active = true
round(songPage, 16)
label(songPage, "שירים", 200, 12, 300, 40, 28, TEXT, true)
local songBack = button(songPage, "חזרה", 16, 12, 90, 40, BUTTON, nil, 18)
local songClub: string = Config.ClubOrder[1]
local songButtons: { TextButton } = {}
local clubTabs: { [string]: TextButton } = {}
local function showSongs(clubId: string)
	songClub = clubId
	for id, tab in clubTabs do
		tab.BackgroundTransparency = if id == clubId then 0 else 0.65
		tab.TextColor3 = if id == clubId then Config.Clubs[id].OnPrimary else TEXT
	end
	for _, b in songButtons do
		b:Destroy()
	end
	table.clear(songButtons)
	for i, song in Config.Songs[clubId] do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local b = button(songPage, song.Name, 356 - col * 336, 142 + row * 64, 324, 56, BUTTON, nil, 22)
		table.insert(songButtons, b)
		b.Activated:Connect(function()
			AdminEvent:FireServer("song", clubId, i)
		end)
	end
end
for i, id in Config.ClubOrder do
	local club = Config.Clubs[id]
	local tab = button(songPage, club.Name, 20 + (3 - i) * 224, 72, 212, 50, club.Primary, club.OnPrimary, 20)
	clubTabs[id] = tab
	tab.Activated:Connect(function()
		showSongs(id)
	end)
end
label(songPage, "שיר אחר לפי מספר (Sound ID) מרובלוקס:", 20, 278, 660, 26, 18, MUTED)
local idBox = make("TextBox", {
	Name = "SoundId",
	Position = UDim2.fromOffset(236, 310),
	Size = UDim2.fromOffset(444, 48),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "לדוגמה: 1234567890",
	PlaceholderColor3 = MUTED,
	TextColor3 = TEXT,
	TextSize = 20,
	ClearTextOnFocus = false,
	Font = Enum.Font.GothamMedium,
}, songPage)
round(idBox, 10)
button(songPage, "נגן מספר", 20, 310, 204, 48, ACCENT).Activated:Connect(function()
	AdminEvent:FireServer("songId", songClub, tonumber((string.gsub(idBox.Text, "%D", ""))))
end)
button(songPage, "עצור שיר", 20, 372, 660, 48, Color3.fromRGB(150, 44, 52)).Activated:Connect(function()
	AdminEvent:FireServer("stopSong")
end)
songsButton.Activated:Connect(function()
	showSongs(if Config.Clubs[target] then target :: string else songClub)
	songPage.Visible = true
end)
songBack.Activated:Connect(function()
	songPage.Visible = false
end)

local lightButton = button(admin, "הדלק אבוקות", 236, 352, 204, 60, Color3.fromRGB(214, 84, 28), nil, 21)
lightButton.Activated:Connect(function()
	AdminEvent:FireServer("light", target)
end)
local clearButton = button(admin, "אסוף ציוד", 20, 352, 204, 60, Color3.fromRGB(96, 40, 48), nil, 21)
clearButton.Activated:Connect(function()
	AdminEvent:FireServer("clear", target)
end)
adminButton.Activated:Connect(function()
	refreshTargets()
	admin.Visible = not admin.Visible
end)
closeAdmin.Activated:Connect(function()
	admin.Visible = false
end)

-------------------------------------------------------------------- סנכרון מצב
-- הכניסה לעמדת הארגון פתוחה רק לארגון של אותה קבוצה
local function updateDoor(door: Instance)
	(door :: BasePart).CanCollide = not (player:GetAttribute("Role") == "Org" and player:GetAttribute("Club") == door:GetAttribute("Club"))
end
local function refresh()
	adminButton.Visible = player:GetAttribute("IsAdmin") == true
	micPanel.Visible = player:GetAttribute("MicOn") == true
	for _, door in CollectionService:GetTagged("OrganizerDoor") do
		updateDoor(door)
	end
end
player.AttributeChanged:Connect(refresh)
CollectionService:GetInstanceAddedSignal("OrganizerDoor"):Connect(updateDoor)
refresh()

local function onCharacter(character: Model)
	waiting = false
	openMenu(false)
	hud.Enabled = true
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = character:WaitForChild("Humanoid") :: Humanoid
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
else
	openMenu(true)
end

local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	rescale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()
