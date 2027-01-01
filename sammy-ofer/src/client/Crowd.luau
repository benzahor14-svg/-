--!optimize 2
-- הקהל: אלפי אוהדים קלים (2 חלקים), ואוהדים מפורטים ליד המצלמה. כולל כוריאוגרפיות שלטים.
local Shared = game:GetService("ReplicatedStorage").Shared
local Geo = require(Shared.Geo)
local Bitmaps = require(Shared.Bitmaps)
local Config = require(Shared.Config)
local PhotoCards = require(Shared.PhotoCards)
local Chants = require(Shared.Chants)
local Ctx = require(script.Parent.Ctx)
local Rig = require(script.Parent.Rig)

local Crowd = {}
-- none: בלי אנשים. רק שלטי התפאורה מונחים על המושבים ומתרוממים בכוריאוגרפיה
Crowd.Quality = { none = { 9500, 0, 0 }, low = { 3600, 24, 40 }, mid = { 6200, 50, 90 }, high = { 11500, 120, 220 } }

local RGB = Color3.fromRGB
local HOME = { RGB(0, 132, 68), RGB(0, 112, 56), RGB(18, 156, 86), RGB(0, 94, 50), RGB(34, 170, 96), RGB(236, 242, 236), RGB(236, 242, 236), RGB(20, 26, 22), RGB(44, 56, 50), RGB(0, 132, 68) }
local APES = { RGB(0, 104, 52), RGB(0, 132, 68), RGB(18, 22, 20), RGB(18, 22, 20), RGB(0, 84, 44), RGB(232, 240, 234), RGB(24, 150, 84) }
local AWAY = { RGB(36, 62, 140), RGB(28, 48, 110), RGB(232, 236, 244), RGB(60, 90, 170) }
local CARD_G, CARD_W = RGB(0, 150, 72), RGB(246, 250, 246)
local LAMP = RGB(255, 244, 210)
local CARD_SIZE = Vector3.new(2.5, 1.75, 0.12)
local LAMP_SIZE = Vector3.new(0.5, 0.5, 0.2)
local HEAD_SIZE = Vector3.new(1.05, 1.1, 1.05)
local UP = Vector3.yAxis

local folder: Folder? = nil
local fans = {}
local chunks = {}
local rigs = {}
local grid = {}
local minis = {}
local CELL = 20
local building = 0

Crowd.excite = 0 -- שניות של חגיגה אחרי גול
Crowd.sad = 0
Crowd.people = true -- האם יש בוטים ביציע
Crowd.count = 0

local function key(x: number, z: number): number
	return math.floor(x / CELL) * 1000 + math.floor(z / CELL)
end

function Crowd.build(quality: string, onProgress)
	building += 1
	local id = building
	local q = Crowd.Quality[quality]
	local people = quality ~= "none"
	Crowd.people = people
	local target = if Ctx.Mobile and not people then 6200 else q[1]
	if folder then
		folder:Destroy()
	end
	table.clear(fans)
	table.clear(chunks)
	table.clear(rigs)
	table.clear(grid)
	table.clear(minis)
	local f = Instance.new("Folder")
	f.Name = "Crowd"
	f.Parent = Ctx.World
	folder = f

	-- יציעי הכוריאוגרפיה מלאים תמיד. שאר היציעים מתמלאים לפי רמת האיכות
	local seats = {}
	Geo.eachSeat(function(sec, tier, row, u, d, y)
		local full = tier == "Lower" and (sec.id == "W" or sec.id == "N" or (sec.id == "S" and quality ~= "low"))
		table.insert(seats, { sec = sec, tier = tier, row = row, u = u, d = d, y = y, full = full })
	end)
	local nFull = 0
	for _, s in seats do
		if s.full then
			nFull += 1
		end
	end
	local chance = math.clamp((target - nFull) / math.max(1, #seats - nFull), 0, 0.94)
	local rng = Random.new(12)
	local byChunk = {}
	local made = 0
	for si, s in seats do
		local p = if s.full then 0.985 else chance
		if rng:NextNumber() > p then
			continue
		end
		local cf = Geo.at(s.sec, s.u, s.d + rng:NextNumber(-0.25, 0.25), s.y)
		local away = s.sec.id == "SE" and s.tier == "Lower"
		local pal = if away then AWAY elseif s.sec.id == "W" then APES else HOME
		local h = rng:NextNumber(0.9, 1.06)
		local fan: any = {
			cf = cf, pos = cf.Position, sec = s.sec, tier = s.tier, row = s.row, u = s.u, away = away,
			ring = Geo.ring(s.sec, s.u), ph = rng:NextNumber(0, 6.28), r = rng:NextNumber(),
			color = pal[rng:NextInteger(1, #pal)], skin = Rig.Skins[rng:NextInteger(1, #Rig.Skins)], hair = Rig.Hairs[rng:NextInteger(1, #Rig.Hairs)],
			shown = nil, card = nil, delay = 0, rig = nil, apes = s.sec.id == "W" and s.tier == "Lower",
		}
		fan.bodyCF = cf * CFrame.new(0, 1.85 * h, 0)
		fan.headCF = cf * CFrame.new(0, 4.25 * h, 0)
		fan.cardCF = cf * CFrame.new(0, 5.1, -0.7) * CFrame.Angles(math.rad(14), 0, 0)
		if not people then
			fan.empty = true
			fan.away = false
			fan.headCF = cf * CFrame.new(0, 1, 0)
			fan.cardCF = cf * CFrame.new(0, 2.6, 0) * CFrame.Angles(math.rad(20), 0, 0)
		end
		local body = Instance.new("Part")
		body.Anchored = true
		body.CanCollide = false
		body.CanTouch = false
		body.CanQuery = false
		body.CastShadow = false
		body.Material = Enum.Material.SmoothPlastic
		body.Size = Vector3.new(1.55, 3.7 * h, 0.9)
		body.Color = fan.color
		body.CFrame = fan.bodyCF
		local head = Instance.new("Part")
		head.Anchored = true
		head.CanCollide = false
		head.CanTouch = false
		head.CanQuery = false
		head.CastShadow = false
		head.Material = Enum.Material.SmoothPlastic
		head.Size = HEAD_SIZE
		head.Color = fan.skin
		head.CFrame = fan.headCF
		if people then
			body.Parent = f
			fan.body = body
		else
			body:Destroy()
			head.Size = Vector3.new(2.58, 2.5, 0.12)
			head.Transparency = 1
		end
		head.Parent = f
		fan.head = head
		table.insert(fans, fan)

		local ck = s.sec.id .. s.tier .. math.floor((if s.sec.corner then s.u * 2.5 else (s.u + 140) / 35))
		local chunk = byChunk[ck]
		if not chunk then
			chunk = { fans = {}, sum = Vector3.zero, n = 0, tick = rng:NextInteger(0, 9) }
			byChunk[ck] = chunk
			table.insert(chunks, chunk)
		end
		table.insert(chunk.fans, fan)
		chunk.sum += fan.pos
		chunk.n += 1
		local k = key(fan.pos.X, fan.pos.Z)
		grid[k] = grid[k] or {}
		table.insert(grid[k], fan)

		made += 1
		if made % 350 == 0 then
			if onProgress then
				onProgress(si / #seats)
			end
			task.wait()
			if building ~= id then
				return
			end
		end
	end
	for _, c in chunks do
		c.center = c.sum / c.n
	end
	Crowd.count = made

	-- אוהדים מפורטים שעוברים בין המקומות הקרובים למצלמה
	for i = 1, q[2] do
		local r = Rig.new(f, { shirt = HOME[1], skin = Rig.Skins[1], hair = Rig.Hairs[1], legs = RGB(40, 48, 70), scarf = if i % 2 == 0 then RGB(0, 150, 74) else RGB(244, 248, 244) })
		for _, p in r.parts do
			p.CFrame = CFrame.new(0, -60, 0)
		end
		rigs[i] = { rig = r, fan = nil }
	end
	-- דגלוני יד קטנים
	for i = 1, q[3] do
		local fan = fans[rng:NextInteger(1, #fans)]
		if not fan.away then
			local stick = Ctx.part(Vector3.new(0.09, 3, 0.09), fan.cf, RGB(230, 230, 220), nil, f)
			local cloth = Ctx.part(Vector3.new(2.5, 1.7, 0.06), fan.cf, if i % 3 == 0 then CARD_W else CARD_G, Enum.Material.Fabric, f)
			table.insert(minis, { fan = fan, stick = stick, cloth = cloth })
		end
	end
	if onProgress then
		onProgress(1)
	end
	Crowd.applyTifo()
end

---------------------------------------------------------------- כוריאוגרפיות
local function digit(map, fx: number, fy: number): number
	local h, w = #map, #map[1]
	local row = map[math.clamp(math.floor(fy * h) + 1, 1, h)]
	local col = math.clamp(math.floor(fx * w) + 1, 1, w)
	return string.byte(row, col) - 48
end
local function bitmap(map, fx: number, fy: number): boolean
	return digit(map, fx, fy) == 1
end
-- הספרות במפות הצבעוניות
local COLORS = { [0] = CARD_W, CARD_G, RGB(18, 26, 22), RGB(240, 110, 30), RGB(120, 214, 60) }

local function pixel(id: string, fan): Color3?
	local sec = fan.sec
	local lower = fan.tier == "Lower"
	if fan.away then
		return nil
	end
	if id == "name" or id == "twelve" or id == "show" then
		if lower and not sec.corner and sec.id ~= "E" then
			local fx = fan.u / sec.len + 0.5
			local fy = 1 - (fan.row + 0.5) / 18
			local map
			if sec.id == "W" then
				map = if id == "twelve" then Bitmaps.twelve elseif id == "show" then nil else Bitmaps.apes
			else
				map = if id == "twelve" then Bitmaps.player else Bitmaps.maccabi
			end
			if map then
				return if bitmap(map, fx, fy) then CARD_G else CARD_W
			end
			return if fan.row % 6 < 3 then CARD_G else CARD_W
		end
		if id == "show" then
			return if (math.floor(fan.ring * 64) + (if lower then 0 else 1)) % 2 == 0 then CARD_G else CARD_W
		end
		if lower then
			return if fan.r < 0.5 then CARD_G else CARD_W
		end
		return if fan.row > 9 or fan.row < 3 then CARD_G else CARD_W
	elseif id == "stripes" then
		return if math.floor(fan.ring * 96) % 2 == 0 then CARD_G else CARD_W
	elseif id == "wave" then
		return if fan.row % 4 < 2 then CARD_G else CARD_W
	elseif id == "white" then
		return if fan.r < 0.12 then CARD_G else CARD_W
	elseif id == "dark" then
		return if fan.r < 0.16 then CARD_W elseif fan.r < 0.5 then CARD_G else COLORS[2]
	elseif id == "mix" then
		return if fan.r < 0.55 then CARD_G else CARD_W
	elseif id == "big" or id == "crew" then
		-- ציור אחד שעולה על שתי הקומות של היציע
		local map = PhotoCards[id]
		if sec.id == "W" or sec.id == "E" or (id == "big" and not sec.corner) then
			local row = if lower then fan.row else 18 + fan.row
			return COLORS[digit(map, fan.u / sec.len + 0.5, 1 - (row + 0.5) / 32)]
		end
		return if fan.row % 6 < 3 then CARD_G else CARD_W
	elseif id == "cowa" then
		if lower and not sec.corner and sec.id ~= "E" then
			-- הפנים באמצע היציע, באותו יחס גם ביציעים הארוכים
			return COLORS[digit(PhotoCards.cowa, math.clamp(fan.u / 168 + 0.5, 0, 0.999), 1 - (fan.row + 0.5) / 18)]
		end
		return if fan.r < 0.25 then COLORS[4] elseif fan.r < 0.8 then CARD_G else COLORS[2]
	elseif id == "giant" then
		return if sec.id == "W" or sec.id == "NW" or sec.id == "SW" then CARD_G else nil
	end
	return nil
end

local tifoStart, tifoEnd = 0, 0
function Crowd.applyTifo()
	local id = Ctx.get("Tifo")
	if id == "" then
		-- מורידים בגלים, לפי ההשהיה שכבר נקבעה
		tifoEnd = math.min(tifoEnd, Ctx.now())
		return
	end
	tifoStart, tifoEnd = Ctx.get("TifoStart"), Ctx.get("TifoEnd")
	local conf = Config.TifoById[id]
	local rows = if conf and conf.cloth then conf.rows or 16 else 0
	for _, fan in fans do
		fan.card = pixel(conf and conf.cards or id, fan)
		if fan.tier == "Lower" and fan.sec.id == "W" and math.abs(fan.u) < 57 and fan.row < rows + 1 then
			fan.card = nil -- מתחת ליריעה
		end
		fan.delay = (fan.ring * 8 % 1) * 1.6 + fan.r * 0.7 + (if fan.tier == "Upper" then 0.5 else 0)
	end
end

local function setLook(fan, want)
	fan.shown = want
	local head = fan.head
	if fan.empty then
		head.Transparency = if want then 0 else 1
		if want then
			head.Color = want
		end
		return
	end
	if want == nil then
		head.Size = HEAD_SIZE
		head.Color = fan.skin
		head.Material = Enum.Material.SmoothPlastic
		head.Transparency = if fan.rig then 1 else 0
	else
		head.Size = if want == LAMP then LAMP_SIZE else CARD_SIZE
		head.Color = want
		head.Material = if want == LAMP then Enum.Material.Neon else Enum.Material.SmoothPlastic
		head.Transparency = 0
	end
end

---------------------------------------------------------------- אנימציה
local mode, beat, energy, t, waveFront, clock = "idle", 0, 0.3, 0, -1, 0

local covered = false
-- תוספת הגובה של הגל
local function wave(fan): number
	if waveFront >= 0 then
		local diff = (fan.ring - waveFront + 0.5) % 1 - 0.5
		if math.abs(diff) < 0.07 then
			return 2.4 * math.cos(diff / 0.07 * math.pi / 2)
		end
	end
	return 0
end
local function bounce(fan): number
	if fan.empty then
		return wave(fan)
	end
	if fan.away then
		return math.max(0, math.sin(t * 1.1 + fan.ph)) * 0.1
	end
	local dy
	if covered and fan.apes and math.abs(fan.u) < 58 then
		return 0 -- מתחת ליריעה הענקית לא קופצים דרך הבד
	end
	if Crowd.excite > 0 then
		dy = math.abs(math.sin(t * 7.5 + fan.ph)) * 1.5
	elseif Crowd.sad > 0 then
		dy = -0.15
	elseif mode == "jump" and (fan.apes or fan.r < energy) then
		dy = math.abs(math.sin(math.pi * beat + fan.ph * 0.06)) * (if fan.apes then 1.35 else 0.8)
	elseif mode == "clap" then
		dy = math.max(0, math.sin(math.pi * beat + fan.ph * 0.1)) * 0.35
	else
		dy = math.max(0, math.sin(t * (1 + fan.r) + fan.ph)) * 0.16
	end
	return dy + wave(fan)
end

local parts, cfs = {}, {}
local frame = 0
local lastAssign = 0

local function wantLook(fan)
	if fan.card and clock > tifoStart + fan.delay and clock < tifoEnd + fan.delay * 0.5 then
		return fan.card
	end
	if mode == "lights" and not fan.empty and not fan.away and fan.r < 0.6 and Ctx.get("Night") then
		return LAMP
	end
	return nil
end

local function release(slot)
	local fan = slot.fan
	if fan then
		fan.rig = nil
		fan.body.Transparency = 0
		if fan.shown == nil then
			fan.head.Transparency = 0
		end
		slot.fan = nil
	end
end

local function assignRigs(cam: Vector3)
	local found = {}
	local cx, cz = cam.X, cam.Z
	for gx = -4, 4 do
		for gz = -4, 4 do
			local cell = grid[key(cx + gx * CELL, cz + gz * CELL)]
			if cell then
				for _, fan in cell do
					local d = (fan.pos - cam).Magnitude
					if d < 85 then
						fan.dist = d
						table.insert(found, fan)
					end
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.dist < b.dist
	end)
	local keep = {}
	for i = 1, math.min(#rigs, #found) do
		keep[found[i]] = true
	end
	local free = {}
	for _, slot in rigs do
		if slot.fan and keep[slot.fan] then
			keep[slot.fan] = nil
		else
			table.insert(free, slot)
		end
	end
	for _, slot in free do
		local was = slot.fan ~= nil
		release(slot)
		local fan = next(keep)
		if fan then
			keep[fan] = nil
			slot.fan = fan
			fan.rig = slot
			fan.body.Transparency = 1
			if fan.shown == nil then
				fan.head.Transparency = 1
			end
			Rig.recolor(slot.rig, { shirt = fan.color, skin = fan.skin, hair = fan.hair, sleeve = if fan.r < 0.5 then fan.skin else fan.color, legs = if fan.r < 0.4 then RGB(44, 58, 92) elseif fan.r < 0.7 then RGB(28, 30, 32) else RGB(120, 110, 92) })
		elseif was then
			for _, p in slot.rig.parts do
				table.insert(parts, p)
				table.insert(cfs, CFrame.new(0, -60, 0))
			end
		end
	end
end

-- תנוחת אוהד מפורט לפי מה שקורה ביציע. משמש גם את הקאפו והמתופפים
function Crowd.armPose(r: number, ph: number, hasCard: boolean): (number, number, number, number)
	if hasCard then
		return 2.9, 2.9, 0.12, 0.12
	elseif Crowd.excite > 0 then
		local s = math.sin(t * 9 + ph) * 0.35
		return 2.8 + s, 2.8 - s, 0.35, 0.35
	elseif Crowd.sad > 0 then
		return 2.5, 2.5, -0.75, -0.75 -- ידיים על הראש
	elseif mode == "clap" or (mode == "jump" and r > 0.55) then
		local c = math.abs(math.sin(math.pi * beat))
		return 1.9, 1.9, -0.55 + c * 0.5, -0.55 + c * 0.5
	elseif mode == "jump" then
		local s = math.sin(math.pi * beat + ph * 0.1) * 0.3
		return 0.2, 2.75 + s, 0.1, 0.1
	elseif mode == "lights" then
		local s = math.sin(math.pi * beat * 0.5) * 0.35
		return 0.15, 2.95, 0.05, s
	elseif r < 0.22 then
		local c = math.abs(math.sin(t * 5 + ph))
		return 1.5, 1.5, -0.5 + c * 0.4, -0.5 + c * 0.4
	elseif r < 0.4 then
		return 0.1, 0.1, 0.05, 0.05
	end
	return 0.25 + math.sin(t + ph) * 0.12, 0.25 - math.sin(t + ph) * 0.12, 0.08, 0.08
end

function Crowd.step(dt: number)
	if #chunks == 0 or not chunks[1].center then
		return
	end
	t += dt
	frame += 1
	clock = Ctx.now()
	Crowd.excite = math.max(0, Crowd.excite - dt)
	Crowd.sad = math.max(0, Crowd.sad - dt)
	local chant = Chants.ById[Ctx.get("Chant")]
	local cs = Ctx.get("ChantStart")
	if chant and clock >= cs then
		mode, beat = chant.mode, Chants.beat(chant, cs, clock)
	else
		mode = "idle"
	end
	energy = 0.35 + Ctx.get("Atmos") / 140
	local conf = Config.TifoById[Ctx.get("Tifo")]
	covered = conf ~= nil and conf.cloth ~= nil
	waveFront = -1
	if Ctx.get("Tifo") == "wave" and clock > Ctx.get("TifoStart") then
		waveFront = ((clock - Ctx.get("TifoStart")) * 0.1) % 1
	end

	table.clear(parts)
	table.clear(cfs)
	local camera = workspace.CurrentCamera
	local cam = camera.CFrame
	if t - lastAssign > 0.35 then
		lastAssign = t
		if #rigs > 0 then
			assignRigs(cam.Position)
		end
	end

	local n = #parts
	for _, c in chunks do
		local rel = c.center - cam.Position
		local dist = rel.Magnitude
		if dist > 70 and rel:Dot(cam.LookVector) < dist * 0.25 then
			continue
		end
		local every = if dist < 130 then 2 elseif dist < 280 then 4 else 6
		if Ctx.Mobile then
			every += 2
		end
		if (frame + c.tick) % every ~= 0 then
			continue
		end
		for _, fan in c.fans do
			local want = wantLook(fan)
			if want ~= fan.shown then
				setLook(fan, want)
			end
			if fan.empty and not want then
				continue
			end
			local off = UP * bounce(fan)
			if fan.body and not fan.rig then
				n += 1
				parts[n], cfs[n] = fan.body, fan.bodyCF + off
			end
			n += 1
			parts[n] = fan.head
			if want == LAMP then
				cfs[n] = fan.headCF + Vector3.new(math.sin(math.pi * beat * 0.5) * 0.5, 1.9, 0)
			elseif want then
				cfs[n] = fan.cardCF + off * 0.4
			else
				cfs[n] = fan.headCF + off
			end
		end
	end

	for _, slot in rigs do
		local fan = slot.fan
		if fan then
			local aL, aR, oL, oR = Crowd.armPose(fan.r, fan.ph, fan.shown ~= nil and fan.shown ~= LAMP)
			local dy = bounce(fan)
			local bend = math.clamp(0.25 - dy * 0.3, 0, 0.25) * (if mode == "jump" then 1 else 0)
			Rig.pose(slot.rig, fan.cf + UP * dy, aL, aR, oL, oR, bend, -bend, if Crowd.sad > 0 then -0.15 else 0, parts, cfs)
		end
	end
	for i, m in minis do
		if (m.fan.pos - cam.Position).Magnitude < 260 or frame % 4 == 0 then
			local sw = math.sin(t * 4 + m.fan.ph) * 0.55
			local base = (m.fan.cf + UP * bounce(m.fan)) * CFrame.new(1, 4.1, -0.4) * CFrame.Angles(0, 0, sw)
			table.insert(parts, m.stick)
			table.insert(cfs, base * CFrame.new(0, 1.5, 0))
			table.insert(parts, m.cloth)
			table.insert(cfs, base * CFrame.new(1.25, 2.2, 0) * CFrame.Angles(0, math.sin(t * 7 + i) * 0.4, 0))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Crowd.mode(): (string, number)
	return mode, beat
end

return Crowd
