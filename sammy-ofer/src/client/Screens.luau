-- לוחות התוצאות, שלטי ה-LED, ותאורת לילה של האצטדיון
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Art = require(Shared.Art)
local Ctx = require(script.Parent.Ctx)

local Screens = {}
local boards = {}
local leds = {}
local goalUntil = 0
local goalText = ""

local function text(parent: Instance, x, y, w, h, str: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(w, h)
	l.Text = str
	l.TextColor3 = color
	l.TextScaled = true
	l.FontFace = Art.Font
	l.Parent = parent
	return l
end

local function frame(parent: Instance, x, y, w, h, color: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.Parent = parent
	return f
end

function Screens.build()
	local G, W, D = Art.Colors.Green, Art.Colors.White, Color3.fromRGB(5, 30, 18)
	for _, scr in CollectionService:GetTagged("ScoreScreen") do
		local g = Instance.new("SurfaceGui")
		g.Name = "Score"
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(1000, 500)
		g.LightInfluence = 0
		g.Brightness = 1.6
		g.MaxDistance = 2000
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local root = frame(g, 0, 0, 1, 1, D)
		frame(root, 0, 0, 1, 0.17, G)
		local b: any = { root = root }
		b.phase = text(root, 0.2, 0.015, 0.6, 0.14, "", W)
		-- עברית: קבוצת הבית מימין
		text(root, 0.54, 0.2, 0.42, 0.16, Config.HomeName, W)
		text(root, 0.04, 0.2, 0.42, 0.16, Config.AwayName, Color3.fromRGB(150, 180, 255))
		b.home = text(root, 0.6, 0.35, 0.28, 0.42, "0", W)
		b.away = text(root, 0.12, 0.35, 0.28, 0.42, "0", W)
		b.clock = text(root, 0.4, 0.4, 0.2, 0.26, "0'", Art.Colors.Gold)
		frame(root, 0, 0.81, 1, 0.19, Color3.fromRGB(0, 70, 38))
		b.ticker = text(root, 0.03, 0.83, 0.94, 0.15, "", W)
		b.goal = frame(root, 0, 0, 1, 1, G)
		b.goal.ZIndex = 5
		b.goalText = text(b.goal, 0.05, 0.15, 0.9, 0.7, "גול!", W)
		b.goal.Visible = false
		g.Parent = scr
		table.insert(boards, b)
	end
	for i, p in CollectionService:GetTagged("LED") do
		local g = p:FindFirstChildOfClass("SurfaceGui")
		local l = g and g:FindFirstChildOfClass("TextLabel")
		if l then
			table.insert(leds, { label = l, i = i })
		end
	end
	-- אלומות אור מהזרקורים
	local n = 0
	for i, p in CollectionService:GetTagged("Flood") do
		if i % (if Ctx.Mobile then 12 else 5) == 0 then
			n += 1
			local a0 = Instance.new("Attachment")
			a0.Parent = p
			local target = Ctx.part(Vector3.one * 0.2, CFrame.new((p :: BasePart).Position * Vector3.new(0.45, 0, 0.45)), Color3.new())
			target.Name = "BeamTarget"
			target.Transparency = 1
			local a1 = Instance.new("Attachment")
			a1.Parent = target
			local b = Instance.new("Beam")
			b.Name = "FloodBeam"
			b.Attachment0 = a0
			b.Attachment1 = a1
			b.Width0 = 3
			b.Width1 = 46
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Color = ColorSequence.new(Color3.fromRGB(226, 240, 255))
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.5, 0.965), NumberSequenceKeypoint.new(1, 1) })
			b.Parent = p
		end
	end
	-- אור כתום על המעטפת
	if not Ctx.Mobile then
		for i, p in CollectionService:GetTagged("NightGlow") do
			if p.Name == "Uplight" and i % 2 == 0 then
				local l = Instance.new("PointLight")
				l.Name = "FacadeLight"
				l.Color = Color3.fromRGB(255, 150, 50)
				l.Range = 42
				l.Brightness = 2.4
				l.Parent = p
			end
		end
	end
	Ctx.State:GetAttributeChangedSignal("Night"):Connect(function()
		task.delay(if Ctx.get("Night") then 3 else 1.5, Screens.night)
	end)
	Screens.night()
end

local glowColor = {}
function Screens.night()
	local night = Ctx.get("Night")
	for _, p in CollectionService:GetTagged("NightGlow") do
		local part = p :: BasePart
		glowColor[p] = glowColor[p] or part.Color
		part.Material = if night then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if night then glowColor[p] else glowColor[p]:Lerp(Color3.fromRGB(150, 150, 150), 0.45)
		for _, l in p:GetChildren() do
			if l:IsA("Light") then
				l.Enabled = night
			end
		end
	end
	for _, p in CollectionService:GetTagged("Flood") do
		(p :: BasePart).Material = if night then Enum.Material.Neon else Enum.Material.Glass
		local b = p:FindFirstChild("FloodBeam")
		if b then
			(b :: Beam).Enabled = night
		end
	end
	for _, p in CollectionService:GetTagged("Facade") do
		glowColor[p] = glowColor[p] or (p :: BasePart).Color
		TweenService:Create(p, TweenInfo.new(2), { Color = if night then glowColor[p]:Lerp(Color3.fromRGB(255, 140, 40), 0.65) else glowColor[p] }):Play()
	end
end

function Screens.goal(team: number)
	goalUntil = os.clock() + 7
	goalText = if team == 1 then "גוווול!" else "גול לאורחים"
end

local MESSAGES = { "מכבי חיפה", "הבית הירוק", "הקופים הירוקים", "GREEN APES", "חיפה בלב", "ירוק עולה", "יאללה ירוקים" }
local TICKER = { "ברוכים הבאים לאצטדיון סמי עופר", "הצטרפו ליציע הקופים הירוקים", "הפעילו תפאורה מתפריט התפאורות", "תופסים קצב? גשו לעמדת התופים", "הניפו דגל והעלו את האווירה" }
local last = 0
function Screens.step()
	local c = os.clock()
	if c - last < 0.2 then
		return
	end
	last = c
	local goal = c < goalUntil
	for _, b in boards do
		b.phase.Text = Ctx.get("PhaseName")
		b.home.Text = tostring(Ctx.get("Home"))
		b.away.Text = tostring(Ctx.get("Away"))
		b.clock.Text = Ctx.get("Minute") .. "'"
		b.ticker.Text = TICKER[math.floor(c / 6) % #TICKER + 1]
		b.goal.Visible = goal and math.floor(c * 3) % 4 ~= 0
		b.goalText.Text = goalText
	end
	for _, l in leds do
		local s = if goal then goalText else MESSAGES[(l.i + math.floor(c / 5)) % #MESSAGES + 1]
		if l.label.Text ~= s then
			l.label.Text = s
		end
		local flip = (l.i + math.floor(c / (if goal then 0.4 else 5))) % 2 == 0
		l.label.BackgroundColor3 = if flip then Art.Colors.Green else Art.Colors.White
		l.label.TextColor3 = if flip then Art.Colors.White else Art.Colors.Green
	end
end

return Screens
