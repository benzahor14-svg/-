-- lune run tests/smoke.luau
-- מריץ את סקריפטי השרת והלקוח מול הדמיה קטנה של מנוע רובלוקס.
-- כל מאפיין נבדק מול מסד הנתונים האמיתי של רובלוקס, כך שמאפיין שגוי מפיל את הבדיקה.
local fs, luau, task, serde, process =
	require("@lune/fs"), require("@lune/luau"), require("@lune/task"), require("@lune/serde"), require("@lune/process")
local r = require("@lune/roblox")

local failures = {}
local function spawn(fn, ...)
	local args = table.pack(...)
	return task.spawn(function()
		local ok, e = xpcall(function() fn(table.unpack(args, 1, args.n)) end, debug.traceback)
		if not ok then table.insert(failures, tostring(e)) print("ERROR", e) end
	end)
end
local function signal()
	local s = { list = {} }
	function s.Connect(_, fn) table.insert(s.list, fn) return { Disconnect = function() end } end
	function s.Once(_, fn) local d = false return s:Connect(function(...) if not d then d = true fn(...) end end) end
	function s.Fire(_, ...) for _, f in table.clone(s.list) do spawn(f, ...) end end
	return s
end

local EVENTS = {
	Players = { "PlayerAdded", "PlayerRemoving" }, Player = { "CharacterAdded", "AttributeChanged" },
	Humanoid = { "Died" }, Model = { "ChildAdded" }, Tool = { "Activated", "Equipped", "Unequipped" }, TextButton = { "Activated" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" }, Part = { "Touched" }, ClickDetector = { "MouseClick" },
	TextBox = {}, ReplicatedStorage = { "AttributeChanged" }, RunService = { "RenderStepped" }, TextChatService = { "MessageReceived" },
}
local state, cache, extra = {}, {}, {}
local drawn = {}
local tagged, M, game, localPlayer = {}, {}, nil, nil
local mt = {}
local function wrap(real)
	local self = setmetatable({}, mt)
	state[self] = { real = real, class = real.ClassName, kids = {}, refs = {}, sig = {}, attrs = {}, dead = false }
	return self
end
local function kidOf(self, name)
	for _, k in state[self].kids do if k.Name == name then return k end end
	return nil
end
mt.__index = function(self, k)
	local st = state[self]
	if k == "Parent" then return st.parent end
	if k == "Position" and (st.class == "Part") then return st.real.CFrame.Position end
	if M[k] then return M[k] end
	if extra[st.class] and extra[st.class][k] ~= nil then return extra[st.class][k] end
	if table.find(EVENTS[st.class] or {}, k) then
		st.sig[k] = st.sig[k] or signal()
		return st.sig[k]
	end
	if st.refs[k] ~= nil then return st.refs[k] end
	local ok, v = pcall(function() return st.real[k] end)
	if ok and v ~= nil and type(v) ~= "function" and not (type(v) == "userdata" and pcall(function() return (v :: any).ClassName .. "" end)) then return v end
	local kid = kidOf(self, k)
	if kid then return kid end
	if ok or table.find({ "Character", "Team", "RespawnLocation", "Part0", "Part1", "CurrentCamera" }, k) then return nil end
	error(`{k} is not a member of {st.class}`, 2)
end
mt.__newindex = function(self, k, v)
	local st = state[self]
	if k == "Parent" then
		if st.parent then local l = state[st.parent].kids table.remove(l, table.find(l, self)) end
		st.parent = v
		if v then table.insert(state[v].kids, self) end
	elseif k == "ImageContent" then
		assert(self:IsA("ImageLabel") and v.pixels, "ImageContent")
		drawn[self] = v
	elseif type(v) == "table" and state[v] or (v == nil) then
		st.refs[k] = v
	elseif k == "UserId" or k == "DisplayName" or k == "AssemblyLinearVelocity" or k == "AssemblyAngularVelocity" or k == "Jump" then
		st.refs[k] = v
	else
		local ok, e = pcall(function() st.real[k] = v end)
		if not ok then error(`{st.class}.{k}: {e}`, 2) end
	end
end
mt.__tostring = function(self) return state[self].class .. ":" .. self.Name end

function M:GetChildren() return table.clone(state[self].kids) end
function M:GetDescendants()
	local o = {}
	local function go(i) for _, k in state[i].kids do table.insert(o, k) go(k) end end
	go(self)
	return o
end
function M:FindFirstChild(n, deep)
	if deep then for _, d in self:GetDescendants() do if d.Name == n then return d end end return nil end
	return kidOf(self, n)
end
function M:WaitForChild(n, t)
	for _ = 1, 40 do local k = kidOf(self, n) if k then return k end task.wait(0.05) end
	if t then return nil end
	error("WaitForChild timeout: " .. n)
end
function M:FindFirstChildOfClass(c) for _, k in state[self].kids do if state[k].class == c then return k end end return nil end
function M:FindFirstAncestorOfClass(c) local p = state[self].parent while p do if state[p].class == c then return p end p = state[p].parent end return nil end
function M:IsA(c) return state[self].real:IsA(c) end
function M:IsDescendantOf(a) local p = state[self].parent while p do if p == a then return true end p = state[p].parent end return false end
function M:Destroy() for _, k in self:GetChildren() do k:Destroy() end self.Parent = nil state[self].dead = true end
function M:GetAttribute(n) return state[self].attrs[n] end
function M:SetAttribute(n, v)
	local st = state[self]
	if st.attrs[n] ~= v then st.attrs[n] = v if st.sig.AttributeChanged then st.sig.AttributeChanged:Fire(n) end end
end
local tagSignals = {}
function M:AddTag(t) if tagSignals[t] then task.defer(function() tagSignals[t]:Fire(self) end) end tagged[t] = tagged[t] or {} table.insert(tagged[t], self) end
function M:Clone() local c = wrap(state[self].real:Clone()) return c end
function M:GetPropertyChangedSignal() return signal() end

local function import(real, parent)
	local w = wrap(real)
	for k, v in real:GetAttributes() do state[w].attrs[k] = v end
	for _, t in real:GetTags() do w:AddTag(t) end
	if parent then state[w].parent = parent table.insert(state[parent].kids, w) end
	for _, c in real:GetChildren() do import(c, w) end
	return w
end
local place = r.deserializePlace(fs.readFile("SammyOfer.rbxl"))
game = import(place, nil)
local fakeInstance = { new = function(c, p) local i = wrap(r.Instance.new(c)) if p then i.Parent = p end return i end }

local function service(n) return game:FindFirstChildOfClass(n) or (function() local s = import(place:GetService(n), game) return s end)() end
local Players, RS = service("Players"), service("ReplicatedStorage")
local workspace = service("Workspace")
Players.RespawnTime = 0.4
local studio = false
extra.DataModel = { GetService = function(_, n) return service(n) end, CreatorId = 1, CreatorType = r.Enum.CreatorType.User }
extra.RunService = { IsStudio = function() return studio end }
extra.CollectionService = {
	GetTagged = function(_, t) local o = {} for _, i in tagged[t] or {} do if not state[i].dead then table.insert(o, i) end end return o end,
	GetInstanceAddedSignal = function(_, t) tagSignals[t] = tagSignals[t] or signal() return tagSignals[t] end,
}
-- תמונות שנוצרות בזמן ריצה: בודקים גודל מאגר ושומרים את הפיקסלים לצילום המסך
extra.AssetService = { CreateEditableImage = function(_, o)
	return { WritePixelsBuffer = function(self, at, size, pixels)
		assert(size == o.Size and buffer.len(pixels) == size.X * size.Y * 4, "bad pixels")
		self.pixels = pixels
	end }
end }
local roster = {}
extra.Players = {
	GetPlayers = function() return table.clone(roster) end,
	GetPlayerByUserId = function(_, id) for _, p in roster do if p.UserId == id then return p end end return nil end,
	GetPlayerFromCharacter = function(_, c) for _, p in roster do if p.Character == c then return p end end return nil end,
}
local notices = {}
extra.RemoteEvent = {
	FireServer = function(self, ...) self.OnServerEvent:Fire(localPlayer, ...) end,
	FireClient = function(self, p, d) table.insert(notices, d) if p == localPlayer then self.OnClientEvent:Fire(d) end end,
	FireAllClients = function(self, d) table.insert(notices, d) self.OnClientEvent:Fire(d) end,
}
extra.Part = { CanSetNetworkOwnership = function() return true end, SetNetworkOwner = function() end }
extra.Sound = { Play = function(self) state[self].playing = (state[self].playing or 0) + 1 end, Stop = function(self) state[self].playing = 0 end }
extra.TweenService = { Create = function(_, i, _, goal) return { Play = function() for k, v in goal do i[k] = v end end } end }
local saved = { Beitar = 777 }
extra.DataStoreService = { GetDataStore = function() return {
	GetAsync = function() return table.clone(saved) end,
	UpdateAsync = function(_, _, f) saved = f(saved) end,
} end }
extra.MarketplaceService = { GetProductInfoAsync = function(_, id) return { AssetTypeId = if id == 555 then 13 else 3 } end }
extra.AudioEmitter = { SetDistanceAttenuation = function() end }
extra.Humanoid = { EquipTool = function(self, t) t.Parent = self.Parent t.Equipped:Fire() end }
local LIMBS = { Head = { 1, 1, 1 }, UpperTorso = { 2, 1.6, 1 }, LowerTorso = { 2, 0.4, 1 }, HumanoidRootPart = { 2, 2, 1 }, LeftUpperArm = { 1, 1.2, 1 }, RightUpperArm = { 1, 1.2, 1 }, LeftUpperLeg = { 1, 1.3, 1 }, RightUpperLeg = { 1, 1.3, 1 } }
extra.Player = {
	GetMouse = function() return { Hit = r.CFrame.new(0, 3, -10) } end,
	HasAppearanceLoaded = function(self) return self.Character ~= nil and self.Character:FindFirstChild("Shirt") ~= nil or state[self].loaded end,
	LoadCharacterAsync = function(self)
		assert(self.RespawnLocation, "no RespawnLocation")
		if self.Character then self.Character:Destroy() end
		local bp = self:FindFirstChild("Backpack") if bp then bp:Destroy() end
		bp = fakeInstance.new("Backpack") bp.Name = "Backpack" bp.Parent = self
		local c = fakeInstance.new("Model") c.Name = self.Name
		for n, s in LIMBS do local p = fakeInstance.new("Part") p.Name = n p.Size = r.Vector3.new(s[1], s[2], s[3]) p.AssemblyLinearVelocity = r.Vector3.zero p.Parent = c end
		local h = fakeInstance.new("Humanoid") h.Name = "Humanoid" h.Parent = c
		c.Parent = workspace
		self.Character = c
		state[self].loaded = false
		self.CharacterAdded:Fire(c)
		task.delay(0.2, function() local s = fakeInstance.new("Shirt") s.Name = "Shirt" s.Parent = c state[self].loaded = true end)
	end,
}
local cam = fakeInstance.new("Camera") cam.Parent = workspace workspace.CurrentCamera = cam
extra.Camera = { ViewportSize = r.Vector2.new(1280, 720) }

local function join(name, id)
	local p = wrap({ ClassName = "Player", Name = name, IsA = function(_, c) return c == "Player" end })
	p.UserId, p.DisplayName = id, name
	state[p].parent = Players
	local g = fakeInstance.new("Folder") g.Name = "PlayerGui" g.Parent = p
	table.insert(roster, p)
	Players.PlayerAdded:Fire(p)
	return p
end

local modules = {}
local env = {}
for k, v in r do if type(k) == "string" then env[k] = v end end
env.Instance, env.game, env.workspace, env.task, env.warn = fakeInstance, game, workspace, task, function(...) print("WARN", ...) table.insert(failures, "warn") end
env.typeof = function(v) return typeof(v) end
env.RaycastParams = { new = function() return {} end }
env.Font = r.Font
env.Content = { fromObject = function(o) return o end }
env.TweenInfo = { new = function(...) return { ... } end }
env.require = function(m) return modules[m] or (function() modules[m] = env.__run(m) return modules[m] end)() end
env.__run = function(script)
	local e = table.clone(env) e.script = script
	return luau.load(luau.compile(state[script].real.Source), { debugName = tostring(script), environment = e, injectGlobals = true })()
end

local checks = 0
local function check(name, cond) checks += 1 if not cond then table.insert(failures, name) end print(cond and "ok  " or "FAIL", name) end
local function tools(p) local o = {} for _, h in { p.Backpack, p.Character } do for _, t in h:GetChildren() do if t:IsA("Tool") then o[t:GetAttribute("Item")] = t end end end return o end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local remotes = RS.Remotes

spawn(function() env.__run(service("ServerScriptService").Main) end)
localPlayer = join("Owner", 1)
extra.Players.LocalPlayer = localPlayer
local sps = service("StarterPlayer").StarterPlayerScripts
spawn(function() env.__run(sps.Logos) end)
spawn(function() env.__run(sps.Main) end)
spawn(function() env.__run(sps.Effects) end)
task.wait(0.1)
local gui = localPlayer.PlayerGui

-------------------------------- ממשק -> HTML לצורך צילום
local function html(node)
	local out = {}
	local function css(c) return `rgb({c.R * 255 // 1},{c.G * 255 // 1},{c.B * 255 // 1})` end
	local function go(n)
		if n:IsA("ScreenGui") then
			if not n.Enabled then return end
			table.insert(out, `<div style="position:absolute;inset:0;z-index:{n.DisplayOrder}">`)
			for _, c in n:GetChildren() do go(c) end
			table.insert(out, "</div>")
		elseif n:IsA("GuiObject") and n.Visible then
			local p, s, a = n.Position, n.Size, n.AnchorPoint
			local sc, rad = 1, 0
			for _, c in n:GetChildren() do if c:IsA("UIScale") then sc = c.Scale elseif c:IsA("UICorner") then rad = c.CornerRadius.Scale > 0 and c.CornerRadius.Scale * 100 .. "%" or c.CornerRadius.Offset .. "px" end end
			local st = `position:absolute;box-sizing:border-box;left:calc({p.X.Scale * 100}% + {p.X.Offset}px);top:calc({p.Y.Scale * 100}% + {p.Y.Offset}px);width:calc({s.X.Scale * 100}% + {s.X.Offset}px);height:calc({s.Y.Scale * 100}% + {s.Y.Offset}px);transform-origin:{n.Rotation ~= 0 and "50% 50%" or a.X * 100 .. "% " .. a.Y * 100 .. "%"};transform:translate({-a.X * 100}%,{-a.Y * 100}%) scale({sc}) rotate({n.Rotation}deg);z-index:{n.ZIndex};overflow:{n.ClipsDescendants and "hidden" or "visible"};border-radius:{rad};`
			if n.BackgroundTransparency < 1 then
				local c = n.BackgroundColor3
				st ..= `background:rgba({c.R * 255 // 1},{c.G * 255 // 1},{c.B * 255 // 1},{1 - n.BackgroundTransparency});`
			end
			if n:IsA("ImageLabel") and drawn[n] then
				local club = n:GetAttribute("LogoClub")
				fs.writeFile(process.args[1] .. "." .. club .. ".rgba", buffer.tostring(drawn[n].pixels))
				st ..= `background:url(logo_{club}.png) center/contain no-repeat;`
			elseif n:IsA("ImageLabel") and n.Image ~= "" then
				st ..= `background:url(logo_{string.match(n.Image, "id=(%d+)")}.png) center/contain no-repeat;`
			end
			local t = ""
			if n:IsA("TextLabel") or n:IsA("TextButton") or n:IsA("TextBox") then
				t = (n:IsA("TextBox") and n.Text == "") and n.PlaceholderText or n.Text
				st ..= `color:{css(n.TextColor3)};font:600 {n.TextScaled and n.Size.Y.Offset * 0.8 or n.TextSize}px/1.15 sans-serif;display:flex;align-items:center;justify-content:center;text-align:center;`
			end
			table.insert(out, `<div style="{st}"{t ~= "" and n.TextScaled and " data-fit" or ""}><span dir=auto>{t}</span>`)
			for _, c in n:GetChildren() do go(c) end
			table.insert(out, "</div>")
		end
	end
	for _, c in (node or gui):GetChildren() do go(c) end
	return table.concat(out)
end
local shots = {}
local function shot(name) shots[name] = html() end

check("CharacterAutoLoads כבוי", Players.CharacterAutoLoads == false)
check("תפריט פתוח בכניסה, בלי דמות", gui.Menu.Enabled and not localPlayer.Character)
shot("menu")
check("סמל אמיתי לכל 14 הקבוצות", (function()
	local ids, embedded = 0, 0
	for _, d in gui.Menu:GetDescendants() do
		if d.Name == "Logo" then
			if drawn[d] then
				embedded += 1
				for _, o in d.Parent:GetChildren() do if o ~= d and o.Visible then return false end end
			elseif d.Image ~= "" then ids += 1 end
		end
	end
	return ids == 4 and embedded == 10
end)())
local canvas = gui.Menu:GetDescendants()
local function byText(root, text) for _, d in root:GetDescendants() do if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text == text then return d end end error("no " .. text) end
for _, d in canvas do if d.Name == "Haifa" and d:IsA("TextButton") then d.Activated:Fire() end end
task.wait(0.05)
shot("role")
byText(gui.Menu, "כניסה לארגון").Activated:Fire()
task.wait(0.8)
check("נכנס כארגון חיפה", localPlayer:GetAttribute("Club") == "Haifa" and localPlayer:GetAttribute("Role") == "Org" and localPlayer.Character ~= nil)
check("נקודת כניסה נכונה", localPlayer.RespawnLocation.Name == "HaifaOrg")
check("שויך לקבוצה", localPlayer.Team and localPlayer.Team.Name == "מכבי חיפה")
local t = tools(localPlayer)
check("ארגון קיבל מיקרופון ודגלים", t.Mic and t.Flag and t.BigFlag and t.Sticker and count(t) == 4)
check("ארגון לבוש, בלי החולצה המקורית", localPlayer.Character:FindFirstChild("TeamKit") and localPlayer.Character:FindFirstChild("TeamScarf") and not localPlayer.Character:FindFirstChild("Shirt"))
check("התפריט נסגר", not gui.Menu.Enabled and gui.HUD.Enabled)
check("שער ארגון נפתח רק לקבוצה שלו", (function() for _, d in tagged.OrganizerDoor do if d.CanCollide ~= (d:GetAttribute("Club") ~= "Haifa") then return false end end return count(tagged.OrganizerDoor) == 28 end)())

remotes.Chant.OnServerEvent:Fire(localPlayer, 1)
check("אין קריאה בלי מיקרופון ביד", #notices == 0)
local input = fakeInstance.new("AudioDeviceInput") input.Parent = localPlayer
localPlayer.Character.Humanoid:EquipTool(t.Mic)
task.wait(0.05)
local wires = 0
for _, s in tagged.ClubSpeaker do if s:FindFirstChildOfClass("Wire") then wires += 1 end end
check("מיקרופון מחובר ל-2 רמקולים של חיפה", localPlayer:GetAttribute("MicOn") and wires == 2)
check("לוח מיקרופון מוצג", gui.HUD.MicPanel.Visible)
byText(gui.HUD, "קדימה!").Activated:Fire()
task.wait(0.05)
check("קריאה נשלחה לכולם", #notices == 1 and notices[1].Text == "קדימה מכבי חיפה!" and gui.Notices.Banner.Visible)
byText(gui.HUD, "כפיים").Activated:Fire()
task.wait(0.05)
check("השהיה בין קריאות", #notices == 1)
shot("hud")

local fan = join("FanBeitar", 22)
local fan2 = join("FanB7", 33)
remotes.Choose.OnServerEvent:Fire(fan, "Beitar", "Fan")
remotes.Choose.OnServerEvent:Fire(fan2, "BeerSheva", "Fan")
remotes.Choose.OnServerEvent:Fire(fan2, "Nope", 5)
task.wait(0.8)
check("אוהד מתחיל בלי ציוד ועם צעיף", count(tools(fan)) == 0 and fan.Character:FindFirstChild("TeamScarf") and not fan.Character:FindFirstChild("TeamKit"))
check("אוהד אינו אדמין", fan:GetAttribute("IsAdmin") == false and localPlayer:GetAttribute("IsAdmin") == true)
remotes.Admin.OnServerEvent:Fire(fan, "give", "all", "Flare")
task.wait(0.05)
check("שחקן רגיל לא יכול לחלק", count(tools(fan)) == 0)

byText(gui.HUD, "אדמין").Activated:Fire()
task.wait(0.05)
gui.Notices.Banner.Visible = false
shot("admin")
for _, l in { "דגלים", "אבוקות", "בגדי קבוצה" } do byText(gui.HUD.Admin, l).Activated:Fire() end
task.wait(0.1)
for _, p in { fan, fan2 } do
	local x = tools(p)
	check("אדמין נתן לכולם: " .. p.Name, x.Flag and x.Flare and p.Character:FindFirstChild("TeamKit"))
end
remotes.Admin.OnServerEvent:Fire(localPlayer, "give", "Beitar", "BigFlag")
remotes.Admin.OnServerEvent:Fire(localPlayer, "give", 33, "Mic")
remotes.Admin.OnServerEvent:Fire(localPlayer, "light", "all")
task.wait(0.1)
check("מתנה לקבוצה אחת", tools(fan).BigFlag and not tools(fan2).BigFlag)
check("מתנה לשחקן אחד", tools(fan2).Mic and not tools(fan).Mic)
check("הדלקת אבוקות", tools(fan).Flare:GetAttribute("Lit") and tools(fan).Flare.Head.Attachment.Smoke.Enabled)
service("RunService").RenderStepped:Fire(0.016)

fan.Character.Humanoid.Died:Fire()
task.wait(1.2)
check("ציוד חוזר אחרי מוות", tools(fan).Flare and tools(fan).BigFlag and fan.Character:FindFirstChild("TeamKit"))
remotes.Admin.OnServerEvent:Fire(localPlayer, "clear", "all")
task.wait(0.1)
check("איסוף ציוד משאיר לארגון את שלו", count(tools(fan)) == 0 and count(tools(localPlayer)) == 4 and not fan.Character:FindFirstChild("TeamKit") and localPlayer.Character:FindFirstChild("TeamKit"))

-- מדבקות
local wall = r.Vector3.new(0, 3, -10)
extra.Workspace = { Raycast = function(_, from, dir) return { Instance = workspace.Stadium.Ball.Parent.Ground.Plaza, Position = from + dir, Normal = r.Vector3.new(0, 0, 1) } end }
local lt = tools(localPlayer)
localPlayer.Character.Humanoid:EquipTool(lt.Sticker)
remotes.Sticker.OnServerEvent:Fire(localPlayer, wall)
task.wait(0.05)
remotes.Sticker.OnServerEvent:Fire(localPlayer, wall)
remotes.Sticker.OnServerEvent:Fire(localPlayer, "x")
remotes.Sticker.OnServerEvent:Fire(fan, wall)
task.wait(0.05)
check("מדבקה אחת, בלי הצפה ובלי שחקן שאין לו", #workspace.Stickers:GetChildren() == 1)
task.wait(0.7)
remotes.Sticker.OnServerEvent:Fire(localPlayer, r.Vector3.new(0, 3, -90))
task.wait(0.05)
check("רחוק מדי נדחה", #workspace.Stickers:GetChildren() == 1)
do
	local cols, strips = {}, {}
	for _, d in tools(localPlayer).BigFlag:GetChildren() do if d.Name == "LogoStrip" then table.insert(strips, d) end end
	check("סמל על הדגל", #strips == 3 and #strips[1]:GetChildren() == 3)
end
-- נקודות כניסה וציוד לכל 14 הקבוצות
for _, id in env.require(RS.Config).ClubOrder do
	local n = { Fan = 0, Org = 0 }
	for _, s in tagged.ClubSpawn do if s:GetAttribute("Club") == id then n[s:GetAttribute("Role")] += 1 end end
	local p = join("P_" .. id, 500 + #roster)
	remotes.Choose.OnServerEvent:Fire(p, id, "Org")
	task.wait(0.35)
	check("קבוצה " .. id, n.Fan == 4 and n.Org == 2 and p.Team and p.RespawnLocation.Name == id .. "Org" and tools(p).Mic and p.Character:FindFirstChild("TeamKit"))
end
local org, rival = nil, nil
for _, p in roster do if p.Name == "P_Netanya" then org = p elseif p.Name == "P_Beitar" then rival = p end end
remotes.Admin.OnServerEvent:Fire(org, "give", "Beitar", "Flare")
remotes.Admin.OnServerEvent:Fire(org, "give", "all", "Flare")
remotes.Admin.OnServerEvent:Fire(org, "match", "Netanya", "Beitar")
task.wait(0.05)
check("ארגון לא נוגע בקבוצה אחרת", not tools(rival).Flare and not tools(org).Flare)
remotes.Admin.OnServerEvent:Fire(org, "give", "Netanya", "All")
task.wait(0.05)
check("ארגון מחלק הכול לקבוצה שלו", tools(org).Flare and tools(org).Sign and not tools(rival).Flare)

local function field(name) for _, l in tagged.BoardLabel do if l:GetAttribute("Field") == name then return l.Text end end return nil end
byText(gui.HUD.Admin, "משחק").Activated:Fire()
task.wait(0.05)
byText(gui.HUD.Admin.Match, "מ. חיפה").Activated:Fire()
task.wait(0.05)
byText(gui.HUD.Admin.Match, "באר שבע").Activated:Fire()
task.wait(0.05)
gui.Notices.Banner.Visible = false
shot("match")
byText(gui.HUD.Admin.Match, "התחל משחק").Activated:Fire()
task.wait(0.1)
check("משחק התחיל", field("Home") == "מכבי חיפה" and field("Away") == "הפועל באר שבע" and field("HomeScore") == "0" and field("Clock") == "5:00")
local ball = workspace.Stadium.Ball
fan2.Character.HumanoidRootPart.CFrame = r.CFrame.new(-3, 3, 0)
ball.Touched:Fire(fan2.Character.HumanoidRootPart)
task.wait(0.05)
check("בעיטה מזיזה את הכדור", ball.AssemblyLinearVelocity.X > 30)
ball.CFrame = r.CFrame.new(169, 3, 0)
task.wait(0.3)
check("גול בשער המזרחי נספר למארחת", field("HomeScore") == "1" and field("AwayScore") == "0")
task.wait(3.2)
check("הכדור חוזר לאמצע", ball.Position.X == 0)
byText(gui.HUD.Admin.Match, "סיים משחק").Activated:Fire()
task.wait(0.1)
check("סיום והכרזת מנצחת", notices[#notices].Text == "מכבי חיפה מנצחת! 1:0" and field("Title") == "סיום")

-------------------------------- שירים, תפאורה, פסיפס ושלטים
gui.HUD.Admin.Visible = true
gui.HUD.Admin.Match.Visible = false
local seat, before0 = nil, nil
for _, f in tagged.ClubSeats do if f:GetAttribute("Club") == "Haifa" then seat = f:GetChildren() end end
before0 = {} for i, x in seat do before0[i] = x.Color end
env.require(RS.Config).MosaicSeconds = 0.5
byText(gui.HUD.Admin, "פסיפס ביציע").Activated:Fire()
task.wait(0.2)
local changed = 0 for i, x in seat do if x.Color ~= before0[i] then changed += 1 end end
task.wait(0.8)
local restored = true for i, x in seat do if x.Color ~= before0[i] then restored = false end end
check("פסיפס משנה מושבים ומחזיר", changed > 20 and restored)
local admin = gui.HUD.Admin
check("שלט לכולם", (function() byText(admin, "שלטים").Activated:Fire() task.wait(0.05) return tools(fan).Sign and tools(fan2).Sign end)())
local tifos = {}
for _, d in tagged.Tifo do tifos[d:GetAttribute("Club")] = { d, d.CFrame } end
local function lowered(id) return (tifos[id][1].CFrame.Position - tifos[id][2].Position).Magnitude > 5 end
check("תפאורה לכל קבוצה", tifos.Haifa and tifos.BeerSheva and tifos.Beitar)
check("דגלים קבועים", count(tagged.FlagPoint) == 28 and count(tagged.Tifo) == 14)
byText(admin, "תפאורה: הרם / הורד").Activated:Fire()
task.wait(0.05)
check("כל התפאורות ירדו", lowered("Haifa") and lowered("BeerSheva") and lowered("Beitar"))
remotes.Admin.OnServerEvent:Fire(localPlayer, "tifo", "Beitar")
task.wait(0.05)
check("תפאורה אחת עלתה", lowered("Haifa") and not lowered("Beitar"))
remotes.Admin.OnServerEvent:Fire(fan, "tifo", "Beitar")
remotes.Admin.OnServerEvent:Fire(fan, "song", "Beitar", 1)
task.wait(0.05)
check("שחקן רגיל לא שולט בתפאורה ובשירים", not lowered("Beitar") and notices[#notices].Kind ~= "song")
byText(admin, "שירים").Activated:Fire()
task.wait(0.05)
gui.Notices.Banner.Visible = false
shot("songs")
byText(admin, "כפיים חיפה").Activated:Fire()
task.wait(0.3)
local sounds = service("SoundService")
check("שיר מתנגן עם מילים", byText(gui.Notices, "ידיים למעלה, כפיים ביחד") and state[sounds.SongDrum].playing > 0)
byText(admin, "עצור שיר").Activated:Fire()
task.wait(0.3)
local before = state[sounds.SongDrum].playing
task.wait(0.5)
check("עצירת שיר", state[sounds.SongDrum].playing == before)
admin.Songs.SoundId.Text = "1234567890"
byText(admin, "נגן מספר").Activated:Fire()
task.wait(0.05)
check("שיר לפי מספר", sounds.ClubSong.SoundId == "rbxassetid://1234567890" and state[sounds.ClubSong].playing == 1)
byText(admin, "שמור לקבוצה").Activated:Fire()
task.wait(0.05)
check("שיר נשמר לקבוצה", saved.Haifa == 1234567890 and saved.Beitar == 777 and RS:GetAttribute("Song_Haifa") == 1234567890)
byText(admin, "שיר אמיתי: מי לא יבוא").Activated:Fire()
task.wait(0.05)
check("השיר האמיתי מתנגן", notices[#notices].Kind == "song" and notices[#notices].Name == "מי לא יבוא")
remotes.Admin.OnServerEvent:Fire(localPlayer, "realSong", "Beitar")
check("שיר שמור נטען מהמאגר", sounds.ClubSong.SoundId == "rbxassetid://777")
remotes.Admin.OnServerEvent:Fire(localPlayer, "saveSong", "Netanya", 555)
check("מספר שאינו שיר נדחה", saved.Netanya == nil and notices[#notices].Text == "המספר הזה הוא לא שיר")
remotes.Admin.OnServerEvent:Fire(fan, "saveSong", "Haifa", 999)
check("שחקן רגיל לא שומר שיר", saved.Haifa == 1234567890)
byText(admin, "אולה אולה").Activated:Fire()
check("הקלטה מהספרייה", sounds.ClubSong.SoundId == "rbxassetid://1836352563")
admin.Songs.SoundId.Text = "אבג"
byText(admin, "נגן מספר").Activated:Fire()
task.wait(0.05)
check("מספר לא תקין נדחה", notices[#notices].Text == "צריך לכתוב מספר שיר של רובלוקס")
for id, x in tifos do
	local g = x[1].SurfaceGui
	shots["tifo_" .. id] = html(g)
	shots["scene_" .. id] = html(g:GetChildren()[1])
end

do
	local crest = tifos.Beitar[1].SurfaceGui.Crest
	local was = crest.Visible
	for _ = 1, 2 do remotes.Admin.OnServerEvent:Fire(localPlayer, "tifo", "Beitar") end
	check("תפאורה מתחלפת בהרמה", crest.Visible ~= was)
	local Art, C = env.require(RS.Art), env.require(RS.Config)
	for _, id in C.ClubOrder do
		for d = 1, 4 do
			local f = fakeInstance.new("Frame")
			f.Size = r.UDim2.fromOffset(200, 200)
			f.BackgroundTransparency = 1
			Art.sticker(f, C.Clubs[id], C.Logos[id], C.LogoCrop[id], d)
			task.wait()
			shots["sticker_" .. id .. d] = html(f)
		end
	end
	check("עיצוב מדבקה מתחלף", tools(localPlayer).Sticker:GetAttribute("Design") == 2)
end
for i = 1, 5 do
	local p = join("Org" .. i, 100 + i)
	p:SetAttribute("Club", "Haifa") p:SetAttribute("Role", "Org")
end
remotes.Choose.OnServerEvent:Fire(fan, "Haifa", "Org")
task.wait(0.1)
check("ארגון מלא נחסם", fan:GetAttribute("Club") == "Beitar")

if process.args[1] then fs.writeFile(process.args[1], serde.encode("json", shots)) end
print(`{checks} checks, {#failures} failures`)
for _, f in failures do print(" -", f) end
process.exit(#failures == 0 and 0 or 1)
