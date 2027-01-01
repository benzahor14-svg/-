-- תפאורות בד: יריעת הקוף הענקית, דגלי ענק שנפתחים מהגג, ויריעת עיגול האמצע
local Shared = game:GetService("ReplicatedStorage").Shared
local Geo = require(Shared.Geo)
local Art = require(Shared.Art)
local Config = require(Shared.Config)
local Ctx = require(script.Parent.Ctx)

local Tifo = {}

local HIDE = CFrame.new(0, -80, 0)
local SLOPE = math.rad(63.435)

---------------------------------------------------------------- היריעה הענקית
local ROWS = 16
local giant: any = { strips = {}, open = 0, rows = ROWS }
local function buildGiant()
	local m = Instance.new("Model")
	m.Name = "GiantTifo"
	for k = 0, ROWS - 1 do -- k=0 בתחתית היציע
		giant.strips[k] = Ctx.part(Vector3.new(112, 3.5, 0.06), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
	end
	giant.roll = Ctx.part(Vector3.new(113, 1.8, 1.8), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
	giant.roll.Shape = Enum.PartType.Cylinder
	m.Parent = Ctx.World
end
local function wipe(part)
	local old = part:FindFirstChildOfClass("SurfaceGui")
	if old then
		old:Destroy()
	end
end
-- הציור נפרס על הבד רק כשהשורה נפתחת, כך שרק תפאורה אחת נמצאת בזיכרון
local function paintStrip(k: number)
	local art, h = Art.Designs[giant.design], 100 / giant.rows
	wipe(giant.strips[k])
	giant.strips[k].Color = art.bg
	Art.surface(giant.strips[k], Enum.NormalId.Front, giant.design, (if Ctx.Mobile then 950 else 1330) / art.w, 0, (giant.rows - 1 - k) * h, art.w, h)
end

---------------------------------------------------------------- באנרים לרוחב היציע
local PIECES = 10
local banners: any = { low = { width = 126, height = 9, d = 3.1, y = 8.6 }, mid = { width = 166, height = 8, d = 50.6, y = 36.5 } }
local function buildBanners()
	local m = Instance.new("Model")
	m.Name = "Banners"
	for _, b in banners do
		b.open, b.strips = 0, {}
		for i = 1, PIECES do
			b.strips[i] = Ctx.part(Vector3.new(b.width / PIECES + 0.05, b.height, 0.08), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
		end
	end
	m.Parent = Ctx.World
end
local function paintBanner(b, i: number)
	local art = Art.Designs[b.design]
	local w = art.w / PIECES
	wipe(b.strips[i])
	b.strips[i].Color = art.bg
	Art.surface(b.strips[i], Enum.NormalId.Front, b.design, 1.25, (i - 1) * w, 0, w, 100)
end

---------------------------------------------------------------- דגלי ענק נפתחים
local DROWS = 9
local drops = { list = {}, open = 0 }
local function buildDrops()
	local m = Instance.new("Model")
	m.Name = "DropFlags"
	local spots = { { "N", -96 }, { "N", -32 }, { "N", 32 }, { "N", 96 }, { "S", -96 }, { "S", -32 }, { "S", 32 }, { "S", 96 }, { "W", -44 }, { "W", 44 }, { "E", -44 }, { "E", 44 } }
	local h = 100 / DROWS
	for i, s in spots do
		local id = if i % 2 == 1 then "dropA" else "dropB"
		local d = { cf = Geo.at(Geo.ById[s[1]], s[2], 14, 83), strips = {} }
		for k = 0, DROWS - 1 do
			local p = Ctx.part(Vector3.new(16, 40 / DROWS + 0.08, 0.08), HIDE, Art.Designs[id].bg, Enum.Material.Fabric, m)
			Art.surface(p, Enum.NormalId.Front, id, 6, 0, k * h, 40, h)
			d.strips[k] = p
		end
		drops.list[i] = d
	end
	m.Parent = Ctx.World
end

---------------------------------------------------------------- יריעת עיגול האמצע 
local circle: any = { discs = {}, shown = false }
local function buildCircle()
	local m = Instance.new("Model")
	m.Name = "CenterCircle"
	local cols = { Art.Colors.Green, Art.Colors.White, Art.Colors.Green, Art.Colors.White }
	for i = 1, 4 do
		local r = ({ 25, 23.4, 22, 20.8 })[i]
		local d = Ctx.part(Vector3.new(0.08, r * 2, r * 2), HIDE, cols[i], Enum.Material.Fabric, m)
		d.Shape = Enum.PartType.Cylinder
		circle.discs[i] = d
	end
	local art = Ctx.part(Vector3.new(30, 27.3, 0.05), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
	Art.surface(art, Enum.NormalId.Front, "emblem", 5)
	circle.art = art
	m.Parent = Ctx.World
	circle.model = m
end

function Tifo.build()
	buildGiant()
	buildBanners()
	buildDrops()
	buildCircle()
end

local function approach(v: number, target: number, step: number): number
	return if v < target then math.min(target, v + step) else math.max(target, v - step)
end

function Tifo.step(dt: number, t: number, parts, cfs)
	local id = Ctx.get("Tifo")
	local live = id ~= "" and Ctx.now() > Ctx.get("TifoStart")
	local W = Geo.ById.W

	local conf = if live then Config.TifoById[id] else nil
	local was = giant.open
	local cloth = conf and conf.cloth
	if cloth and giant.open == 0 then
		giant.design, giant.rows = cloth, conf.rows or ROWS
	end
	giant.open = approach(giant.open, if cloth and cloth == giant.design then giant.rows else 0, dt * (if cloth then 3.4 else 6))
	if giant.open > 0 or was > 0 then
		for k = 0, ROWS - 1 do
			local s = giant.strips[k]
			if giant.open > k and not (was > k) then
				paintStrip(k)
			elseif was > k and not (giant.open > k) then
				wipe(s)
			end
			table.insert(parts, s)
			if giant.open > k then
				local wave = math.sin(t * 2.1 - k * 0.55) * 0.45 + math.sin(t * 3.3 + k * 0.9) * 0.2
				local tip = math.cos(t * 2.1 - k * 0.55) * 0.1
				table.insert(cfs, Geo.at(W, 0, 8.5 + k * 3, 11.3 + k * 1.5 + wave) * CFrame.Angles(SLOPE + tip, 0, 0))
			else
				table.insert(cfs, HIDE)
			end
		end
		table.insert(parts, giant.roll)
		if giant.open > 0 and giant.open < giant.rows then
			table.insert(cfs, Geo.at(W, 0, 7 + giant.open * 3, 10.4 + giant.open * 1.5))
		else
			table.insert(cfs, HIDE)
		end
	end

	for name, b in banners do
		local want = conf and conf[name]
		was = b.open
		if want and b.open == 0 then
			b.design = want
		end
		b.open = approach(b.open, if want and want == b.design then PIECES else 0, dt * 6)
		if b.open > 0 or was > 0 then
			local w = b.width / PIECES
			for i, s in b.strips do
				if b.open > i - 1 and not (was > i - 1) then
					paintBanner(b, i)
				elseif was > i - 1 and not (b.open > i - 1) then
					wipe(s)
				end
				table.insert(parts, s)
				if b.open > i - 1 then
					local sway = math.sin(t * 1.8 + i * 0.7) * 0.05
					table.insert(cfs, Geo.at(W, (i - (PIECES + 1) / 2) * w, b.d, b.y) * CFrame.Angles(sway, 0, 0))
				else
					table.insert(cfs, HIDE)
				end
			end
		end
	end

	was = drops.open
	drops.open = approach(drops.open, if live and (id == "drops" or id == "show") then DROWS else 0, dt * 2.6)
	if drops.open > 0 or was > 0 then
		local h = 40 / DROWS
		for i, d in drops.list do
			local cf = d.cf
			for k = 0, DROWS - 1 do
				table.insert(parts, d.strips[k])
				if drops.open > k then
					local a = math.sin(t * 1.7 - k * 0.6 + i) * 0.035 * (k + 1)
					cf *= CFrame.Angles(a * 0.5, 0, 0)
					table.insert(cfs, cf * CFrame.new(0, -h / 2, 0))
					cf *= CFrame.new(0, -h, 0) * CFrame.Angles(-a * 0.3, 0, 0)
				else
					table.insert(cfs, HIDE)
				end
			end
		end
	end

	local phase = Ctx.get("Phase")
	local left = Ctx.get("PhaseEnd") - Ctx.now()
	local show = phase == "pre" and left > 9
	if show or circle.shown then
		circle.shown = show
		for i, disc in circle.discs do
			table.insert(parts, disc)
			table.insert(cfs, if show then CFrame.new(0, 0.08 + i * 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2) else HIDE)
		end
		table.insert(parts, circle.art)
		-- הפאה הקדמית פונה למעלה, וקריאה מכיוון היציע הדרומי
		table.insert(cfs, if show then CFrame.new(0, 0.36, 0) * CFrame.Angles(math.pi / 2, 0, 0) else HIDE)
	end
end

return Tifo
