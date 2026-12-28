--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")

Players.CharacterAutoLoads = false -- הדמות נכנסת רק אחרי שבוחרים קבוצה

local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local Art = require(ReplicatedStorage:WaitForChild("Art")) :: any
local Gear = require(script.Parent:WaitForChild("Gear")) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChooseEvent = Remotes:WaitForChild("Choose") :: RemoteEvent
local ChantEvent = Remotes:WaitForChild("Chant") :: RemoteEvent
local AdminEvent = Remotes:WaitForChild("Admin") :: RemoteEvent
local StickerEvent = Remotes:WaitForChild("Sticker") :: RemoteEvent
local CodeEvent = Remotes:WaitForChild("Code") :: RemoteEvent
local ScopeEvent = Remotes:WaitForChild("MicScope") :: RemoteEvent
local NoticeEvent = Remotes:WaitForChild("Notice") :: RemoteEvent

type Items = { [string]: boolean }
local gifts: { [Player]: Items } = {} -- מה שהמנהל נתן; חוזר גם אחרי ריספאון
local busy: { [Player]: boolean } = {}
local lastAction: { [Player]: number } = {}
local lastChant: { [Player]: number } = {}

local TOOL_ORDER = { "Mic", "Flag", "BigFlag", "Flare", "Sign", "Sticker" }
local ORG_ITEMS: Items = { Sticker = true, Mic = true, Flag = true, BigFlag = true, Clothes = true }

local ALL_ITEMS = { "Clothes", "Flag", "BigFlag", "Flare", "Sign", "Sticker" } -- "הכול ביחד"
local validItem: Items = {}
for _, item in Config.Items do
	validItem[item.Id] = true
end

-------------------------------------------------------------------- עזר
local function notice(target: Player | "all", message: string, clubId: string?)
	local data = { Kind = "notice", Text = message, Club = clubId }
	if target == "all" then
		NoticeEvent:FireAllClients(data)
	else
		NoticeEvent:FireClient(target :: Player, data)
	end
end

local function checkOwner(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return (player :: any):GetRankInGroupAsync(game.CreatorId)
		end)
		return ok and rank == 255
	end
	return false
end

local function organizerCount(clubId: string, except: Player?): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p ~= except and p:GetAttribute("Club") == clubId and p:GetAttribute("Role") == "Org" then
			n += 1
		end
	end
	return n
end

local function listedAdmin(player: Player): boolean
	return table.find(Config.AdminUserIds, player.UserId) ~= nil or table.find(Config.AdminNames, player.Name) ~= nil
end

-------------------------------------------------------------------- מיקרופון
-- הקול של מחזיק המיקרופון עובר ניקוי, הגברה והד קל, ויוצא לכל האצטדיון (או רק מהרמקולים של היציע שלו):
-- AudioDeviceInput -> Equalizer -> Compressor -> Echo -> Limiter -> Fader -> פלט
local paFolder = Instance.new("Folder")
paFolder.Name = "PA"
paFolder.Parent = workspace
local paLevel = Config.PADefault
local micScope: { [Player]: string } = {}
local songSound = Instance.new("Sound")
songSound.Name = "ClubSong"
songSound.Volume = 0.8
songSound.Parent = SoundService

local function wire(from: Instance, to: Instance, parent: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = parent
end

local function talking(except: Player?): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p ~= except and p:GetAttribute("MicOn") and p:GetAttribute("MicScope") == "all" then
			n += 1
		end
	end
	return n
end
-- המוזיקה נחלשת כשמישהו מדבר, כדי שישמעו אותו
local function duck()
	local quiet = false
	for _, p in Players:GetPlayers() do
		quiet = quiet or p:GetAttribute("MicOn") == true
	end
	TweenService:Create(songSound, TweenInfo.new(0.5), { Volume = if quiet then 0.2 else 0.8 }):Play()
end

local function unplug(player: Player)
	local chain = paFolder:FindFirstChild("PA_" .. player.UserId)
	if chain then
		chain:Destroy()
	end
end

local function plug(player: Player)
	unplug(player)
	local input = player:FindFirstChildOfClass("AudioDeviceInput")
	if not input then
		return
	end
	pcall(function() -- שהמדבר לא ישמע את עצמו באיחור
		local device = input :: any
		device.AccessType = Enum.AccessModifierType.Deny
		device:SetUserIdAccessList({ player.UserId })
	end)
	local chain = Instance.new("Folder")
	chain.Name = "PA_" .. player.UserId
	local function node(class: string, props: { [string]: any }): Instance
		local n = Instance.new(class) :: any
		for k, v in props do
			n[k] = v
		end
		n.Parent = chain
		return n
	end
	local nodes = {
		input,
		node("AudioEqualizer", { MidRange = NumberRange.new(400, 4000), LowGain = -9, MidGain = 3, HighGain = 4 }),
		node("AudioCompressor", { Threshold = -32, Ratio = 4, Attack = 0.005, Release = 0.2, MakeupGain = 12 }),
		node("AudioEcho", { DelayTime = 0.21, Feedback = 0.12, DryLevel = 0, WetLevel = -17 }),
		node("AudioCompressor", { Name = "Limiter", Threshold = -6, Ratio = 20, Attack = 0.002, Release = 0.1, MakeupGain = 0 }),
		node("AudioFader", { Volume = Config.PAVolumes[paLevel].Volume }),
	}
	for i = 2, #nodes do
		wire(nodes[i - 1], nodes[i], chain)
	end
	local out = nodes[#nodes]
	wire(nodes[2], node("AudioAnalyzer", { SpectrumEnabled = false }), chain) -- הלקוח קורא ממנו את עוצמת הדיבור
	if player:GetAttribute("MicScope") == "all" then
		-- פלט בלי שחקן מוגדר נשמע אצל כולם, באותה עוצמה בכל מקום
		wire(out, node("AudioDeviceOutput", {}), chain)
	else
		for _, speaker in CollectionService:GetTagged("ClubSpeaker") do
			if speaker:GetAttribute("Club") == player:GetAttribute("Club") then
				local emitter = speaker:FindFirstChildOfClass("AudioEmitter")
				if not emitter then
					emitter = Instance.new("AudioEmitter")
					emitter:SetDistanceAttenuation({ [0] = 1, [90] = 0.85, [180] = 0.3, [260] = 0 })
					emitter.Parent = speaker
				end
				wire(out, emitter, chain)
			end
		end
	end
	chain.Parent = paFolder
end

local function micOff(player: Player)
	unplug(player)
	if player:GetAttribute("MicOn") then
		player:SetAttribute("MicOn", false)
		duck()
	end
end

local function setScope(player: Player, wanted: string)
	local scope = wanted
	if scope == "all" and not player:GetAttribute("IsAdmin") and talking(player) >= Config.StadiumSpeakers then
		scope = "club"
		notice(player, "כבר מדברים עכשיו לכל האצטדיון. בינתיים שומעים אותך ביציע שלך")
	end
	player:SetAttribute("MicScope", scope)
end

local function micOn(player: Player)
	setScope(player, micScope[player] or "all")
	player:SetAttribute("MicOn", true)
	plug(player)
	duck()
end

ScopeEvent.OnServerEvent:Connect(function(player: Player, scope: unknown)
	if (scope ~= "all" and scope ~= "club") or not player:GetAttribute("MicOn") or player:GetAttribute("MicScope") == scope then
		return
	end
	micScope[player] = scope
	setScope(player, scope)
	plug(player)
end)

local function setVolume()
	for _, d in paFolder:GetDescendants() do
		if d:IsA("AudioFader") then
			d.Volume = Config.PAVolumes[paLevel].Volume
		end
	end
	ReplicatedStorage:SetAttribute("PALevel", paLevel)
end
setVolume()

-------------------------------------------------------------------- ציוד
local function findTool(player: Player, item: string): Tool?
	for _, holder in { player:FindFirstChild("Backpack"), player.Character } :: { any } do
		for _, child in holder:GetChildren() do
			if child:IsA("Tool") and child:GetAttribute("Item") == item then
				return child
			end
		end
	end
	return nil
end

local function giveItem(player: Player, item: string)
	local character = player.Character
	local clubId = player:GetAttribute("Club") :: string?
	if not character or not clubId then
		return
	end
	if item == "Clothes" then
		Gear.clothes(character, clubId)
	elseif not findTool(player, item) then
		local tool = Gear.makeTool(item, clubId) :: Tool
		if item == "Mic" then
			tool.Equipped:Connect(function()
				micOn(player)
			end)
			tool.Unequipped:Connect(function()
				micOff(player)
			end)
		end
		tool.Parent = player:WaitForChild("Backpack")
	end
end

local function hasItem(player: Player, item: string): boolean
	local isOrg = player:GetAttribute("Role") == "Org"
	return (isOrg and ORG_ITEMS[item] == true) or (gifts[player] ~= nil and gifts[player][item] == true)
end

local function outfit(player: Player, character: Model)
	character:WaitForChild("Humanoid", 10)
	for _, item in TOOL_ORDER do
		if hasItem(player, item) then
			giveItem(player, item)
		end
	end
	-- הבגדים המקוריים נטענים מאוחר יותר, לכן מלבישים רק אחרי שהם הגיעו
	local deadline = os.clock() + 10
	while not player:HasAppearanceLoaded() and os.clock() < deadline do
		task.wait(0.1)
	end
	if player.Character ~= character then
		return
	end
	if hasItem(player, "Clothes") then
		giveItem(player, "Clothes")
	end
	Gear.scarf(character, player:GetAttribute("Club"))
end

local function spawnPlayer(player: Player)
	local options: { SpawnLocation } = {}
	for _, s in CollectionService:GetTagged("ClubSpawn") do
		if s:GetAttribute("Club") == player:GetAttribute("Club") and s:GetAttribute("Role") == player:GetAttribute("Role") then
			table.insert(options, s :: SpawnLocation)
		end
	end
	micOff(player)
	player.RespawnLocation = options[math.random(#options)]
	player:LoadCharacterAsync()
end

-------------------------------------------------------------------- מדבקות
local stickers: { [Player]: { Part } } = {}
local lastSticker: { [Player]: number } = {}
local stickerFolder = Instance.new("Folder")
stickerFolder.Name = "Stickers"
stickerFolder.Parent = workspace

local function clearStickers(player: Player)
	for _, s in stickers[player] or {} do
		s:Destroy()
	end
	stickers[player] = {}
end

StickerEvent.OnServerEvent:Connect(function(player: Player, position: unknown)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	local held = findTool(player, "Sticker")
	if typeof(position) ~= "Vector3" or not head or not held or held.Parent ~= character then
		return
	end
	local now = os.clock()
	if now - (lastSticker[player] or -100) < 0.6 then
		return
	end
	local offset = (position :: Vector3) - head.Position
	if not (offset.Magnitude > 0.1 and offset.Magnitude < 30) then
		return
	end
	lastSticker[player] = now
	-- השרת בודק בעצמו שיש שם קיר, ולא סומך על הלקוח
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:WaitForChild("Stadium") }
	local hit = workspace:Raycast(head.Position, offset.Unit * (offset.Magnitude + 1), params)
	if not hit or not hit.Instance.Anchored or hit.Instance.Transparency >= 1 then
		return
	end
	local list = stickers[player] or {}
	stickers[player] = list
	local clubId = player:GetAttribute("Club") :: string
	local design = held:GetAttribute("Design") :: number
	table.insert(list, Gear.placeSticker(clubId, hit.Position, hit.Normal, stickerFolder, design))
	Gear.setStickerDesign(held, clubId, design % Art.StickerDesigns + 1)
	if #list > Config.StickersPerPlayer then
		table.remove(list, 1):Destroy()
	end
end)

-------------------------------------------------------------------- בחירת קבוצה
local function setClub(player: Player, clubId: string, role: string): boolean
	if role == "Org" and organizerCount(clubId, player) >= Config.MaxOrganizers then
		notice(player, "הארגון של " .. Config.Clubs[clubId].Name .. " מלא כרגע", clubId)
		return false
	end
	player:SetAttribute("Club", clubId)
	player:SetAttribute("Role", role)
	player.Team = Teams:FindFirstChild(Config.Clubs[clubId].Name) :: Team
	spawnPlayer(player)
	return true
end

ChooseEvent.OnServerEvent:Connect(function(player: Player, clubId: unknown, role: unknown)
	if type(clubId) ~= "string" or not Config.Clubs[clubId] or (role ~= "Fan" and role ~= "Org") then
		return
	end
	if busy[player] then
		return
	end
	busy[player] = true
	local ok, err = pcall(setClub, player, clubId, role :: string)
	if not ok then
		warn("בחירת קבוצה נכשלה:", err)
	end
	task.wait(1)
	busy[player] = nil
end)

-------------------------------------------------------------------- קוד אדמינים
-- הקוד נמצא רק בשרת וב-DataStore. הוא לא נשלח לשחקנים ולא כתוב בקובץ המשחק
local adminCode: string? = nil
local codeStore: any = nil
local codeAdmins: { [Player]: boolean } = {}
local tries: { [number]: { Count: number, Until: number } } = {} -- לפי UserId, כדי שיציאה וכניסה לא יאפסו
task.spawn(function()
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("AdminSettings")
	end)
	if ok then
		codeStore = store
	end
end)
local function loadCode(): string?
	if codeStore then
		local ok, value = pcall(function()
			return codeStore:GetAsync("code")
		end)
		if ok and type(value) == "string" then
			adminCode = value
		end
	end
	return adminCode
end
local function validCode(code: unknown): boolean
	return type(code) == "string" and #code >= Config.CodeMinLength and #code <= 40
end

CodeEvent.OnServerEvent:Connect(function(player: Player, action: unknown, code: unknown)
	if action == "set" then
		if not player:GetAttribute("IsOwner") then
			return
		end
		if not validCode(code) then
			notice(player, "הקוד צריך להיות לפחות " .. Config.CodeMinLength .. " תווים")
			return
		end
		adminCode = code :: string
		local saved = codeStore ~= nil and pcall(function()
			codeStore:SetAsync("code", code)
		end)
		for p in codeAdmins do -- מי שנכנס עם הקוד הישן יצטרך את החדש
			p:SetAttribute("IsAdmin", false)
		end
		table.clear(codeAdmins)
		notice(player, if saved then "הקוד נשמר. תן אותו רק לאדמינים שלך" else "הקוד עובד, אבל רק עד שהשרת ייסגר")
	elseif action == "login" then
		if player:GetAttribute("IsAdmin") then
			return
		end
		local now = os.clock()
		local record = tries[player.UserId] or { Count = 0, Until = 0 }
		tries[player.UserId] = record
		if now < record.Until then
			notice(player, "יותר מדי ניסיונות. נסה שוב בעוד " .. math.ceil(record.Until - now) .. " שניות")
			return
		end
		-- הניסיון נספר לפני הבדיקה, כדי שאי אפשר יהיה לשלוח הרבה ביחד
		record.Count += 1
		if record.Count >= Config.CodeTries then
			record.Count = 0
			record.Until = now + Config.CodeLockSeconds
		end
		if not validCode(code) then
			notice(player, "קוד שגוי")
			return
		end
		local current = loadCode()
		if not player.Parent then
			return
		end
		if current == nil then
			notice(player, "בעל המשחק עוד לא קבע קוד")
		elseif code == current then
			tries[player.UserId] = nil
			codeAdmins[player] = true
			player:SetAttribute("IsAdmin", true)
			notice(player, "ברוך הבא, אדמין!")
		else
			notice(player, "קוד שגוי")
		end
	end
end)

local function onPlayer(player: Player)
	gifts[player] = {}
	local owner = checkOwner(player)
	player:SetAttribute("IsOwner", owner)
	player:SetAttribute("IsAdmin", owner or listedAdmin(player))
	-- הצ'אט הקולי מתחבר לפעמים אחרי שהמיקרופון כבר ביד
	player.ChildAdded:Connect(function(child)
		if child:IsA("AudioDeviceInput") and player:GetAttribute("MicOn") then
			plug(player)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Once(function()
			micOff(player)
			task.wait(Players.RespawnTime)
			if player.Parent and player.Character == character then
				spawnPlayer(player)
			end
		end)
		outfit(player, character)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Players.PlayerRemoving:Connect(function(player)
	micOff(player)
	micScope[player] = nil
	codeAdmins[player] = nil
	clearStickers(player)
	stickers[player] = nil
	lastSticker[player] = nil
	gifts[player] = nil
	busy[player] = nil
	lastChant[player] = nil
	lastAction[player] = nil
end)

-------------------------------------------------------------------- קריאות מהמיקרופון
ChantEvent.OnServerEvent:Connect(function(player: Player, index: unknown)
	local chant = if type(index) == "number" then Config.Chants[index] else nil
	local clubId = player:GetAttribute("Club") :: string?
	if not chant or not clubId or not player:GetAttribute("MicOn") then
		return
	end
	local now = os.clock()
	if now - (lastChant[player] or -100) < Config.ChantCooldown then
		return
	end
	lastChant[player] = now
	NoticeEvent:FireAllClients({
		Kind = "chant",
		Text = (string.gsub(chant.Text, "%%s", Config.Clubs[clubId].Name)),
		From = player.DisplayName,
		Club = clubId,
		Cheer = chant.Cheer,
		Jump = chant.Jump,
	})
end)

-------------------------------------------------------------------- תפאורה
local tifoUp: { [string]: boolean } = {}
local tifoHome: { [Instance]: CFrame } = {}
for _, tifo in CollectionService:GetTagged("Tifo") do
	tifoHome[tifo] = (tifo :: BasePart).CFrame
	tifoUp[tifo:GetAttribute("Club") :: string] = true
end
local function setTifo(clubId: string, up: boolean)
	local raised = up and not tifoUp[clubId]
	tifoUp[clubId] = up
	for tifo, home in tifoHome do
		if tifo:GetAttribute("Club") == clubId then
			-- בכל הרמה מתחלפת התפאורה: סמל ענק או ציור
			local crest = raised and tifo:FindFirstChild("Crest", true) :: GuiObject?
			if crest then
				crest.Visible = not crest.Visible
			end
			-- מורידים אל מתחת ליציע העליון
			local goal = if up then home else home + Vector3.new(0, -58, 0)
			TweenService:Create(tifo, TweenInfo.new(2.5, Enum.EasingStyle.Sine), { CFrame = goal }):Play()
		end
	end
end
local function toggleTifo(target: unknown)
	local clubId = if Config.Clubs[target] then target :: string else nil
	if type(target) == "number" then
		local p = Players:GetPlayerByUserId(target)
		clubId = p and p:GetAttribute("Club") :: string?
	end
	if clubId then
		setTifo(clubId, not tifoUp[clubId])
	elseif target == "all" then
		local anyUp = false
		for _, id in Config.ClubOrder do
			anyUp = anyUp or tifoUp[id]
		end
		for _, id in Config.ClubOrder do
			setTifo(id, not anyUp)
		end
	end
end
-- לכל קבוצה שני דגלי ענק קבועים: אחד עם הסמל ואחד עם שם הארגון
local flagged: { [string]: boolean } = {}
for _, point in CollectionService:GetTagged("FlagPoint") do
	local clubId = point:GetAttribute("Club") :: string
	Gear.standingFlag(clubId, (point :: BasePart).CFrame, point.Parent, if flagged[clubId] then "Name" else "Border")
	flagged[clubId] = true
end

for _, spot in CollectionService:GetTagged("LogoBoard") do
	Gear.logoFace(spot, spot:GetAttribute("Club"))
end

-------------------------------------------------------------------- שירים
local songClub: string? = nil

-- השיר האמיתי של כל קבוצה. אדמין שומר מספר פעם אחת, והוא נשאר גם אחרי שהשרת נסגר
local realSongs: { [string]: number } = {}
local function setRealSong(clubId: string, id: number)
	realSongs[clubId] = id
	ReplicatedStorage:SetAttribute("Song_" .. clubId, id)
end
for _, id in Config.ClubOrder do
	setRealSong(id, Config.RealSongs[id] or 0)
end
local songStore: any = nil
task.spawn(function()
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("ClubSongs")
	end)
	if not ok then
		return
	end
	songStore = store
	local loaded, saved = pcall(function()
		return store:GetAsync("songs")
	end)
	if loaded and type(saved) == "table" then
		for id, sound in saved do
			if Config.Clubs[id] and type(sound) == "number" then
				setRealSong(id, sound)
			end
		end
	end
end)
local function validSound(id: unknown): boolean
	return type(id) == "number" and id >= 1 and id < 2 ^ 53 and id % 1 == 0
end
local function saveRealSong(player: Player, clubId: string, id: number)
	local known, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(id)
	end)
	if known and info and info.AssetTypeId ~= Enum.AssetType.Audio.Value then
		notice(player, "המספר הזה הוא לא שיר")
		return
	end
	setRealSong(clubId, id)
	local ok = songStore ~= nil and pcall(function()
		songStore:UpdateAsync("songs", function(old: any)
			local all = if type(old) == "table" then old else {}
			all[clubId] = id
			return all
		end)
	end)
	notice(player, if ok then "השיר נשמר ל" .. Config.Clubs[clubId].Name else "השיר נשמר רק עד שהשרת ייסגר")
end

local function stopSong()
	songSound:Stop()
	songClub = nil
	NoticeEvent:FireAllClients({ Kind = "songStop" })
end
local function playSong(clubId: unknown, song: any)
	if type(clubId) ~= "string" or not Config.Clubs[clubId] or not song then
		return
	end
	stopSong()
	songClub = clubId
	if song.SoundId ~= 0 then
		songSound.SoundId = "rbxassetid://" .. string.format("%d", song.SoundId)
		songSound:Play()
	end
	NoticeEvent:FireAllClients({
		Kind = "song",
		Club = clubId,
		Name = song.Name,
		Lines = song.Lines,
		Beat = if song.SoundId == 0 then song.Beat else nil,
	})
end

-------------------------------------------------------------------- משחק: תוצאה ושעון
-- המארחת תוקפת את השער המזרחי, האורחת את המערבי
local match: { Home: string, Away: string, HomeScore: number, AwayScore: number, Ends: number }? = nil
local resetBall: () -> ()

local function effect(name: string, id: number, volume: number): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. string.format("%d", id)
	s.Volume = volume
	s.Parent = SoundService
	return s
end
local whistle = effect("Whistle", Config.Whistle, 0.7)
local cheerSound = effect("Cheer", Config.CrowdCheer, 1)

local function board(fields: { [string]: string })
	for _, l in CollectionService:GetTagged("BoardLabel") do
		local value = fields[l:GetAttribute("Field") :: string]
		if value then
			(l :: TextLabel).Text = value
		end
	end
end
local function showScore()
	if match then
		board({
			Home = Config.Clubs[match.Home].Name,
			Away = Config.Clubs[match.Away].Name,
			HomeScore = tostring(match.HomeScore),
			AwayScore = tostring(match.AwayScore),
		})
	end
end
local function endMatch()
	local m = match
	if not m then
		return
	end
	match = nil
	whistle:Play()
	board({ Title = "סיום", Clock = "" })
	local home, away = Config.Clubs[m.Home].Name, Config.Clubs[m.Away].Name
	if m.HomeScore == m.AwayScore then
		notice("all", "שריקת סיום! תיקו " .. m.HomeScore .. ":" .. m.AwayScore)
	else
		local homeWon = m.HomeScore > m.AwayScore
		notice(
			"all",
			(if homeWon then home else away) .. " מנצחת! " .. math.max(m.HomeScore, m.AwayScore) .. ":" .. math.min(m.HomeScore, m.AwayScore),
			if homeWon then m.Home else m.Away
		)
	end
end
local function startMatch(home: string, away: string)
	local m = { Home = home, Away = away, HomeScore = 0, AwayScore = 0, Ends = os.clock() + Config.MatchMinutes * 60 }
	match = m
	resetBall()
	whistle:Play()
	board({ Title = "ליגת העל" })
	showScore()
	notice("all", "יוצאים לדרך! " .. Config.Clubs[home].Name .. " נגד " .. Config.Clubs[away].Name)
	task.spawn(function()
		while match == m do
			local left = math.ceil(m.Ends - os.clock())
			if left <= 0 then
				endMatch()
				return
			end
			board({ Clock = string.format("%d:%02d", left // 60, left % 60) })
			task.wait(0.5)
		end
	end)
end

-------------------------------------------------------------------- אדמין וארגון
local function targets(key: unknown): { Player }
	local list: { Player } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Club") and (key == "all" or key == p:GetAttribute("Club") or key == p.UserId) then
			table.insert(list, p)
		end
	end
	return list
end

local ORG_ACTIONS: { [any]: boolean } = { give = true, light = true, clear = true, tifo = true, mosaic = true, song = true, realSong = true, music = true, stopSong = true }
local SONG_ACTIONS: { [any]: boolean } = { song = true, realSong = true, music = true, stopSong = true }

AdminEvent.OnServerEvent:Connect(function(player: Player, action: unknown, target: unknown, item: unknown)
	local isAdmin = player:GetAttribute("IsAdmin") == true
	if not isAdmin then
		-- איש ארגון מנהל רק את הקבוצה שלו
		local own = player:GetAttribute("Club")
		if player:GetAttribute("Role") ~= "Org" or not ORG_ACTIONS[action] then
			return
		end
		if type(target) == "number" then
			local p = Players:GetPlayerByUserId(target)
			if not p or p:GetAttribute("Club") ~= own then
				return
			end
		elseif target ~= own then
			return
		end
		local now = os.clock()
		if now - (lastAction[player] or -100) < 0.4 then
			return
		end
		lastAction[player] = now
		-- לא קוטעים שיר של קבוצה אחרת
		if SONG_ACTIONS[action] and songClub and songClub ~= own then
			notice(player, "קבוצה אחרת שרה עכשיו")
			return
		end
	end
	if action == "tifo" then
		toggleTifo(target)
		return
	elseif action == "song" then
		local club = if type(target) == "string" then Config.Clubs[target] else nil
		playSong(target, if club and type(item) == "number" then club.Songs[item] else nil)
		return
	elseif action == "songId" then
		if validSound(item) then
			playSong(target, { Name = "שיר היציע", SoundId = item, Lines = {} })
		else
			notice(player, "צריך לכתוב מספר שיר של רובלוקס")
		end
		return
	elseif action == "music" then
		local music = if type(item) == "number" then Config.Music[item] else nil
		playSong(target, music and { Name = music.Name, SoundId = music.SoundId, Lines = {} })
		return
	elseif action == "realSong" then
		local id = if type(target) == "string" then realSongs[target] else nil
		if id and id ~= 0 then
			playSong(target, { Name = Config.Clubs[target].Known or "שיר הקבוצה", SoundId = id, Lines = {} })
		else
			notice(player, "עוד אין הקלטה. כותבים מספר שיר ולוחצים שמור")
		end
		return
	elseif action == "saveSong" then
		if type(target) == "string" and Config.Clubs[target] and validSound(item) then
			saveRealSong(player, target, item :: number)
		else
			notice(player, "צריך לכתוב מספר שיר של רובלוקס")
		end
		return
	elseif action == "stopSong" then
		stopSong()
		return
	elseif action == "mosaic" then
		NoticeEvent:FireAllClients({ Kind = "mosaic", Club = if Config.Clubs[target] then target else nil })
		return
	elseif action == "match" then
		if type(target) == "string" and type(item) == "string" and Config.Clubs[target] and Config.Clubs[item] and target ~= item then
			startMatch(target, item)
		else
			notice(player, "צריך לבחור שתי קבוצות שונות")
		end
		return
	elseif action == "volume" then
		paLevel = paLevel % #Config.PAVolumes + 1
		setVolume()
		return
	elseif action == "endMatch" then
		endMatch()
		return
	end
	local list = targets(target)
	if #list == 0 then
		notice(player, "אין שחקנים שמתאימים לבחירה")
		return
	end
	if action == "give" and type(item) == "string" and (validItem[item] or item == "All") then
		local items = if item == "All" then ALL_ITEMS else { item }
		for _, p in list do
			for _, id in items do
				gifts[p][id] = true
				giveItem(p, id)
			end
			if p ~= player then
				notice(p, "קיבלת ציוד חדש!", p:GetAttribute("Club") :: string)
			end
		end
		notice(player, "הציוד חולק ל-" .. #list .. " שחקנים")
	elseif action == "light" then
		local n = 0
		for _, p in list do
			local flare = p.Character and findTool(p, "Flare")
			local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if flare and humanoid then
				if flare.Parent ~= p.Character then
					humanoid:EquipTool(flare)
				end
				Gear.igniteFlare(flare)
				n += 1
			end
		end
		notice(player, if n > 0 then "הודלקו " .. n .. " אבוקות" else "אין אבוקות. קודם מחלקים, אחר כך מדליקים")
	elseif action == "clear" then
		for _, p in list do
			gifts[p] = {}
			clearStickers(p)
			for _, id in TOOL_ORDER do
				if not hasItem(p, id) then
					local tool = p.Character and findTool(p, id)
					if tool then
						if id == "Mic" then
							micOff(p)
						end
						tool:Destroy()
					end
				end
			end
			local kit = p.Character and p.Character:FindFirstChild("TeamKit")
			if kit and not hasItem(p, "Clothes") then
				kit:Destroy()
			end
		end
		notice(player, "הציוד שחולק נאסף")
	end
end)

-------------------------------------------------------------------- דוכני ציוד
for _, prompt in CollectionService:GetTagged("Stall") do
	(prompt :: ProximityPrompt).Triggered:Connect(function(player)
		local clubId = prompt:GetAttribute("Club") :: string
		if player:GetAttribute("Club") ~= clubId then
			notice(player, "הדוכן הזה רק לאוהדי " .. Config.Clubs[clubId].Name)
			return
		end
		for _, item in Config.StallItems do
			gifts[player][item] = true
			if item ~= "Clothes" or not (player.Character and player.Character:FindFirstChild("TeamKit")) then
				giveItem(player, item)
			end
		end
		notice(player, "קיבלת דגל וחולצה!", clubId)
	end)
end

-------------------------------------------------------------------- תופים
for _, drum in CollectionService:GetTagged("Drum") do
	local click = drum:FindFirstChildOfClass("ClickDetector")
	local hit = drum:FindFirstChild("Hit") :: Sound?
	if click and hit then
		click.MouseClick:Connect(function()
			hit:Play()
		end)
	end
end

-------------------------------------------------------------------- כדור ושערים
local stadium = workspace:WaitForChild("Stadium")
local ball = stadium:WaitForChild("Ball") :: Part
local home = ball.CFrame
local outX, outZ = stadium:GetAttribute("OutX") :: number, stadium:GetAttribute("OutZ") :: number
local lastKicker: Player? = nil
local lastKick = 0
local zones: { BasePart } = {}
for _, d in stadium:GetDescendants() do
	if d.Name == "GoalZone" then
		table.insert(zones, d :: BasePart)
	end
end

function resetBall()
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	ball.CFrame = home
	lastKicker = nil
end

ball.Touched:Connect(function(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not player or not rootPart or os.clock() - lastKick < 0.25 then
		return
	end
	local away = (ball.Position - rootPart.Position) * Vector3.new(1, 0, 1)
	if away.Magnitude < 0.05 then
		return
	end
	lastKick = os.clock()
	lastKicker = player
	local speed = 38 + rootPart.AssemblyLinearVelocity.Magnitude * 1.6
	ball.AssemblyLinearVelocity = away.Unit * speed + Vector3.new(0, 16, 0)
end)

local function insideGoal(): BasePart?
	for _, zone in zones do
		local p = zone.CFrame:PointToObjectSpace(ball.Position)
		local s = zone.Size / 2
		if math.abs(p.X) < s.X and math.abs(p.Y) < s.Y and math.abs(p.Z) < s.Z then
			return zone
		end
	end
	return nil
end

task.spawn(function()
	if ball:CanSetNetworkOwnership() then
		ball:SetNetworkOwner(nil)
	end
	while true do
		task.wait(0.1)
		local p = ball.Position
		local zone = insideGoal()
		if zone then
			local who = if lastKicker then lastKicker.DisplayName else nil
			local clubId = lastKicker and lastKicker:GetAttribute("Club") :: string?
			if match then
				-- במשחק הגול נספר לפי השער, ולכן יש גם גול עצמי
				if zone.Position.X > 0 then
					match.HomeScore += 1
					clubId = match.Home
				else
					match.AwayScore += 1
					clubId = match.Away
				end
				showScore()
			end
			cheerSound:Play()
			if clubId then
				NoticeEvent:FireAllClients({ Kind = "party", Club = clubId })
				notice("all", "גוווול ל" .. Config.Clubs[clubId].Name .. "!" .. (if who then " " .. who else ""), clubId)
			end
			task.wait(3)
			resetBall()
		elseif p.Y < -20 or math.abs(p.X) > outX or math.abs(p.Z) > outZ then
			task.wait(1)
			resetBall()
		end
	end
end)
