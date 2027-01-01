-- משחקון התופים: פוגעים בתוף כשהתו מגיע לטבעת
local ContextActionService = game:GetService("ContextActionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Chants = require(Shared.Chants)
local Ctx = require(script.Parent.Ctx)
local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)

local DrumGame = {}
DrumGame.active = false

local RGB = Color3.fromRGB
local FREE = { id = "free", bpm = 112, drums = "B.t.B.tt", beats = 16 }
local LOOK = 2.4 -- שניות קדימה על המסך
local WIDTH = 560

local frame, track, ring, info, pool = nil, nil, nil, nil, {}
local origin = Vector3.zero
local done = {}
local combo, best, hits = 0, 0, 0
local freeStart = 0
local lastKey = nil
local onHit = nil

function DrumGame.build(playAnim)
	onHit = playAnim
	local make = UI.make
	local gui = Ctx.Player.PlayerGui.FanUI
	frame = make("Frame", { Name = "DrumGame", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100), Size = UDim2.fromOffset(WIDTH + 40, 176), BackgroundColor3 = RGB(8, 24, 16), BackgroundTransparency = 0.08, Visible = false, ZIndex = 8 }, gui.Root)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, frame)
	info = make("TextLabel", { Size = UDim2.new(1, -120, 0, 28), Position = UDim2.fromOffset(100, 8), Text = "", TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 }, frame)
	local x = make("TextButton", { Name = "Exit", Size = UDim2.fromOffset(80, 32), Position = UDim2.fromOffset(12, 8), BackgroundColor3 = RGB(14, 40, 27), Text = "סיום", TextSize = 16, ZIndex = 9 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, x)
	x.Activated:Connect(DrumGame.stop)
	track = make("Frame", { Name = "Track", Position = UDim2.fromOffset(20, 46), Size = UDim2.fromOffset(WIDTH, 58), BackgroundColor3 = RGB(14, 40, 27), ClipsDescendants = true, ZIndex = 9 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, track)
	ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 60, 0.5, 0), Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 1, ZIndex = 11 }, track)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	make("UIStroke", { Color = RGB(244, 250, 246), Thickness = 4 }, ring)
	for i = 1, 18 do
		local n = make("Frame", { Name = "Note", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = RGB(70, 220, 130), Visible = false, ZIndex = 10 }, track)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, n)
		pool[i] = n
	end
	local hit = make("TextButton", { Name = "Hit", Position = UDim2.fromOffset(20, 112), Size = UDim2.fromOffset(WIDTH, 54), BackgroundColor3 = RGB(0, 138, 70), Text = if Ctx.Mobile then "🥁  הקישו כאן בקצב" else "🥁  רווח או לחיצה כאן, בקצב", TextSize = 22, ZIndex = 9 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, hit)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			DrumGame.hit()
		end
	end)
end

local function song(): (any, number)
	local chant = Chants.ById[Ctx.get("Chant")]
	if chant then
		return chant, Ctx.get("ChantStart")
	end
	return FREE, freeStart
end

-- התו הקרוב ביותר לרגע הנוכחי: צעד, והפרש בשניות
local function nearest(s, beat: number): (number?, number)
	local step = math.floor(beat * 2 + 0.5)
	local found, diff = nil, 9
	for k = step - 1, step + 1 do
		if k >= 0 and string.sub(s.drums, k % #s.drums + 1, k % #s.drums + 1) ~= "." and not done[k] then
			local d = (beat - k / 2) * 60 / s.bpm
			if math.abs(d) < math.abs(diff) then
				found, diff = k, d
			end
		end
	end
	return found, diff
end

local function status(text: string, color: Color3)
	info.Text = text .. "   רצף: " .. combo .. "   פגיעות: " .. hits
	info.TextColor3 = color
end

function DrumGame.hit()
	if not DrumGame.active then
		return
	end
	local s, start = song()
	local beat = Chants.beat(s, start, Ctx.now())
	local k, diff = nearest(s, beat)
	local abs = math.abs(diff)
	local good = k ~= nil and abs < 0.17
	if k and good then
		done[k] = true
		combo += 1
		hits += 1
		best = math.max(best, combo)
		status(if abs < 0.07 then "מושלם!" else "טוב!", if abs < 0.07 then RGB(240, 200, 80) else RGB(70, 220, 130))
	else
		combo = 0
		status("פספוס, הקשיבו לקצב", RGB(255, 130, 120))
	end
	local ch = if k then string.sub(s.drums, k % #s.drums + 1, k % #s.drums + 1) else "B"
	local which = if ch == "t" then 2 else 3
	Audio.drum(which)
	Ctx.act("drum", which, good)
	ring.Size = UDim2.fromOffset(60, 60)
	if onHit then
		onHit()
	end
end

function DrumGame.start(pos: Vector3)
	if DrumGame.active then
		return
	end
	UI.closePanel()
	origin = pos
	DrumGame.active = true
	combo, best, hits = 0, 0, 0
	freeStart = Ctx.now()
	table.clear(done)
	frame.Visible = true
	status("תופסים קצב!", RGB(244, 250, 246))
	ContextActionService:BindActionAtPriority("FanDrum", function(_, state)
		if state == Enum.UserInputState.Begin then
			DrumGame.hit()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonX)
end

function DrumGame.stop()
	if not DrumGame.active then
		return
	end
	DrumGame.active = false
	frame.Visible = false
	ContextActionService:UnbindAction("FanDrum")
	UI.toast("סיום תיפוף: " .. hits .. " פגיעות, רצף שיא " .. best, "🥁")
end

function DrumGame.step(dt: number)
	if not DrumGame.active then
		return
	end
	local char = Ctx.Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - origin).Magnitude > 16 then
		DrumGame.stop()
		return
	end
	local s, start = song()
	local sk = s.id .. start
	if sk ~= lastKey then
		lastKey = sk
		table.clear(done)
	end
	local beat = Chants.beat(s, start, Ctx.now())
	local size = ring.Size.X.Offset
	ring.Size = UDim2.fromOffset(size + (50 - size) * math.min(1, dt * 12), size + (50 - size) * math.min(1, dt * 12))
	local n = 0
	local sec = 60 / s.bpm
	for k = math.max(0, math.floor(beat * 2) - 1), math.floor(beat * 2 + LOOK / sec * 2) do
		local ch = string.sub(s.drums, k % #s.drums + 1, k % #s.drums + 1)
		if ch ~= "." and not done[k] and n < #pool then
			n += 1
			local ahead = (k / 2 - beat) * sec
			local note = pool[n]
			note.Visible = true
			note.Position = UDim2.new(0, 60 + ahead / LOOK * (WIDTH - 60), 0.5, 0)
			note.Size = if ch == "B" then UDim2.fromOffset(44, 44) else UDim2.fromOffset(30, 30)
			note.BackgroundColor3 = if ch == "B" then RGB(70, 220, 130) else RGB(244, 250, 246)
			if ahead < -0.2 then
				done[k] = true
				if combo > 0 then
					combo = 0
					status("תו ברח", RGB(168, 196, 180))
				end
			end
		end
	end
	for i = n + 1, #pool do
		pool[i].Visible = false
	end
end

return DrumGame
