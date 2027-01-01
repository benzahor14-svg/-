-- הלקוח: מחבר את כל המערכות
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Geo = require(Shared.Geo)
local Art = require(Shared.Art)

local Ctx = require(script.Parent.Ctx)
local UI = require(script.Parent.UI)
local Crowd = require(script.Parent.Crowd)
local Audio = require(script.Parent.Audio)
local Effects = require(script.Parent.Effects)
local Tifo = require(script.Parent.Tifo)
local Stage = require(script.Parent.Stage)
local MatchView = require(script.Parent.MatchView)
local Screens = require(script.Parent.Screens)
local DrumGame = require(script.Parent.DrumGame)

local player = Ctx.Player

---------------------------------------------------------------- אנימציות של הדמות
local EMOTES = { cheer = 507770677, dance = 507771019, clap = 507770677, drum = 522635514 }
local tracks = {}
local function emote(name: string)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not hum or not animator or hum.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local entry = tracks[name]
	if not entry or entry.animator ~= animator then
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. EMOTES[name]
		entry = { animator = animator, track = animator:LoadAnimation(a) }
		entry.track.Priority = Enum.AnimationPriority.Action
		tracks[name] = entry
	end
	entry.track:Play(0.1)
	if name ~= "drum" then
		task.delay(if name == "dance" then 8 else 2.5, function()
			entry.track:Stop(0.3)
		end)
	end
end

---------------------------------------------------------------- מצלמה
local camMode = 1 -- 1 רגילה, 2 שידור, 3 סיבוב
local camCF: CFrame? = nil
local function nextCamera()
	camMode = camMode % 3 + 1
	local cam = workspace.CurrentCamera
	if camMode == 1 then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
	else
		cam.CameraType = Enum.CameraType.Scriptable
		camCF = nil
	end
	UI.toast(({ "מצלמה רגילה", "מצלמת שידור: עוקבת אחרי הכדור", "מצלמת סיבוב מעל האצטדיון" })[camMode], "🎥")
end
local function stepCamera(dt: number, t: number)
	if camMode == 1 then
		return
	end
	local cam = workspace.CurrentCamera
	local want
	if camMode == 2 then
		local b = MatchView.ball
		want = CFrame.lookAt(Vector3.new(b.X * 0.55, 50, -128), Vector3.new(b.X * 0.9, 0, b.Z * 0.6 + 8))
		cam.FieldOfView = 44
	else
		local a = t * 0.07
		want = CFrame.lookAt(Vector3.new(math.cos(a) * 120, 66 + math.sin(t * 0.11) * 10, math.sin(a) * 80), Vector3.new(-math.cos(a) * 110, 18, -math.sin(a) * 75))
		cam.FieldOfView = 66
	end
	camCF = if camCF then camCF:Lerp(want, math.min(1, dt * 2.5)) else want
	cam.CFrame = camCF :: CFrame
end

---------------------------------------------------------------- פעולות מהממשק
local quality = if Ctx.Mobile then "mid" else "high"
local ready = false
local function rebuild(q: string)
	quality = q
	task.spawn(Crowd.build, q, function(p)
		UI.progress(p)
		if p >= 1 then
			ready = true
		end
	end)
end

local actions = {}
function actions.hold(item: string)
	local same = player:GetAttribute("Held") == item
	Ctx.act("hold", if same then "" else item)
	if item ~= "" and not same then
		Ctx.act("wave", true)
	end
end
function actions.flag(id: string)
	Ctx.act("design", id)
	task.delay(0.25, Ctx.act, "wave", true)
	Audio.play("FlagFlap", 0.4, 1, 3)
end
function actions.flare()
	Ctx.act("flare")
	task.delay(0.25, Ctx.act, "wave", true)
end
function actions.wave()
	Ctx.act("wave", not player:GetAttribute("Waving"))
end
function actions.clap()
	emote("clap")
	Ctx.act("clap")
end
function actions.cheer(name: string)
	emote(name)
	Ctx.act("cheer")
end
function actions.teleport(id: string)
	DrumGame.stop()
	if camMode ~= 1 then
		camMode = 3
		nextCamera()
	end
	Ctx.act("teleport", id)
end
function actions.drums()
	if DrumGame.active then
		DrumGame.stop()
		return
	end
	local pos = Geo.at(Geo.ById.W, 0, -7, 5).Position
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and ((root :: BasePart).Position - pos).Magnitude > 15 then
		actions.teleport("drums")
		task.wait(0.6)
	end
	DrumGame.start(pos)
end
function actions.time()
	Ctx.act("time")
end
actions.camera = nextCamera
function actions.footballers()
	MatchView.setVisible(not MatchView.visible)
	UI.toast(if MatchView.visible then "הכדורגלנים על המגרש" else "הכדורגלנים הוסתרו", "⚽")
end
function actions.mute()
	Audio.setMuted(not Audio.muted)
	UI.toast(if Audio.muted then "הקול כבוי" else "הקול פועל", "🔊")
end
function actions.quality(q: string)
	if q ~= quality then
		UI.toast("היציעים מתעדכנים, זה ייקח כמה שניות", "💺")
		rebuild(q)
	else
		UI.toast(if q == "none" then "אין בוטים ביציע" else "הבוטים כבר ביציע", "👥")
	end
end
function actions.hideUI()
	UI.closePanel()
	UI.toggleHidden()
end

UI.build(actions)
DrumGame.build(function()
	emote("drum")
end)
-- תקלה בחלק אחד לא עוצרת את השאר, כדי שהכפתורים ימשיכו לעבוד
local broken = {}
local function safe(name: string, f, ...)
	if broken[name] then
		return
	end
	local ok, err = pcall(f, ...)
	if not ok then
		broken[name] = true
		warn("SammyOfer " .. name .. ": " .. tostring(err))
	end
end
safe("match", MatchView.build)
safe("screens", Screens.build)
safe("tifo", Tifo.build)
safe("stage", Stage.build)

---------------------------------------------------------------- אירועים מהשרת
local fx = {}
function fx.toast(text, icon)
	UI.toast(text, icon)
end
function fx.pyro(n, red)
	Effects.pyro(n, red)
end
function fx.smoke(pos, color)
	Effects.smoke(pos, if color == "white" then Effects.White else Effects.Green, 12)
end
function fx.confetti()
	Effects.confettiShow()
end
function fx.confettiAt(pos)
	Effects.confettiAt(pos)
end
function fx.fireworks(n)
	Effects.fireworks(n)
end
function fx.horn(pos)
	Audio.at("Horn", pos, 0.8, 1, 4)
end
function fx.clap(pos, userId)
	Audio.at("Clap", pos, if userId == player.UserId then 0.9 else 0.5, 1, 2)
end
-- שחקן מעודד, וכל היציע קופץ איתו
function fx.cheer(pos)
	Crowd.excite = math.max(Crowd.excite, 3)
	Audio.at("Clap", pos, 0.9, 1, 2)
	Audio.play("Surge", 0.4, 1, 3)
end
function fx.drum(i)
	Audio.drum(i)
end
function fx.whistle(long)
	Audio.play(if long then "WhistleLong" else "Whistle", 0.6, 1, 4)
end
function fx.kick()
	Audio.at("Kick", MatchView.ball, 1.2, 1, 2)
end
function fx.shot(team)
	Audio.at("Kick", MatchView.ball, 2, 0.85, 2)
	if team == 1 then
		Audio.play("Surge", 0.5, 1, 4)
	end
end
function fx.save(team)
	Audio.play("Ooh", if team == 1 then 1 else 0.5, 1, 2)
end
fx.miss = fx.save
function fx.goal(team)
	Screens.goal(team)
	if team == 1 then
		Crowd.excite = 9
		Audio.play("Cheer", 1.4, 1, 14)
		Audio.play("Horn", 0.5, 1, 4)
		Effects.confettiShow()
		UI.big("גוווול!", Art.Colors.White)
	else
		Crowd.sad = 5
		Audio.play("Boo", 0.7, 1, 8)
		UI.toast("גול לאורחים. היציע ממשיך לעודד!", "💪")
	end
end
Ctx.Remotes.Fx.OnClientEvent:Connect(function(kind, ...)
	local f = fx[kind]
	if f then
		f(...)
	end
end)
Ctx.Remotes.Tick.OnClientEvent:Connect(MatchView.onTick)

Ctx.State:GetAttributeChangedSignal("Tifo"):Connect(Crowd.applyTifo)
Ctx.State:GetAttributeChangedSignal("TifoStart"):Connect(Crowd.applyTifo)
Ctx.State:GetAttributeChangedSignal("ChantStart"):Connect(Audio.onChant)
Ctx.State:GetAttributeChangedSignal("Chant"):Connect(Audio.onChant)
Audio.onChant()

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "DrumPrompt" then
		DrumGame.start(prompt.Parent.Position)
	elseif prompt.Name == "TifoPrompt" then
		UI.openPanel("tifo")
	elseif prompt.Name == "FlagPrompt" then
		UI.openPanel("flag")
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.F then
		actions.wave()
	elseif k == Enum.KeyCode.G then
		actions.flare()
	elseif k == Enum.KeyCode.C then
		actions.clap()
	elseif k == Enum.KeyCode.V then
		nextCamera()
	elseif k == Enum.KeyCode.LeftShift then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 36
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 22
		end
	end
end)

---------------------------------------------------------------- לולאת ציור
local parts, cfs = {}, {}
local t = 0
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	t += dt
	stepCamera(dt, t)
	table.clear(parts)
	table.clear(cfs)
	safe("stage", Stage.step, dt, t, parts, cfs)
	safe("tifo", Tifo.step, dt, t, parts, cfs)
	safe("match", MatchView.step, dt, t, Crowd.excite, parts, cfs)
	safe("effects", Effects.step, dt, parts, cfs)
	local n = math.min(#parts, #cfs)
	for i = #parts, n + 1, -1 do
		parts[i] = nil
	end
	for i = #cfs, n + 1, -1 do
		cfs[i] = nil
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	if ready then
		safe("crowd", Crowd.step, dt)
	end
	safe("audio", Audio.step, dt, DrumGame.active, Crowd.excite)
	safe("screens", Screens.step)
	DrumGame.step(dt)
	UI.step()
end)

rebuild(quality)
task.delay(3, function()
	UI.toast("ברוכים הבאים לבית הירוק! בחרו דגל, שיר או תפאורה מהסרגל למטה", "💚")
end)
