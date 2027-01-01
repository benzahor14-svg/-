-- סאונד: קהל, תופים לפי הקצב, שירים ואפקטים
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Chants = require(Shared.Chants)
local Geo = require(Shared.Geo)
local Ctx = require(script.Parent.Ctx)

local Audio = {}
Audio.muted = false

local group = Instance.new("SoundGroup")
group.Name = "Stadium"
group.Volume = 1
group.Parent = SoundService

local function sound(name: string, parent: Instance, volume: number, looped: boolean?): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. Config.Sounds[name]
	s.Volume = volume
	s.Looped = looped or false
	s.SoundGroup = group
	s.Parent = parent
	return s
end

local amb1 = sound("Ambience1", SoundService, 0.3, true)
local amb2 = sound("Ambience2", SoundService, 0.2, true)
local excited = sound("Excited", SoundService, 0, true)
local crickets = sound("Crickets", SoundService, 0, true)
for _, s in { amb1, amb2, excited, crickets } do
	s:Play()
end

-- תופים: כמה עותקים לכל תוף, כדי שמכות לא יחתכו זו את זו
local drumPart = Ctx.part(Vector3.one, Geo.at(Geo.ById.W, 0, -6, 6), Color3.new())
drumPart.Name = "DrumSpeaker"
drumPart.Transparency = 1
local function voices(name: string, n: number, parent: Instance, volume: number)
	local v = { i = 0 }
	for k = 1, n do
		local s = sound(name, parent, volume)
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 50
		s.RollOffMaxDistance = 900
		v[k] = s
	end
	return v
end
local big = voices("DrumBig", 4, drumPart, 1.3)
local tom = voices("DrumTom", 5, drumPart, 0.9)
local clap = voices("Clap", 4, drumPart, 0.9)

local function hit(v, speed: number, volume: number?)
	v.i = v.i % #v + 1
	local s = v[v.i]
	s.PlaybackSpeed = speed
	if volume then
		s.Volume = volume
	end
	s.TimePosition = 0
	s:Play()
end

local SPEEDS = { 0.95, 1.15, 0.85, 1.3 }
function Audio.drum(index: number)
	if index % 2 == 1 then
		hit(big, SPEEDS[index] or 1, 1.3)
	else
		hit(tom, SPEEDS[index] or 1, 1)
	end
end

function Audio.play(name: string, volume: number, speed: number?, maxTime: number?)
	local s = sound(name, SoundService, volume)
	s.PlaybackSpeed = speed or 1
	s:Play()
	Debris:AddItem(s, maxTime or 20)
	return s
end

function Audio.at(name: string, pos: Vector3, volume: number, speed: number?, maxTime: number?)
	local p = Ctx.part(Vector3.one * 0.2, CFrame.new(pos), Color3.new())
	p.Name = "Speaker"
	p.Transparency = 1
	local s = sound(name, p, volume)
	s.PlaybackSpeed = speed or 1
	s.RollOffMinDistance = 25
	s.RollOffMaxDistance = 500
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s:Play()
	Debris:AddItem(p, maxTime or 6)
end

-- שיר מוקלט: ההקלטה העברית אם הועלתה, ואחרת שירת אוהדים מהספרייה
local chantSound: Sound? = nil
local lastStep = -1
function Audio.onChant()
	if chantSound then
		chantSound:Destroy()
		chantSound = nil
	end
	lastStep = -1
	local id = Ctx.get("Chant")
	local fan = Chants.ById[id] and Chants.ById[id].audio
	local asset = fan or Config.ChantAudio[id]
	local own = asset ~= nil and asset ~= 0
	local lib = Config.ChantLibrary[id]
	if own or lib then
		local s = Instance.new("Sound")
		s.Name = "Chant"
		s.SoundId = "rbxassetid://" .. (if own then asset else lib[1])
		s.Looped = own -- הקלטה קצרה חוזרת על עצמה
		s.Volume = if own then 1.2 else 1
		s.SoundGroup = group
		s.Parent = SoundService
		chantSound = s
		local start = Ctx.get("ChantStart")
		task.delay(math.max(0, start - Ctx.now()), function()
			if chantSound == s then
				local chant = Chants.ById[id]
				s:Play()
				local passed = math.max(0, Ctx.now() - start)
				s.TimePosition = if fan then passed elseif own then passed % (chant.beats * 60 / chant.bpm) else lib[2] + passed
			end
		end)
	end
end

function Audio.setMuted(m: boolean)
	Audio.muted = m
	group.Volume = if m then 0 else 1
end

-- playing = השחקן מתופף בעצמו, אז לא מכפילים את התופים
function Audio.step(dt: number, playing: boolean, excite: number)
	local atmos = Ctx.get("Atmos") / 100
	local cam = workspace.CurrentCamera.CFrame.Position
	local outside = math.clamp((math.max(math.abs(cam.X) - 290, math.abs(cam.Z) - 235)) / 60, 0, 1)
	local k = (1 - outside * 0.75) * math.min(1, dt * 3)
	local function to(s: Sound, v: number)
		s.Volume += (v * (1 - outside * 0.75) - s.Volume) * math.min(1, dt * 2.5)
	end
	to(amb1, 0.28 + atmos * 0.45)
	to(amb2, 0.22 + atmos * 0.25)
	to(excited, if excite > 0 then 1 else math.max(0, atmos - 0.45))
	crickets.Volume += ((if Ctx.get("Night") then outside * 0.5 else 0) - crickets.Volume) * k

	local id = Ctx.get("Chant")
	local chant = Chants.ById[id]
	if chant then
		local beat = Chants.beat(chant, Ctx.get("ChantStart"), Ctx.now())
		local step = math.floor(beat * 2)
		-- בהקלטה כבר יש קצב. התופים המחושבים הם גיבוי אם היא לא נטענה
		local recorded = chantSound ~= nil and chantSound.IsLoaded
		if beat >= 0 and step ~= lastStep then
			lastStep = step
			if not playing and not recorded then
				local i = step % #chant.drums + 1
				local ch = string.sub(chant.drums, i, i)
				if ch == "B" then
					Audio.drum(1)
				elseif ch == "t" then
					Audio.drum(2)
				end
			end
			local c = step % #chant.claps + 1
			if string.sub(chant.claps, c, c) == "x" and not recorded then
				hit(clap, 0.95 + math.random() * 0.1, 0.9)
			end
			-- בלי הקלטה: גל שאגה קצר בתחילת כל שורה
			if not recorded and step % 16 == 0 and not (excite > 0) then
				Audio.play("Surge", 0.35, 1, 3.5)
			end
		end
	end
end

return Audio
