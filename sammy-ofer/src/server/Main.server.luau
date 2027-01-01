-- השרת: מצב המשחק, פעולות השחקנים, נקודות ומשימות, יום ולילה
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Chants = require(Shared.Chants)
local Geo = require(Shared.Geo)
local MatchSim = require(script.Parent.MatchSim)
local World = require(script.Parent.World)

---------------------------------------------------------------- תקשורת ומצב
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(class, name)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = remotes
	return r
end
local Action = remote("RemoteEvent", "Action")
local Fx = remote("RemoteEvent", "Fx")
local Tick = remote("UnreliableRemoteEvent", "Tick")

local State = Instance.new("Folder")
State.Name = "State"
for k, v in {
	Phase = "pre", PhaseName = Config.Phases[1].name, PhaseEnd = 0, Minute = 0, Home = 0, Away = 0,
	Atmos = 35, Tifo = "", TifoStart = 0, TifoEnd = 0, Chant = "", ChantStart = 0, Night = true, AutoTime = false,
} do
	State:SetAttribute(k, v)
end
State.Parent = ReplicatedStorage
remotes.Parent = ReplicatedStorage

local function now()
	return workspace:GetServerTimeNow()
end

local atmos = 35
local function addAtmos(n: number)
	atmos = math.clamp(atmos + n, 0, 100)
end

task.spawn(World.build)
Lighting.LightingStyle = Enum.LightingStyle.Realistic
Lighting.PrioritizeLightingQuality = true

---------------------------------------------------------------- נקודות, משימות ושמירה
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("SammyOferFans_v1")
end)
local data = {} -- [player] = {tasks = {}, last = {}, loaded = bool}

local function award(player: Player, points: number, silent: boolean?)
	local d = data[player]
	if not d then
		return
	end
	local before = player:GetAttribute("Points") or 0
	local after = before + points
	player:SetAttribute("Points", after)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls :: any).Points.Value = after;
		(ls :: any).Rank.Value = Config.rank(after)
	end
	if not silent and Config.rank(before) ~= Config.rank(after) then
		Fx:FireClient(player, "toast", "עליתם בדרגה: " .. Config.rank(after) .. "!", "🏅")
	end
end

local function progress(player: Player, id: string, n: number)
	local d = data[player]
	if not d then
		return
	end
	for _, t in Config.Tasks do
		if t.id == id and (d.tasks[id] or 0) < t.goal then
			d.tasks[id] = math.min(t.goal, (d.tasks[id] or 0) + n)
			player:SetAttribute("Task_" .. id, math.floor(d.tasks[id]))
			if d.tasks[id] >= t.goal then
				award(player, t.reward)
				Fx:FireClient(player, "toast", "משימה הושלמה: " .. t.text .. "  +" .. t.reward, "✅")
				local all = true
				for _, o in Config.Tasks do
					all = all and (d.tasks[o.id] or 0) >= o.goal
				end
				if all then
					award(player, 150)
					Fx:FireClient(player, "toast", "כל המשימות הושלמו! בונוס 150 נקודות, ומתחיל סבב חדש", "🏆")
					d.tasks = {}
					for _, o in Config.Tasks do
						player:SetAttribute("Task_" .. o.id, 0)
					end
				end
			end
		end
	end
end

local function save(player: Player)
	local d = data[player]
	if store and d and d.loaded then
		pcall(function()
			(store :: DataStore):SetAsync("p" .. player.UserId, player:GetAttribute("Points") or 0)
		end)
	end
end

local function addPlayer(player: Player)
	if data[player] then
		return
	end
	data[player] = { tasks = {}, last = {}, loaded = false }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local p = Instance.new("IntValue")
	p.Name = "Points"
	p.Parent = ls
	local r = Instance.new("StringValue")
	r.Name = "Rank"
	r.Value = Config.rank(0)
	r.Parent = ls
	ls.Parent = player
	player:SetAttribute("Points", 0)
	player:SetAttribute("Held", "")
	player:SetAttribute("Waving", false)
	local function onCharacter()
		player:SetAttribute("Held", "")
		player:SetAttribute("Waving", false)
	end
	player.CharacterAdded:Connect(onCharacter)
	if store then
		local ok, v = pcall(function()
			return (store :: DataStore):GetAsync("p" .. player.UserId)
		end)
		if data[player] then
			data[player].loaded = ok
			if ok and type(v) == "number" then
				award(player, v, true)
			end
		end
	end
end
Players.PlayerAdded:Connect(addPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(addPlayer, p)
end
Players.PlayerRemoving:Connect(function(player)
	save(player)
	data[player] = nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		save(p)
	end
end)

---------------------------------------------------------------- שירים ותפאורות
local led = false -- האם שחקן בחר את השיר, או שהיציע התחיל לבד
local function startChant(id: string): boolean
	if not Chants.ById[id] then
		return false
	end
	State:SetAttribute("ChantStart", now() + 0.6)
	State:SetAttribute("Chant", id)
	led = false
	return true
end

local tifoById = {}
for _, t in Config.Tifos do
	tifoById[t.id] = t
end
local function startTifo(id: string): boolean
	local t = tifoById[id]
	if not t then
		return false
	end
	State:SetAttribute("TifoStart", now() + 0.3)
	State:SetAttribute("TifoEnd", now() + t.time)
	State:SetAttribute("Tifo", id)
	addAtmos(12)
	if t.pyro then
		Fx:FireAllClients("pyro", t.pyro, t.red)
	end
	if id == "show" then
		task.delay(4, function()
			Fx:FireAllClients("confetti")
			Fx:FireAllClients("fireworks", 8)
		end)
	end
	return true
end

---------------------------------------------------------------- יום ולילה
local function setNight(night: boolean)
	State:SetAttribute("Night", night)
	local from = Lighting.ClockTime
	local target = if night then 20.5 else 14
	if target < from then
		target += 24
	end
	local v = Instance.new("NumberValue")
	v.Value = from
	v.Changed:Connect(function(x)
		Lighting.ClockTime = x % 24
	end)
	local tw = TweenService:Create(v, TweenInfo.new(5, Enum.EasingStyle.Sine), { Value = target })
	tw:Play()
	tw.Completed:Once(function()
		v:Destroy()
	end)
	task.delay(if night then 3 else 1.5, function()
		if State:GetAttribute("Night") ~= night then
			return
		end
		for _, l in CollectionService:GetTagged("NightLight") do
			(l :: Light).Enabled = night
		end
	end)
	local info = TweenInfo.new(5)
	TweenService:Create(Lighting, info, {
		Ambient = if night then Color3.fromRGB(88, 96, 100) else Color3.fromRGB(120, 124, 128),
		OutdoorAmbient = if night then Color3.fromRGB(104, 112, 120) else Color3.fromRGB(140, 146, 152),
		Brightness = if night then 2 else 2.8,
	}):Play()
end

---------------------------------------------------------------- פעולות שחקנים
local function seat(secId, u, tierName, row)
	local T = Geo[tierName]
	return Geo.at(Geo.ById[secId], u, T.d0 + row * T.depth + 1.4, T.y0 + row * T.rise + 3.2)
end
local places = {
	apes = function()
		return seat("W", math.random(-26, 26), "Lower", math.random(3, 7))
	end,
	drums = function()
		return Geo.at(Geo.ById.W, math.random(-9, 9), -8.6, 6.2)
	end,
	pitch = function()
		return CFrame.new(math.random(-20, 20), 3.5, math.random(-20, 20)) * CFrame.Angles(0, math.pi / 2, 0)
	end,
	north = function()
		return seat("N", math.random(-60, 60), "Lower", 10)
	end,
	upper = function()
		return seat("S", math.random(-60, 60), "Upper", 5)
	end,
	concourse = function()
		return Geo.at(Geo.ById.N, 90, 76, 33.2)
	end,
	plaza = function()
		return CFrame.lookAt(Vector3.new(345, 3.5, math.random(-14, 14)), Vector3.new(0, 3.5, 0))
	end,
}

local held = { flag = true, flare = true, scarf = true, phone = true }
local flagIds = {}
for _, f in Config.FlagDesigns do
	flagIds[f.id] = true
end

local cooldown = { hold = 0.25, wave = 0.15, flare = 3, smoke = 3, confetti = 3, chant = 1, tifo = 1, drum = 0.07, time = 6, teleport = 1, horn = 2, clap = 0.25, cheer = 1, design = 0.2 }
local globalCd = { tifo = 0, chant = 0, time = 0 }

local function rootPos(player: Player): Vector3?
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	return if root then (root :: BasePart).Position else nil
end

local function wait_(player, text)
	Fx:FireClient(player, "toast", text, "⏳")
end

local handlers = {}
function handlers.hold(player, item)
	if item == "" or held[item] then
		player:SetAttribute("Held", item)
		if item == "" then
			player:SetAttribute("Waving", false)
		end
	end
end
function handlers.design(player, id)
	if flagIds[id] then
		player:SetAttribute("FlagDesign", id)
		player:SetAttribute("Held", "flag")
	end
end
function handlers.wave(player, on)
	player:SetAttribute("Waving", on == true and player:GetAttribute("Held") ~= "")
end
function handlers.flare(player)
	player:SetAttribute("Held", "flare")
	player:SetAttribute("FlareUntil", now() + 25)
	addAtmos(4)
	award(player, 5)
	progress(player, "flare", 1)
	task.delay(25, function()
		if player.Parent and player:GetAttribute("Held") == "flare" and now() >= (player:GetAttribute("FlareUntil") or 0) - 0.5 then
			player:SetAttribute("Held", "")
		end
	end)
end
function handlers.smoke(player, color)
	local pos = rootPos(player)
	if pos then
		Fx:FireAllClients("smoke", pos - Vector3.new(0, 2.5, 0), if color == "white" then "white" else "green")
		addAtmos(3)
		award(player, 3)
	end
end
function handlers.confetti(player)
	local pos = rootPos(player)
	if pos then
		Fx:FireAllClients("confettiAt", pos)
		addAtmos(2)
		award(player, 3)
	end
end
function handlers.horn(player)
	local pos = rootPos(player)
	if pos then
		Fx:FireAllClients("horn", pos)
		addAtmos(1)
	end
end
function handlers.clap(player)
	local pos = rootPos(player)
	if pos then
		Fx:FireAllClients("clap", pos, player.UserId)
		addAtmos(0.4)
	end
end
function handlers.cheer(player)
	local pos = rootPos(player)
	if pos then
		Fx:FireAllClients("cheer", pos)
		addAtmos(1.5)
		award(player, 1)
	end
end
function handlers.chant(player, id)
	if now() < globalCd.chant then
		wait_(player, "רגע, השיר מתחלף")
	elseif led and State:GetAttribute("Chant") == id then -- לחיצה נוספת עוצרת
		globalCd.chant = now() + 1
		State:SetAttribute("Chant", "")
		Fx:FireAllClients("toast", "השיר נעצר", "🎵")
	elseif startChant(id) then -- שיר חדש מחליף את הקודם
		globalCd.chant = now() + 2
		led = true
		addAtmos(7)
		award(player, 10)
		progress(player, "chant", 1)
		Fx:FireAllClients("toast", player.DisplayName .. " מוביל/ה את השיר: " .. Chants.ById[id].name, "📣")
	end
end
function handlers.tifo(player, id)
	if now() < globalCd.tifo then
		wait_(player, "רגע, התפאורה מתחלפת")
	elseif State:GetAttribute("Tifo") == id then -- לחיצה נוספת מורידה
		globalCd.tifo = now() + 1
		State:SetAttribute("Tifo", "")
		Fx:FireAllClients("toast", "התפאורה יורדת", "🎴")
	elseif startTifo(id) then -- תפאורה חדשה מחליפה את הקודמת
		globalCd.tifo = now() + 2
		award(player, 15)
		progress(player, "tifo", 1)
		Fx:FireAllClients("toast", player.DisplayName .. " הפעיל/ה תפאורה: " .. tifoById[id].name, "🎴")
	end
end
function handlers.drum(player, index, good)
	local pos = rootPos(player)
	if type(index) ~= "number" or index ~= index or not pos then
		return
	end
	index = math.clamp(math.floor(index), 1, 4)
	local drumPos = Geo.at(Geo.ById.W, 0, -7, 4).Position
	if (pos - drumPos).Magnitude > 45 then
		return
	end
	for _, p in Players:GetPlayers() do
		if p ~= player then
			Fx:FireClient(p, "drum", index)
		end
	end
	if good == true then
		addAtmos(0.35)
		award(player, 1)
		progress(player, "drum", 1)
	end
end
function handlers.time(player)
	if now() < globalCd.time then
		wait_(player, "רגע, השעה עוד משתנה")
		return
	end
	globalCd.time = now() + 6
	setNight(not State:GetAttribute("Night"))
end
function handlers.teleport(player, id)
	local f = type(id) == "string" and places[id]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if f and root then
		(char :: Model):PivotTo(f())
	end
end

Action.OnServerEvent:Connect(function(player, name, a, b)
	local d = data[player]
	local h = type(name) == "string" and handlers[name]
	if not d or not h then
		return
	end
	local t = os.clock()
	local left = (cooldown[name] or 0.2) - (t - (d.last[name] or -100))
	if left > 0 then
		if (cooldown[name] or 0) >= 2 and t - (d.told or -100) > 1 then
			d.told = t
			wait_(player, "עוד " .. math.ceil(left) .. " שניות ואפשר שוב")
		end
		return
	end
	d.last[name] = t
	h(player, a, b)
end)

-- דגלי ענק קבועים: כל שחקן יכול להניף או להוריד
for _, p in CollectionService:GetTagged("FlagPoint") do
	local prompt = p:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Triggered:Connect(function(player)
			local on = not p:GetAttribute("Active")
			p:SetAttribute("Active", on)
			if on then
				addAtmos(3)
				award(player, 3)
			end
		end)
	end
end

---------------------------------------------------------------- לולאת אווירה
task.spawn(function()
	while true do
		task.wait(1)
		local base = if State:GetAttribute("Chant") ~= "" then 48 else 28
		atmos += (base - atmos) * 0.012
		for player in data do
			if player:GetAttribute("Waving") then
				addAtmos(0.35)
				if player:GetAttribute("Held") == "flag" then
					progress(player, "wave", 1)
				end
			end
			local pos = rootPos(player)
			if pos and pos.Y > Geo.Upper.y0 and math.abs(pos.X) < 300 and math.abs(pos.Z) < 245 then
				progress(player, "upper", 1)
			end
		end
		State:SetAttribute("Atmos", math.floor(atmos + 0.5))
		if State:GetAttribute("Tifo") ~= "" and now() > State:GetAttribute("TifoEnd") then
			State:SetAttribute("Tifo", "")
		end
		if State:GetAttribute("Chant") ~= "" and now() > State:GetAttribute("ChantStart") + Chants.Duration then
			State:SetAttribute("Chant", "")
		end
	end
end)

-- הקהל שר גם לבד כשאף שחקן לא מוביל
task.spawn(function()
	local i = 0
	while true do
		task.wait(math.random(14, 22))
		if State:GetAttribute("Chant") == "" then
			i = i % #Chants.List + 1
			startChant(Chants.List[i].id)
		end
	end
end)

-- אבוקות אקראיות ביציע כשהאווירה חמה
task.spawn(function()
	while true do
		task.wait(math.random(16, 26))
		if atmos > 55 then
			local tifo = tifoById[State:GetAttribute("Tifo")]
			if not (tifo and tifo.quiet) then -- בתפאורת זיכרון אין אבוקות
				Fx:FireAllClients("pyro", math.random(2, 5))
			end
		end
	end
end)

---------------------------------------------------------------- לולאת המשחק
local sim
local function runPhase(ph)
	State:SetAttribute("PhaseName", ph.name)
	State:SetAttribute("PhaseEnd", now() + ph.time)
	State:SetAttribute("Phase", ph.id)
	local elapsed = 0
	local cues = {}
	local function cue(t, f)
		table.insert(cues, { t, f })
	end
	local function auto(id) -- תפאורה אוטומטית רק אם אין אחת פעילה
		return function()
			if State:GetAttribute("Tifo") == "" then
				startTifo(id)
			end
		end
	end
	if ph.id == "pre" then
		sim = MatchSim.new(math.random(1, 1e6))
		State:SetAttribute("Home", 0)
		State:SetAttribute("Away", 0)
		State:SetAttribute("Minute", 0)
		cue(4, function() startChant(Chants.List[1].id) end)
		cue(7, auto("name"))
		cue(44, auto(({ "show", "nidlak", "uncle", "cowa" })[math.random(4)]))
		cue(72, function() Fx:FireAllClients("whistle") end)
	elseif ph.id == "half" then
		cue(3, auto(if math.random() < 0.5 then "drops" else "big"))
	elseif ph.id == "first" then
		sim:startHalf(1)
		cue(60, auto(if math.random() < 0.5 then "wave" else "crew"))
	elseif ph.id == "second" then
		sim:startHalf(2)
		cue(70, auto(if math.random() < 0.5 then "giant" else "mercy"))
	else
		Fx:FireAllClients("whistle", true)
		local h, a = State:GetAttribute("Home"), State:GetAttribute("Away")
		if h > a then
			Fx:FireAllClients("toast", "ניצחון! " .. Config.HomeName .. " מנצחת " .. h .. ":" .. a, "🏆")
			Fx:FireAllClients("confetti")
			Fx:FireAllClients("fireworks", 12)
			for p in data do
				award(p, 40)
			end
			addAtmos(40)
		else
			Fx:FireAllClients("toast", "סיום: " .. Config.HomeName .. " " .. h .. " - " .. a .. " " .. Config.AwayName, "⚽")
		end
	end
	local playing = ph.id == "first" or ph.id == "second"
	while elapsed < ph.time do
		local dt = task.wait(0.1)
		elapsed += dt
		for i = #cues, 1, -1 do
			if elapsed >= cues[i][1] then
				local f = cues[i][2]
				table.remove(cues, i)
				f()
			end
		end
		if playing then
			State:SetAttribute("Minute", math.min(90, math.floor((if ph.id == "second" then 45 else 0) + elapsed / ph.time * 45) + 1))
			for _, e in sim:step(math.min(dt, 0.25), atmos) do
				if e[1] == "goal" then
					local key = if e[2] == 1 then "Home" else "Away"
					State:SetAttribute(key, State:GetAttribute(key) + 1)
					addAtmos(if e[2] == 1 then 35 else -18)
					Fx:FireAllClients("goal", e[2])
					if e[2] == 1 then
						Fx:FireAllClients("pyro", 10)
						for p in data do
							award(p, 15)
						end
					end
				else
					Fx:FireAllClients(e[1], e[2])
				end
			end
		end
		Tick:FireAllClients(sim:pack())
	end
end

while true do
	for _, ph in Config.Phases do
		runPhase(ph)
	end
end
