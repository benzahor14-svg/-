--!strict
-- מסך הטעינה. מצויר כולו בקוד, כדי שיופיע מיד גם באינטרנט חלש
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GOLD = Color3.fromRGB(226, 184, 104)
local WHITE = Color3.fromRGB(245, 247, 250)
local MUTED = Color3.fromRGB(168, 184, 206)
local MAX_SECONDS = 25 -- אף פעם לא נתקעים כאן

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "Loading", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ClipsDescendants = true }, gui)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 12, 28)),
		ColorSequenceKeypoint.new(0.62, Color3.fromRGB(20, 52, 96)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 26, 48)),
	}),
}, back)
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

-- קרני זרקורים שזזות
local beams: { Frame } = {}
for i, x in { 0.08, 0.36, 0.64, 0.92 } do
	local beam = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, 0.2),
		Size = UDim2.new(0, 120, 2.4, 0),
		BackgroundColor3 = Color3.fromRGB(190, 216, 255),
		BorderSizePixel = 0,
		BackgroundTransparency = 0,
	}, back)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.88), NumberSequenceKeypoint.new(1, 1) }) }, beam)
	beams[i] = beam
end

-- צללית האצטדיון: דשא, יציעים וגג מוזהב
local stage = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1000, 560), BackgroundTransparency = 1 }, back)
local scale = make("UIScale", {}, stage)
local function rect(x: number, y: number, w: number, h: number, color: Color3, r: number?, z: number?): Frame
	local f = make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1 }, stage)
	if r then
		make("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	end
	return f
end
local function label(text: string, y: number, h: number, size: number, color: Color3, font: Enum.Font?): TextLabel
	return make("TextLabel", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(1000, h),
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color,
		Font = font or Enum.Font.GothamMedium,
		ZIndex = 5,
	}, stage)
end
label("סמי עופר", 24, 100, 92, WHITE, Enum.Font.GothamBlack)
label("האצטדיון של ליגת העל", 122, 34, 26, GOLD, Enum.Font.GothamBold)

rect(150, 206, 700, 14, GOLD, 7, 3)
rect(180, 220, 640, 8, Color3.fromRGB(158, 122, 62), 4, 3)
for i = 0, 12 do
	rect(196 + i * 50, 226, 6, 104, Color3.fromRGB(206, 216, 230), nil, 2)
end
for r = 0, 5 do
	for c = 0, 30 do
		-- מושבים: תערובת כחולים, כמו באצטדיון
		local shade = (r * 7 + c * 5) % 4
		rect(200 + c * 19.5, 236 + r * 15, 15, 9, Color3.fromRGB(28 + shade * 16, 78 + shade * 20, 150 + shade * 18), 3, 1)
	end
end
rect(130, 330, 740, 40, Color3.fromRGB(54, 132, 62), 8, 3)
for i = 0, 4 do
	rect(130 + i * 148, 330, 74, 40, Color3.fromRGB(68, 150, 74), if i == 0 then 8 else nil, 3)
end
rect(498, 330, 4, 40, WHITE, nil, 4)

-- 14 הסמלים נדלקים אחד אחד
local slots: { Frame } = {}
for i = 1, 14 do
	local slot = rect(156 + (14 - i) * 50, 388, 42, 42, Color3.fromRGB(28, 44, 72), 21, 3)
	slot.BackgroundTransparency = 0.4
	slots[i] = slot
end

local track = rect(200, 452, 600, 16, Color3.fromRGB(14, 24, 44), 8, 3)
local fill = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 4 }, track)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, fill)
local ball = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "⚽", TextSize = 32, ZIndex = 6 }, track)
local step = label("פותחים את השערים", 476, 30, 21, WHITE, Enum.Font.GothamBold)
local tip = label("", 508, 28, 18, MUTED)
local skip = make("TextButton", {
	Name = "Skip",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 34),
	Size = UDim2.fromOffset(180, 38),
	BackgroundColor3 = Color3.fromRGB(48, 66, 100),
	TextColor3 = WHITE,
	Text = "היכנס עכשיו",
	TextSize = 18,
	Font = Enum.Font.GothamBold,
	Visible = false,
	ZIndex = 6,
}, stage)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, skip)

local TIPS = {
	"בדוכן הציוד ביציע לוקחים דגל וחולצה",
	"ארגון מקבל מיקרופון, וכל האצטדיון שומע",
	"לחיצה על הדגל מתחילה להניף אותו",
	"המשחק איטי? משנים איכות בכפתור בצד",
}
local skipped = false
skip.Activated:Connect(function()
	skipped = true
end)

local started = os.clock()
local shown = 0
local animation = RunService.RenderStepped:Connect(function()
	local t = os.clock() - started
	for i, beam in beams do
		beam.Rotation = math.sin(t * 0.7 + i * 1.7) * 22
	end
	ball.Rotation = -shown * 1440
	local camera = workspace.CurrentCamera
	if camera then
		scale.Scale = math.clamp(math.min(camera.ViewportSize.X / 1060, camera.ViewportSize.Y / 660), 0.3, 1.5)
	end
end)

local function progress(): (number, string)
	if not game:IsLoaded() then
		return 0.15, "פותחים את השערים"
	end
	if not player:GetAttribute("MenuReady") then
		return 0.35, "מכינים את הקבוצות"
	end
	local seats = player:GetAttribute("SeatsReady") :: number? or 0
	return 0.4 + seats * 0.6, if seats < 0.5 then "מסדרים את המושבים" else "הקהל נכנס ליציעים"
end

local function showCrest(slot: Frame, i: number)
	local config = ReplicatedStorage:FindFirstChild("Config")
	local art = ReplicatedStorage:FindFirstChild("Art")
	if not config or not art then
		return false
	end
	local ok = pcall(function()
		local Config = (require :: any)(config)
		local Art = (require :: any)(art)
		local id = Config.ClubOrder[i]
		slot.BackgroundColor3 = WHITE
		slot.BackgroundTransparency = 0
		Art.emblem(slot, Config.Clubs[id], Config.Logos[id], 5, 5, 32, Config.LogoCrop[id])
	end)
	return ok
end

local lit = 0
while not skipped do
	local t = os.clock() - started
	local goal, text = progress()
	shown += math.clamp(goal - shown, 0, 0.03)
	step.Text = text
	tip.Text = TIPS[math.floor(t / 3) % #TIPS + 1]
	fill.Size = UDim2.fromScale(shown, 1)
	ball.Position = UDim2.fromScale(1 - shown, 0.5) -- מימין לשמאל
	if lit < math.floor(shown * 14) and game:IsLoaded() and showCrest(slots[lit + 1], lit + 1) then
		lit += 1
	end
	skip.Visible = t > 8
	if shown >= 0.999 or t > MAX_SECONDS then
		break
	end
	task.wait(1 / 30)
end
animation:Disconnect()
player:SetAttribute("Loaded", true)
TweenService:Create(back, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -1.1) }):Play()
task.wait(0.7)
gui:Destroy()
