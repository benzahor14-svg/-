-- ציור השחקנים והכדור לפי הנתונים מהשרת
local Ctx = require(script.Parent.Ctx)
local Rig = require(script.Parent.Rig)
local Shared = game:GetService("ReplicatedStorage").Shared
local Art = require(Shared.Art)

local MatchView = {}
MatchView.visible = true
local rigs = {}
local ball: Part
local shadow: Part
local prev, cur = nil, nil
local prevT, curT = 0, 0
local shown = {}
MatchView.ball = Vector3.new(0, 0.8, 0)

local RGB = Color3.fromRGB
local model
function MatchView.setVisible(v: boolean)
	MatchView.visible = v
	model.Parent = if v then Ctx.World else nil
end

function MatchView.build()
	local m = Instance.new("Model")
	m.Name = "Match"
	m.Parent = Ctx.World
	model = m
	for i = 1, 22 do
		local home = i <= 11
		local slot = (i - 1) % 11 + 1
		local shirt = if slot == 1 then (if home then RGB(250, 170, 30) else RGB(150, 70, 190)) elseif home then RGB(0, 146, 74) else RGB(36, 62, 150)
		local r = Rig.new(m, { shirt = shirt, skin = Rig.Skins[i * 3 % 5 + 1], hair = Rig.Hairs[i * 2 % 5 + 1], legs = if home then RGB(246, 248, 246) else RGB(22, 34, 90) })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back
		g.CanvasSize = Vector2.new(60, 70)
		g.LightInfluence = 0.5
		g.MaxDistance = 220
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = tostring(slot)
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.FontFace = Art.Font
		l.Parent = g
		g.Parent = r.parts[1]
		rigs[i] = r
		shown[i] = { pos = Vector3.new(0, -60, 0), dir = if home then Vector3.xAxis else -Vector3.xAxis, run = 0, speed = 0 }
	end
	ball = Ctx.part(Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 0.8, 0), RGB(250, 250, 250), nil, m)
	ball.Shape = Enum.PartType.Ball
	ball.CastShadow = true
	shadow = Ctx.part(Vector3.new(0.05, 1.3, 1.3), CFrame.new(0, 0.08, 0), RGB(20, 50, 20), nil, m)
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Transparency = 0.5
end

function MatchView.onTick(buf: buffer)
	local d = {}
	for i = 0, 21 do
		d[i + 1] = Vector3.new(buffer.readi16(buf, i * 4) / 100, 0.02, buffer.readi16(buf, i * 4 + 2) / 100)
	end
	d[23] = Vector3.new(buffer.readi16(buf, 88), buffer.readi16(buf, 90), buffer.readi16(buf, 92)) / 100
	prev, prevT = cur or d, curT
	cur, curT = d, os.clock()
end

function MatchView.step(dt: number, t: number, excite: number, parts, cfs)
	if not cur or not prev or not MatchView.visible then
		return
	end
	local span = math.clamp(curT - prevT, 0.05, 0.3)
	local a = math.clamp((os.clock() - curT) / span, 0, 1.15)
	for i = 1, 22 do
		local s = shown[i]
		local target = prev[i]:Lerp(cur[i], a)
		if (target - s.pos).Magnitude > 40 then
			s.pos = target
		end
		local p = s.pos:Lerp(target, math.min(1, dt * 14))
		local v = (p - s.pos) / math.max(dt, 1 / 240)
		s.pos = p
		s.speed += (v.Magnitude - s.speed) * math.min(1, dt * 8)
		local look = if s.speed > 2 then v.Unit else (cur[23] - p) * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.1 then
			s.dir = s.dir:Lerp(look.Unit, math.min(1, dt * 8))
			if s.dir.Magnitude < 0.05 then
				s.dir = look.Unit
			end
		end
		s.run += s.speed * dt * 0.42
		local k = math.clamp(s.speed / 20, 0, 1)
		local sw = math.sin(s.run + i) * 0.95 * k
		local dir = s.dir * Vector3.new(1, 0, 1)
		local cf = CFrame.lookAt(p, p + (if dir.Magnitude > 0.01 then dir else Vector3.xAxis))
		if excite > 0 and i <= 11 then
			Rig.pose(rigs[i], cf * CFrame.new(0, math.abs(math.sin(t * 7 + i)) * 0.9, 0), 2.8, 2.8, 0.4, 0.4, sw, -sw, 0, parts, cfs)
		else
			Rig.pose(rigs[i], cf * CFrame.new(0, math.abs(sw) * 0.12, 0), -sw * 0.9 + 0.1, sw * 0.9 + 0.1, 0.12, 0.12, sw, -sw, -0.13 * k, parts, cfs)
		end
	end
	local b = prev[23]:Lerp(cur[23], math.min(a, 1))
	MatchView.ball = b
	table.insert(parts, ball)
	table.insert(cfs, CFrame.new(b) * CFrame.Angles(b.Z * 1.2, 0, -b.X * 1.2))
	table.insert(parts, shadow)
	table.insert(cfs, CFrame.new(b.X, 0.09, b.Z) * CFrame.Angles(0, 0, math.pi / 2))
end

return MatchView
