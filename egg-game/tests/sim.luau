-- lune run tests/sim.luau : runs the real server and client scripts from EggEmpire.rbxl against a
-- small stand-in for the Roblox engine with a virtual clock, and plays the game.
-- It does not cover Roblox physics, rendering or real purchases.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

-- Lune hands out a new object every time an instance is read and will not let us override known
-- properties, so every instance is wrapped once and the wrapper is what scripts see.
local props: { any }, methods: { any } = {}, {}
local wrapped: { [number]: any }, real: { [any]: any } = {}, {}
local lastId = 0
local wrap: (any) -> any
local function unwrap(v: any): any
	if real[v] then return real[v] end
	if type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do out[k] = unwrap(x) end
		return out
	end
	return v
end
local meta: any = {
	__index = function(self, name)
		local inst = real[self]
		for _, m in methods do
			if m.name == name and inst:IsA(m.class) then return m.run end
		end
		for _, m in props do
			if m.name == name and inst:IsA(m.class) then return m.get(self) end
		end
		local value = inst[name]
		if type(value) == "function" then
			return function(me, ...)
				local args = table.pack(...)
				for i = 1, args.n do args[i] = unwrap(args[i]) end
				return wrap(value(real[me], table.unpack(args, 1, args.n)))
			end
		end
		return wrap(value)
	end,
	__newindex = function(self, name, value)
		local inst = real[self]
		for _, m in props do
			if m.name == name and inst:IsA(m.class) then m.set(self, value) return end
		end
		inst[name] = unwrap(value)
	end,
	__tostring = function(self) return real[self].Name end,
}
function wrap(v: any): any
	if typeof(v) == "Instance" then
		local id = v:GetAttribute("SimId")
		if not id then
			lastId += 1
			id = lastId
			v:SetAttribute("SimId", id)
		end
		if not wrapped[id] then
			local w = setmetatable({}, meta)
			wrapped[id] = w
			real[w] = v
		end
		return wrapped[id]
	elseif type(v) == "table" then
		local out = {}
		for k, x in v do out[k] = wrap(x) end
		return out
	end
	return v
end
local function implementProperty(class: string, name: string, get: any, set: any)
	table.insert(props, { class = class, name = name, get = get, set = set })
end
local function implementMethod(class: string, name: string, run: any)
	table.insert(methods, { class = class, name = name, run = run })
end

local game = wrap(roblox.deserializePlace(fs.readFile("EggEmpire.rbxl")))
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local Instance = { new = function(class: string, parent: any?)
	local inst = wrap(roblox.Instance.new(class))
	if parent then inst.Parent = parent end
	return inst
end }
local workspace = game:GetService("Workspace")

-- ===== clock and scheduler =====
local now = 0
local queue: { { at: number, co: thread, args: any } } = {}
local problems: { string } = {}
local function resume(co: thread, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(problems, tostring(err) .. "\n" .. debug.traceback(co))
	end
end
local function thread(f: any): thread
	return if type(f) == "thread" then f else coroutine.create(f)
end
local task = {
	spawn = function(f, ...) local co = thread(f); resume(co, ...); return co end,
	defer = function(f, ...) local co = thread(f); table.insert(queue, { at = now, co = co, args = { ... } }); return co end,
	delay = function(t, f, ...) local co = thread(f); table.insert(queue, { at = now + t, co = co, args = { ... } }); return co end,
	wait = function(t) table.insert(queue, { at = now + (t or 0), co = coroutine.running(), args = { t } }); return coroutine.yield() end,
}

-- ===== signals =====
local function signal()
	local s = { list = {} }
	function s.Connect(_, f)
		table.insert(s.list, f)
		return { Disconnect = function() table.remove(s.list, table.find(s.list, f) :: number) end }
	end
	function s.Fire(_, ...)
		for _, f in table.clone(s.list) do task.spawn(f, ...) end
	end
	return s
end
local signals: { [any]: { [string]: any } } = {}
local watchers: { () -> () } = {}
local function sig(inst: any, name: string)
	signals[inst] = signals[inst] or {}
	local s = signals[inst][name]
	if not s then
		s = signal()
		signals[inst][name] = s
		return s, true
	end
	return s, false
end
local function event(class: string, name: string, onFirst: ((any, any) -> ())?)
	implementProperty(class, name, function(inst)
		local s, first = sig(inst, name)
		if first and onFirst then onFirst(inst, s) end
		return s
	end, function() error(name .. " is read-only") end)
end
local function watchTree(read: string, gone: boolean)
	return function(inst, s)
		local known = {}
		for _, d in inst[read](inst) do known[d] = true end
		table.insert(watchers, function()
			local current = {}
			for _, d in inst[read](inst) do
				current[d] = true
				if not known[d] and not gone then s:Fire(d) end
			end
			if gone then for d in known do if not current[d] then s:Fire(d) end end end
			known = current
		end)
	end
end
event("Instance", "ChildAdded", watchTree("GetChildren", false))
event("Instance", "ChildRemoved", watchTree("GetChildren", true))
event("Instance", "DescendantAdded", watchTree("GetDescendants", false))
event("Instance", "DescendantRemoving", watchTree("GetDescendants", true))
event("Instance", "AttributeChanged", function(inst, s)
	local old = inst:GetAttributes()
	table.insert(watchers, function()
		local new = inst:GetAttributes()
		for k, v in new do if old[k] ~= v then s:Fire(k) end end
		old = new
	end)
end)
implementMethod("Instance", "GetAttributeChangedSignal", function(inst, name)
	local s, first = sig(inst, "attr:" .. name)
	if first then
		local old = inst:GetAttribute(name)
		table.insert(watchers, function()
			local new = inst:GetAttribute(name)
			if new ~= old then old = new; s:Fire() end
		end)
	end
	return s
end)
implementMethod("Instance", "GetPropertyChangedSignal", function(inst, name)
	local s, first = sig(inst, "prop:" .. name)
	if first then
		local read, old = pcall(function() return inst[name] end)
		if not read then return s end
		table.insert(watchers, function()
			if inst.Parent and inst[name] ~= old then old = inst[name]; s:Fire() end
		end)
	end
	return s
end)
implementMethod("Instance", "WaitForChild", function(inst, name)
	return inst:FindFirstChild(name) or error("WaitForChild would hang: " .. name)
end)
event("ProximityPrompt", "Triggered")
event("GuiButton", "Activated")
event("GuiObject", "InputBegan")
event("GuiObject", "InputEnded")
event("UserInputService", "InputBegan")
event("RunService", "Heartbeat")
event("RunService", "RenderStepped")
event("Players", "PlayerAdded")
event("Players", "PlayerRemoving")
event("Player", "CharacterAdded")
event("Humanoid", "Died")
event("RemoteEvent", "OnServerEvent")
event("RemoteEvent", "OnClientEvent")
event("MarketplaceService", "PromptGamePassPurchaseFinished")

-- ===== engine stand-ins =====
implementProperty("BasePart", "Position", function(p) return p.CFrame.Position end, function(p, v) p.CFrame = CFrame.new(v) end)
implementProperty("BasePart", "AssemblyLinearVelocity", function() return Vector3.new() end, function() end)
implementMethod("Instance", "Destroy", function(inst) inst.Parent = nil end) -- like Roblox, still readable afterwards
implementProperty("Humanoid", "MoveDirection", function() return Vector3.new() end, function() end)
implementMethod("Model", "GetPivot", function(m) return m.PrimaryPart.CFrame end)
implementMethod("Model", "PivotTo", function(m, cf)
	local delta = cf * m.PrimaryPart.CFrame:Inverse()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame = delta * d.CFrame end end
end)
local players: { any } = {}
local char: { [any]: any } = {}
local PlayersService = game:GetService("Players")
implementProperty("Player", "Character", function(p) return char[p] end, function() end)
implementMethod("Player", "Kick", function(p) p.Parent = nil end)
implementMethod("Player", "GetRankInGroupAsync", function() return 0 end)
implementProperty("Players", "LocalPlayer", function() return players[1] end, function() end)
implementMethod("Players", "GetPlayers", function() return table.clone(players) end)
implementMethod("Players", "GetPlayerByUserId", function(_, id)
	for _, p in players do if p.UserId == id then return p end end
	return nil
end)
implementMethod("Players", "GetNameFromUserIdAsync", function(_, id) return "user" .. id end)
local studio = false
implementMethod("RunService", "IsStudio", function() return studio end)
implementMethod("UserInputService", "GetFocusedTextBox", function() return nil end)
implementMethod("UserInputService", "IsKeyDown", function() return false end)
implementMethod("Sound", "Play", function() end)
implementMethod("TweenService", "Create", function() return { Play = function() end } end)
implementMethod("MarketplaceService", "UserOwnsGamePassAsync", function() return false end)
local receiptHandler: any
implementProperty("MarketplaceService", "ProcessReceipt", function() return receiptHandler end, function(_, f) receiptHandler = f end)
implementMethod("RemoteEvent", "FireServer", function(r, ...) sig(r, "OnServerEvent"):Fire(players[1], ...) end)
local notices: { [any]: { string } } = {}
implementMethod("RemoteEvent", "FireClient", function(r, p, ...)
	notices[p] = notices[p] or {}
	table.insert(notices[p], (...))
	if p == players[1] then sig(r, "OnClientEvent"):Fire(...) end
end)
local closers = {}
implementMethod("DataModel", "IsLoaded", function() return true end)
implementMethod("DataModel", "BindToClose", function(_, f) table.insert(closers, f) end)
implementProperty("DataModel", "CreatorType", function() return Enum.CreatorType.User end, function() end)
implementProperty("DataModel", "CreatorId", function() return 1 end, function() end)
local camera = Instance.new("Camera")
camera.Parent = workspace
implementProperty("Camera", "ViewportSize", function() return roblox.Vector2.new(1280, 720) end, function() end)
implementProperty("Workspace", "CurrentCamera", function() return camera end, function() end)

-- data stores: values go through a copy so shared references cannot hide a bug
local db: { [string]: any } = {}
local storesDown = false
local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end
local function storeObject()
	return {
		GetAsync = function(_, k) if storesDown then error("down") end return copy(db[k]) end,
		SetAsync = function(_, k, v) if storesDown then error("down") end db[k] = copy(v) end,
		GetSortedAsync = function()
			local page = {}
			for k, v in db do if type(v) == "number" then table.insert(page, { key = k, value = v }) end end
			table.sort(page, function(a, b) return a.value > b.value end)
			return { GetCurrentPage = function() return page end }
		end,
	}
end
implementMethod("DataStoreService", "GetDataStore", storeObject)
implementMethod("DataStoreService", "GetOrderedDataStore", storeObject)

-- ===== running scripts =====
local cache = {}
local function run(script: any)
	local env: any = {}
	for k, v in roblox do env[k] = v end
	env.Instance = Instance
	env.game, env.workspace, env.script, env.task = game, workspace, script, task
	env.math, env.string, env.table, env.coroutine = math, string, table, coroutine
	env.os = { clock = function() return now end }
	env.warn = function() end
	env.typeof = typeof
	env.TweenInfo = { new = function() return {} end }
	env.require = function(m)
		if not cache[m] then cache[m] = run(m) end
		return cache[m]
	end
	return luau.load(script.Source, { debugName = script.Name, environment = env })()
end

local function step(seconds: number, each: ((number) -> ())?)
	local dt = 1 / 30
	for _ = 1, math.ceil(seconds / dt) do
		now += dt
		if each then each(dt) end
		sig(game:GetService("RunService"), "Heartbeat"):Fire(dt)
		sig(game:GetService("RunService"), "RenderStepped"):Fire(dt)
		local due = {}
		for i = #queue, 1, -1 do
			if queue[i].at <= now then table.insert(due, table.remove(queue, i)) end
		end
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, job in due do resume(job.co, table.unpack(job.args)) end
		for _, w in table.clone(watchers) do w() end
	end
end

local function spawnCharacter(p: any)
	if char[p] then char[p]:Destroy() end
	local m = Instance.new("Model")
	m.Name = p.Name
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 } } do
		local part = Instance.new("Part")
		part.Name = spec[1]
		part.Size = if spec[1] == "Head" then Vector3.new(1.2, 1.2, 1.2) else Vector3.new(2, 2, 1)
		part.CFrame = CFrame.new(0, spec[2], -235)
		part.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("HumanoidRootPart")
	local h = Instance.new("Humanoid")
	h.Health = 100
	h.Parent = m
	m.Parent = workspace
	char[p] = m
	sig(p, "CharacterAdded"):Fire(m)
end
local function join(id: number, name: string)
	local p = Instance.new("Player")
	p.Name = name
	p.UserId = id
	p.DisplayName = name
	local pg = Instance.new("Folder")
	pg.Name = "PlayerGui"
	pg.Parent = p
	p.Parent = PlayersService
	table.insert(players, p)
	sig(PlayersService, "PlayerAdded"):Fire(p)
	spawnCharacter(p)
	return p
end
local function leave(p: any)
	table.remove(players, table.find(players, p) :: number)
	sig(PlayersService, "PlayerRemoving"):Fire(p)
	p.Parent = nil
end

local passed = 0
local function check(name: string, ok: any, extra: any?)
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		table.insert(problems, name .. " " .. tostring(extra))
		print("  FAIL " .. name, extra)
	end
end

local function walk(p: any, to: any, limit: number)
	local root = char[p].PrimaryPart
	local start = now
	local caught = false
	while now - start < limit do
		local arrived = false
		step(1 / 30, function(dt)
			local delta = Vector3.new(to.X - root.Position.X, 0, to.Z - root.Position.Z)
			local move = char[p]:FindFirstChildOfClass("Humanoid").WalkSpeed * dt
			if delta.Magnitude <= move then arrived = true move = delta.Magnitude end
			if delta.Magnitude > 0 then char[p]:PivotTo(root.CFrame + delta.Unit * move) end
		end)
		if arrived then break end
		if not p:GetAttribute("Carrying") and to.carry then caught = true break end
	end
	return caught
end
local function trigger(prompt: any, p: any)
	assert(prompt.Enabled or p ~= players[1], "prompt disabled: " .. prompt:GetFullName())
	sig(prompt, "Triggered"):Fire(p)
	step(0.1)
end
local function promptOf(inst: any) return inst:FindFirstChildOfClass("ProximityPrompt") end

-- ===== play =====
local server = game:GetService("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Main")
local client = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Client"):FindFirstChild("Main")
task.spawn(function() run(server) end)
local ann = join(1, "Owner")
local kid = join(2, "Kid")
task.spawn(function() run(client) end)
step(1.2)
for _, p in problems do print("PROBLEM: " .. p) end

local Map = workspace:FindFirstChild("Map")
local base = Map.Bases["Base" .. ann:GetAttribute("BaseIndex")]
local function eggs(p) return p:GetAttribute("EggCount") end
local function cash(p) return p:GetAttribute("Cash") end
local function placedAt(b, x, z) return (b.Floor.CFrame * CFrame.new(x, 0, z)).Position end
local admin = game:GetService("ReplicatedStorage").Remotes.Admin
local action = game:GetService("ReplicatedStorage").Remotes.Action
local function adminDo(p, req) sig(admin, "OnServerEvent"):Fire(p, req) step(0.1) end

print("joining")
check("owner is admin, other player is not", ann:GetAttribute("IsAdmin") and not kid:GetAttribute("IsAdmin"))
check("separate bases", ann:GetAttribute("BaseIndex") ~= kid:GetAttribute("BaseIndex"))
check("teleported into own base", (char[ann].PrimaryPart.Position - base.SpawnPad.Position).Magnitude < 5)
check("walk speed 18", char[ann].Humanoid.WalkSpeed == 18)
local kidBase = Map.Bases["Base" .. kid:GetAttribute("BaseIndex")]
check("other base prompts hidden on my screen", not promptOf(kidBase.Treadmill.Upgrade).Enabled and promptOf(base.Treadmill.Upgrade).Enabled)

print("stage 1: grab an egg and run home")
local function goTo(p, stage)
	local nest = Map.Stages["Stage" .. stage].Nests.Nest3
	walk(p, { X = 0, Z = char[p].PrimaryPart.Position.Z }, 60)
	walk(p, { X = nest.Position.X, Z = nest.Position.Z - 4 }, 200)
	return nest
end
local nest = goTo(ann, 1)
trigger(promptOf(nest), ann)
check("carrying", ann:GetAttribute("Carrying") and char[ann]:FindFirstChild("CarriedEgg"))
check("monster spawned", #workspace.Chasers:GetChildren() == 1)
check("nest emptied", not promptOf(nest).Enabled)
check("guardian left its place", Map.Stages.Stage1.Guardian.Sphere.Transparency == 1)
local caught = walk(ann, { X = 0, Z = -10, carry = true }, 60)
check("starting speed outruns monster 1", not caught)
check("monster gone in safe zone", #workspace.Chasers:GetChildren() == 0)
local goal = placedAt(base, 0, -20)
walk(ann, { X = 0, Z = goal.Z }, 60)
walk(ann, { X = goal.X, Z = goal.Z }, 60)
step(0.5)
check("egg placed in base", eggs(ann) == 1 and not ann:GetAttribute("Carrying"))
local before = cash(ann)
step(10)
check("egg earns 1-3-10 per second", cash(ann) - before >= 9, cash(ann) - before)
step(15)
check("egg hatched, income doubled", ann:GetAttribute("Income") % 2 == 0 and base:FindFirstChild("SlotModel1"):FindFirstChild("Wedge"))
check("nest refilled", promptOf(nest).Enabled)

print("stage 4 is too fast for a beginner")
ann:SetAttribute("x", 0)
nest = goTo(kid, 4)
trigger(promptOf(nest), kid)
walk(kid, { X = 0, Z = 260, carry = true }, 5)
step(3)
check("starting shield used first", kid:GetAttribute("Shields") == 0)
walk(kid, { X = 0, Z = -10, carry = true }, 60)
step(0.3)
check("then caught, egg lost, back in base", not kid:GetAttribute("Carrying") and eggs(kid) == 0 and (char[kid].PrimaryPart.Position - kidBase.SpawnPad.Position).Magnitude < 5)

print("treadmill")
char[ann]:PivotTo(CFrame.new(base.Treadmill.Belt.Position + Vector3.new(0, 3.5, 0)))
step(60)
check("trains up to level 1 cap", ann:GetAttribute("Speed") == 24, ann:GetAttribute("Speed"))
check("walk speed follows", char[ann].Humanoid.WalkSpeed == 24)
adminDo(ann, { Op = "cash", Target = 1, Amount = 1000 })
before = cash(ann)
trigger(promptOf(base.Treadmill.Upgrade), ann)
check("upgrade bought", ann:GetAttribute("Tread") == 2 and cash(ann) < before)
step(60)
check("new cap reached", ann:GetAttribute("Speed") == 32, ann:GetAttribute("Speed"))

print("admin")
before = cash(kid)
adminDo(kid, { Op = "cash", Target = 2, Amount = 1e9 })
check("non-admin request ignored", cash(kid) == before)
adminDo(ann, { Op = "cash", Target = 2, Amount = 5000 })
check("cash to a player", cash(kid) == before + 5000)
adminDo(ann, { Op = "cash", Target = "all", Amount = 0 / 0 })
adminDo(ann, { Op = "egg", Target = 2, Stage = 99, Variant = "Gold" })
adminDo(ann, { Op = "egg", Target = 2, Stage = 1.5, Variant = "Gold" })
adminDo(ann, "junk")
check("bad input ignored", cash(kid) == before + 5000 and eggs(kid) == 0)
for _, v in { "Normal", "Gold", "Rainbow" } do adminDo(ann, { Op = "egg", Target = 2, Stage = 8, Variant = v }) end
check("eggs to a player", eggs(kid) == 3 and kid:GetAttribute("Income") == 7000 * 14)
for s = 1, 4 do adminDo(ann, { Op = "egg", Target = 2, Stage = s, Variant = "Normal" }) end
check("full base: extra egg waits", eggs(kid) == 6)
trigger(promptOf(kidBase.Slots.Slot7), kid)
step(1.5)
check("bought slot 7, waiting egg arrives", eggs(kid) == 7)
local n = eggs(kid)
sig(promptOf(kidBase.Slots.Slot1), "Triggered"):Fire(ann)
step(0.1)
check("cannot sell from someone else's base", eggs(kid) == n)
trigger(promptOf(kidBase.Slots.Slot1), kid)
check("owner can sell", eggs(kid) == n - 1)
adminDo(ann, { Op = "fly", Target = 2 })
check("fly to a player", kid:GetAttribute("CanFly"))
adminDo(ann, { Op = "speed", Target = 1, Amount = 9999 })
check("speed is capped", ann:GetAttribute("Speed") == 200)

print("client screens")
local gui = ann.PlayerGui.EggEmpire
local flyButton = gui.Left:FindFirstChild("תעופה")
sig(flyButton, "Activated"):Fire()
step(0.1)
check("fly button starts flying", char[ann].HumanoidRootPart:FindFirstChildOfClass("LinearVelocity") ~= nil)
sig(flyButton, "Activated"):Fire()
step(0.1)
check("and stops", char[ann].HumanoidRootPart:FindFirstChildOfClass("LinearVelocity") == nil)
for _, b in gui:GetDescendants() do
	if b:IsA("TextButton") and b.Parent then sig(b, "Activated"):Fire() step(0.25) end
end
check("every button works", #problems == 0)

print("all stages, all looks")
for s = 1, 8 do for _, v in { "Normal", "Gold", "Rainbow" } do adminDo(ann, { Op = "egg", Target = 1, Stage = s, Variant = v }) end end
adminDo(ann, { Op = "speed", Target = 1, Amount = 90 })
for s = 1, 8 do
	nest = goTo(ann, s)
	trigger(promptOf(nest), ann)
	check("escape stage " .. s, not walk(ann, { X = 0, Z = -10, carry = true }, 60))
	spawnCharacter(ann) -- reset with the egg in hand
	step(1)
	check("  reset drops the egg", not ann:GetAttribute("Carrying") and #workspace.Chasers:GetChildren() == 0)
end

print("saving and purchases")
local Config = cache[game:GetService("ReplicatedStorage").Shared.Config]
Config.Products[1].Id = 777
before = cash(ann)
local receipt = { PlayerId = 1, ProductId = 777, PurchaseId = "abc" }
local granted = Enum.ProductPurchaseDecision.PurchaseGranted
local result
storesDown = true
task.spawn(function() result = receiptHandler(receipt) end)
step(5)
check("not confirmed while saving is down", result ~= nil and result ~= granted)
storesDown = false
task.spawn(function() result = receiptHandler(receipt) end)
step(0.1)
check("confirmed on retry", result == granted)
local receipts = 0
for _, r in db.p1.Receipts do if r == "abc" then receipts += 1 end end
check("granted exactly once", receipts == 1)
local kidCash, kidEggs = cash(kid), eggs(kid)
leave(kid)
step(0.2)
check("base released", kidBase.Sign.Gui.Label.Text == "בסיס פנוי")
kid = join(2, "Kid")
step(1.2)
for _, p in problems do print("EARLY: " .. p) end
check("progress restored", eggs(kid) == kidEggs and cash(kid) >= kidCash)
storesDown = true
local sam = join(3, "Sam")
step(30)
storesDown = false
db.p3 = { Cash = 123 }
leave(sam)
step(1)
check("failed load never overwrites a save", db.p3.Cash == 123)
step(65)
print("  board: " .. Map.Lobby.TopBoard.Gui.Row1.Text .. " | " .. Map.Lobby.TopBoard.Gui.Row2.Text)
check("top money board filled", Map.Lobby.TopBoard.Gui.Row2.Text ~= "")
for _, f in closers do task.spawn(f) end
step(1)

print(passed .. " checks passed, " .. #problems .. " problems")
for _, p in problems do print("PROBLEM: " .. p) end
if #problems > 0 then require("@lune/process").exit(1) end
