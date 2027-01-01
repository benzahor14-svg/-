-- סימולטור מצומצם של Roblox: טוען את קובץ המשחק, מריץ את השרת והלקוח בזמן מדומה,
-- ומוודא כל מאפיין, פונקציה וסוג ערך מול ה-API הרשמי (api.json). שגיאה בכל סקריפט מכשילה את הבדיקה.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local CF = require("../build/cframe")
local Emu = {}

local api = serde.decode("json", fs.readFile(Emu.api or "tests/api.json"))
local CLASS = {}
for _, c in api.Classes do
	local m = {}
	for _, x in c.Members do
		m[x.Name] = x
	end
	CLASS[c.Name] = { super = c.Superclass, members = m }
end
local resolved = {}
local function member(class, name)
	local key = class .. "." .. name
	local r = resolved[key]
	if r == nil then
		r = false
		local c = class
		while CLASS[c] do
			if CLASS[c].members[name] then
				r = CLASS[c].members[name]
				break
			end
			c = CLASS[c].super
		end
		resolved[key] = r
	end
	return r
end
-- הרשאות: מה שרק תוספים של Studio או Roblox עצמה רשאים לגעת בו זורק שגיאה, כמו במשחק אמיתי
local LOCKED = { PluginOrOpenCloud = true, InternalTest = true, Assistant = true }
local function guard(class, mem, how)
	local sec = mem.Security
	if type(sec) == "table" then sec = sec[how] end
	local caps = mem.Capabilities
	if type(caps) == "table" and (caps.Read or caps.Write) then caps = caps[how] end
	local why = if type(sec) == "string" and sec ~= "None" then sec else nil
	for _, c in if type(caps) == "table" then caps else {} do
		if LOCKED[c] then why = c end
	end
	if why then error(string.format("The current thread cannot %s '%s.%s' (lacking capability %s)", how:lower(), class, mem.Name, why), 3) end
end
local function isA(class, name)
	while CLASS[class] do
		if class == name then
			return true
		end
		class = CLASS[class].super
	end
	return class == name
end

Emu.time = 1000
Emu.errors = {}
Emu.calls = {}
local function report(e)
	table.insert(Emu.errors, string.format("t=%.1f %s", Emu.time - 1000, tostring(e)))
	if #Emu.errors < 12 then
		print("SCRIPT ERROR:", Emu.errors[#Emu.errors])
	end
end

---------------------------------------------------------------- מתזמן
local queue = {}
local function resume(co, ...)
	local r = table.pack(coroutine.resume(co, ...))
	if not r[1] then
		report(debug.traceback(co, tostring(r[2])))
	end
end
local function push(at, co, ...)
	table.insert(queue, { at = at, co = co, args = table.pack(...) })
end
local function cofn(f)
	return if type(f) == "thread" then f else coroutine.create(f)
end
local task = {
	wait = function(s)
		local t0 = Emu.time
		push(Emu.time + math.max(s or 0, 1e-4), coroutine.running())
		coroutine.yield()
		return Emu.time - t0
	end,
	spawn = function(f, ...) local c = cofn(f) resume(c, ...) return c end,
	defer = function(f, ...) local c = cofn(f) push(Emu.time, c, ...) return c end,
	delay = function(s, f, ...) local c = cofn(f) push(Emu.time + (s or 0), c, ...) return c end,
	cancel = function(c) pcall(coroutine.close, c) end,
}
local function runQueue()
	for _ = 1, 50 do
		local due, rest = {}, {}
		for _, q in queue do
			table.insert(if q.at <= Emu.time then due else rest, q)
		end
		if #due == 0 then
			break
		end
		queue = rest
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, q in due do
			if coroutine.status(q.co) == "suspended" then
				resume(q.co, table.unpack(q.args, 1, q.args.n))
			end
		end
	end
end

---------------------------------------------------------------- אותות
local Signal = {}
Signal.__index = Signal
local function newSignal() return setmetatable({ list = {} }, Signal) end
function Signal:Connect(f)
	assert(type(f) == "function", "Connect expects function")
	local c = { f = f, Connected = true }
	function c.Disconnect() c.Connected = false end
	table.insert(self.list, c)
	return c
end
function Signal:Once(f)
	local c
	c = self:Connect(function(...) c.Connected = false f(...) end)
	return c
end
function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...) push(Emu.time, co, ...) end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, c in table.clone(self.list) do
		if c.Connected then task.spawn(c.f, ...) end
	end
	for i = #self.list, 1, -1 do
		if not self.list[i].Connected then table.remove(self.list, i) end
	end
end

---------------------------------------------------------------- מופעים
local Inst = {}
local methods = {}
local tags = {}
local live = 0
Emu.maxLive = 0
local defaults = {}
local function default(class, name)
	local k = class .. "." .. name
	if defaults[k] == nil then
		local ok, v = pcall(function() return rb.Instance.new(class)[name] end)
		defaults[k] = if ok and v ~= nil then { v } else {}
	end
	return defaults[k][1]
end
local function create(class, parent)
	assert(CLASS[class], "unknown class " .. tostring(class))
	local self = setmetatable({ _class = class, _p = { Name = class }, _kids = {}, _attrs = {}, _sig = {}, _asig = {}, _tags = {} }, Inst)
	if parent then self.Parent = parent end
	return self
end
Emu.create = create
local function typeOk(vt, v)
	local n, cat = vt.Name, vt.Category
	local t = typeof(v)
	if cat == "Primitive" then
		if n == "bool" then return t == "boolean" end
		if n == "string" then return t == "string" or t == "number" end
		if n == "float" or n == "int" or n == "double" or n == "int64" then return t == "number" and v == v end
	elseif cat == "Enum" then
		return t == "EnumItem" and tostring(v):find("^Enum%." .. n .. "%.") ~= nil
	elseif cat == "Class" then
		return v == nil or (type(v) == "table" and getmetatable(v) == Inst)
	elseif cat == "DataType" then
		if n == "Content" then return type(v) == "table" and v._content ~= nil end
		if n == "ContentId" then return t == "string" end
		return t == n or v == nil
	end
	return true
end
local function sig(self, name)
	self._sig[name] = self._sig[name] or newSignal()
	return self._sig[name]
end
Emu.sig = sig
Inst.__tostring = function(self) return self._p.Name end
Inst.__index = function(self, k)
	if string.byte(k) == 95 then return nil end
	local m = methods[k]
	if m then
		assert(member(self._class, k), k .. " is not a member of " .. self._class)
		guard(self._class, member(self._class, k), "Read")
		return m
	end
	if k == "Parent" then return self._parent end
	if k == "ClassName" then return self._class end
	local known = member(self._class, k)
	if known then guard(self._class, known, "Read") end
	local p = self._p
	if k == "Position" and isA(self._class, "BasePart") then return (p.CFrame or rb.CFrame.new()).Position end
	local v = p[k]
	if v ~= nil then return v end
	local mem = member(self._class, k)
	if mem then
		if mem.MemberType == "Event" then return sig(self, k) end
		if mem.MemberType == "Function" then error("emulator: method not implemented " .. self._class .. ":" .. k) end
		if k == "CFrame" then return rb.CFrame.new() end
		return default(self._class, k)
	end
	for _, c in self._kids do
		if c._p.Name == k then return c end
	end
	error(k .. " is not a valid member of " .. self._class .. " \"" .. self._p.Name .. "\"")
end
local function inTree(i)
	while i do
		if i == Emu.game then return true end
		i = i._parent
	end
	return false
end
Inst.__newindex = function(self, k, v)
	if k == "Parent" then
		assert(not self._dead or v == nil, "Parent locked: " .. self._p.Name)
		local old = self._parent
		if old == v then return end
		if old then
			if old._kids[self._slot] == self then
				local last = old._kids[#old._kids]
				old._kids[self._slot] = last
				last._slot = self._slot
				old._kids[#old._kids] = nil
			end
		else
			live += 1
			Emu.maxLive = math.max(Emu.maxLive, live)
		end
		rawset(self, "_parent", v)
		if v then
			table.insert(v._kids, self)
			rawset(self, "_slot", #v._kids)
			if v._sig.ChildAdded then v._sig.ChildAdded:Fire(self) end
		end
		return
	end
	local mem = member(self._class, k)
	if not mem or mem.MemberType ~= "Property" then
		error("cannot set " .. tostring(k) .. " on " .. self._class)
	end
	if mem.Tags and table.find(mem.Tags, "ReadOnly") then error(k .. " is read only") end
	guard(self._class, mem, "Write")
	if not typeOk(mem.ValueType, v) then
		error(string.format("%s.%s expects %s, got %s (%s)", self._class, k, mem.ValueType.Name, typeof(v), tostring(v)))
	end
	if k == "Position" and isA(self._class, "BasePart") then
		self._p.CFrame = rb.CFrame.new(v) * ((self._p.CFrame or rb.CFrame.new()) - (self._p.CFrame or rb.CFrame.new()).Position)
		return
	end
	local old = self._p[k]
	self._p[k] = v
	if old ~= v then
		local s = self._sig["P:" .. k]
		if s then s:Fire() end
		if self._sig.Changed then self._sig.Changed:Fire(if k == "Value" then v else k) end
	end
end

function methods.FindFirstChild(self, n, deep)
	for _, c in self._kids do
		if c._p.Name == n then return c end
	end
	if deep then
		for _, c in self._kids do
			local r = methods.FindFirstChild(c, n, true)
			if r then return r end
		end
	end
	return nil
end
function methods.WaitForChild(self, n)
	for _ = 1, 200 do
		local c = methods.FindFirstChild(self, n)
		if c then return c end
		task.wait(0.05)
	end
	error("infinite yield on WaitForChild " .. n)
end
function methods.FindFirstChildOfClass(self, n)
	for _, c in self._kids do if c._class == n then return c end end
	return nil
end
function methods.GetChildren(self) return table.clone(self._kids) end
function methods.GetDescendants(self)
	local out = {}
	local function walk(i) for _, c in i._kids do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function methods.IsA(self, n) return isA(self._class, n) end
function methods.Destroy(self)
	if self._dead then return end
	if self._sig.Destroying then self._sig.Destroying:Fire() end
	rawset(self, "_dead", true)
	for _, c in table.clone(self._kids) do methods.Destroy(c) end
	for t in self._tags do tags[t][self] = nil end
	if self._parent then self.Parent = nil live -= 1 end
end
function methods.Clone(self)
	local c = create(self._class)
	for k, v in self._p do c._p[k] = v end
	for k, v in self._attrs do c._attrs[k] = v end
	for _, kid in self._kids do methods.Clone(kid).Parent = c end
	return c
end
function methods.GetAttribute(self, n) return self._attrs[n] end
function methods.SetAttribute(self, n, v)
	if self._attrs[n] ~= v then
		self._attrs[n] = v
		if self._asig[n] then self._asig[n]:Fire() end
	end
end
function methods.GetAttributeChangedSignal(self, n)
	self._asig[n] = self._asig[n] or newSignal()
	return self._asig[n]
end
function methods.GetPropertyChangedSignal(self, n)
	assert(member(self._class, n), "no property " .. n)
	return sig(self, "P:" .. n)
end
function methods.AddTag(self, t) tags[t] = tags[t] or {} tags[t][self] = true self._tags[t] = true end
function methods.GetTagged(_, t)
	local out = {}
	for i in tags[t] or {} do if inTree(i) then table.insert(out, i) end end
	return out
end
function methods.GetService(self, n)
	return methods.FindFirstChildOfClass(self, n) or (function()
		local s = create(n)
		s.Parent = self
		return s
	end)()
end
local nImg = 0
function methods.CreateEditableImage(_, o)
	if Emu.noImages then error("EditableImage is not available") end
	assert(typeof(o.Size) == "Vector2" and o.Size.X <= 1024 and o.Size.Y <= 1024, "EditableImage size")
	local i = create("EditableImage") nImg += 1
	rawset(i, "_img", { id = nImg, w = o.Size.X, h = o.Size.Y })
	return i
end
function methods.WritePixelsBuffer(self, pos, size, b)
	assert(size.X == self._img.w and size.Y == self._img.h and buffer.len(b) == size.X * size.Y * 4, "pixel buffer size")
	self._img.data = buffer.tostring(b)
end
function methods.BindToClose() end
function methods.GetServerTimeNow() return Emu.time + 5e5 end
function methods.BulkMoveTo(_, p, c, mode)
	assert(#p == #c, "BulkMoveTo list mismatch")
	assert(typeof(mode) == "EnumItem")
	for i, part in p do
		if part._p == nil then error("bad part") end
		local cf = c[i]
		if cf.X ~= cf.X then error("NaN CFrame for " .. part._p.Name) end
		part._p.CFrame = cf
	end
	Emu.moved = (Emu.moved or 0) + #p
end
function methods.GetPlayers(self)
	local o = {}
	for _, c in self._kids do if c._class == "Player" then table.insert(o, c) end end
	return o
end
function methods.FireServer(self, ...) Emu.calls.server = (Emu.calls.server or 0) + 1 sig(self, "OnServerEvent"):Fire(Emu.player, ...) end
function methods.FireAllClients(self, ...) Emu.calls[self._p.Name] = (Emu.calls[self._p.Name] or 0) + 1 sig(self, "OnClientEvent"):Fire(...) end
function methods.FireClient(self, p, ...) assert(p == Emu.player) sig(self, "OnClientEvent"):Fire(...) end
function methods.PivotTo(self, cf) self.HumanoidRootPart.CFrame = cf end
function methods.Play(self)
	if self._class == "Tween" then
		task.delay(self._time, function()
			if not self._target._dead then
				for k, v in self._goal do self._target[k] = v end
			end
			sig(self, "Completed"):Fire()
		end)
	else
		Emu.calls.sounds = (Emu.calls.sounds or 0) + 1
	end
end
function methods.Stop() end
function methods.Create(_, target, info, goal)
	local t = create("Tween")
	for k, v in goal do assert(member(target._class, k), "tween bad prop " .. k) end
	rawset(t, "_target", target) rawset(t, "_goal", goal) rawset(t, "_time", info.Time)
	return t
end
function methods.AddItem(_, i, s) task.delay(s or 10, function() methods.Destroy(i) end) end
function methods.Emit(self, n) assert(type(n) == "number") end
function methods.LoadAnimation(self, a) assert(a._p.AnimationId) return create("AnimationTrack") end
function methods.BindActionAtPriority(_, _, f) Emu.action = f end
function methods.UnbindAction() Emu.action = nil end
function methods.FillBlock(_, cf, s, m) Emu.calls.terrain = (Emu.calls.terrain or 0) + 1 assert(typeof(m) == "EnumItem") end
function methods.FillBall(_, p, r, m) Emu.calls.terrain = (Emu.calls.terrain or 0) + 1 assert(typeof(m) == "EnumItem") end
function methods.GetDataStore(self) return create("DataStore") end
function methods.GetAsync() return 120 end
function methods.SetAsync() end

---------------------------------------------------------------- סביבה לסקריפטים
local Random = { new = function(seed)
	local s = (seed or 1) % 2147483647
	if s < 1 then s = 7 end
	local function nxt() s = s * 48271 % 2147483647 return s / 2147483647 end
	for _ = 1, 4 do nxt() end
	return {
		NextNumber = function(_, a, b) return if a then a + nxt() * (b - a) else nxt() end,
		NextInteger = function(_, a, b) return a + math.floor(nxt() * (b - a + 1)) end,
	}
end }
local TweenInfo = { new = function(t) return { Time = t } end }
local env = { Content = { fromObject = function(o) assert(o._img.data) return { _content = o._img } end }, task = task, Instance = { new = create }, Random = Random, TweenInfo = TweenInfo,
	os = setmetatable({ clock = function() return Emu.time end }, { __index = os }) }
for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint" } do
	env[n] = rb[n]
end
env.CFrame = CF
local cache = {}
local function runScript(inst)
	local e = table.clone(env)
	e.script = inst
	e.game, e.workspace = Emu.game, Emu.workspace
	e.require = function(m)
		assert(type(m) == "table" and m._class == "ModuleScript", "require expects ModuleScript")
		if not cache[m] then cache[m] = { runScript(m) } end
		return cache[m][1]
	end
	e.warn = report
	return luau.load(luau.compile(inst._p.Source), { debugName = inst._p.Name, injectGlobals = true, environment = e })()
end
Emu.module = function(inst) return cache[inst] and cache[inst][1] end

local PROPS = { "Name", "Size", "CFrame", "Color", "Material", "Transparency", "Shape", "Face", "CanvasSize", "Text", "TextColor3", "TextScaled", "TextSize", "BackgroundColor3", "BackgroundTransparency",
	"Position", "AnchorPoint", "ZIndex", "CornerRadius", "Source", "ActionText", "Enabled", "CanCollide", "CastShadow", "ClockTime", "Range", "Brightness", "Visible", "FontFace", "CanvasSize", "ClipsDescendants", "Ambient", "OutdoorAmbient" }
function Emu.load(path)
	local src = rb.deserializePlace(fs.readFile(path))
	local function conv(i, parent)
		local class = i.ClassName
		local o
		if parent == nil then o = create("DataModel") else o = create(class) end
		for _, p in PROPS do
			local mem = member(class, p)
			if mem and mem.MemberType == "Property" and not (p == "Position" and isA(class, "BasePart")) then
				local ok, v = pcall(function() return i[p] end)
				if ok and v ~= nil then o._p[p] = v end
			end
		end
		for k, v in i:GetAttributes() do o._attrs[k] = v end
		for _, t in i:GetTags() do methods.AddTag(o, t) end
		if parent then o.Parent = parent end
		for _, c in i:GetChildren() do
			if CLASS[c.ClassName] then conv(c, o) end
		end
		return o
	end
	Emu.game = conv(src, nil)
	Emu.workspace = methods.GetService(Emu.game, "Workspace")
	local w = Emu.workspace
	local cam = create("Camera", w)
	cam._p.ViewportSize = rb.Vector2.new(1280, 720)
	cam.CFrame = CF.lookAt(rb.Vector3.new(-130, 9, 0), rb.Vector3.new(-200, 16, 0))
	w._p.CurrentCamera = cam
	if not methods.FindFirstChildOfClass(w, "Terrain") then w._p.Terrain = create("Terrain", w) else w._p.Terrain = methods.FindFirstChildOfClass(w, "Terrain") end
end

function Emu.start(opts)
	local game = Emu.game
	local players = methods.GetService(game, "Players")
	local uis = methods.GetService(game, "UserInputService")
	uis._p.TouchEnabled = opts.mobile or false
	uis._p.KeyboardEnabled = not opts.mobile
	if opts.viewport then Emu.workspace.CurrentCamera._p.ViewportSize = opts.viewport end
	local plr = create("Player")
	plr._p.Name, plr._p.DisplayName, plr._p.UserId = "Fan", "אוהד", 1
	Emu.player = plr
	players._p.LocalPlayer = plr
	local pg = create("PlayerGui", plr)
	-- השרת
	for _, s in game:GetService("ServerScriptService"):GetDescendants() do
		if s._class == "Script" then task.spawn(runScript, s) end
	end
	plr.Parent = players
	sig(players, "PlayerAdded"):Fire(plr)
	local char = create("Model")
	char.Name = "Fan"
	for _, n in { "HumanoidRootPart", "Head", "UpperTorso", "RightHand", "LeftHand", "RightUpperArm", "LeftUpperArm" } do
		local p = create("Part", char)
		p.Name = n
		p.Size = rb.Vector3.new(2, 2, 1)
	end
	char.HumanoidRootPart.CFrame = CF.lookAt(rb.Vector3.new(-156, 3, 0), rb.Vector3.new(-200, 3, 0))
	local hum = create("Humanoid", char)
	hum.RigType = rb.Enum.HumanoidRigType.R15
	create("Animator", hum)
	char.Parent = Emu.workspace
	plr.Character = char
	sig(plr, "CharacterAdded"):Fire(char)
	for _, s in game:GetService("StarterPlayer"):GetDescendants() do
		if s._class == "LocalScript" then task.spawn(runScript, s) end
	end
end

function Emu.run(seconds, dt)
	dt = dt or 1 / 20
	local rs = methods.GetService(Emu.game, "RunService")
	local stop = Emu.time + seconds
	while Emu.time < stop - 1e-6 do
		Emu.time += dt
		runQueue()
		sig(rs, "RenderStepped"):Fire(dt)
	end
end

-- לחיצה על כפתור לפי הטקסט שלו
function Emu.click(text)
	local function textOf(i)
		if (i._p.Text or "") == text then return true end
		for _, c in i._kids do if c._class == "TextLabel" and c._p.Text == text then return true end end
		return false
	end
	local function visible(i)
		while i and i._class ~= "ScreenGui" do
			if i._p.Visible == false then return false end
			i = i._parent
		end
		return true
	end
	for _, d in methods.GetDescendants(Emu.player.PlayerGui) do
		if d._class == "TextButton" and textOf(d) and visible(d) then
			sig(d, "Activated"):Fire()
			return
		end
	end
	error("button not found or hidden: " .. text)
end

---------------------------------------------------------------- ייצוא תמונת מצב
local function r3(x) return math.floor(x * 1000 + 0.5) / 1000 end
local function hex(c) return "#" .. c:ToHex() end
local function gui(i)
	local p = i._p
	local o = { c = i._class, k = {} }
	local function ud(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
	if isA(i._class, "GuiObject") then
		if p.Visible == false then return nil end
		o.pos, o.size = ud(p.Position or rb.UDim2.new()), ud(p.Size or rb.UDim2.new())
		local a = p.AnchorPoint or rb.Vector2.new()
		o.anchor = { a.X, a.Y }
		o.bg, o.bt = hex(p.BackgroundColor3 or rb.Color3.new(1, 1, 1)), p.BackgroundTransparency or 0
		o.z = p.ZIndex or 1
		o.order = p.LayoutOrder or 0
		o.clip = p.ClipsDescendants or false
		if p.ImageContent then
			local c = p.ImageContent._content
			o.img = { c.id, c.w, c.h }
			if not Emu.saved[c.id] then Emu.saved[c.id] = true fs.writeFile(Emu.imgDir .. "/img" .. Emu.imgTag .. c.id .. ".rgba", c.data) end
			o.tag = Emu.imgTag
		end
		if p.Text then
			o.text, o.tc, o.ts, o.scaled = p.Text, hex(p.TextColor3 or rb.Color3.new()), p.TextSize or 14, p.TextScaled or false
			o.ax = if p.TextXAlignment then p.TextXAlignment.Name else "Center"
			o.tt, o.wrap = p.TextTransparency or 0, p.TextWrapped or false
			if (p.TextStrokeTransparency or 1) < 1 then o.sc = hex(p.TextStrokeColor3 or rb.Color3.new()) end
			o.trunc = p.TextTruncate ~= nil
		end
	elseif i._class == "UICorner" then local u = p.CornerRadius or rb.UDim.new(0, 8) o.r = { u.Scale, u.Offset }
	elseif i._class == "UIStroke" then o.col, o.th = hex(p.Color), p.Thickness or 1
	elseif i._class == "UIScale" then o.s = p.Scale or 1
	end
	for _, c in i._kids do table.insert(o.k, gui(c)) end
	return o
end
Emu.saved = {}
function Emu.snapshot(path, cam, fov, withUI)
	Emu.imgDir, Emu.imgTag = path:match("^(.*)/([^/]+)%.json$")
	Emu.saved = {}
	local parts, guis, em, lights = {}, {}, {}, {}
	for _, d in Emu.workspace:GetDescendants() do
		if isA(d._class, "BasePart") and d._class ~= "Terrain" then
			local p = d._p
			local tr = p.Transparency or 0
			local cf = p.CFrame or rb.CFrame.new()
			if cf.Y < -40 then continue end
			if tr < 0.98 then
				local x, y, z, a, b, c, e, f, g, h, i, j = cf:GetComponents()
				table.insert(parts, { if p.Shape then p.Shape.Name else "Block", { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) }, { r3(x), r3(y), r3(z), r3(a), r3(b), r3(c), r3(e), r3(f), r3(g), r3(h), r3(i), r3(j) }, hex(p.Color or rb.Color3.new(0.64, 0.64, 0.64)), if p.Material then p.Material.Name else "Plastic", r3(tr) })
			end
			for _, k in d._kids do
				if k._class == "SurfaceGui" then
					local n = #parts
					local x, y, z, a, b, c, e, f, g, h, i, j = cf:GetComponents()
					table.insert(guis, { face = k._p.Face.Name, canvas = { k._p.CanvasSize.X, k._p.CanvasSize.Y }, size = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { x, y, z, a, b, c, e, f, g, h, i, j }, g = gui(k) })
				elseif k._class == "ParticleEmitter" and k._p.Enabled ~= false and k._p.Name ~= "Sparks" then
					table.insert(em, { k._p.Name, { cf.X, cf.Y, cf.Z }, hex(k._p.Color.Keypoints[#k._p.Color.Keypoints].Value) })
				end
			end
		end
	end
	local ui = {}
	if withUI then for _, g in Emu.player.PlayerGui._kids do table.insert(ui, gui(g)) end end
	local L = methods.GetService(Emu.game, "Lighting")
	local v = Emu.workspace.CurrentCamera.ViewportSize
	local a, b = cam.Position, cam.Position + cam.LookVector
	fs.writeFile(path, serde.encode("json", { parts = parts, guis = guis, emitters = em, ui = ui, vp = { v.X, v.Y }, clock = L._p.ClockTime, eye = { a.X, a.Y, a.Z }, at = { b.X, b.Y, b.Z }, fov = fov or 70 }))
	print("snapshot", path, #parts, "parts", #guis, "guis")
end
function Emu.live() return live end
return Emu
