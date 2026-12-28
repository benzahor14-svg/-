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
local CodeEvent = Remotes:WaitForChild("Code") :: RemoteEvent
local ScopeEvent = Remotes:WaitForChild("MicScope") :: RemoteEvent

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
-- מימין רשת הקבוצות, משמאל כרטיס הקבוצה שנבחרה עם שתי כניסות: יציע או ארגון
local menu = screen("Menu", 10)
local shade = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
}, menu)
make("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(8, 16, 34)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.4, 0.2), NumberSequenceKeypoint.new(1, 0.1) }),
}, shade)
local canvas = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1120, 620),
	BackgroundTransparency = 1,
}, shade)
fit(canvas, 1170, 660)

local GOLD = Color3.fromRGB(226, 184, 104)
local clubPage = make("Frame", { Name = "ClubPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, canvas)
label(clubPage, "איזו קבוצה אתה רוצה להיות?", 400, 0, 720, 46, 38, TEXT, true)
label(clubPage, "אצטדיון סמי עופר, ליגת העל 2026/27", 400, 46, 720, 26, 19, GOLD)

local chosen: string = Config.ClubOrder[1]
local waiting = false

-- כרטיס הקבוצה
local info = box(clubPage, 0, 0, 380, 620, PANEL)
info.Name = "Info"
info.ClipsDescendants = true
round(info, 18)
local infoTop = box(info, 0, 0, 380, 236, PANEL)
round(infoTop, 18)
local stripe = box(info, 0, 218, 380, 18, PANEL)
local emblemSlot = box(info, 105, 18, 170, 170, INK)
emblemSlot.BackgroundTransparency = 1
local clubTitle = label(info, "", 10, 244, 360, 42, 32, TEXT, true)
local orgName = label(info, "", 10, 286, 360, 26, 19, GOLD, true)
local function stat(x: number, title: string): TextLabel
	local f = box(info, x, 324, 108, 62, INK)
	round(f, 10)
	label(f, title, 0, 36, 108, 22, 15, MUTED)
	return label(f, "", 0, 6, 108, 32, 24, TEXT, true)
end
local fansNow = stat(252, "ביציע עכשיו")
local orgNow = stat(136, "בארגון")
local standNow = stat(20, "יציע")
local fanButton = button(info, "כניסה ליציע", 20, 400, 340, 58, ACCENT, nil, 25)
label(info, "צעיף, מקום ביציע ודוכן עם דגל וחולצה", 10, 459, 360, 22, 15, MUTED)
local orgButton = button(info, "כניסה לארגון", 20, 488, 340, 58, ACCENT, nil, 25)
label(info, "מיקרופון, דגלים, תפאורה ושירים", 10, 547, 360, 22, 15, MUTED)
local status = label(info, "", 10, 572, 360, 40, 17, TEXT)
local SIDE_NAMES = { West = "מערבי", East = "מזרחי", North = "צפוני", South = "דרומי" }

local function members(clubId: string, role: string): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Club") == clubId and p:GetAttribute("Role") == role then
			n += 1
		end
	end
	return n
end

local cards: { [string]: { Stroke: any, Count: TextLabel } } = {}
local function updateCounts()
	for id, card in cards do
		local n = members(id, "Fan") + members(id, "Org")
		card.Count.Text = tostring(n)
		card.Count.Visible = n > 0
	end
	local orgs = members(chosen, "Org")
	fansNow.Text = tostring(members(chosen, "Fan"))
	orgNow.Text = orgs .. "/" .. Config.MaxOrganizers
	local mine = player:GetAttribute("Club") == chosen and player:GetAttribute("Role") == "Org"
	orgButton.Text = if orgs >= Config.MaxOrganizers and not mine then "הארגון מלא" else "כניסה לארגון"
end
local function selectClub(clubId: string)
	chosen = clubId
	local club = Config.Clubs[clubId]
	clubTitle.Text = club.Name
	orgName.Text = club.Org
	infoTop.BackgroundColor3 = club.Primary
	stripe.BackgroundColor3 = club.Secondary
	for _, old in emblemSlot:GetChildren() do
		old:Destroy()
	end
	Art.emblem(emblemSlot, club, Config.Logos[clubId], 0, 0, 170, Config.LogoCrop[clubId])
	for _, b in { orgButton, fanButton } do
		b.BackgroundColor3 = club.Primary
		b.TextColor3 = club.OnPrimary
	end
	for sideName, ids in Config.Sections do
		if table.find(ids, clubId) then
			standNow.Text = SIDE_NAMES[sideName]
		end
	end
	status.Text = ""
	for id, card in cards do
		card.Stroke.Transparency = if id == clubId then 0 else 1
	end
	updateCounts()
end

-- מימין לשמאל, חמש בשורה. המקום ה-15 הוא בחירה אקראית
local function cardAt(i: number, name: string, color: Color3): TextButton
	local col, row = (i - 1) % 5, (i - 1) // 5
	local card = make("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(400 + (4 - col) * 145, 88 + row * 179),
		Size = UDim2.fromOffset(137, 171),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, clubPage)
	round(card, 14)
	return card
end
for i, id in Config.ClubOrder do
	local club = Config.Clubs[id]
	local card = cardAt(i, id, PANEL)
	local top = box(card, 0, 0, 137, 128, club.Primary)
	round(top, 14)
	box(card, 0, 114, 137, 14, club.Secondary)
	Art.emblem(card, club, Config.Logos[id], 18, 7, 101, Config.LogoCrop[id])
	label(card, club.Name, 2, 130, 133, 40, 17, TEXT, true)
	local stroke = make("UIStroke", { Color = GOLD, Thickness = 4, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	local count = label(card, "0", 6, 6, 26, 26, 15, TEXT, true)
	count.BackgroundColor3 = INK
	count.BackgroundTransparency = 0.15
	round(count, 13)
	cards[id] = { Stroke = stroke, Count = count }
	card.Activated:Connect(function()
		selectClub(id)
	end)
end
local lucky = cardAt(#Config.ClubOrder + 1, "Random", BUTTON)
label(lucky, "?", 0, 14, 137, 100, 84, GOLD, true)
label(lucky, "הפתעה", 2, 130, 133, 40, 19, TEXT, true)
lucky.Activated:Connect(function()
	selectClub(Config.ClubOrder[math.random(#Config.ClubOrder)])
end)
selectClub(chosen)
local closeMenu = button(clubPage, "חזרה למשחק", 400, 12, 124, 42, BUTTON, nil, 17)
closeMenu.Visible = false

local menuOpen = true
local function openMenu(open: boolean)
	menuOpen = open
	menu.Enabled = open
	closeMenu.Visible = player.Character ~= nil
	if open then
		updateCounts()
	end
end
closeMenu.Activated:Connect(function()
	openMenu(false)
end)
task.spawn(function() -- מספר השחקנים מתעדכן כל עוד התפריט פתוח
	while true do
		task.wait(1.5)
		if menuOpen then
			updateCounts()
		end
	end
end)
local attempt = 0
local function choose(role: string)
	if waiting then
		return
	end
	waiting = true
	attempt += 1
	local id = attempt
	status.Text = "נכנסים לאצטדיון..."
	ChooseEvent:FireServer(chosen, role)
	task.delay(8, function()
		if waiting and attempt == id then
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
-- מרחפת מעל הדשא ומסתכלת על היציע של הקבוצה שנבחרה
local stands: { [string]: Vector3 } = {}
local look = Vector3.new(0, 45, 200)
RunService.RenderStepped:Connect(function(dt: number)
	if player.Character then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if not stands[chosen] then
		for _, tifo in CollectionService:GetTagged("Tifo") do
			stands[tifo:GetAttribute("Club") :: string] = (tifo :: BasePart).Position
		end
	end
	local goal = stands[chosen]
	if goal then
		look = look:Lerp(Vector3.new(goal.X, 48, goal.Z), math.min(1, dt * 2.5))
	end
	local a = os.clock() * 0.15
	-- המטרה מוזזת כך שהיציע נראה מימין לכרטיס
	local eye = Vector3.new(look.X * -0.12 + math.cos(a) * 14, 40 + math.sin(a) * 5, look.Z * -0.12 + math.sin(a) * 14)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(eye, look)
end)

-------------------------------------------------------------------- כרזה עליונה
local hud = screen("HUD", 5)
hud.Enabled = false
local banner = make("Frame", {
	Name = "Banner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 78),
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
	elseif data.Kind == "mosaic" or data.Kind == "party" then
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

local tickerRun = 0
local function setTicker(text: string)
	for _, l in CollectionService:GetTagged("BoardLabel") do
		if l:GetAttribute("Field") == "Ticker" then
			(l :: TextLabel).Text = text
		end
	end
end
-- מה שמחזיק המיקרופון כותב בצ'אט (אחרי הסינון של רובלוקס) מופיע לכולם בגדול
TextChatService.MessageReceived:Connect(function(message: TextChatMessage)
	local source = message.TextSource
	local sender = source and Players:GetPlayerByUserId(source.UserId)
	if sender and sender:GetAttribute("MicOn") and message.Status == Enum.TextChatMessageStatus.Success then
		showBanner(message.Text, "📢 " .. sender.DisplayName, sender:GetAttribute("Club") :: string)
		-- וגם על מסכי הענק
		tickerRun += 1
		local run = tickerRun
		setTicker(sender.DisplayName .. ": " .. message.Text)
		task.delay(8, function()
			if tickerRun == run then
				setTicker("")
			end
		end)
	end
end)

-------------------------------------------------------------------- כפתורי צד
local side = make("Frame", {
	Name = "Side",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.45, 0),
	Size = UDim2.fromOffset(136, 318),
	BackgroundTransparency = 1,
}, hud)
fit(side, 1000, 560)
local cheerButton = button(side, "עידוד", 0, 0, 136, 46, BUTTON)
local switchButton = button(side, "החלף קבוצה", 0, 54, 136, 46, BUTTON, nil, 18)
local sitButton = button(side, "שב / קום", 0, 108, 136, 46, BUTTON, nil, 18)
local qualityButton = button(side, "", 0, 162, 136, 46, BUTTON, nil, 16)
local codeButton = button(side, "קוד אדמין", 0, 216, 136, 46, BUTTON, nil, 18)
local adminButton = button(side, "אדמין", 0, 216, 136, 46, ACCENT)
sitButton.Activated:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = not humanoid.Sit
	end
end)
-- איכות נמוכה מורידה את המושבים הבודדים והקהל, בשביל טלפון או מחשב חלש
local QUALITY = { "איכות: נמוכה", "איכות: בינונית", "איכות: גבוהה" }
local function showQuality()
	qualityButton.Text = QUALITY[player:GetAttribute("Quality") :: number? or 3]
end
qualityButton.Activated:Connect(function()
	player:SetAttribute("Quality", (player:GetAttribute("Quality") :: number? or 3) % 3 + 1)
end)
cheerButton.Activated:Connect(cheer)
switchButton.Activated:Connect(function()
	openMenu(true)
end)

-------------------------------------------------------------------- לוח מיקרופון
local micPanel = make("Frame", {
	Name = "MicPanel",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.45, 0),
	Size = UDim2.fromOffset(220, 166 + #Config.Chants * 44),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Visible = false,
}, hud)
round(micPanel, 14)
fit(micPanel, 1000, 640)
label(micPanel, "מיקרופון", 10, 6, 200, 30, 21, TEXT, true)
local micStatus = label(micPanel, "", 10, 36, 200, 64, 16, MUTED)
micStatus.Name = "Status"
local scopeButton = button(micPanel, "", 10, 106, 200, 44, ACCENT, nil, 17)
scopeButton.Activated:Connect(function()
	ScopeEvent:FireServer(if player:GetAttribute("MicScope") == "all" then "club" else "all")
end)
for i, chant in Config.Chants do
	local b = button(micPanel, chant.Label, 10, 158 + (i - 1) * 44, 200, 38, BUTTON, nil, 17)
	b.Activated:Connect(function()
		ChantEvent:FireServer(i)
	end)
end
local function showMic()
	local all = player:GetAttribute("MicScope") == "all"
	scopeButton.Text = if all then "שומעים: כל האצטדיון" else "שומעים: רק היציע שלי"
	local input = player:FindFirstChildOfClass("AudioDeviceInput")
	if not input then
		micStatus.Text = "אין לך צ'אט קולי. כתוב בצ'אט וזה יופיע על המסכים"
		micStatus.TextColor3 = Color3.fromRGB(255, 196, 92)
	elseif input.Muted then
		micStatus.Text = "אתה מושתק. לחץ על סמל המיקרופון של רובלוקס למעלה"
		micStatus.TextColor3 = Color3.fromRGB(255, 196, 92)
	else
		micStatus.Text = if all then "דבר! כל האצטדיון שומע אותך" else "דבר! היציע שלך שומע אותך"
		micStatus.TextColor3 = Color3.fromRGB(112, 226, 140)
	end
end

-- מי מדבר עכשיו ברמקול: מופיע אצל כולם עם מד עוצמה חי
local live = make("Frame", {
	Name = "Live",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(360, 44),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	Visible = false,
}, hud)
round(live, 22)
fit(live, 1000, 560)
local liveDot = box(live, 330, 16, 12, 12, Color3.fromRGB(240, 60, 60))
round(liveDot, 6)
local liveText = label(live, "", 84, 0, 240, 44, 19, TEXT, true)
liveText.TextTruncate = Enum.TextTruncate.AtEnd
local bars: { Frame } = {}
for i = 1, 6 do
	bars[i] = box(live, 10 + i * 10, 20, 6, 4, Color3.fromRGB(112, 226, 140))
end
local speakerGlow: { [Instance]: Color3 } = {}
local function updateLive()
	local speaker: Player? = nil
	local level = 0
	local pa = workspace:FindFirstChild("PA")
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("MicOn") and (p:GetAttribute("MicScope") == "all" or p:GetAttribute("Club") == player:GetAttribute("Club")) then
			local chain = pa and pa:FindFirstChild("PA_" .. p.UserId)
			local analyzer = chain and chain:FindFirstChildOfClass("AudioAnalyzer")
			local loud = if analyzer then analyzer.RmsLevel else 0
			-- אם כמה מחזיקים מיקרופון, מציגים את מי שמדבר באמת
			if not speaker or loud > level then
				speaker = p
				level = loud
			end
		end
	end
	live.Visible = speaker ~= nil
	if speaker then
		liveText.Text = "ברמקול: " .. speaker.DisplayName
		local v = math.clamp(level * 6, 0, 1)
		for i, bar in bars do
			local h = 4 + 26 * v * (0.5 + 0.5 * math.abs(math.sin(os.clock() * 9 + i * 1.9)))
			bar.Size = UDim2.fromOffset(6, h)
			bar.Position = UDim2.fromOffset(10 + i * 10, 22 - h / 2)
		end
	end
	-- הרמקולים באצטדיון נדלקים כשמדברים
	local hot = speaker ~= nil and level > 0.02
	for _, part in CollectionService:GetTagged("SpeakerGlow") do
		local grill = part :: BasePart
		speakerGlow[grill] = speakerGlow[grill] or grill.Color
		local color = if hot then Color3.fromRGB(112, 226, 140) else speakerGlow[grill]
		if grill.Color ~= color then
			grill.Color = color
			grill.Material = if hot then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	if micPanel.Visible then
		showMic()
	end
end
task.spawn(function()
	while true do
		task.wait(0.1)
		updateLive()
	end
end)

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
	button(admin, item.Label, 236 - col * 216, 92 + row * 45, 204, 40, BUTTON).Activated:Connect(send("give", item.Id))
end
button(admin, "הכול ביחד", 20, 227, 204, 40, Color3.fromRGB(30, 132, 84)).Activated:Connect(send("give", "All"))
button(admin, "תפאורה: הרם / הורד", 236, 272, 204, 40, ACCENT, nil, 17).Activated:Connect(send("tifo"))
button(admin, "פסיפס ביציע", 20, 272, 204, 40, ACCENT).Activated:Connect(send("mosaic"))
local songsButton = button(admin, "שירים", 236, 317, 204, 40, ACCENT)
local matchButton = button(admin, "משחק", 20, 317, 204, 40, ACCENT)
button(admin, "הדלק אבוקות", 236, 362, 204, 40, FIRE).Activated:Connect(send("light"))
button(admin, "אסוף ציוד", 20, 362, 204, 40, COLLECT).Activated:Connect(send("clear"))
local volumeButton = button(admin, "", 236, 407, 204, 40, BUTTON, nil, 17)
volumeButton.Activated:Connect(send("volume"))
local function showVolume()
	local level = ReplicatedStorage:GetAttribute("PALevel") :: number? or Config.PADefault
	volumeButton.Text = "רמקול: " .. Config.PAVolumes[level].Label
end
showVolume()
ReplicatedStorage.AttributeChanged:Connect(showVolume)
local codesButton = button(admin, "קוד אדמינים", 20, 407, 204, 40, Color3.fromRGB(150, 110, 34), nil, 17)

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

-------------------------------------------------------------------- קוד אדמינים
-- אותו חלון משמש שחקן שמקליד קוד, ובעל המשחק שקובע קוד חדש
local codeBox = make("Frame", {
	Name = "Code",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.58),
	Size = UDim2.fromOffset(420, 250),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
	ZIndex = 20,
}, hud)
round(codeBox, 16)
fit(codeBox, 700, 420)
local codeTitle = label(codeBox, "", 60, 14, 300, 38, 26, TEXT, true)
local codeHelp = label(codeBox, "", 20, 54, 380, 48, 17, MUTED)
local codeInput = make("TextBox", {
	Name = "Input",
	Position = UDim2.fromOffset(20, 110),
	Size = UDim2.fromOffset(380, 54),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "הקוד",
	PlaceholderColor3 = MUTED,
	TextColor3 = TEXT,
	TextSize = 26,
	ClearTextOnFocus = false,
	Font = Enum.Font.GothamBold,
}, codeBox)
round(codeInput, 10)
local codeSend = button(codeBox, "", 20, 178, 380, 54, Color3.fromRGB(30, 132, 84), nil, 22)
button(codeBox, "X", 14, 12, 42, 38, BUTTON).Activated:Connect(function()
	codeBox.Visible = false
end)
local codeMode = "login"
local function openCode(mode: string)
	codeMode = mode
	codeInput.Text = ""
	codeTitle.Text = if mode == "set" then "קוד לאדמינים" else "כניסת אדמין"
	codeHelp.Text = if mode == "set"
		then "בחר קוד חדש, לפחות " .. Config.CodeMinLength .. " תווים. מי שיודע אותו נהיה אדמין"
		else "כתוב את הקוד שקיבלת מבעל המשחק"
	codeSend.Text = if mode == "set" then "שמור קוד" else "היכנס"
	codeBox.Visible = true
end
codeButton.Activated:Connect(function()
	openCode("login")
end)
codesButton.Activated:Connect(function()
	admin.Visible = false
	openCode("set")
end)
codeSend.Activated:Connect(function()
	CodeEvent:FireServer(codeMode, codeInput.Text)
	codeInput.Text = ""
	if codeMode == "set" then
		codeBox.Visible = false
	end
end)

adminButton.Activated:Connect(function()
	volumeButton.Visible = isAdmin()
	codesButton.Visible = player:GetAttribute("IsOwner") == true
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
	-- לארגון יש כבר כפתור משלו, אז כניסת הקוד יורדת שורה
	codeButton.Visible = not isAdmin()
	codeButton.Position = UDim2.fromOffset(0, if org then 270 else 216)
	if isAdmin() and codeMode == "login" then
		codeBox.Visible = false
	end
	showQuality()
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
player:SetAttribute("MenuReady", true)
