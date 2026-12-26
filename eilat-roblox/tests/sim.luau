-- סימולציה: מריץ את הסקריפטים האמיתיים מתוך Eilat.rbxl מול חיקוי קטן של רובלוקס.
-- בודק לוגיקה (כניסה, קנייה, מעצר, חתימה, כלא, ירי). לא בודק פיזיקה.
--   lune run tests/sim
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local process = require("@lune/process")
local real = roblox.deserializePlace(fs.readFile("Eilat.rbxl"))

---------------------------------------------------------------- זמן מדומה
local now, queue = 0, {}
local failures = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(failures, tostring(err) .. "\n" .. debug.traceback(co))
		print(failures[#failures])
	end
end
local task = {}
function task.spawn(f, ...)
	local co = type(f) == "thread" and f or coroutine.create(f)
	resume(co, ...)
	return co
end
function task.delay(t, f, ...)
	table.insert(queue, { at = now + t, co = coroutine.create(f), args = { ... } })
end
function task.defer(f, ...)
	task.delay(0, f, ...)
end
function task.wait(t)
	t = math.max(t or 0, 1 / 60)
	table.insert(queue, { at = now + t, co = coroutine.running(), args = { t } })
	return coroutine.yield()
end
local function advance(seconds)
	local stop = now + seconds
	while true do
		local best
		for i, item in queue do
			if item.at <= stop and (not best or item.at < queue[best].at) then
				best = i
			end
		end
		if not best then
			break
		end
		local item = table.remove(queue, best)
		now = math.max(now, item.at)
		resume(item.co, table.unpack(item.args))
	end
	now = stop
end

---------------------------------------------------------------- Instance מדומה
local function signal()
	local list = {}
	local s = {}
	function s:Connect(f)
		local c = { f = f }
		function c:Disconnect()
			local i = table.find(list, c)
			if i then
				table.remove(list, i)
			end
		end
		table.insert(list, c)
		return c
	end
	function s:Once(f)
		local c
		c = s:Connect(function(...)
			c:Disconnect()
			f(...)
		end)
		return c
	end
	function s:Fire(...)
		for _, c in table.clone(list) do
			task.spawn(c.f, ...)
		end
	end
	return s
end

local isa = {
	Part = { "BasePart" }, WedgePart = { "BasePart" }, SpawnLocation = { "BasePart", "Part" }, Seat = { "BasePart" },
	VehicleSeat = { "BasePart" }, TextLabel = { "GuiObject" }, TextButton = { "GuiObject" }, TextBox = { "GuiObject" },
	Frame = { "GuiObject" }, ImageLabel = { "GuiObject" }, ScrollingFrame = { "GuiObject" }, ViewportFrame = { "GuiObject" },
}
local signals = { "AttributeChanged", "Activated", "Deactivated", "Equipped", "Unequipped", "Destroying", "ChildAdded",
	"ChildRemoved", "InputBegan", "InputChanged", "InputEnded", "Died", "Seated", "CharacterAdded", "CharacterAppearanceLoaded", "PlayerAdded", "PlayerRemoving",
	"PromptTriggered", "RenderStepped", "Heartbeat", "OnServerEvent", "OnClientEvent" }
local M, meta = {}, {}
local function new(class, realInstance)
	local o = setmetatable({}, meta)
	rawset(o, "_p", { ClassName = class, Name = class })
	rawset(o, "_c", {})
	rawset(o, "_a", {})
	rawset(o, "_s", {})
	rawset(o, "_changed", {})
	rawset(o, "_r", realInstance)
	if class == "Humanoid" then
		o._p.Health = 100
	end
	return o
end
meta.__index = function(o, k)
	if M[k] then
		return M[k]
	end
	if o._p[k] ~= nil then
		return o._p[k]
	end
	if table.find(signals, k) then
		o._s[k] = o._s[k] or signal()
		return o._s[k]
	end
	for _, child in o._c do
		if child._p.Name == k then
			return child
		end
	end
	if rawget(o, "_r") then
		local ok, v = pcall(function()
			return rawget(o, "_r")[k]
		end)
		if ok then
			return v
		end
	end
	return nil
end
meta.__newindex = function(o, k, v)
	if k == "Parent" then
		local old = o._p.Parent
		if old then
			table.remove(old._c, table.find(old._c, o))
		end
		o._p.Parent = v
		if v then
			table.insert(v._c, o)
			if o._p.ClassName == "Tool" and old ~= v then
				if v:FindFirstChildOfClass("Humanoid") then
					o.Equipped:Fire()
				elseif old and old:FindFirstChildOfClass("Humanoid") then
					o.Unequipped:Fire()
				end
			end
			v.ChildAdded:Fire(o)
		end
		return
	end
	o._p[k] = v
	if o._changed[k] then
		o._changed[k]:Fire()
	end
	if k == "Sit" and v == false and o._p.SeatPart then
		local seat = o._p.SeatPart
		o._p.SeatPart = nil
		seat.Occupant = nil
		o.Seated:Fire(false)
	end
end
function M:GetChildren() return table.clone(self._c) end
function M:GetDescendants()
	local out = {}
	local function walk(x)
		for _, c in x._c do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function M:FindFirstChild(name, deep)
	for _, c in deep and self:GetDescendants() or self._c do
		if c._p.Name == name then return c end
	end
	return nil
end
function M:WaitForChild(name)
	local c = self:FindFirstChild(name)
	assert(c, "WaitForChild would hang: " .. self.Name .. "." .. name)
	return c
end
function M:FindFirstChildOfClass(class)
	for _, c in self._c do
		if c._p.ClassName == class then return c end
	end
	return nil
end
function M:FindFirstAncestorOfClass(class)
	local n = self.Parent
	while n and n.ClassName ~= class do n = n.Parent end
	return n
end
function M:IsA(class)
	local own = self._p.ClassName
	return own == class or (isa[own] and table.find(isa[own], class) ~= nil) or false
end
function M:GetAttribute(k) return self._a[k] end
function M:SetAttribute(k, v)
	if self._a[k] ~= v then
		self._a[k] = v
		self.AttributeChanged:Fire(k)
		if self._changed["@" .. k] then self._changed["@" .. k]:Fire() end
	end
end
function M:GetPropertyChangedSignal(k)
	self._changed[k] = self._changed[k] or signal()
	return self._changed[k]
end
function M:GetAttributeChangedSignal(k) return self:GetPropertyChangedSignal("@" .. k) end
function M:Destroy()
	if self._p.Destroyed then return end
	self._p.Destroyed = true
	self.Destroying:Fire()
	for _, c in self:GetChildren() do c:Destroy() end
	self.Parent = nil
end
function M:Clone()
	local copy = new(self.ClassName, rawget(self, "_r"))
	for k, v in self._p do
		if k ~= "Parent" then copy._p[k] = v end
	end
	for k, v in self._a do copy._a[k] = v end
	for _, c in self._c do c:Clone().Parent = copy end
	return copy
end
function M:PivotTo(cf)
	rawget(self, "_p").Pivot = cf
	local root = self:FindFirstChild("HumanoidRootPart") or self:FindFirstChild("Chassis")
	if root then root.CFrame, root.Position = cf, cf.Position end
	local head = self:FindFirstChild("Head")
	if head then head.Position = cf.Position + roblox.Vector3.new(0, 1.5, 0) end
end
function M:GetPivot() return self._p.Pivot end
function M:TakeDamage(n)
	self.Health = math.max(0, self.Health - n)
	if self.Health == 0 then self.Died:Fire() end
end
function M:Sit(humanoid) -- Seat:Sit
	self.Occupant = humanoid
	humanoid.SeatPart = self
	humanoid.Seated:Fire(true, self)
end
function M:ClearAllChildren() for _, c in self:GetChildren() do c:Destroy() end end
function M:Emit() end
function M:PreloadAsync() end
function M:IsDescendantOf(other)
	local n = self.Parent
	while n and n ~= other do n = n.Parent end
	return n ~= nil
end
function M:Play() self._p.IsPlaying = true end
function M:Stop() self._p.IsPlaying = false end
function M:EquipTool(tool) -- Humanoid
	self:UnequipTools()
	tool.Parent = self.Parent
end
function M:UnequipTools()
	for _, t in self.Parent:GetChildren() do
		if t:IsA("Tool") then t.Parent = self._p.Bag end
	end
end

local function convert(r)
	local o = new(r.ClassName, r)
	o._p.Name = r.Name
	if r:IsA("BasePart") then
		o._p.Position = r.CFrame.Position
		o._p.AssemblyLinearVelocity, o._p.AssemblyAngularVelocity = roblox.Vector3.new(0, 0, 0), roblox.Vector3.new(0, 0, 0)
	end
	if r:IsA("Attachment") then
		o._p.WorldCFrame, o._p.WorldPosition = r.CFrame, r.CFrame.Position
	end
	for k, v in r:GetAttributes() do o._a[k] = v end
	for _, c in r:GetChildren() do convert(c).Parent = o end
	if r.ClassName == "Model" and r.PrimaryPart then
		o._p.PrimaryPart = o:FindFirstChild(r.PrimaryPart.Name)
	end
	return o
end

---------------------------------------------------------------- שירותים
local services = {}
for _, name in { "Lighting", "Workspace", "ReplicatedStorage", "ServerStorage", "Teams", "ServerScriptService" } do
	services[name] = convert(real:GetService(name))
end
for _, name in { "Players", "ProximityPromptService", "PhysicsService", "RunService", "UserInputService", "TweenService", "Debris", "TextService", "DataStoreService", "StarterGui", "ContentProvider", "VoiceChatService" } do
	services[name] = new(name)
end
local coreShown
local voice = {} -- [UserId] = האם יש לו קול. nil = רובלוקס לא ענתה
rawset(services.VoiceChatService, "IsVoiceEnabledForUserIdAsync", function(_, id) assert(voice[id] ~= nil, "http") return voice[id] end)
rawset(services.StarterGui, "SetCoreGuiEnabled", function(_, kind, on)
	coreShown = on
end)
local workspace, players = services.Workspace, services.Players
workspace.CurrentCamera = new("Camera")
workspace.CurrentCamera.FieldOfView = 70
workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(1280, 720)
workspace.CurrentCamera.CameraType = roblox.Enum.CameraType.Custom
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 14)
local terrain = workspace:FindFirstChildOfClass("Terrain") or new("Terrain")
rawset(terrain, "FillBlock", function() end)
rawset(terrain, "SetMaterialColor", function() end)
local voxels = { blocks = 0, solid = 0, bad = 0, city = 0 }
rawset(terrain, "WriteVoxels", function(_, region, cell, materials, amounts)
	voxels.blocks += 1
	local size = (region.b - region.a) / cell
	if #materials ~= size.X or #materials[1] ~= size.Y or #materials[1][1] ~= size.Z then voxels.bad += 1 end
	for i, plane in amounts do
		for j, row in plane do
			for k, amount in row do
				if amount > 0 then
					voxels.solid += 1
					local x, z = region.a.X + (i - 0.5) * cell, region.a.Z + (k - 0.5) * cell
					if math.abs(x) < 334 and z > -624 then voxels.city += 1 end
					if j == #plane or materials[i][j][k] == roblox.Enum.Material.Air then voxels.bad += 1 end
				end
			end
		end
	end
end)
workspace._p.Terrain = terrain
local rayHit
local moved, spun, foamed
rawset(workspace, "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames, "BulkMoveTo: mismatched lists")
	if #parts > 0 and parts[1].Name == "Foam" then foamed = frames elseif #parts > 0 and parts[1].Name == "Rim" then spun = frames else moved = frames end
end)
rawset(workspace, "GetServerTimeNow", function() return now end)
rawset(workspace, "Raycast", function() return rayHit end)
rawset(workspace, "GetPartBoundsInBox", function() return {} end)
rawset(workspace.CurrentCamera, "ViewportPointToRay", function()
	return { Origin = roblox.Vector3.new(0, 10, 0), Direction = roblox.Vector3.new(0, 0, -1) }
end)
rawset(services.PhysicsService, "RegisterCollisionGroup", function() end)
rawset(services.PhysicsService, "CollisionGroupSetCollidable", function() end)
rawset(services.UserInputService, "GetMouseLocation", function() return roblox.Vector2.new(10, 10) end)
rawset(services.TweenService, "Create", function(_, item, _, goal)
	return { Play = function()
		for k, v in goal do item[k] = v end
	end }
end)
rawset(services.Debris, "AddItem", function(_, item, t) task.delay(t, function() item:Destroy() end) end)
rawset(services.RunService, "IsStudio", function() return false end)
rawset(services.TextService, "FilterStringAsync", function(_, text)
	return { GetNonChatStringForBroadcastAsync = function()
		return (string.gsub(text, "רעעע", "####"))
	end }
end)
local saved, storeDown = {}, false
rawset(services.DataStoreService, "GetDataStore", function()
	return {
		GetAsync = function(_, k) assert(not storeDown, "down"); return saved[k] and serde.decode("json", saved[k]) end,
		UpdateAsync = function(_, k, change)
			assert(not storeDown, "down")
			local new = change(saved[k] and serde.decode("json", saved[k]) or nil)
			if new ~= nil then saved[k] = serde.encode("json", new) end -- גם מוודא שהנתונים ניתנים לשמירה
			return new and serde.decode("json", saved[k])
		end,
	}
end)
local all = {}
rawset(players, "GetPlayers", function() return table.clone(all) end)
rawset(players, "GetPlayerByUserId", function(_, id)
	for _, p in all do if p.UserId == id then return p end end
	return nil
end)
rawset(players, "GetPlayerFromCharacter", function(_, c)
	for _, p in all do if c and p.Character == c then return p end end
	return nil
end)

local source = services.ReplicatedStorage.Config._r.Source
local Config = luau.load(source, { environment = { tostring = tostring } })()
for name in Config.Sounds do
	assert(fs.isFile("sounds/" .. name .. ".ogg"), "חסר קובץ קול: " .. name)
	assert(Config.Sounds[name] == "", "המספרים שייכים לחשבון של בעל המשחק")
end
Config.Sounds.inoko_run, Config.Sounds.start_electric = "rbxassetid://111", 222 -- שתי הצורות מותרות
Config.Sounds.policecar_run, Config.Sounds.car_idle, Config.Sounds.siren_wail = "333", " 444 ", "555"
assert(#Config.Admins == 2 and table.find(Config.Admins, 8575753551) and table.find(Config.Admins, 10341326641), "רשימת המנהלים")
Config.Admins = { 1 }
local shared = services.ReplicatedStorage.Remotes
local clientRemotes = {}
for _, name in { "Push", "Effect" } do
	rawset(shared[name], "FireClient", function(_, p, ...) clientRemotes[p][name].OnClientEvent:Fire(...) end)
	rawset(shared[name], "FireAllClients", function(_, ...)
		for _, p in all do clientRemotes[p][name].OnClientEvent:Fire(...) end
	end)
end

local sources = { Games = fs.readFile("src/Games.luau"), Play = fs.readFile("src/Play.luau"), Style = fs.readFile("src/Style.luau"), Ride = fs.readFile("src/Ride.luau"), Skins = fs.readFile("src/Skins.luau") }
local logoArt, Codes = require("../src/Logo"), require("../src/Codes")
local bound
local function environment(over)
	local game = { JobId = "test", CreatorType = roblox.Enum.CreatorType.User, CreatorId = 1 }
	function game:GetService(name) return (over and over[name]) or services[name] end
	function game:BindToClose(f) bound = f end
	function game:IsLoaded() return true end
	local env
	env = {
		script = { Parent = services.ServerScriptService }, Region3 = { new = function(a, b) return { a = a, b = b } end },
		game = game, workspace = workspace, task = task, warn = function(...) print("  warn:", ...) end,
		Instance = { new = function(c) return new(c) end },
		require = function(module)
			if module.Name == "Land" then return luau.load(module._r.Source, { debugName = "Land", environment = env })() end
			if module.Name == "Logo" then return logoArt end
			if module.Name == "Codes" then return Codes end
			if sources[module.Name] then return luau.load(sources[module.Name], { debugName = module.Name, environment = env })() end
			return module.Name == "Phone" and luau.load(services.ReplicatedStorage.Phone._r.Source, { debugName = "Phone", environment = env })() or Config
		end,
		os = { clock = function() return now end, date = os.date, time = function() return 1e9 + math.floor(now) end },
		typeof = function(v)
			return getmetatable(v) == meta and "Instance" or type(v) == "userdata" and "Vector3" or type(v)
		end,
		Vector3 = setmetatable({ zero = roblox.Vector3.new(0, 0, 0) }, { __index = roblox.Vector3 }), Vector2 = setmetatable({ zero = roblox.Vector2.new(0, 0) }, { __index = roblox.Vector2 }),
		CFrame = roblox.CFrame, Color3 = roblox.Color3, UDim = roblox.UDim, UDim2 = roblox.UDim2, Enum = roblox.Enum,
		RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
		ColorSequenceKeypoint = { new = function(_, c) return { Value = c } end },
		ColorSequence = { new = function(a, b) if type(a) == "table" then return { Keypoints = a } end return { Keypoints = { { Value = a }, { Value = b or a } } } end }, NumberSequence = roblox.NumberSequence, NumberRange = roblox.NumberRange,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		TweenInfo = { new = function() return {} end },
	}
	return env
end
local function run(sourceText, name, env)
	task.spawn(luau.load(sourceText, { debugName = name, environment = env }))
end

---------------------------------------------------------------- שחקנים
local function join(id, name)
	local p = new("Player")
	p.Name, p.DisplayName, p.UserId = name, name, id
	p.Parent = players
	new("Backpack").Parent = p
	local pg = new("PlayerGui")
	pg.Parent = p
	rawset(p, "LoadCharacterAsync", function()
		if p.Character then p.Character:Destroy() end
		for _, t in p.Backpack:GetChildren() do t:Destroy() end
		local c = new("Model")
		c.Name = name
		for _, part in { "HumanoidRootPart", "Head", "UpperTorso", "LeftLowerArm" } do
			local x = new("Part")
			x.Name, x.Size = part, roblox.Vector3.new(2, 2, 1)
			x.Transparency, x.Color = 0, roblox.Color3.fromRGB(200, 150, 120)
			x.Parent = c
		end
		new("Humanoid").Parent = c
		c.Humanoid.Bag, c.Humanoid.MaxHealth = p.Backpack, 100
		c.Parent = workspace
		p.Character = c
		c:PivotTo(roblox.CFrame.new(90 + id, 3, 14))
		p.CharacterAdded:Fire(c)
	end)
	table.insert(all, p)
	local rs, folder = new("ReplicatedStorage"), new("Folder")
	new("ModuleScript").Parent = rs
	rs._c[1].Name = "Config"
	new("ModuleScript").Parent = rs
	rs._c[2].Name = "Phone"
	new("ModuleScript").Parent = rs
	rs._c[3].Name = "Logo"
	new("ModuleScript").Parent = rs
	rs._c[4].Name = "Play"
	for _, name in { "Style", "Ride", "Skins" } do
		local m = new("ModuleScript")
		m.Name, m.Parent = name, rs
	end
	folder.Name = "Remotes"
	folder.Parent = rs
	for _, r in { "Request", "Push", "Shoot", "Effect" } do
		local x = new("RemoteEvent")
		x.Name = r
		x.Parent = folder
	end
	rawset(folder.Request, "InvokeServer", function(_, ...) return shared.Request.OnServerInvoke(p, ...) end)
	rawset(folder.Shoot, "FireServer", function(_, ...) shared.Shoot.OnServerEvent:Fire(p, ...) end)
	clientRemotes[p] = folder
	services.ReplicatedStorage.VehicleDetails:Clone().Parent = rs
	services.ReplicatedStorage.Outfits:Clone().Parent = rs
	local mine = setmetatable({}, { __index = function(_, k) return k == "LocalPlayer" and p or players[k] end })
	run(real:GetService("StarterPlayer").StarterPlayerScripts.Client.Source, "Client", environment({
		Players = mine, ReplicatedStorage = rs, UserInputService = services.UserInputService,
	}))
	players.PlayerAdded:Fire(p)
	advance(0.1)
	return p
end
local function leave(p)
	table.remove(all, table.find(all, p))
	p.Parent = nil
	players.PlayerRemoving:Fire(p)
	advance(0.1)
end
local function ui(p, name) return p.PlayerGui.Eilat:FindFirstChild(name, true) end
local function press(p, win, label)
	for _, b in ui(p, win):GetDescendants() do
		if b:IsA("TextButton") and string.find(b.Text, label, 1, true) then
			b.Activated:Fire()
			advance(0.05)
			return
		end
	end
	error("no button " .. label .. " in " .. win)
end
local function enter(p, first, last)
	local boxes = {}
	for _, x in ui(p, "IdForm"):GetDescendants() do
		if x.ClassName == "TextBox" then table.insert(boxes, x) end
	end
	boxes[1].Text, boxes[2].Text = first, last
	press(p, "IdForm", "להוציא")
end
local function equip(p, name)
	for _, t in p.Character:GetChildren() do
		if t:IsA("Tool") then t.Parent = p.Backpack end
	end
	local tool = p.Backpack:FindFirstChild(name)
	assert(tool, "no tool " .. name)
	tool.Parent = p.Character
	return tool
end
local function promptFor(kind, id)
	for _, x in workspace:GetDescendants() do
		if x.ClassName == "ProximityPrompt" and x:GetAttribute("Kind") == kind and x:GetAttribute("Item") == id then return x end
	end
	error("no prompt")
end
local function use(p, prompt)
	services.ProximityPromptService.PromptTriggered:Fire(prompt, p)
	advance(0.05)
end
local passed = 0
local function check(name, value)
	if value then passed += 1 else table.insert(failures, "FAILED: " .. name) end
	print((value and "ok    " or "FAIL  ") .. name)
end

---------------------------------------------------------------- שמירת מסכים לתמונה
local shots = {}
local function snap(p, name)
	local function dump(o)
		local function u(v) return v and { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } or { 0, 0, 0, 0 } end
		local function col(v) return v and { v.R, v.G, v.B } end
		local out = { class = o.ClassName, name = o.Name, pos = u(o.Position), size = u(o.Size),
			anchor = o.AnchorPoint and { o.AnchorPoint.X, o.AnchorPoint.Y } or { 0, 0 }, bg = col(o.BackgroundColor3),
			bt = o.BackgroundTransparency or 0, text = o.Text, tt = o.TextTransparency, hint = o.PlaceholderText, ts = o.TextSize, tc = col(o.TextColor3),
			align = o.TextXAlignment and o.TextXAlignment.Name or "Center", rot = o.Rotation, clip = o.ClipsDescendants, z = o.ZIndex, kids = {} }
		for _, c in o._c do
			if c:IsA("GuiObject") and c.Visible ~= false then table.insert(out.kids, dump(c))
			elseif c.ClassName == "UICorner" then out.radius = c.CornerRadius.Offset
			elseif c.ClassName == "UIListLayout" then out.gap = c.Padding.Offset
			elseif c.ClassName == "UIScale" then out.scale = c.Scale
			elseif c.ClassName == "UIGradient" and c.Color then
				out.grad = { c.Rotation or 0 }
				for _, k in c.Color.Keypoints do local v = col(k.Value) table.insert(v, k.Time) table.insert(out.grad, v) end
			elseif c.ClassName == "UIGradient" and c.Transparency then
				out.fade = { c.Rotation or 0 }
				for _, k in c.Transparency.Keypoints do table.insert(out.fade, { k.Time, k.Value }) end
			elseif c.ClassName == "UIStroke" then out.stroke = { col(c.Color), c.Thickness or 1, c.Transparency or 0 } end
		end
		return out
	end
	local kids = {}
	for _, c in p.PlayerGui.Eilat._c do
		if c:IsA("GuiObject") and c.Visible ~= false then table.insert(kids, dump(c)) end
	end
	table.insert(shots, { name = name, kids = kids })
end

local function app(p, name)
	ui(p, "App_" .. name).Activated:Fire()
	advance(0.3)
end
local function stored(id) return serde.decode("json", saved["p_" .. id]) end

---------------------------------------------------------------- הבדיקות
run(real:GetService("ServerScriptService").Server.Source, "Server", environment())
advance(0.1)

local admin = join(1, "OwnerDemo")
check("בכניסה נפתח טופס תעודת זהות, בלי דמות", ui(admin, "IdForm").Visible and admin.Character == nil)
local art, artLogo = logoArt, ui(admin, "Logo")
check("הלוגו מצויר במסך הפתיחה", #art.Data % 9 == 0 and #artLogo._c == #art.Data / 9 and artLogo.Parent.Name == "Intro")
snap(admin, "idform")
enter(admin, "א", "כהן")
check("שם קצר מדי נדחה", admin:GetAttribute("IdNumber") == nil)
enter(admin, "רעעע", "כהן")
check("שם שהסינון חוסם נדחה", admin:GetAttribute("IdNumber") == nil)
enter(admin, "דני", "ים")
check("תעודה נוצרה והדמות נכנסה", admin:GetAttribute("RpName") == "דני ים" and admin.Character ~= nil)
check("תעודת זהות ורישיון בסרגל", admin.Backpack:FindFirstChild("תעודת זהות") and admin.Backpack:FindFirstChild("רישיון נהיגה"))
check("מי שה-ID שלו ברשימה הוא אדמין", admin:GetAttribute("IsAdmin") == true)
advance(5)
do
	local board = admin.PlayerGui:FindFirstChild("LogoSign")
	check("אחרי הכניסה הלוגו עובר לשלט מעל הכיכר", board and artLogo.Parent == board and board.Adornee.Name == "LogoSign" and #artLogo._c == #art.Data / 9)
end
snap(admin, "idcard")

local guest = join(2, "GuestDemo")
enter(guest, "נועה", "גל")
check("שחקן רגיל לא אדמין, והפאנל לא קיים אצלו", guest:GetAttribute("IsAdmin") == false and ui(guest, "Admin") == nil and ui(admin, "Admin") ~= nil)

-- רכבים
use(guest, promptFor("vehicle", "tmaxa"))
check("אין מספיק כסף: אין קנייה", guest:GetAttribute("Vehicles") == "" and guest:GetAttribute("Money") == 5000)
use(guest, promptFor("vehicle", "inoko"))
check("קניית קורקינט", guest:GetAttribute("Vehicles") == "inoko" and guest:GetAttribute("Money") == 3500)
use(guest, promptFor("vehicle", "inoko"))
check("אין חיוב כפול", guest:GetAttribute("Money") == 3500)
local vehicle = workspace.ActiveVehicles:GetChildren()[1]
use(admin, vehicle.Chassis.ProximityPrompt)
check("זר לא יכול לנהוג", vehicle.DriverSeat.Occupant == nil)
use(guest, vehicle.Chassis.ProximityPrompt)
check("הבעלים עולה על הרכב", vehicle.DriverSeat.Occupant ~= nil)
vehicle.DriverSeat.ThrottleFloat, vehicle.DriverSeat.SteerFloat = 1, 0
vehicle.Chassis.AssemblyLinearVelocity = vehicle.Chassis.CFrame.LookVector * 40
for _ = 1, 120 do
	services.RunService.Heartbeat:Fire(1 / 60)
end
local top = vehicle.Chassis.Drive.PlaneVelocity.Magnitude
check("גז מאיץ עד המהירות המרבית ולא מעבר", top > 44 and top <= 45.01)
check("נוסעים לכיוון שהרכב פונה אליו", vehicle.Chassis.CFrame.LookVector:Dot(roblox.Vector3.new(vehicle.Chassis.Drive.PlaneVelocity.X, 0, vehicle.Chassis.Drive.PlaneVelocity.Y)) > 44)
local tires = {}
for _, part in vehicle:GetChildren() do
	if part.Name == "Tire" then table.insert(tires, part) end
end
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 14)
vehicle.Chassis.Position = roblox.Vector3.new(90, 3, 14)
vehicle.Chassis.AssemblyAngularVelocity = roblox.Vector3.new(0, 0, 0)
local steerBefore, spinBefore = vehicle.Steer.Weld.C0, tires[1].Weld.C0
vehicle.DriverSeat.SteerFloat = -1
for _ = 1, 20 do services.RunService.RenderStepped:Fire(1 / 60) end
local bar = steerBefore:Inverse() * vehicle.Steer.Weld.C0
check("בפנייה שמאלה הכידון פונה שמאלה", bar.LookVector.X < -0.05)
local rolled = spinBefore:Inverse() * tires[1].Weld.C0
local hum = vehicle.Chassis:FindFirstChild("inoko_run")
do -- קפיצים
	local frames = function(n) for _ = 1, n do services.RunService.RenderStepped:Fire(1 / 60) end end
	local chassis, rest = vehicle.Chassis, vehicle.Body.Weld.C0
	local forward = chassis.CFrame.LookVector
	local travel = vehicle:GetAttribute("Travel")
	local cruise = chassis.AssemblyLinearVelocity
	rayHit = { Position = roblox.Vector3.new(90, 0.8 + 0, 14), Material = roblox.Enum.Material.Asphalt }
	rayHit.Position = roblox.Vector3.new(90, chassis.CFrame.Position.Y - 2.2, 14)
	frames(120)
	local sag = -vehicle.Body.Weld.C0.Position.Y
	check("הקפיצים שוקעים קצת תחת הנהג", sag > travel * 0.1 and sag < travel * 0.6)
	local wheelY = (vehicle.Body.Weld.C0 * vehicle.Rear.Weld.C0 * tires[2].Weld.C0).Position.Y
	check("הגלגל נשאר על הכביש כשהמרכב שוקע", math.abs(wheelY - (tires[2]:GetAttribute("Center").Y - 2.2)) < 0.03)
	local coil
	for _, d in { vehicle:FindFirstChild("Details") } do coil = d:FindFirstChild("RearCoil") or coil end
	-- בלימה: האף צולל; האצה: האף עולה
	for v = 40, 4, -2 do chassis.AssemblyLinearVelocity = forward * v; frames(1) end
	local dive = vehicle.Body.Weld.C0.LookVector.Y
	frames(120)
	for v = 4, 40, 1 do chassis.AssemblyLinearVelocity = forward * v; frames(2) end
	local squat = vehicle.Body.Weld.C0.LookVector.Y
	check("בלימה מורידה את האף והאצה מרימה", dive < -0.01 and squat > 0.005)
	-- נחיתה
	frames(60)
	now += 1
	for _, sound in chassis:GetChildren() do if sound.Name == "suspension" then sound.Volume = 0 end end
	chassis.AssemblyLinearVelocity = forward * 40 - roblox.Vector3.new(0, 30, 0); frames(3)
	chassis.AssemblyLinearVelocity = forward * 40
	local deep, high, count = 0, 0, 0
	for i = 1, 60 do
		frames(1)
		local y = -vehicle.Body.Weld.C0.Position.Y
		deep, high = math.max(deep, y), i > 5 and math.min(high, y - sag) or 0
	end
	check("בנחיתה הקפיץ נסגר עד הסוף, נשמעת חבטה והוא קופץ בחזרה", deep > travel * 0.9 and deep <= travel * 1.05 and high < -0.01 and chassis.suspension.Volume > 0.2)
	frames(180)
	check("ואז נרגע", math.abs(-vehicle.Body.Weld.C0.Position.Y - sag) < travel * 0.2)
	rayHit.Position += roblox.Vector3.new(0, 0.15, 0)
	frames(120)
	check("גלגל על מדרכה עולה והמרכב כמעט לא", vehicle.Body.Weld.C0.Position.Y > -sag + 0.1)
	check("בלי קבצים שומעים קול מובנה או הקלטה מהחנות", string.find(chassis.suspension.SoundId, "rbxasset://sounds/") and chassis.skid.SoundId == "rbxassetid://" .. Config.EngineSounds.skid.Id)
	rayHit = nil
	chassis.AssemblyLinearVelocity = cruise
	frames(20)
	check("מד המהירות מציג את המהירות", ui(guest, "Dash").Visible and ui(guest, "Speed").Text == tostring(math.floor(cruise.Magnitude + 0.5)))
end
do -- הגדרות: קפיצים, הרמת גלגל ומראה
	local input = services.UserInputService
	local chassis, body = vehicle.Chassis, vehicle.Body.Weld
	local function frames(n)
		for _ = 1, n do
			services.RunService.Heartbeat:Fire(1 / 60)
			services.RunService.RenderStepped:Fire(1 / 60)
			now += 1 / 60
		end
	end
	local function set(p, key, index) return shared.Request.OnServerInvoke(p, "setting", { key = key, index = index }).ok end
	local function key(event, code) input[event]:Fire({ KeyCode = roblox.Enum.KeyCode[code], UserInputType = roblox.Enum.UserInputType.Keyboard }, false) end
	local function nose() return chassis.Align.CFrame.LookVector.Y end
	key("InputBegan", "O")
	check("O פותח את ההגדרות", ui(guest, "Settings").Visible)
	snap(guest, "settings")
	advance(1.1)
	ui(guest, "springs1").Activated:Fire()
	check("בוחרים בלי קפיצים והרכב שבחוץ מתעדכן", guest:GetAttribute("Set_springs") == 1 and vehicle:GetAttribute("Springs") == 1)
	frames(30)
	check("בלי קפיצים המרכב לא זז", (body.C0.Position - vehicle.Body:GetAttribute("Rest").Position).Magnitude < 1e-4)
	set(guest, "springs", 2)
	frames(60)
	check("עם קפיצים הוא שוקע שוב", (body.C0.Position - vehicle.Body:GetAttribute("Rest").Position).Magnitude > 0.01)
	check("הגדרה לא חוקית נדחית", not set(guest, "springs", 9) and not set(guest, "springs", "1") and not set(guest, "money", 1) and guest:GetAttribute("Set_springs") == 2)
	set(guest, "springs", 3)
	ui(guest, "Settings").Visible = false
	vehicle.DriverSeat.SteerFloat = 0
	frames(30)
	check("בלי Q אין הרמת גלגל", math.abs(nose()) < 1e-3 and ui(guest, "Wheelie").Visible)
	key("InputBegan", "Q")
	frames(120)
	snap(guest, "wheelie")
	check("Q מרים את הגלגל", nose() > 0.45 and nose() < 0.7)
	key("InputEnded", "Q")
	frames(90)
	check("עוזבים והגלגל יורד, והשיא נשמר", nose() < 0.01 and guest:GetAttribute("BestWheelie") > 1.5)
	set(guest, "wheelie", 1)
	key("InputBegan", "Q")
	frames(40)
	check("הרמת גלגל כבויה בהגדרות", nose() < 0.01 and ui(guest, "Wheelie").Visible == false)
	key("InputEnded", "Q")
	set(guest, "wheelie", 3)
	local tile = ui(guest, "Status"):FindFirstChildOfClass("TextButton")
	local before = tile.UIGradient.Color.Keypoints[1].Value
	set(guest, "theme", 3)
	check("צבעי הכפתורים מתחלפים", tile.UIGradient.Color.Keypoints[1].Value ~= before)
	set(guest, "theme", 1)
	local gear
	for _, d in ui(guest, "Status"):GetDescendants() do if d.Name == "Emoji" and d.Text == "⚙️" then gear = d end end
	local turn = gear.Rotation
	frames(5)
	check("גלגל השיניים מסתובב", gear.Rotation ~= turn)
	set(guest, "motion", 2)
	frames(5)
	check("אפשר לעצור את הסמיילים", gear.Rotation == 0)
	set(guest, "motion", 1)
	advance(1.1)
end
do -- רכב שמגיע לאט מהרשת: הגלגל האחרון מאחר
	local real = vehicle
	local late = real:Clone()
	late.Name = real.Name
	for _, item in late:GetChildren() do if item.Name == "Details" then item:Destroy() end end -- גם של הלקוח השני
	local last
	for _, part in late:GetChildren() do if part.Name == "Tire" then last = part end end
	last.Parent = nil
	late.Parent = workspace.ActiveVehicles
	late.Chassis.Position = real.Chassis.Position
	advance(1)
	for _ = 1, 60 do services.RunService.RenderStepped:Fire(1 / 60) end
	check("בלי כל הגלגלים לא נוגעים ברכב", late:FindFirstChild("Details") == nil)
	last.Parent = late
	for _ = 1, 120 do services.RunService.RenderStepped:Fire(1 / 60) end
	local wheel = 0
	for _, part in late.Details:GetChildren() do if part:GetAttribute("Mount") == last:GetAttribute("Wheel") then wheel += 1 end end
	check("וכשהם מגיעים, כל חלקי הגלגל שם", wheel > 0 and #late.Details:GetChildren() == #services.ReplicatedStorage.VehicleDetails[real.Name]:GetChildren())
	late:Destroy()
	services.RunService.RenderStepped:Fire(1 / 60)
end
do -- קסדה
	local c = guest.Character
	local function toggle() return shared.Request.OnServerInvoke(guest, "helmet").ok end
	local shell = c:FindFirstChild("Helmet")
	check("בעלייה על הרכב הקסדה עולה לבד", shell ~= nil and guest:GetAttribute("Helmet") == true and shell.Paint.Weld.Part0 == c.Head)
	local cap = new("Accessory")
	local handle, spot = new("Part"), new("Attachment")
	handle.Name, handle.Transparency, spot.Name = "Handle", 0, "HairAttachment"
	spot.Parent, handle.Parent, cap.Parent = handle, cap, c
	toggle()
	check("אפשר להוריד בכפתור", c:FindFirstChild("Helmet") == nil and handle.Transparency == 0)
	toggle()
	check("הקסדה מסתירה את השיער", c:FindFirstChild("Helmet") ~= nil and handle.Transparency == 1)
	toggle() toggle()
	local count = 0
	for _, d in c:GetChildren() do if d.Name == "Helmet" then count += 1 end end
	check("אין שתי קסדות", count == 1)
	press(guest, "Status", "להוריד קסדה")
	check("השיער חוזר", handle.Transparency == 0 and guest:GetAttribute("Helmet") == false)
	toggle()
	advance(1.1)
end
do -- שדרוגים בכסף. הרכב של האורח בחוץ
	local id, shop = vehicle.Name, Config.Upgrades
	local function up(p, kind, color) return shared.Request.OnServerInvoke(p, "upgrade", { id = id, kind = kind, color = color }).ok end
	local function frames(n) for _ = 1, n do services.RunService.RenderStepped:Fire(1 / 60) end end
	local had = guest:GetAttribute("Money")
	check("אי אפשר לשדרג רכב שלא שלך", not up(admin, "engine"))
	check("שדרוג לא קיים נדחה", not up(guest, "rocket") and not up(guest, "paint", 99) and not up(guest, "paint", "1") and not up(guest, "glow", 8) and not up(guest, "Order") and guest:GetAttribute("Money") == had)
	advance(1.1)
	local price = math.floor(Config.Vehicles[id].Price * shop.Levels[1])
	shared.Request.OnServerInvoke(admin, "giveMoney", { userId = 2, amount = 50000 })
	had += 50000
	press(guest, "Status", "הרכבים שלי")
	press(guest, "Garage", "לשדרג")
	snap(guest, "upgrade")
	press(guest, "Upgrade", "מנוע ₪")
	check("קונים מנוע מהחלון והכסף יורד", guest:GetAttribute("Money") == had - price and vehicle:GetAttribute("Tune") == "1,0,0,0,0,0")
	local painted = vehicle.Simple:FindFirstChild("Body")
	local before = painted.Color
	ui(guest, "paint1").Activated:Fire()
	ui(guest, "glow5").Activated:Fire()
	frames(2)
	check("צבע ותאורה מופיעים על הרכב", painted.Color ~= before and vehicle.Chassis:FindFirstChild("Glow", true) ~= nil and guest:GetAttribute("Money") == had - price - shop.PaintPrice - shop.GlowPrice)
	snap(guest, "upgrade2")
	advance(1.1)
	local cash, special = guest:GetAttribute("Money"), 9
	ui(guest, "paint9").Activated:Fire()
	check("צבע מיוחד עולה יותר", shop.Colors[special].Special and guest:GetAttribute("Money") == cash - shop.SpecialPrice)
	advance(1.1)
	up(guest, "paint", 16)
	frames(1)
	local first = painted.Color
	now += 1
	frames(1)
	check("צבע קשת מתחלף לבד", painted.Color ~= first)
	up(guest, "paint", 12)
	frames(1)
	check("צבע זהב מתכתי", painted.Material == roblox.Enum.Material.Metal)
	local spot = vehicle.Chassis.CFrame
	vehicle.Chassis.CFrame = vehicle.Body.CFrame -- הבדיקות הזיזו רק את השלדה
	frames(60)
	services.UserInputService.InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode.U }, false)
	services.RunService.Heartbeat:Fire(1 / 60)
	check("U פותח סקינים וסוגר חלונות אחרים", ui(guest, "Skins").Visible and not ui(guest, "Upgrade").Visible)
	snap(guest, "skins")
	shared.Request.OnServerInvoke(admin, "giveMoney", { userId = 2, amount = 49000 })
	had += 49000
	local rich = guest:GetAttribute("Money")
	local function look()
		local out = {}
		for _, part in vehicle:GetDescendants() do if part:IsA("BasePart") then table.insert(out, tostring(part.Color)) end end
		return table.concat(out, "|")
	end
	ui(guest, "Skin_mosaic").Activated:Fire()
	frames(2)
	local many, kinds = {}, 0
	for _, part in vehicle:GetDescendants() do if part.Name == "Body" and part.Parent ~= vehicle then many[tostring(part.Color)] = true end end
	for _ in many do kinds += 1 end
	check("סקין פסיפס צובע חלקים בצבעים שונים", kinds > 1 and guest:GetAttribute("Money") == rich - 4000)
	advance(1.1)
	ui(guest, "Skin_mosaic").Activated:Fire()
	ui(guest, "Skin_mosaic").Activated:Fire()
	check("סקין שקנית לא עולה שוב", guest:GetAttribute("Money") == rich - 4000 and guest:GetAttribute("Skins") == "mosaic")
	for n, color in shop.Colors do
		if color.Skin then
			advance(1.1)
			up(guest, "paint", n)
			frames(1)
			local a = look()
			now += 0.4
			frames(1)
			check("סקין " .. color.Skin .. (color.Moves and " זז" or " עומד"), (look() ~= a) == (color.Moves == true))
			had -= color.Price
		end
	end
	advance(1.1)
	do -- סקין לדמות
		local c, torso = guest.Character, guest.Character.UpperTorso
		local before, shirt = torso.Color, new("Shirt")
		shirt.Parent = c
		ui(guest, "SkinTab_body").Activated:Fire()
		snap(guest, "skins_body")
		ui(guest, "Skin_s_galaxy").Activated:Fire()
		check("סקין גלקסיה על הדמות", torso.Color ~= before and shirt.Parent == nil and c.HumanoidRootPart:FindFirstChild("SkinSpark") ~= nil and guest:GetAttribute("Skin") == "s_galaxy")
		ui(guest, "Skin_s_galaxy").Activated:Fire()
		check("מורידים והבגדים חוזרים", torso.Color == before and shirt.Parent == c and c.HumanoidRootPart:FindFirstChild("SkinSpark") == nil)
		had -= Config.Skins.s_galaxy.Price
		do -- דמות מלאה: האיברים מוסתרים, והגוף החדש במקומם
			advance(1.1)
			local bare = c.Head.Color
			check("הדמויות מוצגות בתלת ממד", ui(guest, "Stand") ~= nil)
			ui(guest, "Skin_o_street").Activated:Fire()
			local g = c.RoleGear
			local arm
			for _, p in g:GetChildren() do if p:GetAttribute("Skin") then arm = p end end
			check("דמות מלאה נלבשת", torso.Transparency == 1 and shirt.Parent == nil and g:FindFirstChild("Hood") ~= nil and c.Head.Transparency == 0)
			check("העור בצבע של השחקן", arm ~= nil and arm.Color == c.LeftLowerArm.Color and bare ~= nil)
			ui(guest, "Skin_o_street").Activated:Fire()
			check("מורידים דמות והגוף חוזר", torso.Transparency == 0 and shirt.Parent == c and c.RoleGear:FindFirstChild("Hood") == nil)
			had -= Config.Skins.o_street.Price
		end
		check("סקין לא קיים נדחה", not shared.Request.OnServerInvoke(guest, "skin", { id = "x" }).ok and not shared.Request.OnServerInvoke(guest, "skin", nil).ok)
	end
	vehicle.Chassis.CFrame = spot
	frames(60)
	press(guest, "Status", "קהילה")
	check("כפתור הקהילה מסביר, בלי קישור", ui(guest, "Community").Visible and not ui(guest, "Skins").Visible)
	snap(guest, "community")
	ui(guest, "Community").Visible = false
	had -= 3 * shop.SpecialPrice
	advance(1.1)
	up(guest, "paint", 0)
	frames(2)
	check("חוזרים לצבע המקורי בחינם", painted.Color == before and guest:GetAttribute("Money") == had - price - shop.PaintPrice - shop.GlowPrice)
	up(guest, "engine") up(guest, "engine")
	check("יש רק 3 רמות", not up(guest, "engine") and vehicle:GetAttribute("Tune") == "3,0,0,0,0,5")
	ui(guest, "Upgrade").Visible = false
end
check("מנוע חשמלי נשמע בנסיעה", hum and hum.IsPlaying and hum.SoundId == "rbxassetid://111" and hum.Volume > 0.1 and hum.PlaybackSpeed > 1)
check("הגלגלים מסתובבים", #tires == 2 and math.abs(rolled.UpVector.Y) < 0.9999)
check("ראש הגלגל נע קדימה", (function()
	local w = tires[2].Weld
	local a = w.C0
	vehicle.Chassis.AssemblyLinearVelocity = vehicle.Chassis.CFrame.LookVector * 5
	services.RunService.RenderStepped:Fire(1 / 60)
	return (a:Inverse() * w.C0).UpVector.Z < 0
end)())
-- פרטים מקרוב, דגם פשוט מרחוק
local function look(model)
	for _ = 1, 120 do services.RunService.RenderStepped:Fire(1 / 60) end
	local details = model:FindFirstChild("Details")
	return details and #details:GetChildren() or 0, model.Simple:GetChildren()[1].LocalTransparencyModifier
end
local full = #services.ReplicatedStorage.VehicleDetails.inoko:GetChildren()
local count, hidden = look(vehicle)
check("מקרוב: כל הפרטים מופיעים והפשוט מוסתר", count == full and hidden == 1)
local loose = 0
for _, part in vehicle.Details:GetChildren() do
	local weld = part:FindFirstChildOfClass("Weld")
	if not weld.Part0 or weld.Part0.Parent ~= vehicle or weld.Part1 ~= part or part.Anchored then loose += 1 end
end
check("כל פרט מחובר לרכב הזה", loose == 0)
workspace.CurrentCamera.CFrame = roblox.CFrame.new(900, 8, 14)
count, hidden = look(vehicle)
check("מרחוק: רק הדגם הפשוט", count == 0 and hidden == 0)
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 14)
count, hidden = look(vehicle)
check("חוזרים לקרוב: הפרטים חוזרים בלי כפילות", count == full and hidden == 1)
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, -20)
local shown = 0
for _, model in workspace.DisplayVehicles:GetChildren() do
	if look(model) > 0 then shown += 1 end
end
check("רכבי התצוגה בחנות מפורטים כשעומדים לידם", shown == 4)
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 14)
guest.Character.Humanoid.Sit = false
check("אחרי ירידה הרכב עוצר", vehicle.Chassis.Drive.PlaneVelocity.Magnitude == 0)
rayHit = { Position = roblox.Vector3.new(90, 0.3, 5), Material = roblox.Enum.Material.Concrete }
press(guest, "Status", "הרכבים שלי")
snap(guest, "garage")
snap(guest, "garage")
ui(guest, "Spawn_inoko").Activated:Fire()
check("הזמנת רכב מהתפריט, רק אחד פעיל", #workspace.ActiveVehicles:GetChildren() == 1 and workspace.ActiveVehicles:GetChildren()[1] ~= vehicle)
rayHit = nil

-- נשקים
local wallet = guest:GetAttribute("Money")
use(guest, promptFor("weapon", "pistol"))
local gun = equip(guest, "אקדח")
check("קניית אקדח", gun ~= nil and guest:GetAttribute("Money") == wallet - 1000)
rayHit = { Position = admin.Character.Head.Position, Instance = admin.Character.UpperTorso }
gun.Activated:Fire()
advance(0.5)
check("ירייה פוגעת ומורידה כדור", admin.Character.Humanoid.Health == 78 and gun:GetAttribute("Ammo") == 11)
shared.Shoot.OnServerEvent:Fire(guest, admin.Character.Head.Position)
for _ = 1, 10 do shared.Shoot.OnServerEvent:Fire(guest, admin.Character.Head.Position) end
check("ירי מהיר מדי נחסם", admin.Character.Humanoid.Health == 56)
local before = admin.Character
advance(0.5)
for _ = 1, 3 do
	gun.Activated:Fire()
	advance(0.5)
end
check("אפשר להרוג", admin.Character.Humanoid.Health == 0)
advance(6)
check("חוזרים לחיים אחרי 5 שניות", admin.Character ~= before and admin.Character.Humanoid.Health == 100)
check("עם נשק ביד התעודה נסגרת", ui(guest, "Card").Visible == false)
do -- הנשקים החדשים
	local function near(d) return { Position = admin.Character.Head.Position + roblox.Vector3.new(d or 0, 0, 0), Instance = admin.Character.Head } end
	local target = admin.Character.Humanoid
	local function shoot(tool, aiming)
		target.Health = 100
		advance(2)
		shared.Shoot.OnServerEvent:Fire(guest, admin.Character.Head.Position, aiming)
		return 100 - target.Health
	end
	rayHit = near()
	check("פגיעה בראש חזקה יותר", shoot(gun) == 35)
	admin:SetAttribute("Helmet", true)
	check("קסדה מגינה על הראש", shoot(gun) == 22)
	admin:SetAttribute("Helmet", nil)
	rayHit = { Position = guest.Character.Head.Position + roblox.Vector3.new(0, 0, 250), Instance = admin.Character.UpperTorso }
	check("מרחוק הנזק יורד לחצי", shoot(gun) == 11)
	check("מופיע מספר נזק", workspace.Terrain:FindFirstChild("Damage") ~= nil)
	-- כוונת, זום וריצה
	services.RunService.RenderStepped:Fire(1 / 60)
	check("כוונת על המסך כשהנשק ביד", ui(guest, "Crosshair").Visible and services.UserInputService.MouseIconEnabled == false)
	local input = services.UserInputService
	input.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.MouseButton2, KeyCode = roblox.Enum.KeyCode.Unknown }, false)
	for _ = 1, 60 do services.RunService.RenderStepped:Fire(1 / 60) end
	check("קליק ימני עושה זום", math.abs(workspace.CurrentCamera.FieldOfView - Config.Weapons.pistol.Zoom) < 1)
	input.InputEnded:Fire({ UserInputType = roblox.Enum.UserInputType.MouseButton2, KeyCode = roblox.Enum.KeyCode.Unknown })
	for _ = 1, 90 do services.RunService.RenderStepped:Fire(1 / 60) end
	check("ומשחררים והזום חוזר", workspace.CurrentCamera.FieldOfView == 70)
	local shift = { UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode.LeftShift }
	local me = guest.Character.Humanoid
	me.WalkSpeed = 16
	input.InputBegan:Fire(shift, false)
	check("רצים עם Shift", me.WalkSpeed == Config.RunSpeed)
	input.InputEnded:Fire(shift)
	check("ועוצרים", me.WalkSpeed == 16)
	me.WalkSpeed = 0
	input.InputBegan:Fire(shift, false)
	check("אזוק או קפוא לא יכול לרוץ", me.WalkSpeed == 0)
	input.InputEnded:Fire(shift)
	me.WalkSpeed = 16
	-- רובה ציד וצלפים: נותנים זמנית דרך אותו כלי
	for id, want in { shotgun = 88, sniper = 70, smg = 13, rifle = 24 } do
		gun:SetAttribute("Weapon", id)
		gun:SetAttribute("Ammo", 5)
		rayHit = { Position = guest.Character.Head.Position + roblox.Vector3.new(3, 0, 0), Instance = admin.Character.UpperTorso, Normal = roblox.Vector3.new(0, 0, 1) }
		check("נזק של " .. id, shoot(gun) == want and gun:GetAttribute("Ammo") == 4)
	end
	gun:SetAttribute("Weapon", "pistol")
	gun:SetAttribute("Ammo", 12)
	-- פגיעה בקיר לא מורידה חיים ומשאירה חור
	rayHit = { Position = roblox.Vector3.new(0, 5, 0), Instance = workspace.Map, Normal = roblox.Vector3.new(0, 0, 1) }
	check("קיר עוצר כדור", shoot(gun) == 0)
	-- הרג מופיע אצל כולם
	rayHit = near()
	target.Health = 5
	advance(1)
	shared.Shoot.OnServerEvent:Fire(guest, admin.Character.Head.Position)
	check("הודעת הרג אצל שניהם", ui(guest, "Kill") ~= nil and ui(admin, "Kill") ~= nil)
	check("הנפגע רואה מאיפה ירו", ui(admin, "KillFeed") ~= nil and target.Health == 0)
	services.RunService.RenderStepped:Fire(1 / 60)
	snap(admin, "gun_hurt")
	advance(8)
	shared.Shoot.OnServerEvent:Fire(guest, "reload")
	advance(3)
	services.UserInputService.InputEnded:Fire(shift)
	-- כל נשק: לוע, אחיזה ישרה, קול ופרטים
	for id, info in Config.Weapons do
		local template = real:GetService("ServerStorage").Tools:FindFirstChild(id)
		local handle = template and template:FindFirstChild("Handle")
		local n = template and #template:GetChildren() or 0
		check("הנשק " .. id .. " שלם (" .. n .. " חלקים)", handle ~= nil and n < 200 and (info.Melee or handle:FindFirstChild("Muzzle") ~= nil) and Config.WeaponSounds[id] ~= nil
			and workspace.Map:FindFirstChild("Display_" .. id, true) ~= nil)
		if handle and not info.Melee then -- הקנה פונה קדימה ביד: האחיזה מבטלת את הסיבוב של הידית
			local way = template.Grip:Inverse() * handle:FindFirstChild("Muzzle").CFrame.Position
			check("הקנה של " .. id .. " פונה קדימה", way.Z < -1 and math.abs(way.X) < 0.05 and math.abs(way.Y) < 0.7)
		end
	end
end
snap(guest, "gun")
rayHit = nil

-- גשם
local r
workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 14)
local function falling()
	local n = 0
	for i = 1, #moved / 2 do
		if moved[i].Position.Y > -1000 then n += 1 end
	end
	return n
end
local function frames(n)
	for _ = 1, n do services.RunService.RenderStepped:Fire(1 / 60) end
end
rayHit = { Position = roblox.Vector3.new(90, 0.3, 5) }
frames(400)
check("בתחילת המשחק יורד גשם", workspace:GetAttribute("Rain") == true and falling() > 40)
r = shared.Request.OnServerInvoke(guest, "setRain", { value = false })
check("רק אדמין משנה מזג אוויר", r.ok == false and workspace:GetAttribute("Rain") == true)
shared.Request.OnServerInvoke(admin, "setRain", { value = false })
frames(500)
check("הגשם נפסק", falling() == 0)
rayHit = nil
advance(Config.Rain.ClearSeconds + 2)
check("הגשם חוזר לבד", workspace:GetAttribute("Rain") == true)
do -- לילה, וקולות זמניים כשאין קבצים
	local D = Config.Day
	local cycle = (D.DayMinutes + D.SunsetMinutes + D.NightMinutes) * 60
	local head
	for _, d in workspace.Map.City:GetDescendants() do if d.Name == "LampHead" then head = d break end end
	local function goTo(minute) advance((minute * 60 - now) % cycle + 6) end
	local function lit()
		local n = 0
		for _, d in workspace.Map.City:GetDescendants() do if d.Name == "Windows" and d.Material == roblox.Enum.Material.Neon then n += 1 end end
		return n
	end
	goTo(1)
	local dayLit, dayLamp = lit(), head.PointLight.Enabled
	goTo(D.DayMinutes + D.SunsetMinutes + 1)
	check("בלילה נדלקים פנסי הרחוב וחלק מהחלונות", workspace:GetAttribute("Night") == true and head.PointLight.Enabled and lit() > 5)
	goTo(1)
	check("ביום הם כבים", workspace:GetAttribute("Night") == false and dayLit == 0 and not dayLamp and lit() == 0 and not head.PointLight.Enabled)
end

-- משטרה
for id in Config.Vehicles do
	local light = services.ServerStorage.Vehicles:FindFirstChild(id)
	check("יש דגם נהיגה ל-" .. id, light ~= nil)
	local full = #services.ReplicatedStorage.VehicleDetails[id]:GetChildren()
	check("הדגם מרחוק קל בהרבה: " .. id, light and #light.Simple:GetChildren() < 200 and #light.Simple:GetChildren() * 5 < full)
end
r = shared.Request.OnServerInvoke(guest, "setPolice", { userId = 2, value = true })
check("מי שלא אדמין לא יכול למנות שוטר", r.ok == false and guest:GetAttribute("IsPolice") == false)
press(admin, "Status", "פאנל ניהול")
ui(admin, "Pick_2").Activated:Fire()
snap(admin, "admin")
do -- אדמין מוסיף כסף
	local function give(p, id, amount) return shared.Request.OnServerInvoke(p, "giveMoney", { userId = id, amount = amount }).ok end
	advance(3) -- שהמשכורת לא תיכנס באמצע הבדיקה
	local had = guest:GetAttribute("Money")
	check("מי שלא אדמין לא יכול להוסיף כסף", not give(guest, 2, 1000) and guest:GetAttribute("Money") == had)
	local refused = true
	for _, bad in { 0, -500, 1.5, 0 / 0, math.huge, "1000", Config.AdminMoney.MaxGift + 1 } do refused = refused and not give(admin, 2, bad) end
	advance(1.1)
	check("סכום לא תקין נדחה", refused and not give(admin, 999, 10) and guest:GetAttribute("Money") == had)
	check("אדמין מוסיף כסף לשחקן", give(admin, 2, 2500) and guest:GetAttribute("Money") == had + 2500)
	local mine = admin:GetAttribute("Money")
	ui(admin, "Amount").Text = "7,000"
	press(admin, "Admin", "להוסיף כסף")
	advance(0.3)
	check("הכפתור בפאנל מוסיף את הסכום שנכתב", admin:GetAttribute("Money") + guest:GetAttribute("Money") == mine + had + 2500 + 7000)
end
do -- שאר הפאנל
	local function act(p, name, extra)
		local payload = extra or {}
		payload.act, payload.userId = name, payload.userId or 2
		local result = shared.Request.OnServerInvoke(p, "manage", payload)
		advance(1.1)
		return result.ok
	end
	local before, all = guest:GetAttribute("Money"), true
	for _, name in { "takeMoney", "bring", "goto", "heal", "freeze", "speed", "jail", "respawn", "weapons", "kick" } do
		all = all and not act(guest, name, { userId = 1, amount = 5 })
	end
	for _, name in { "announce", "healAll", "clearCars", "time" } do
		all = all and not shared.Request.OnServerInvoke(guest, "server", { act = name, text = "היי", value = "night" }).ok
	end
	check("מי שלא אדמין לא יכול לעשות שום פעולת ניהול", all and workspace:GetAttribute("DayPart") == nil)
	check("הורדת כסף", act(admin, "takeMoney", { amount = 500 }) and guest:GetAttribute("Money") == before - 500 and not act(admin, "takeMoney", { amount = -5 }))
	check("הקפאה", act(admin, "freeze") and guest.Character.Humanoid.WalkSpeed == 0)
	snap(admin, "admin_frozen")
	check("הפשרה וריצה מהירה", act(admin, "freeze") and act(admin, "speed") and guest.Character.Humanoid.WalkSpeed == Config.AdminSpeed)
	act(admin, "speed")
	guest.Character.Humanoid.Health = 40
	check("ריפוי", guest.Character.Humanoid.WalkSpeed == 16 and act(admin, "heal") and guest.Character.Humanoid.Health == 100)
	admin.Character:PivotTo(roblox.CFrame.new(300, 5, 300))
	check("להביא שחקן", act(admin, "bring") and (guest.Character.HumanoidRootPart.Position - roblox.Vector3.new(300, 5, 295)).Magnitude < 0.1)
	guest.Character:PivotTo(roblox.CFrame.new(80, 3, 14))
	check("ללכת לשחקן", act(admin, "goto") and (admin.Character.HumanoidRootPart.Position - roblox.Vector3.new(80, 3, 19)).Magnitude < 0.1)
	check("לתת רכב", act(admin, "vehicle", { id = "soron" }) and string.find(guest:GetAttribute("Vehicles"), "soron") ~= nil and not act(admin, "vehicle", { id = "policecar" }))
	check("מעצר מהפאנל ושחרור", act(admin, "jail") and guest:GetAttribute("Jail") > 100 and act(admin, "jail") and guest:GetAttribute("Jail") == 0)
	check("הודעה לכולם", shared.Request.OnServerInvoke(admin, "server", { act = "announce", text = "אירוע בחוף" }).ok and string.find(ui(guest, "News").Text, "אירוע בחוף") ~= nil)
	press(admin, "Admin", "לילה")
	check("בחירת לילה", workspace:GetAttribute("DayPart") == "night")
	press(admin, "Admin", "לבד")
	ui(admin, "Tab_server").Activated:Fire()
	advance(10)
	snap(admin, "admin_server")
	ui(admin, "Tab_players").Activated:Fire()
	local kicked
	rawset(guest, "Kick", function() kicked = true end)
	press(admin, "Admin", "להוציא מהשרת")
	local once = kicked
	press(admin, "Admin", "בטוח")
	check("הוצאה מהשרת רק בלחיצה שנייה", not once and kicked)
	check("אי אפשר להוציא מנהל", not act(admin, "kick", { userId = 1 }))
	guest.Character:PivotTo(roblox.CFrame.new(92, 3, 14))
	admin.Character:PivotTo(roblox.CFrame.new(91, 3, 14))
end
-- מדים
local own = new("Shirt")
own.Parent = admin.Character
local skin = admin.Character.UpperTorso.Color
shared.Request.OnServerInvoke(admin, "setPolice", { userId = 1, value = true })
do
	local gear = admin.Character.RoleGear
	check("שוטר לובש מדים במקום הבגדים שלו", gear:FindFirstChild("Vest") and gear:FindFirstChild("Cap") and gear.Vest.Weld.Part0 == admin.Character.UpperTorso
		and own.Parent == nil and admin.Character.UpperTorso.Transparency == 1)
	shared.Request.OnServerInvoke(admin, "setPolice", { userId = 1, value = false })
	check("מפסיק להיות שוטר: הבגדים חוזרים", own.Parent == admin.Character and admin.Character.RoleGear:FindFirstChild("Vest") == nil and admin.Character.UpperTorso.Color == skin and admin.Character.UpperTorso.Transparency == 0)
	shared.Request.OnServerInvoke(admin, "setPolice", { userId = 1, value = true })
end
check("אדמין ממנה שוטר, והוא מקבל אזיקים", admin:GetAttribute("IsPolice") and admin.Backpack:FindFirstChild("אזיקים"))
r = shared.Request.OnServerInvoke(guest, "spawnVehicle", { id = "policecar" })
check("אזרח לא יכול להזמין ניידת", r.ok == false)
rayHit = { Position = roblox.Vector3.new(90, 0.3, 5), Material = roblox.Enum.Material.Concrete }
r = shared.Request.OnServerInvoke(admin, "spawnVehicle", { id = "policecar" })
rayHit = nil
local car = workspace.ActiveVehicles:FindFirstChild("policecar")
check("שוטר מזמין ניידת", r.ok and car ~= nil)
use(admin, car.Chassis.ProximityPrompt)
use(guest, car.Chassis.ProximityPrompt)
check("נהג ונוסע בניידת", car.DriverSeat.Occupant == admin.Character.Humanoid and car.PassengerSeat.Occupant == guest.Character.Humanoid)
do -- קולות וסירנה
	car.Chassis.Position = roblox.Vector3.new(90, 3, 14)
	local function drive(speed, n)
		car.Chassis.AssemblyLinearVelocity = car.Chassis.CFrame.LookVector * speed
		for _ = 1, n do services.RunService.RenderStepped:Fire(1 / 60) end
	end
	drive(0, 150)
	local run, idle, siren = car.Chassis.policecar_run, car.Chassis.car_idle, car.Chassis.siren_wail
	check("ניידת עומדת: קול סרק בלבד", idle.IsPlaying and idle.Volume > 0.2 and not run.IsPlaying and not siren.IsPlaying)
	local pitch, drops, last = 0, 0, 0
	for v = 1, 125 do
		drive(v, 4)
		if run.PlaybackSpeed < last - 0.03 then drops += 1 end
		last = run.PlaybackSpeed
		pitch = math.max(pitch, last)
	end
	check("בהאצה הסלד עולה ויש 4 החלפות הילוך", run.IsPlaying and not idle.IsPlaying and pitch > 1.2 and pitch < 1.7 and drops >= 4 and drops <= 24)
	check("כפתור הסירנה רק אצל הנהג", ui(admin, "SirenPanel").Visible and not ui(guest, "SirenPanel").Visible)
	local refused = shared.Request.OnServerInvoke(guest, "siren")
	check("מי שלא יכול להפעיל סירנה מקבל הסבר", not refused.ok and refused.message ~= nil)
	drive(20, 2)
	check("נוסע לא מפעיל סירנה", not siren.IsPlaying)
	ui(admin, "Siren").Activated:Fire()
	drive(20, 2)
	-- קבצים שבאמת מגיעים עם רובלוקס (rbxManifest של הלקוח). קובץ אחר פשוט שותק
	local BUILT_IN = {}
	for _, file in { "action_falling.ogg", "action_footsteps_plastic.mp3", "action_get_up.mp3", "action_jump.mp3", "action_jump_land.mp3",
		"action_swim.mp3", "impact_explosion_03.mp3", "impact_water.mp3", "oof.ogg", "ouch.ogg", "volume_slider.ogg" } do
		BUILT_IN["rbxasset://sounds/" .. file] = true
	end
	local missing = {}
	for path in string.gmatch(fs.readFile("src/Client.client.luau"), "rbxasset://sounds/[%w_%.]+") do
		if not BUILT_IN[path] then table.insert(missing, path) end
	end
	for _, sound in car.Chassis:GetChildren() do
		if sound:IsA("Sound") and string.find(sound.SoundId, "^rbxasset:") and not BUILT_IN[sound.SoundId] then table.insert(missing, sound.SoundId) end
	end
	check("כל קול מובנה באמת קיים ברובלוקס " .. table.concat(missing, " "), #missing == 0)
	check("השוטר מפעיל סירנה", siren.IsPlaying and siren.Volume > 0.3)
	snap(admin, "siren")
	local yelp, horn = car.Chassis.siren_yelp, car.Chassis.siren_horn
	ui(admin, "Siren_yelp").Activated:Fire()
	drive(20, 2)
	check("מחליפים צליל סירנה", yelp.IsPlaying and not siren.IsPlaying)
	local store = Config.SirenSounds.yelp
	check("סירנה בלי קובץ מנגנת הקלטה מהחנות", yelp.SoundId == "rbxassetid://" .. store.Id and yelp.PlaybackRegionsEnabled
		and math.abs(yelp.LoopRegion.Min - store.From) < 0.01 and math.abs(yelp.LoopRegion.Max - store.To) < 0.01 and yelp.Volume > 0.6)
	yelp.IsLoaded = false
	local lowest = 9
	for _ = 1, 400 do
		drive(20, 1)
		if yelp.SoundId == "rbxasset://sounds/volume_slider.ogg" then lowest = math.min(lowest, yelp.PlaybackSpeed) end
	end
	check("הקלטה שלא נטענה מוחלפת בצפצוף", yelp.SoundId == "rbxasset://sounds/volume_slider.ogg" and yelp.IsPlaying
		and not yelp.PlaybackRegionsEnabled and lowest > 0.8 and lowest < 9)
	shared.Request.OnServerInvoke(admin, "siren", { mode = "hack" })
	ui(admin, "Horn").Activated:Fire()
	drive(20, 2)
	local honk = horn.IsPlaying and not yelp.IsPlaying
	advance(1)
	drive(20, 2)
	check("צופר קצר ואז הסירנה חוזרת", honk and not horn.IsPlaying)
	shared.Request.OnServerInvoke(admin, "siren", { mode = "wail" })
	drive(20, 2)
	check("וחוזרים ליללה", siren.IsPlaying and not yelp.IsPlaying)
	local eye = workspace.CurrentCamera.CFrame
	workspace.CurrentCamera.CFrame = roblox.CFrame.new(90, 8, 600)
	drive(20, 2)
	check("רחוק מאוד: הכול שקט", not siren.IsPlaying and not run.IsPlaying)
	workspace.CurrentCamera.CFrame = eye
	drive(0, 2)
	admin.Character.Humanoid.Sit, guest.Character.Humanoid.Sit = false, false
	drive(0, 2)
	check("בניידת נוסעים בלי קסדה", admin.Character:FindFirstChild("Helmet") == nil)
	check("יורדים מהניידת: המנוע והסירנה נכבים", not siren.IsPlaying and not idle.IsPlaying and not run.IsPlaying and not ui(admin, "SirenPanel").Visible)
end
advance(1)
r = shared.Request.OnServerInvoke(guest, "cuff", { userId = 1 })
check("אזרח לא יכול לאזוק", r.ok == false)
local cuffs = equip(admin, "אזיקים")
guest.Character:PivotTo(roblox.CFrame.new(200, 3, 14))
cuffs.Activated:Fire()
check("אי אפשר לאזוק מרחוק", guest:GetAttribute("Cuffed") == false)
guest.Character:PivotTo(roblox.CFrame.new(95, 3, 14))
cuffs.Activated:Fire()
advance(0.1)
check("השוטר אוזק מישהו קרוב", guest:GetAttribute("Cuffed") and guest.Character.Humanoid.WalkSpeed == 0)
check("לאזוק נלקח הנשק", not guest.Backpack:FindFirstChild("אקדח"))
r = shared.Request.OnServerInvoke(guest, "sign")
check("אי אפשר לחתום לפני שנשלח מסמך", r.ok == false and guest:GetAttribute("Jail") == 0)
ui(admin, "Admin").Visible = false
snap(admin, "arrest")
press(admin, "Arrest", "תקיפה")
check("המסמך נפתח אצל העצור", ui(guest, "Document").Visible)
press(guest, "Document", "קודם חותמים")
check("בלי חתימה לא ממשיכים", ui(guest, "Document").Visible and guest:GetAttribute("Jail") == 0)
local pad = ui(guest, "Pad")
pad.AbsoluteSize, pad.AbsolutePosition = roblox.Vector2.new(460, 130), roblox.Vector2.new(0, 0)
local down = { UserInputType = roblox.Enum.UserInputType.MouseButton1, Position = roblox.Vector3.new(80, 70, 0) }
pad.InputBegan:Fire(down)
for i = 1, 50 do
	services.UserInputService.InputChanged:Fire({ UserInputType = roblox.Enum.UserInputType.MouseMovement,
		Position = roblox.Vector3.new(80 + i * 6, 65 + math.sin(i / 3) * 30, 0) })
end
services.UserInputService.InputEnded:Fire(down)
advance(4)
check("הפס העליון לא מסתיר את המסמך", ui(guest, "Banner").Visible == false)
snap(guest, "document")
press(guest, "Document", "לשלוח את המסמך")
check("אחרי חתימה: בתא, 2 דקות", guest:GetAttribute("Jail") > 115 and not guest:GetAttribute("Cuffed"))
local function inCell(p)
	for _, c in workspace.Map.Points.Jail:GetChildren() do
		if (c.Position - p.Character.HumanoidRootPart.Position).Magnitude < 5 then return true end
	end
	return false
end
check("הדמות בתוך תא", inCell(guest))
guest.Character:PivotTo(roblox.CFrame.new(0, 3, 0))
advance(1.5)
check("בריחה מהתא מוחזרת", inCell(guest))
guest.Character.Humanoid:TakeDamage(200)
advance(7)
check("מוות לא משחרר מהתא", inCell(guest) and guest:GetAttribute("Jail") > 0)
leave(guest)
guest = join(2, "GuestDemo")
advance(1)
check("יציאה וכניסה: נשמרו שם, רכב, נשק וזמן מאסר", guest:GetAttribute("RpName") == "נועה גל" and guest:GetAttribute("Vehicles") == "inoko,soron"
	and guest:GetAttribute("Weapons") == "pistol" and guest:GetAttribute("Jail") > 0)
advance(120)
check("משתחררים בסוף הזמן והנשק חוזר", guest:GetAttribute("Jail") == 0 and not inCell(guest) and guest.Backpack:FindFirstChild("אקדח"))

-- מעצר בלי חתימה
guest.Character:PivotTo(admin.Character.HumanoidRootPart.CFrame)
shared.Request.OnServerInvoke(admin, "cuff", { userId = 2 })
shared.Request.OnServerInvoke(admin, "sendDocument", { userId = 2, charge = 1 })
advance(63)
check("מי שמתעלם מהמסמך נכנס לתא לבד", guest:GetAttribute("Jail") > 0)
advance(70)
-- שוטר שאזק ויצא
guest.Character:PivotTo(admin.Character.HumanoidRootPart.CFrame)
shared.Request.OnServerInvoke(admin, "cuff", { userId = 2 })
check("נאזק שוב", guest:GetAttribute("Cuffed") == true)
leave(admin)
advance(63)
check("שוטר שיצא: השחקן משתחרר לבד", guest:GetAttribute("Cuffed") == false)

-- הצגת תעודה
admin = join(1, "OwnerDemo")
advance(1)
check("השדרוגים נשמרו", guest:GetAttribute("Up_inoko") == "3,0,0,0,0,5")
check("תפקיד השוטר נשמר", admin:GetAttribute("IsPolice") == true)
guest.Character:PivotTo(admin.Character.HumanoidRootPart.CFrame)
equip(guest, "רישיון נהיגה").Activated:Fire()
check("הצגת רישיון נפתחת אצל השני", ui(admin, "Card").Visible)
advance(5)
snap(admin, "license")

-- טלפון
local before2 = guest:GetAttribute("Money")
press(guest, "Status", "טלפון")
check("הכפתור מוציא את הטלפון ופותח מסך נעילה", ui(guest, "Phone").Visible and guest.Character:FindFirstChild("טלפון") and ui(guest, "Unlock"))
snap(guest, "phone_lock")
ui(guest, "Unlock").Activated:Fire()
snap(guest, "phone_home")
for _, name in { "מפה", "ארנק", "מוקד 100", "מזג אוויר", "מצלמה", "הגדרות", "בנק", "הודעות", "הרכבים" } do
	app(guest, name)
	check("אפליקציה נפתחת: " .. name, ui(guest, "Page") ~= nil)
	snap(guest, "phone_" .. name)
	ui(guest, "Home").Activated:Fire()
	advance(0.1)
end
app(guest, "מצלמה")
check("המצלמה מראה את המשחק עצמו", ui(guest, "Phone").BackgroundTransparency == 1)
ui(guest, "Zoom_2").Activated:Fire()
check("זום", workspace.CurrentCamera.FieldOfView < 45)
ui(guest, "Home").Activated:Fire()
check("אחרי המצלמה הכול חוזר", ui(guest, "Phone").BackgroundTransparency == 0 and workspace.CurrentCamera.FieldOfView == 70)
ui(guest, "Controls").Activated:Fire()
ui(guest, "Control_quiet").Activated:Fire()
ui(guest, "Bright_2").Activated:Fire()
check("מרכז השליטה משנה בהירות", ui(guest, "Dim").BackgroundTransparency < 0.7)
snap(guest, "phone_control")
ui(guest, "Bright_5").Activated:Fire()
ui(guest, "Control_quiet").Activated:Fire()
ui(guest, "Home").Activated:Fire()
app(guest, "מחשבון")
snap(guest, "phone_calc")
for _, key in { "1", "2", "×", "3", "+", "4", "=" } do
	for _, b in ui(guest, "Page"):GetChildren() do if b:IsA("TextButton") and b.Text == key then b.Activated:Fire() end end
end
check("המחשבון מחשב נכון", ui(guest, "Sum").Text == "40")
ui(guest, "Home").Activated:Fire()
app(guest, "סטופר")
press(guest, "Phone", "להתחיל")
advance(5)
snap(guest, "phone_watch")
check("הסטופר רץ", (function()
	for _, b in ui(guest, "Page"):GetChildren() do if b:IsA("TextLabel") and string.find(b.Text, "^00:05") then return true end end
	return false
end)())
ui(guest, "Home").Activated:Fire()
app(guest, "רכב")
check("אייקון הרכב פותח את ההגדרות", ui(guest, "Settings").Visible and not ui(guest, "Phone").Visible)
ui(guest, "Settings").Visible = false
press(guest, "Status", "טלפון")
ui(guest, "Unlock").Activated:Fire()
app(guest, "בנק")
press(guest, "Phone", "להעביר כסף")
press(guest, "Phone", "דני ים")
local adminMoney = admin:GetAttribute("Money")
press(guest, "Phone", "₪500")
check("העברת כסף יורדת מאחד ועולה לשני", guest:GetAttribute("Money") == before2 - 500 and admin:GetAttribute("Money") == adminMoney + 500)
snap(guest, "phone_bank2")
for _, bad in { -500, 501, 1e9, "500" } do
	shared.Request.OnServerInvoke(guest, "transfer", { userId = 1, amount = bad })
end
check("סכום מזויף נדחה", guest:GetAttribute("Money") == before2 - 500)
shared.Request.OnServerInvoke(guest, "transfer", { userId = 2, amount = 100 })
check("אי אפשר להעביר לעצמך", guest:GetAttribute("Money") == before2 - 500)
advance(1.1)
ui(guest, "Home").Activated:Fire()
app(guest, "הודעות")
press(guest, "Phone", "הודעה חדשה")
press(guest, "Phone", "דני ים")
press(guest, "Phone", "איפה אתה")
advance(2)
press(guest, "Phone", "המיקום שלי")
check("ההודעות הגיעו לשני", (function()
	for _, b in ui(admin, "Status"):GetChildren() do
		if b.Text and string.find(b.Text, "2 הודעות") then return true end
	end
	return false
end)())
press(admin, "Status", "הודעות חדשות")
ui(admin, "Unlock").Activated:Fire()
app(admin, "הודעות")
for _, b in ui(admin, "Scroll"):GetDescendants() do
	if b:IsA("TextButton") then b.Activated:Fire() break end
end
snap(admin, "phone_chat")
press(admin, "Phone", "ניווט")
check("ניווט למיקום שנשלח", workspace:FindFirstChild("RouteMark") ~= nil and not ui(admin, "Phone").Visible)
for _ = 1, 30 do services.RunService.Heartbeat:Fire(1 / 60) end
check("כשמגיעים הניווט נעלם", workspace:FindFirstChild("RouteMark") == nil)
check("הגלגל הענק מסתובב", spun ~= nil and #spun == 96)
check("הקצף זז על החוף", foamed ~= nil and #foamed > 20)
check("ההרים נבנים מ-Terrain בגודל נכון", voxels.blocks > 20 and voxels.bad == 0 and voxels.solid > 2e5)
check("ההרים לא נכנסים לעיר", voxels.city == 0)
check("ההרים הפשוטים נמחקים אחרי הבנייה", workspace.Map:FindFirstChild("Hills") == nil)
advance(1.1)
r = shared.Request.OnServerInvoke(guest, "report", { index = 1 })
local callId = shared.Request.OnServerInvoke(admin, "policeData").calls
callId = callId[#callId].id
check("דיווח למוקד מגיע לשוטר", r.ok and ui(admin, "CallAlert") ~= nil and ui(admin, "Call_" .. callId) ~= nil and ui(guest, "CallAlert") == nil)
r = shared.Request.OnServerInvoke(guest, "report", { index = 1 })
check("אי אפשר להציף את המוקד", r.ok == false)
do -- פאנל המשטרה: קריאות ודוחות
	local function ask(p, name, payload)
		advance(1.1)
		return shared.Request.OnServerInvoke(p, name, payload)
	end
	check("כפתור הפאנל רק אצל שוטר", ui(admin, "PoliceButton").Visible and ui(guest, "PoliceButton").Visible == false)
	snap(admin, "police_alert")
	do
		local call, mark = nil, workspace:FindFirstChild("CallMark")
		for _, c in ask(admin, "policeData").calls do if c.id == callId then call = c end end
		check("עמוד אור במקום הקריאה וקצוות מהבהבים", mark and math.abs(mark.CFrame.Position.X - call.x) < 0.1 and ui(admin, "AlertSide") ~= nil)
	end
	guest.Character:PivotTo(roblox.CFrame.new(120, 3, 14))
	admin.Character:PivotTo(roblox.CFrame.new(90, 3, 14))
	check("אזרח לא רואה קריאות ולא מטפל בהן", not ask(guest, "policeData").ok and not ask(guest, "call", { id = callId, act = "take" }).ok)
	local function find()
		for _, call in ask(admin, "policeData").calls do
			if call.id == callId then return call end
		end
		return nil
	end
	press(admin, "CallAlert", "אני בדרך")
	check("שוטר לוקח קריאה ומקבל ניווט", workspace:FindFirstChild("RouteMark") ~= nil and ui(admin, "CallAlert") == nil and #find().units == 1)
	local called = ask(admin, "backup")
	check("תגבורת פותחת קריאה, ולא פעמיים ברצף", called.ok and ask(admin, "policeData").calls[#ask(admin, "policeData").calls].text == Config.Calls.Backup and not ask(admin, "backup").ok)
	press(admin, "Status", "משטרה (K)")
	check("הפאנל נפתח", ui(admin, "Police").Visible)
	services.RunService.Heartbeat:Fire(0.6)
	check("טבלת השחקנים מוסתרת כשחלון פתוח", coreShown == false)
	snap(admin, "police_calls")
	press(admin, "Call_" .. callId, "טופל")
	check("קריאה שטופלה נעלמת והניווט נגמר", ui(admin, "Call_" .. callId) == nil and workspace:FindFirstChild("RouteMark") == nil and find() == nil)
	-- דוח
	ui(admin, "Police_fines").Activated:Fire()
	services.RunService.Heartbeat:Fire(0.6)
	ui(admin, "Near_2").Activated:Fire()
	local had = guest:GetAttribute("Money")
	ui(admin, "Fine_2").Activated:Fire()
	local cost = Config.Fines[2].Amount
	check("דוח בלחיצה: הכסף יורד והאזרח רואה את הדוח", guest:GetAttribute("Money") == had - cost and ui(guest, "Ticket").Visible)
	snap(admin, "police_fines")
	snap(guest, "ticket")
	check("לא נותנים שני דוחות ברצף", not ask(admin, "fine", { userId = 2, fine = 1 }).ok)
	advance(21)
	check("אזרח, דוח לא קיים ודוח לעצמי נדחים", not ask(guest, "fine", { userId = 1, fine = 1 }).ok and not ask(admin, "fine", { userId = 2, fine = 99 }).ok
		and not ask(admin, "fine", { userId = 2 }).ok and not ask(admin, "fine", { userId = 1, fine = 1 }).ok and not ask(guest, "record", { userId = 1 }).ok)
	guest.Character:PivotTo(roblox.CFrame.new(190, 3, 14))
	check("אי אפשר לתת דוח מרחוק", not ask(admin, "fine", { userId = 2, fine = 1 }).ok)
	guest.Character:PivotTo(roblox.CFrame.new(92, 3, 14))
	local left = guest:GetAttribute("Money")
	shared.Request.OnServerInvoke(admin, "manage", { act = "takeMoney", userId = 2, amount = left })
	check("הכסף לא יורד מתחת לאפס", ask(admin, "fine", { userId = 2, fine = 8 }).ok and guest:GetAttribute("Money") >= 0 and guest:GetAttribute("Money") < 600)
	shared.Request.OnServerInvoke(admin, "giveMoney", { userId = 2, amount = left })
	check("התיק נשמר", #ask(admin, "record", { userId = 2 }).record >= 2)
	-- ירי של אזרח פותח קריאה, ירי של שוטר לא
	local count = #ask(admin, "policeData").calls
	local gun = equip(guest, "אקדח")
	shared.Shoot.OnServerEvent:Fire(guest, roblox.Vector3.new(300, 5, 200))
	advance(1.1)
	shared.Shoot.OnServerEvent:Fire(guest, roblox.Vector3.new(300, 5, 200))
	check("ירי פותח קריאה אחת בלבד", gun ~= nil and #ask(admin, "policeData").calls == count + 1)
	shared.Request.OnServerInvoke(admin, "setPolice", { userId = 1, value = false })
	check("מי שהפסיק להיות שוטר מאבד את הפאנל", not ui(admin, "PoliceButton").Visible and not ui(admin, "Police").Visible and not ask(admin, "policeData").ok)
	shared.Request.OnServerInvoke(admin, "setPolice", { userId = 1, value = true })
	advance(Config.Calls.Seconds + 5)
	check("קריאות ישנות נעלמות", #ask(admin, "policeData").calls == 0)
	shared.Shoot.OnServerEvent:Fire(guest, "reload")
	advance(4)
	equip(guest, "טלפון")
	ui(guest, "Ticket").Visible, ui(admin, "Police").Visible = false, false
	services.RunService.Heartbeat:Fire(0.6)
	check("והטבלה חוזרת כשסוגרים", coreShown == true)
end
r = shared.Request.OnServerInvoke(guest, "torch", { value = true })
check("הפנס נדלק", r.ok and guest.Character:FindFirstChild("טלפון").Handle.Torch.Enabled == true)
shared.Request.OnServerInvoke(guest, "setWallpaper", { index = 3 })

-- שמירה של הכול
advance(20)
check("אחרי שינוי שומרים תוך שניות", stored(2).wallpaper == 3 and #stored(2).inbox >= 2)
rayHit = { Position = roblox.Vector3.new(90, 0.3, 5), Material = roblox.Enum.Material.Concrete }
r = shared.Request.OnServerInvoke(guest, "spawnVehicle", { id = "inoko" })
rayHit = nil
guest.Character:PivotTo(roblox.CFrame.new(-50, 3, 20))
guest.Character.Humanoid.Health = 60
local pistol = equip(guest, "אקדח")
rayHit = nil
pistol.Activated:Fire()
advance(1.5)
local ammo, cash = pistol:GetAttribute("Ammo"), guest:GetAttribute("Money")
leave(guest)
check("ביציאה המפתח משתחרר", stored(2).lock == nil and stored(2).car.id == "inoko")
guest = join(2, "GuestDemo")
advance(1)
local root = guest.Character.HumanoidRootPart
check("חוזרים לאותו מקום ואותה בריאות", math.abs(root.Position.X + 50) < 0.1 and math.abs(root.Position.Z - 20) < 0.1 and guest.Character.Humanoid.Health == 60)
check("הרכב, הכדורים, הכסף והרקע חזרו", workspace.ActiveVehicles:FindFirstChild("inoko") and guest.Backpack["אקדח"]:GetAttribute("Ammo") == ammo and ammo == 11
	and guest:GetAttribute("Money") == cash and guest:GetAttribute("Wallpaper") == 3)
use(guest, workspace.ActiveVehicles.inoko.Chassis.ProximityPrompt)
advance(1.5)
leave(guest)
guest = join(2, "GuestDemo")
advance(1)
check("מי שיצא תוך כדי נסיעה חוזר על הרכב", workspace.ActiveVehicles.inoko.DriverSeat.Occupant == guest.Character.Humanoid)
guest.Character.Humanoid.Sit = false
advance(1)
guest.Character.Humanoid:TakeDamage(200)
advance(7)
check("אחרי מוות מתחילים מהכיכר", math.abs(guest.Character.HumanoidRootPart.Position.X - 92) < 1)
-- מעבר שרת: השרת הקודם עוד מחזיק במפתח
leave(guest)
local held = stored(2)
held.lock = { id = "other-server", at = 1e9 + math.floor(now) }
saved.p_2 = serde.encode("json", held)
guest = join(2, "GuestDemo")
advance(4)
check("מחכים לשרת הקודם שיסיים לשמור", guest:GetAttribute("Ready") == nil)
held.lock, held.money = nil, 777
saved.p_2 = serde.encode("json", held)
advance(4)
check("ואז נטענים הנתונים החדשים", (guest:GetAttribute("Money") - 777) % Config.Paycheck == 0)
held = stored(2)
held.lock, held.money = { id = "other-server", at = 1e9 + math.floor(now) }, 888
saved.p_2 = serde.encode("json", held)
leave(guest)
check("שרת ישן לא דורס שמירה של שרת חדש", stored(2).money == 888)
held.lock = nil
saved.p_2 = serde.encode("json", held)
guest = join(2, "GuestDemo")
advance(1)

---------------------------------------------------------------- הרובע הצפוני: קוד מתנה, חנות, משחקים
check("הקוד במשחק זהה לקוד של הבוט", Codes.make("test-key", 8575753551) == "EILAT-GUPBK-QX7AL")
local ask = function(...) return shared.Request.OnServerInvoke(guest, ...) end
local mine, others = Codes.make("test-key", 2), Codes.make("test-key", 1)
check("לכל שחקן קוד אחר", mine ~= others)
leave(guest)
services.ServerScriptService.CodeKey.Value = "test-key"
voice[2] = false
guest = join(2, "GuestDemo")
advance(9)
local function shows(name, words)
	if not ui(guest, name).Visible then return false end
	for _, x in ui(guest, name):GetDescendants() do if x.Text and string.find(x.Text, words, 1, true) then return true end end
	return false
end
check("הקוד שלי קופץ על המסך", shows("GiftCard", mine) and not shows("GiftCard", others))
snap(guest, "gift")
advance(400)
check("כל עוד המתנה על המסך אין הודעה אחרת", ui(guest, "GiftCard").Visible and not ui(guest, "Tip").Visible)
press(guest, "GiftCard", "X")
for _ = 1, 16 do
	if ui(guest, "Tip").Visible then break end
	advance(10)
end
check("מי שאין לו קול רואה את ההודעה", shows("Tip", "לדבר פה בקול"))
snap(guest, "tip")
advance(26)
check("וההודעה נעלמת לבד", not ui(guest, "Tip").Visible)
for _, state in { true, "error" } do -- יש לו קול, או שרובלוקס לא ענתה
	leave(guest)
	voice[2] = state == true or nil
	guest = join(2, "GuestDemo")
	advance(9)
	check("המתנה חוזרת בכל כניסה עד שמשתמשים", ui(guest, "GiftCard").Visible)
	press(guest, "GiftCard", "X")
	local told = false
	for _ = 1, 80 do
		advance(10)
		told = told or shows("Tip", "לדבר פה בקול")
	end
	check("מי שיש לו קול לא רואה", not told)
end
local cash0 = guest:GetAttribute("Money")
check("קוד של שחקן אחר לא עובד", ask("gift", { code = others }).ok == false and guest:GetAttribute("Money") == cash0)
check("קלט משונה לא מפיל", ask("gift", { code = {} }).ok == false and ask("gift").ok == false and ask("wear", { id = 5 }).ok == false)
services.UserInputService.InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode.Unknown }, false)
press(guest, "Status", "הדברים שלי")
snap(guest, "things_new")
ui(guest, "GiftCode").Text = string.lower(mine)
press(guest, "Things", "לקבל את המתנה")
check("הקוד שלי נותן 10,000", guest:GetAttribute("Money") == cash0 + 10000)
check("רק פעם אחת", ask("gift", { code = mine }).ok == false and guest:GetAttribute("Money") == cash0 + 10000)
check("נשמר מיד", stored(2).gift == true and stored(2).money == cash0 + 10000)
leave(guest)
guest = join(2, "GuestDemo")
advance(1)
advance(10)
check("אחרי שהשתמשו הקוד לא מוצג יותר", not ui(guest, "GiftCard").Visible and guest:GetAttribute("GiftCode") == "")
check("גם אחרי חזרה לשרת אי אפשר שוב", ask("gift", { code = mine }).ok == false)
for _ = 1, 6 do
	r = shared.Request.OnServerInvoke(admin, "gift", { code = "EILAT-AAAAA-AAAAA" })
end
check("ניחושים נחסמים", string.find(r.message, "ניסיונות") ~= nil and shared.Request.OnServerInvoke(admin, "gift", { code = others }).ok == false)

local function gear(name)
	local g = guest.Character:FindFirstChild("RoleGear")
	return g and g:FindFirstChild(name) ~= nil
end
local cashNow = guest:GetAttribute("Money")
use(guest, promptFor("item", "crown"))
check("קונים כתר והוא על הראש", guest:GetAttribute("Money") == cashNow - 8000 and gear("Gem"))
use(guest, promptFor("item", "crown"))
check("לא קונים פעמיים", guest:GetAttribute("Money") == cashNow - 8000)
use(guest, promptFor("item", "jet"))
check("בלי כסף אין ג'טפק", not gear("Tank"))
use(guest, promptFor("item", "cap"))
check("כובע מחליף כתר", gear("Peak") and not gear("Gem") and guest:GetAttribute("Worn") == "cap")
press(guest, "Status", "הדברים שלי")
snap(guest, "things")
press(guest, "Things", "להוריד")
check("מורידים מהחלון", not gear("Peak") and guest:GetAttribute("Worn") == "")
check("אי אפשר ללבוש מה שלא קנית", ask("wear", { id = "wings" }).ok == false)
ui(guest, "Things").Visible = false
use(guest, promptFor("item", "fireworks"))
check("קנית זיקוקים", guest:GetAttribute("Rockets") == 5)
check("מדליקים אחד, ולא שניים ביחד", ask("rocket").ok and ask("rocket").ok == false and guest:GetAttribute("Rockets") == 4)
advance(4)
check("הזיקוק מנקה אחריו", workspace:FindFirstChild("Spark") == nil)

local function earned(sum) return (guest:GetAttribute("Money") - cashNow - sum) % Config.Paycheck == 0 end -- אולי נכנסה גם משכורת
local crop = promptFor("crop", "melon")
use(guest, crop)
check("קוטפים, והצמח מתרוקן", guest:GetAttribute("Bag") == 1 and crop.Enabled == false)
use(guest, crop)
check("לא קוטפים צמח ריק", guest:GetAttribute("Bag") == 1)
advance(26)
check("הצמח גדל שוב", crop.Enabled == true)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("sell", nil))
check("מוכרים בשוק", guest:GetAttribute("Money") == cashNow + 40 and guest:GetAttribute("Bag") == 0)
guest.Character.Humanoid.Health = 30
use(guest, promptFor("food", "watermelon"))
check("אבטיח מחזיר בריאות", guest.Character.Humanoid.Health == 70 and guest:GetAttribute("Money") == cashNow + 15)

local function go(x, y, z) guest.Character:PivotTo(roblox.CFrame.new(x, y, z)) advance(0.5) end
local city = workspace.Map.City
local function place(folder, name) local at = workspace.Map.Points[folder][name].Position return at.X, at.Y, at.Z end
-- משלוח
go(-122, 3, -243)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("game", "delivery"))
local title = nil
for _, x in ui(guest, "Mission"):GetDescendants() do if x.Text and string.find(x.Text, "משלוח אל", 1, true) then title = x.Text end end
check("מתחיל משלוח ורואים לאן", ui(guest, "Mission").Visible and title and workspace:FindFirstChild("Beacon"))
snap(guest, "mission")
local address = string.gsub(title, ".*משלוח אל ", "")
advance(1)
go(place("Deliveries", address))
check("מסרנו וקיבלנו כסף", guest:GetAttribute("Money") > cashNow + 100 and not workspace:FindFirstChild("Beacon"))
use(guest, promptFor("game", "delivery"))
check("יש מנוחה בין משלוחים", not workspace:FindFirstChild("Beacon"))
-- קפיצות
go(-204, 3, -409)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("game", "obby"))
go(place("Obby", "1"))
go(-260, 2, -450)
check("נפילה מחזירה לנקודה", math.abs(guest.Character.HumanoidRootPart.Position.Y - workspace.Map.Points.Obby["1"].Position.Y) < 0.1)
go(place("Obby", "4"))
check("אי אפשר לדלג", guest:GetAttribute("Money") == cashNow)
for i = 2, 4 do go(place("Obby", tostring(i))) end
check("מסיימים מסלול קפיצות", guest:GetAttribute("Money") == cashNow + 500)
do -- כל קפיצה במסלול אפשרית: מרווח עד 7 ועלייה עד 4 (שחקן קופץ בערך 12 רחוק ו-7 גבוה)
	local last, wide, high, count = city.JumpPark.Start, 0, 0, 0
	for _, s in city.JumpPark:GetChildren() do
		if s.Name == "Step" or s.Name == "Summit" then
			local function half(p) -- עיגול הוא גליל שוכב: הקוטר ב-Y וב-Z
				local size = p.Size
				return size.X <= 1 and size.Y / 2 or size.X / 2, size.Z / 2
			end
			local d = s.Position - last.Position
			local ax, az = half(s)
			local bx, bz = half(last)
			wide = math.max(wide, math.sqrt(math.max(0, math.abs(d.X) - ax - bx) ^ 2 + math.max(0, math.abs(d.Z) - az - bz) ^ 2))
			high = math.max(high, d.Y)
			last, count = s, count + 1
		end
	end
	check("כל הקפיצות במסלול אפשריות", count > 35 and wide <= 7 and high <= 4)
end
-- מטווח
go(246, 3, -258)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("game", "range"))
local loan = guest.Character:FindFirstChild("אקדח מטווח") or guest.Backpack:FindFirstChild("אקדח מטווח")
check("מקבלים אקדח מטווח", loan ~= nil)
use(admin, promptFor("game", "range"))
check("רק אחד מתאמן בכל פעם", not admin.Backpack:FindFirstChild("אקדח מטווח"))
loan.Parent = guest.Character
local wantedBefore = #stored(2).record
local function litOne()
	for _, t in city.Range.Targets:GetChildren() do if t.Material == roblox.Enum.Material.Neon then return t end end
end
for _ = 1, 3 do
	local t = litOne()
	rayHit = { Instance = t, Position = t.Position, Normal = roblox.Vector3.new(0, 0, 1), Distance = 40, Material = roblox.Enum.Material.Wood }
	shared.Shoot.OnServerEvent:Fire(guest, t.Position, false)
	advance(1)
end
rayHit = { Instance = guest.Character.Head, Position = roblox.Vector3.new(0, 5, 0), Normal = roblox.Vector3.new(0, 0, 1), Distance = 10, Material = roblox.Enum.Material.Wood }
rayHit = { Instance = admin.Character.Head, Position = roblox.Vector3.new(0, 5, 0), Normal = roblox.Vector3.new(0, 0, 1), Distance = 10, Material = roblox.Enum.Material.Wood }
local adminHealth = admin.Character.Humanoid.Health
shared.Shoot.OnServerEvent:Fire(guest, roblox.Vector3.new(0, 5, -300), false)
rayHit = nil
check("אקדח המטווח לא פוצע שחקנים", admin.Character.Humanoid.Health == adminHealth)
advance(42)
check("כסף לפי פגיעות, והאקדח נלקח", earned(60) and not guest.Character:FindFirstChild("אקדח מטווח"))
-- דיג
go(-230, 3, 152)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("game", "fish"))
ask("pull")
check("משיכה מוקדמת לא נותנת כלום", guest:GetAttribute("Money") == cashNow)
for _ = 1, 60 do
	advance(0.2)
	local bite
	for _, x in ui(guest, "Mission"):GetDescendants() do if x.Text and string.find(x.Text, "למשוך!", 1, true) and x.ClassName == "TextButton" then bite = x.Visible end end
	if bite then break end
end
snap(guest, "fish")
press(guest, "Mission", "למשוך")
check("תפסנו דג", guest:GetAttribute("Money") >= cashNow + 15)
press(guest, "Mission", "X")
advance(6)
services.RunService.RenderStepped:Fire(1 / 60)
check("הפס נעלם בסוף", ui(guest, "Mission").Visible == false)
-- מרוץ: ברגל לא נחשב, ברכב כן
go(74, 3, -518)
cashNow = guest:GetAttribute("Money")
use(guest, promptFor("game", "race"))
local human = guest.Character.Humanoid
go(place("Race", "1"))
local seat = new("VehicleSeat")
seat.Name = "DriverSeat"
human._p.SeatPart = seat
for i = 1, 10 do
	guest.Character:PivotTo(roblox.CFrame.new(place("Race", tostring(i))))
	advance(4)
end
human._p.SeatPart = nil
check("מסיימים מרוץ ומקבלים מדליה", earned(400))
check("הדמות לא נשארת עם משימה", not workspace:FindFirstChild("Beacon"))
-- ג'טפק
guest:SetAttribute("Worn", "jet")
local rootNow = guest.Character.HumanoidRootPart
rootNow.AssemblyLinearVelocity = roblox.Vector3.new(0, 0, 0)
human.FloorMaterial, human.Jump = roblox.Enum.Material.Air, true
for _ = 1, 30 do services.RunService.Heartbeat:Fire(1 / 30) end
check("ג'טפק עולה", rootNow.AssemblyLinearVelocity.Y > 20)
for _ = 1, 160 do services.RunService.Heartbeat:Fire(1 / 30) end
local fuelEnd = rootNow.AssemblyLinearVelocity.Y
rootNow.AssemblyLinearVelocity = roblox.Vector3.new(0, -20, 0)
services.RunService.Heartbeat:Fire(1 / 30)
check("הדלק נגמר", rootNow.AssemblyLinearVelocity.Y == -20 and ui(guest, "Fuel").Visible)
human.FloorMaterial, human.Jump = roblox.Enum.Material.Grass, false
guest:SetAttribute("Worn", "")
-- כדורגל
local ball = city.Stadium.Ball
local centre = ball.CFrame
ball.CFrame, ball.Position = roblox.CFrame.new(145, 3, -461), roblox.Vector3.new(145, 3, -461)
advance(4)
check("אחרי גול הכדור חוזר לאמצע", (ball.CFrame.Position - centre.Position).Magnitude < 0.1)
ball.Position = centre.Position
-- מפת הטלפון
leave(guest)
guest = join(2, "GuestDemo")
advance(1)

-- תקלה בשמירה לא מוחקת נתונים
local old = saved.p_2
leave(guest)
old = saved.p_2
storeDown = true
guest = join(2, "GuestDemo")
advance(10)
leave(guest)
check("תקלה בטעינה לא דורסת את השמירה", saved.p_2 == old)
task.spawn(bound) -- השמירה עדיין נופלת, ומתאוששת אחרי שנייה
advance(0.5)
storeDown = false
advance(4)
check("סגירת שרת שומרת את כולם ומשחררת", stored(1).lock == nil and stored(1).police == true)

if process.args[1] then
	fs.writeFile(process.args[1], serde.encode("json", shots))
end
print(passed .. " passed, " .. #failures .. " failed")
for _, f in failures do print(f) end
process.exit(#failures == 0 and 0 or 1)
