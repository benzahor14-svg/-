-- ממשק בעברית, מימין לשמאל. מותאם למחשב ולטלפון
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Chants = require(Shared.Chants)
local Art = require(Shared.Art)
local Ctx = require(script.Parent.Ctx)

local UI = {}
local RGB = Color3.fromRGB
local BG, PANEL, GREEN, LIGHT, WHITE, MUTED = RGB(8, 24, 16), RGB(14, 40, 27), RGB(0, 138, 70), RGB(70, 220, 130), RGB(244, 250, 246), RGB(168, 196, 180)

local function make(class: string, props, parent: Instance?): any
	local i = Instance.new(class) :: any
	if i:IsA("GuiObject") then
		i.BorderSizePixel = 0
	end
	if class == "TextLabel" or class == "TextButton" then
		i.FontFace = Art.Font
		i.TextColor3 = WHITE
		i.TextDirection = Enum.TextDirection.RightToLeft
		if class == "TextLabel" then
			i.BackgroundTransparency = 1
		end
	end
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
UI.make = make

local function round(p: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end
local function stroke(p: Instance, color: Color3, t: number)
	make("UIStroke", { Color = color, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.35 }, p)
end

local gui: ScreenGui
local refs: any = {}
local open: string? = nil
local panels = {}

function UI.closePanel()
	if open then
		panels[open].Visible = false
		open = nil
	end
end
function UI.openPanel(id: string)
	local was = open
	UI.closePanel()
	if was ~= id and panels[id] then
		panels[id].Visible = true
		open = id
	end
end

-- חלון עם רשת כפתורים. items: {icon, name, callback}
local function panel(id: string, title: string, items, cols: number)
	local rows = math.ceil(#items / cols)
	local w, h = cols * 168 + 22, rows * 62 + 62
	local f = make("Frame", { Name = "Panel_" .. id, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -98), Size = UDim2.fromOffset(w, h), BackgroundColor3 = BG, BackgroundTransparency = 0.06, Visible = false, ZIndex = 10 }, refs.scaled)
	round(f, 14)
	stroke(f, LIGHT, 1.5)
	make("TextLabel", { Size = UDim2.new(1, -70, 0, 34), Position = UDim2.fromOffset(54, 9), Text = title, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11 }, f)
	local x = make("TextButton", { Name = "Close", Size = UDim2.fromOffset(38, 34), Position = UDim2.fromOffset(10, 9), BackgroundColor3 = PANEL, Text = "✕", TextSize = 18, ZIndex = 11 }, f)
	round(x, 8)
	x.Activated:Connect(UI.closePanel)
	for i, it in items do
		-- מסדרים מימין לשמאל
		local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
		local b = make("TextButton", { Name = "Item" .. i, Size = UDim2.fromOffset(160, 54), Position = UDim2.fromOffset(w - 15 - 160 - c * 168, 52 + r * 62), BackgroundColor3 = PANEL, Text = "", AutoButtonColor = true, ZIndex = 11 }, f)
		round(b, 10)
		make("TextLabel", { Size = UDim2.new(0, 38, 1, 0), Position = UDim2.new(1, -42, 0, 0), Text = it[1], TextSize = 24, ZIndex = 12 }, b)
		make("TextLabel", { Size = UDim2.new(1, -54, 1, -8), Position = UDim2.fromOffset(8, 4), Text = it[2], TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 12 }, b)
		b.Activated:Connect(function()
			UI.closePanel()
			it[3]()
		end)
	end
	panels[id] = f
end

function UI.toast(text: string, icon: string?)
	local f = make("Frame", { Name = "Toast", Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = BG, BackgroundTransparency = 0.12, LayoutOrder = -math.floor(os.clock() * 10) }, refs.toasts)
	round(f, 10)
	stroke(f, GREEN, 1)
	make("TextLabel", { Size = UDim2.fromOffset(34, 40), Position = UDim2.new(1, -38, 0, 0), Text = icon or "💚", TextSize = 20 }, f)
	make("TextLabel", { Size = UDim2.new(1, -50, 1, -6), Position = UDim2.fromOffset(8, 3), Text = text, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right }, f)
	local all = refs.toasts:GetChildren()
	if #all > 5 then
		for _, c in all do
			if c:IsA("Frame") and c ~= f then
				c:Destroy()
				break
			end
		end
	end
	task.delay(5, function()
		f:Destroy()
	end)
end

-- callbacks: טבלת פעולות מ-Main
function UI.build(cb)
	local pg = Ctx.Player:WaitForChild("PlayerGui")
	gui = make("ScreenGui", { Name = "FanUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 }, pg)
	refs.scaled = make("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	local scale = make("UIScale", {}, refs.scaled)
	local function resize()
		local v = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min(v.X / 1180, v.Y / 640), 0.58, 1.25)
		scale.Scale = s
		refs.scaled.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	resize()
	local root = refs.scaled

	-- לוח תוצאה עליון
	local top = make("Frame", { Name = "Score", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(400, 54), BackgroundColor3 = BG, BackgroundTransparency = 0.12 }, root)
	round(top, 12)
	stroke(top, GREEN, 1.5)
	make("TextLabel", { Size = UDim2.fromOffset(118, 30), Position = UDim2.new(1, -126, 0, 4), Text = Config.HomeName, TextSize = 19, TextColor3 = LIGHT }, top)
	make("TextLabel", { Size = UDim2.fromOffset(118, 30), Position = UDim2.fromOffset(8, 4), Text = Config.AwayName, TextSize = 19 }, top)
	refs.home = make("TextLabel", { Size = UDim2.fromOffset(44, 40), Position = UDim2.new(0.5, 26, 0, 0), Text = "0", TextSize = 32 }, top)
	refs.away = make("TextLabel", { Size = UDim2.fromOffset(44, 40), Position = UDim2.new(0.5, -70, 0, 0), Text = "0", TextSize = 32 }, top)
	refs.minute = make("TextLabel", { Size = UDim2.fromOffset(52, 40), Position = UDim2.new(0.5, -26, 0, 0), Text = "0'", TextSize = 18, TextColor3 = Art.Colors.Gold, TextDirection = Enum.TextDirection.LeftToRight }, top)
	refs.phase = make("TextLabel", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -19), Text = "", TextSize = 14, TextColor3 = MUTED }, top)

	-- כרטיס אוהד: אווירה, דרגה ומשימות
	local card = make("Frame", { Name = "Fan", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 64), Size = UDim2.fromOffset(250, 84), BackgroundColor3 = BG, BackgroundTransparency = 0.15 }, root)
	round(card, 12)
	refs.rank = make("TextLabel", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 6), Text = "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right }, card)
	make("TextLabel", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 32), Text = "אווירה ביציע", TextSize = 14, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right }, card)
	refs.atmosText = make("TextLabel", { Size = UDim2.fromOffset(60, 18), Position = UDim2.fromOffset(10, 32), Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, card)
	local bar = make("Frame", { Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(10, 56), BackgroundColor3 = PANEL }, card)
	round(bar, 7)
	refs.atmos = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = LIGHT }, bar)
	round(refs.atmos, 7)

	local tasks = make("Frame", { Name = "Tasks", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 154), Size = UDim2.fromOffset(250, 30 + #Config.Tasks * 27), BackgroundColor3 = BG, BackgroundTransparency = 0.25, Visible = not Ctx.Mobile }, root)
	round(tasks, 12)
	make("TextLabel", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 4), Text = "משימות האוהד", TextSize = 16, TextColor3 = LIGHT, TextXAlignment = Enum.TextXAlignment.Right }, tasks)
	refs.tasks = {}
	for i, t in Config.Tasks do
		local y = 28 + (i - 1) * 27
		refs.tasks[t.id] = {
			make("TextLabel", { Size = UDim2.new(1, -66, 0, 24), Position = UDim2.fromOffset(56, y), Text = t.text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd }, tasks),
			make("TextLabel", { Size = UDim2.fromOffset(46, 24), Position = UDim2.fromOffset(8, y), Text = "0/" .. t.goal, TextSize = 13, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, TextDirection = Enum.TextDirection.LeftToRight }, tasks),
		}
	end

	refs.toasts = make("Frame", { Name = "Toasts", Position = UDim2.fromOffset(10, 64), Size = UDim2.fromOffset(290, 240), BackgroundTransparency = 1 }, root)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, refs.toasts)

	-- מילות השיר
	refs.lyrics = make("TextLabel", { Name = "Lyrics", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.fromOffset(560, 44), Text = "", TextSize = 32, TextStrokeTransparency = 0.25, TextStrokeColor3 = RGB(0, 50, 26) }, root)
	refs.chantName = make("TextLabel", { Name = "ChantName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.fromOffset(400, 20), Text = "", TextSize = 14, TextColor3 = LIGHT, TextStrokeTransparency = 0.5 }, root)
	refs.big = make("TextLabel", { Name = "Big", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(900, 150), Text = "", TextSize = 120, TextStrokeTransparency = 0, TextStrokeColor3 = GREEN, Visible = false, ZIndex = 20 }, root)

	-- סרגל פעולות, מימין לשמאל
	local buttons = {
		{ "🚩", "דגל", function() UI.openPanel("flag") end },
		{ "🔥", "אבוקה", cb.flare },
		{ "🧣", "צעיף", function() cb.hold("scarf") end },
		{ "🎵", "שירים", function() UI.openPanel("chant") end },
		{ "🎴", "תפאורות", function() UI.openPanel("tifo") end },
		{ "🥁", "תופים", cb.drums },
		{ "👏", "עידוד", function() UI.openPanel("cheer") end },
		{ "🗺️", "מפה", function() UI.openPanel("map") end },
		{ "🌗", "יום/לילה", cb.time },
		{ "🎥", "מצלמה", cb.camera },
		{ "⚙️", "הגדרות", function() UI.openPanel("settings") end },
	}
	local bw = 64
	local hot = make("Frame", { Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(#buttons * bw + 12, 78), BackgroundColor3 = BG, BackgroundTransparency = 0.2 }, root)
	round(hot, 16)
	for i, b in buttons do
		local t = make("TextButton", { Name = "Btn" .. i, Size = UDim2.fromOffset(bw - 6, 66), Position = UDim2.new(1, -6 - i * bw + 3, 0, 6), BackgroundColor3 = PANEL, Text = "" }, hot)
		round(t, 12)
		make("TextLabel", { Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 4), Text = b[1], TextSize = 28 }, t)
		make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 43), Text = b[2], TextSize = 13, TextColor3 = MUTED }, t)
		t.Activated:Connect(b[3])
	end

	refs.wave = make("TextButton", { Name = "WaveButton", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, if Ctx.Mobile then -190 else -110), Size = UDim2.fromOffset(128, 52), BackgroundColor3 = GREEN, Text = "", TextSize = 19, Visible = false }, root)
	round(refs.wave, 14)
	stroke(refs.wave, WHITE, 1.5)
	refs.wave.Activated:Connect(cb.wave)
	refs.put = make("TextButton", { Name = "PutButton", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -150, 1, if Ctx.Mobile then -190 else -110), Size = UDim2.fromOffset(92, 52), BackgroundColor3 = PANEL, Text = "להניח", TextSize = 17, Visible = false }, root)
	round(refs.put, 14)
	refs.put.Activated:Connect(function()
		cb.hold("")
	end)

	local items = {}
	for _, f in Config.FlagDesigns do
		table.insert(items, { "🚩", f.name, function() cb.flag(f.id) end })
	end
	table.insert(items, { "✋", "להניח את הדגל", function() cb.hold("") end })
	panel("flag", "איזה דגל מניפים?", items, 4)
	items = {}
	for _, c in Chants.List do
		table.insert(items, { "🎵", c.name, function() Ctx.act("chant", c.id) end })
	end
	panel("chant", "בחרו שיר, והיציע יצטרף", items, if #items > 9 then 5 else 3)
	items = {}
	for _, t in Config.Tifos do
		table.insert(items, { t.icon, t.name, function() Ctx.act("tifo", t.id) end })
	end
	panel("tifo", "תפאורות וכוריאוגרפיות", items, 5)
	items = {}
	for _, p in Config.Places do
		table.insert(items, { p.icon, p.name, function() cb.teleport(p.id) end })
	end
	panel("map", "לאן הולכים?", items, 3)
	panel("cheer", "עידוד ואפקטים", {
		{ "👏", "מחיאת כף", cb.clap }, { "🙌", "עידוד", function() cb.emote("cheer") end }, { "🕺", "ריקוד", function() cb.emote("dance") end },
		{ "🎉", "קונפטי", function() Ctx.act("confetti") end }, { "💚", "עשן ירוק", function() Ctx.act("smoke", "green") end }, { "🤍", "עשן לבן", function() Ctx.act("smoke", "white") end },
		{ "📯", "צופר", function() Ctx.act("horn") end }, { "📱", "פנס טלפון", function() cb.hold("phone") end },
	}, 3)
	panel("settings", "הגדרות", {
		{ "🏟️", "בלי אוהדים ממוחשבים", function() cb.quality("none") end }, { "👥", "עם אוהדים ממוחשבים", function() cb.quality(if Ctx.Mobile then "mid" else "high") end }, { "⚽", "כדורגלנים: הצגה/הסתרה", cb.footballers },
		{ "🔊", "קול פועל/כבוי", cb.mute }, { "📋", "הצגת משימות", function() tasks.Visible = not tasks.Visible end }, { "👁️", "הסתרת הממשק", cb.hideUI },
	}, 3)

	-- מסך טעינה
	refs.load = make("Frame", { Name = "Loading", Size = UDim2.fromScale(1, 1), BackgroundColor3 = RGB(4, 26, 15), ZIndex = 50 }, gui)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(RGB(255, 255, 255), RGB(90, 150, 110)) }, refs.load)
	make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromScale(0.8, 0.14), Text = "אצטדיון סמי עופר", TextScaled = true, ZIndex = 51 }, refs.load)
	refs.loadText = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.7, 0.05), Text = "מכינים את האצטדיון…", TextScaled = true, TextColor3 = LIGHT, ZIndex = 51 }, refs.load)
	local lb = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.new(0.5, 0, 0, 12), BackgroundColor3 = PANEL, ZIndex = 51 }, refs.load)
	round(lb, 6)
	refs.loadBar = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = LIGHT, ZIndex = 52 }, lb)
	round(refs.loadBar, 6)
	refs.show = make("TextButton", { Name = "ShowUI", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 64), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = BG, BackgroundTransparency = 0.5, Text = "👁️", TextSize = 20, Visible = false }, gui)
	round(refs.show, 12)
	refs.show.Activated:Connect(cb.hideUI)
end

function UI.progress(p: number)
	refs.loadBar.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
	if p >= 1 and refs.load then
		local l = refs.load
		refs.load = nil
		task.delay(0.4, function()
			l:Destroy()
		end)
	end
end

function UI.toggleHidden(): boolean
	refs.scaled.Visible = not refs.scaled.Visible
	refs.show.Visible = not refs.scaled.Visible
	return refs.scaled.Visible
end

function UI.big(text: string, color: Color3)
	local l = refs.big
	l.Text = text
	l.TextColor3 = color
	l.TextTransparency = 0
	l.TextStrokeTransparency = 0
	l.Visible = true
	l.TextSize = 40
	TweenService:Create(l, TweenInfo.new(0.6, Enum.EasingStyle.Back), { TextSize = 130 }):Play()
	task.delay(3.4, function()
		if l.Text == text then
			TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.7)
			l.Visible = false
		end
	end)
end

local last = 0
function UI.step()
	local c = os.clock()
	if c - last < 0.1 then
		return
	end
	last = c
	refs.home.Text = tostring(Ctx.get("Home"))
	refs.away.Text = tostring(Ctx.get("Away"))
	refs.minute.Text = Ctx.get("Minute") .. "'"
	local left = math.max(0, math.ceil(Ctx.get("PhaseEnd") - Ctx.now()))
	refs.phase.Text = Ctx.get("PhaseName") .. " • עוד " .. left .. " שנ׳"
	local a = Ctx.get("Atmos")
	refs.atmos.Size = UDim2.fromScale(math.max(0.06, a / 100), 1)
	refs.atmos.BackgroundColor3 = if a > 75 then Art.Colors.Gold else LIGHT
	refs.atmosText.Text = a .. "%"
	local pts = Ctx.Player:GetAttribute("Points") or 0
	refs.rank.Text = Config.rank(pts) .. " • " .. pts .. " נק׳"
	for _, t in Config.Tasks do
		local v = Ctx.Player:GetAttribute("Task_" .. t.id) or 0
		local r = refs.tasks[t.id]
		r[2].Text = if v >= t.goal then "✓" else v .. "/" .. t.goal
		r[1].TextColor3 = if v >= t.goal then LIGHT else WHITE
	end
	local held = Ctx.Player:GetAttribute("Held") or ""
	refs.wave.Visible = held ~= ""
	refs.put.Visible = held ~= ""
	refs.wave.Text = if Ctx.Player:GetAttribute("Waving") then "לעצור" else "להניף!"
	local chant = Chants.ById[Ctx.get("Chant")]
	local beat = if chant then Chants.beat(chant, Ctx.get("ChantStart"), Ctx.now()) else -1
	if chant and beat >= 0 then
		refs.lyrics.Text = Chants.line(chant, beat)
		refs.lyrics.TextSize = 30 + math.floor((1 - beat % 1) * 5)
		refs.chantName.Text = "🎵 " .. chant.name
	else
		refs.lyrics.Text = ""
		refs.chantName.Text = ""
	end
end

return UI
