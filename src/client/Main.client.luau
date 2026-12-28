--!strict
-- תפריט כניסה, כפתורי משחק, לוח מיקרופון ולוח אדמין
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TextChatService = game:GetService("TextChatService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local Art = require(ReplicatedStorage:WaitForChild("Art")) :: any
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
label(clubPage, "איזו קבוצה אתה רוצה להיות?", 0, 0, 960, 46, 40, TEXT, true)
label(clubPage, "אצטדיון סמי עופר · ליגת העל 2026/27", 0, 46, 960, 28, 20, MUTED)

local closeMenu = button(clubPage, "חזרה למשחק", 380, 496, 200, 42, BUTTON)
closeMenu.Visible = false

local chosen: string = Config.ClubOrder[1]
local waiting = false
local roleTitle = label(rolePage, "", 0, 116, 960, 50, 42, TEXT, true)
local emblemSlot = box(rolePage, 422, 0, 116, 116, INK)
emblemSlot.BackgroundTransparency = 1
local status = label(rolePage, "", 0, 452, 960, 34, 22, MUTED)

local function roleCard(x: number, title: string, lines: string): (TextLabel, TextButton)
	local card = box(rolePage, x, 176, 380, 270, PANEL)
	round(card, 16)
	local head = label(card, title, 20, 22, 340, 44, 34, TEXT, true)
	label(card, lines, 24, 76, 332, 110, 21, MUTED)
	return head, button(card, "כניסה", 40, 196, 300, 56, ACCENT, nil, 26)
end
local orgTitle, orgButton = roleCard(80, "ארגון", "עמדה מול היציע, מיקרופון, דגלים ומדים. מחלק ציוד לאוהדים ומפעיל תפאורה ושירים")
local _, fanButton = roleCard(500, "אוהד", "מקום ביציע של הקבוצה עם צעיף. ציוד נוסף מקבלים מהארגון או מהאדמין")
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
	orgTitle.Text = if Config.OrgNames[clubId] then club.Org else "ארגון"
	for _, old in emblemSlot:GetChildren() do
		old:Destroy()
	end
	Art.emblem(emblemSlot, club, Config.Logos[clubId], 0, 0, 116, Config.LogoCrop[clubId])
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
	-- מימין לשמאל, חמש בשורה
	local col, row = (i - 1) % 5, (i - 1) // 5
	local card = make("TextButton", {
		Name = id,
		Position = UDim2.fromOffset((4 - col) * 194 - row // 2 * 97, 84 + row * 137),
		Size = UDim2.fromOffset(184, 129),
		BackgroundColor3 = club.Primary,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, clubPage)
	round(card, 14)
	Art.emblem(card, club, Config.Logos[id], 48, 6, 88, Config.LogoCrop[id])
	label(card, club.Name, 4, 96, 176, 30, 19, club.OnPrimary, true)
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
	elseif data.Kind == "mosaic" then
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
	Size = UDim2.fromOffset(700, 460),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
}, hud)
round(admin, 16)
fit(admin, 760, 500)
local adminTitle = label(admin, "לוח אדמין", 200, 12, 300, 40, 28, TEXT, true)
local closeAdmin = button(admin, "X", 16, 12, 44, 40, BUTTON)
label(admin, "1. למי?", 460, 62, 220, 28, 20, MUTED)
label(admin, "2. מה לתת?", 20, 62, 420, 28, 20, MUTED)

local function isAdmin(): boolean
	return player:GetAttribute("IsAdmin") == true
end
local target: string | number = "all"
local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(460, 96),
	Size = UDim2.fromOffset(220, 346),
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
	local rows: { { Key: any, Text: string } } = {}
	local own = player:GetAttribute("Club")
	if isAdmin() then
		table.insert(rows, { Key = "all", Text = "כולם" })
	end
	-- איש ארגון רואה רק את הקבוצה שלו
	for _, id in Config.ClubOrder do
		if isAdmin() or id == own then
			table.insert(rows, { Key = id, Text = Config.Clubs[id].Name })
		end
	end
	for _, p in Players:GetPlayers() do
		if isAdmin() or p:GetAttribute("Club") == own then
			table.insert(rows, { Key = p.UserId, Text = p.DisplayName })
		end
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
		target = rows[1] and rows[1].Key or "all"
	end
	paint()
end
Players.PlayerAdded:Connect(refreshTargets)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshTargets)
end)

local FIRE = Color3.fromRGB(214, 84, 28)
local COLLECT = Color3.fromRGB(96, 40, 48)
local function send(action: string, item: any?)
	return function()
		AdminEvent:FireServer(action, target, item)
	end
end
for i, item in Config.Items do -- הפריט השביעי יושב ליד "הכול ביחד"
	local col, row = (i - 1) % 2, (i - 1) // 2
	button(admin, item.Label, 236 - col * 216, 96 + row * 50, 204, 44, BUTTON).Activated:Connect(send("give", item.Id))
end
button(admin, "הכול ביחד", 20, 246, 204, 44, Color3.fromRGB(30, 132, 84)).Activated:Connect(send("give", "All"))
button(admin, "תפאורה: הרם / הורד", 236, 298, 204, 44, ACCENT, nil, 17).Activated:Connect(send("tifo"))
button(admin, "פסיפס ביציע", 20, 298, 204, 44, ACCENT).Activated:Connect(send("mosaic"))
local songsButton = button(admin, "שירים", 236, 348, 204, 44, ACCENT)
local matchButton = button(admin, "משחק", 20, 348, 204, 44, ACCENT)
button(admin, "הדלק אבוקות", 236, 398, 204, 44, FIRE).Activated:Connect(send("light"))
button(admin, "אסוף ציוד", 20, 398, 204, 44, COLLECT).Activated:Connect(send("clear"))

-- לוח של כל 14 הקבוצות, לשירים ולמשחק
local function clubGrid(parent: Instance, y: number, pick: (string) -> ()): { [string]: TextButton }
	local tabs: { [string]: TextButton } = {}
	for i, id in Config.ClubOrder do
		local club = Config.Clubs[id]
		local col, row = (i - 1) % 7, (i - 1) // 7
		local tab = button(parent, club.Short, 20 + (6 - col) * 95, y + row * 46, 90, 40, club.Primary, club.OnPrimary, 15)
		tabs[id] = tab
		tab.Activated:Connect(function()
			pick(id)
		end)
	end
	return tabs
end
local function page(name: string, title: string): Frame
	local f = box(admin, 0, 0, 700, 460, PANEL)
	f.Name = name
	f.ZIndex = 5
	f.Visible = false
	f.Active = true
	round(f, 16)
	label(f, title, 200, 12, 300, 40, 28, TEXT, true)
	button(f, "חזרה", 16, 12, 90, 40, BUTTON, nil, 18).Activated:Connect(function()
		f.Visible = false
	end)
	return f
end

-- עמוד השירים נפתח מעל כל הלוח
local songPage = page("Songs", "שירים")
local songClub: string = Config.ClubOrder[1]
local songButtons: { TextButton } = {}
local clubTabs: { [string]: TextButton } = {}
local realButton = button(songPage, "", 20, 224, 660, 46, Color3.fromRGB(30, 132, 84), nil, 20)
local function showReal()
	local id = ReplicatedStorage:GetAttribute("Song_" .. songClub) :: number?
	local name = Config.Clubs[songClub].Known or "שיר הקבוצה"
	local ready = id ~= nil and id ~= 0
	realButton.Text = if ready then "שיר אמיתי: " .. name else "שיר אמיתי: " .. name .. " (חסר מספר)"
	realButton.BackgroundColor3 = if ready then Color3.fromRGB(30, 132, 84) else BUTTON
end
realButton.Activated:Connect(function()
	AdminEvent:FireServer("realSong", songClub)
end)
ReplicatedStorage.AttributeChanged:Connect(showReal)
for i, music in Config.Music do
	button(songPage, music.Name, 685 - i * 133, 278, 128, 42, BUTTON, nil, 17).Activated:Connect(function()
		AdminEvent:FireServer("music", songClub, i)
	end)
end
local function showSongs(clubId: string)
	songClub = clubId
	for id, tab in clubTabs do
		tab.BackgroundTransparency = if id == clubId then 0 else 0.65
		tab.TextColor3 = if id == clubId then Config.Clubs[id].OnPrimary else TEXT
	end
	showReal()
	for _, b in songButtons do
		b:Destroy()
	end
	table.clear(songButtons)
	for i, song in Config.Clubs[clubId].Songs do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local b = button(songPage, song.Name, 356 - col * 336, 162 + row * 64, 324, 56, BUTTON, nil, 22)
		table.insert(songButtons, b)
		b.Activated:Connect(function()
			AdminEvent:FireServer("song", clubId, i)
		end)
	end
end
clubTabs = clubGrid(songPage, 62, function(id)
	if isAdmin() or id == player:GetAttribute("Club") then
		showSongs(id)
	end
end)
local idBox = make("TextBox", {
	Name = "SoundId",
	Position = UDim2.fromOffset(316, 330),
	Size = UDim2.fromOffset(364, 48),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "מספר שיר מרובלוקס",
	PlaceholderColor3 = MUTED,
	TextColor3 = TEXT,
	TextSize = 20,
	ClearTextOnFocus = false,
	Font = Enum.Font.GothamMedium,
}, songPage)
round(idBox, 10)
local idPlay = button(songPage, "נגן מספר", 168, 330, 140, 48, ACCENT, nil, 18)
local idSave = button(songPage, "שמור לקבוצה", 20, 330, 140, 48, ACCENT, nil, 18)
idSave.Activated:Connect(function()
	AdminEvent:FireServer("saveSong", songClub, tonumber((string.gsub(idBox.Text, "%D", ""))))
end)
idPlay.Activated:Connect(function()
	AdminEvent:FireServer("songId", songClub, tonumber((string.gsub(idBox.Text, "%D", ""))))
end)
button(songPage, "עצור שיר", 20, 392, 660, 48, Color3.fromRGB(150, 44, 52)).Activated:Connect(function()
	AdminEvent:FireServer("stopSong", songClub)
end)
songsButton.Activated:Connect(function()
	local own = player:GetAttribute("Club") :: string?
	showSongs(if Config.Clubs[target] then target :: string elseif not isAdmin() and own then own else songClub)
	idSave.Visible = isAdmin()
	idBox.Visible = isAdmin()
	idPlay.Visible = isAdmin()
	songPage.Visible = true
end)

-- עמוד המשחק: לחיצה ראשונה מארחת, שנייה אורחת
local matchPage = page("Match", "משחק")
label(matchPage, "בוחרים מארחת ואז אורחת", 20, 62, 660, 28, 20, MUTED)
local pair: { string } = {}
local versus = label(matchPage, "", 20, 210, 660, 60, 32, TEXT, true)
local matchTabs: { [string]: TextButton } = {}
local function paintMatch()
	for id, tab in matchTabs do
		tab.BackgroundTransparency = if #pair == 0 or table.find(pair, id) then 0 else 0.65
		tab.TextColor3 = if #pair == 0 or table.find(pair, id) then Config.Clubs[id].OnPrimary else TEXT
	end
	local home = if pair[1] then Config.Clubs[pair[1]].Name else "?"
	local away = if pair[2] then Config.Clubs[pair[2]].Name else "?"
	versus.Text = home .. " נגד " .. away
end
matchTabs = clubGrid(matchPage, 100, function(id)
	if #pair == 2 then
		pair = {}
	end
	if pair[1] ~= id then
		table.insert(pair, id)
	end
	paintMatch()
end)
label(matchPage, "המארחת תוקפת את השער המזרחי (מול באר שבע ובית\"ר)", 20, 274, 660, 28, 18, MUTED)
button(matchPage, "התחל משחק", 356, 326, 324, 60, Color3.fromRGB(30, 132, 84), nil, 24).Activated:Connect(function()
	AdminEvent:FireServer("match", pair[1], pair[2])
	admin.Visible = false
end)
button(matchPage, "סיים משחק", 20, 326, 324, 60, COLLECT, nil, 24).Activated:Connect(function()
	AdminEvent:FireServer("endMatch")
end)
matchButton.Activated:Connect(function()
	paintMatch()
	matchPage.Visible = true
end)

adminButton.Activated:Connect(function()
	songPage.Visible = false
	matchPage.Visible = false
	matchButton.Visible = isAdmin()
	adminTitle.Text = if isAdmin() then "לוח אדמין" else "לוח ארגון"
	refreshTargets()
	admin.Visible = not admin.Visible
end)
closeAdmin.Activated:Connect(function()
	admin.Visible = false
end)

-------------------------------------------------------------------- מדבקות
local StickerEvent = Remotes:WaitForChild("Sticker") :: RemoteEvent
local function watchTool(child: Instance)
	if child:IsA("Tool") and child:GetAttribute("Item") == "Sticker" and not child:GetAttribute("Bound") then
		child:SetAttribute("Bound", true)
		child.Activated:Connect(function()
			StickerEvent:FireServer(player:GetMouse().Hit.Position)
		end)
	end
end

-------------------------------------------------------------------- סנכרון מצב
-- הכניסה לעמדת הארגון פתוחה רק לארגון של אותה קבוצה
local function updateDoor(door: Instance)
	(door :: BasePart).CanCollide = not (player:GetAttribute("Role") == "Org" and player:GetAttribute("Club") == door:GetAttribute("Club"))
end
local function refresh()
	local org = player:GetAttribute("Role") == "Org"
	adminButton.Visible = isAdmin() or org
	adminButton.Text = if isAdmin() then "אדמין" else "ארגון"
	if not adminButton.Visible then
		admin.Visible = false
	end
	micPanel.Visible = player:GetAttribute("MicOn") == true
	for _, door in CollectionService:GetTagged("OrganizerDoor") do
		updateDoor(door)
	end
end
player.AttributeChanged:Connect(refresh)
CollectionService:GetInstanceAddedSignal("OrganizerDoor"):Connect(updateDoor)
refresh()

local function onCharacter(character: Model)
	character.ChildAdded:Connect(watchTool)
	for _, child in character:GetChildren() do
		watchTool(child)
	end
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
