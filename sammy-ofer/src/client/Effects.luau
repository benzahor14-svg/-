-- אבוקות, עשן, קונפטי וזיקוקים. הכול אפקטים וירטואליים
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage").Shared
local Geo = require(Shared.Geo)
local Ctx = require(script.Parent.Ctx)
local Audio = require(script.Parent.Audio)

local Effects = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local GREEN, WHITE = Color3.fromRGB(40, 200, 104), Color3.fromRGB(240, 246, 242)
Effects.Green, Effects.White = GREEN, WHITE

local function seq(...)
	local k = {}
	for _, v in { ... } do
		table.insert(k, NumberSequenceKeypoint.new(v[1], v[2]))
	end
	return NumberSequence.new(k)
end

local function smokeEmitter(color: Color3, rate: number, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "Smoke"
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color, color:Lerp(Color3.new(0.8, 0.85, 0.82), 0.45))
	e.Size = seq({ 0, size * 0.3 }, { 0.4, size }, { 1, size * 2 })
	e.Transparency = seq({ 0, 0.75 }, { 0.15, 0.42 }, { 0.7, 0.72 }, { 1, 1 })
	e.Lifetime = NumberRange.new(4, 7)
	e.Speed = NumberRange.new(4, 8)
	e.SpreadAngle = Vector2.new(22, 22)
	e.Rate = if Ctx.Mobile then rate * 0.45 else rate
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-25, 25)
	e.Acceleration = Vector3.new(1.4, 1.2, 0.5)
	e.Drag = 0.5
	e.LightInfluence = 0.6
	e.LightEmission = 0.12
	return e
end

local lit = 0
-- מצמיד אש של אבוקה לחלק קיים
function Effects.attachFlare(tip: BasePart, color: Color3, strong: boolean)
	local fire = Instance.new("ParticleEmitter")
	fire.Name = "Fire"
	fire.Texture = FIRE
	fire.Color = ColorSequence.new(Color3.fromRGB(235, 255, 240), color)
	fire.Size = seq({ 0, 1.1 }, { 1, 0.1 })
	fire.Transparency = seq({ 0, 0.1 }, { 1, 1 })
	fire.Lifetime = NumberRange.new(0.25, 0.5)
	fire.Speed = NumberRange.new(5, 9)
	fire.SpreadAngle = Vector2.new(18, 18)
	fire.Rate = 45
	fire.LightEmission = 1
	fire.Parent = tip
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = SPARK
	sparks.Color = ColorSequence.new(Color3.fromRGB(220, 255, 220))
	sparks.Size = seq({ 0, 0.35 }, { 1, 0 })
	sparks.Lifetime = NumberRange.new(0.5, 1)
	sparks.Speed = NumberRange.new(8, 16)
	sparks.SpreadAngle = Vector2.new(50, 50)
	sparks.Acceleration = Vector3.new(0, -22, 0)
	sparks.Rate = 18
	sparks.LightEmission = 1
	sparks.Parent = tip
	smokeEmitter(color, if strong then 9 else 6, if strong then 7 else 4.5).Parent = tip
	if lit < (if Ctx.Mobile then 3 else 9) then
		lit += 1
		local l = Instance.new("PointLight")
		l.Color = color
		l.Brightness = 5
		l.Range = 34
		l.Shadows = false
		l.Parent = tip
		tip.Destroying:Once(function()
			lit -= 1
		end)
	end
end

function Effects.stopEmitters(p: Instance)
	for _, e in p:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			e.Enabled = false
		elseif e:IsA("PointLight") then
			e.Enabled = false
		end
	end
end

function Effects.flareAt(pos: Vector3, dur: number, color: Color3?)
	local c = color or GREEN
	local stick = Ctx.part(Vector3.new(0.3, 1.5, 0.3), CFrame.new(pos - Vector3.new(0, 1, 0)), Color3.fromRGB(190, 40, 40))
	stick.Name = "FlareStick"
	Debris:AddItem(stick, dur)
	local tip = Ctx.part(Vector3.new(0.55, 0.55, 0.55), CFrame.new(pos), Color3.fromRGB(225, 255, 235), Enum.Material.Neon)
	tip.Name = "FlareTip"
	Effects.attachFlare(tip, c, true)
	Audio.at("Flare", pos, 0.35, 1.6, dur)
	task.delay(dur, function()
		Effects.stopEmitters(tip)
		tip.Transparency = 1
	end)
	Debris:AddItem(tip, dur + 7)
end

-- n אבוקות ביציע הקופים
local RED = Color3.fromRGB(255, 70, 50)
function Effects.pyro(n: number, red: boolean?)
	local W = Geo.ById.W
	if Ctx.Mobile then
		n = math.ceil(n * 0.6)
	end
	for i = 1, n do
		task.delay(i * 0.25 + math.random() * 0.4, function()
			local row = math.random(2, 15)
			local cf = Geo.at(W, math.random(-74, 74), 4 + row * 3 + 1.5, 3 + row * 1.5 + 2.6)
			Effects.flareAt(cf.Position, math.random(14, 20), if red and i % 3 ~= 0 then RED elseif i % 4 == 0 then WHITE else GREEN)
		end)
	end
end

function Effects.smoke(pos: Vector3, color: Color3, dur: number, size: number?)
	local p = Ctx.part(Vector3.new(0.8, 1.2, 0.8), CFrame.new(pos + Vector3.new(0, 0.6, 0)), Color3.fromRGB(40, 46, 42), Enum.Material.Metal)
	p.Name = "SmokeCan"
	smokeEmitter(color, 16, size or 8).Parent = p
	task.delay(dur, function()
		Effects.stopEmitters(p)
	end)
	Debris:AddItem(p, dur + 7)
end

---------------------------------------------------------------- קונפטי מחלקים אמיתיים
local bits = {}
local COLORS = { Color3.fromRGB(0, 160, 80), Color3.fromRGB(246, 250, 246), Color3.fromRGB(60, 210, 120), Color3.fromRGB(0, 110, 56) }
local function confetti(pos: Vector3, n: number, spread: number, up: number)
	local cap = if Ctx.Mobile then 140 else 420
	for _ = 1, n do
		if #bits >= cap then
			break
		end
		local p = Ctx.part(Vector3.new(0.45, 0.28, 0.03), CFrame.new(pos), COLORS[math.random(#COLORS)])
		p.Name = "Confetti"
		table.insert(bits, {
			part = p, pos = pos + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * spread,
			vel = Vector3.new((math.random() - 0.5) * 16, up * (0.6 + math.random() * 0.6), (math.random() - 0.5) * 16),
			spin = Vector3.new(math.random(), math.random(), math.random()) * 9, life = 7 + math.random() * 3,
		})
	end
end

function Effects.confettiAt(pos: Vector3)
	confetti(pos + Vector3.new(0, 2, 0), if Ctx.Mobile then 40 else 90, 2, 32)
end

-- גשם קונפטי סביב המצלמה ומעל יציע הקופים
function Effects.confettiShow()
	local cam = workspace.CurrentCamera.CFrame
	confetti(cam.Position + cam.LookVector * 26 + Vector3.new(0, 20, 0), if Ctx.Mobile then 60 else 190, 60, 4)
	local W = Geo.ById.W
	for _, u in { -45, 0, 45 } do
		confetti(Geo.at(W, u, 2, 9).Position, if Ctx.Mobile then 20 else 60, 8, 40)
	end
end

function Effects.step(dt: number, parts, cfs)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.life -= dt
		if b.life <= 0 or b.pos.Y < 0.1 then
			b.part:Destroy()
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			local v = b.vel
			b.vel = Vector3.new(v.X * (1 - dt * 0.8), math.max(-6, v.Y - 30 * dt), v.Z * (1 - dt * 0.8))
			b.pos += b.vel * dt
			table.insert(parts, b.part)
			table.insert(cfs, CFrame.new(b.pos) * CFrame.Angles(b.spin.X * b.life, b.spin.Y * b.life, b.spin.Z * b.life))
		end
	end
end

function Effects.fireworks(n: number)
	for i = 1, n do
		task.delay(i * 0.55 + math.random() * 0.3, function()
			local a = math.random() * math.pi * 2
			local pos = Vector3.new(math.cos(a) * 190, 130 + math.random(0, 40), math.sin(a) * 140)
			local p = Ctx.part(Vector3.new(1, 1, 1), CFrame.new(pos), WHITE)
			p.Name = "Firework"
			p.Transparency = 1
			local e = Instance.new("ParticleEmitter")
			e.Texture = SPARK
			e.Color = ColorSequence.new(WHITE, if i % 3 == 0 then WHITE else GREEN)
			e.Size = seq({ 0, 4 }, { 0.6, 3 }, { 1, 0 })
			e.Lifetime = NumberRange.new(1.3, 2.2)
			e.Speed = NumberRange.new(30, 62)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Drag = 1.6
			e.Acceleration = Vector3.new(0, -14, 0)
			e.LightEmission = 1
			e.Rate = 0
			e.Parent = p
			e:Emit(if Ctx.Mobile then 50 else 130)
			Audio.at("DrumBig", pos, 0.7, 0.5, 4)
			Debris:AddItem(p, 3)
		end)
	end
end

return Effects
