-- תפאורות בד: יריעת הקוף הענקית, דגלי ענק שנפתחים מהגג, ויריעת עיגול האמצע
local Shared = game:GetService("ReplicatedStorage").Shared
local Geo = require(Shared.Geo)
local Art = require(Shared.Art)
local Ctx = require(script.Parent.Ctx)
local Rig = require(script.Parent.Rig)

local Tifo = {}

local HIDE = CFrame.new(0, -80, 0)
local SLOPE = math.rad(63.435)

---------------------------------------------------------------- היריעה הענקית
local ROWS = 16
local giant = { strips = {}, open = 0 }
local function buildGiant()
	local m = Instance.new("Model")
	m.Name = "GiantTifo"
	local h = 100 / ROWS
	for k = 0, ROWS - 1 do -- k=0 בתחתית היציע
		local s = Ctx.part(Vector3.new(112, 3.5, 0.06), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
		Art.surface(s, Enum.NormalId.Front, "giant", 7, 0, (ROWS - 1 - k) * h, 190, h)
		giant.strips[k] = s
	end
	giant.roll = Ctx.part(Vector3.new(113, 1.8, 1.8), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
	giant.roll.Shape = Enum.PartType.Cylinder
	m.Parent = Ctx.World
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

---------------------------------------------------------------- יריעת עיגול האמצע וילדי הכדור
local circle: any = { discs = {}, kids = {}, shown = false }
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
	local art = Ctx.part(Vector3.new(36, 25.7, 0.05), HIDE, Art.Colors.White, Enum.Material.Fabric, m)
	Art.surface(art, Enum.NormalId.Front, "badge", 5)
	circle.art = art
	for i = 1, 16 do
		circle.kids[i] = Rig.new(m, { shirt = if i % 2 == 0 then Art.Colors.Green else Art.Colors.White, skin = Rig.Skins[i % 5 + 1], hair = Rig.Hairs[i % 4 + 1], legs = Color3.fromRGB(240, 240, 240) })
	end
	m.Parent = Ctx.World
	circle.model = m
end

function Tifo.build()
	buildGiant()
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

	local was = giant.open
	giant.open = approach(giant.open, if live and (id == "giant" or id == "show") then ROWS else 0, dt * 3.4)
	if giant.open > 0 or was > 0 then
		for k = 0, ROWS - 1 do
			local s = giant.strips[k]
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
		if giant.open > 0 and giant.open < ROWS then
			table.insert(cfs, Geo.at(W, 0, 7 + giant.open * 3, 10.4 + giant.open * 1.5))
		else
			table.insert(cfs, HIDE)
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
			table.insert(cfs, if show then CFrame.new(0, 3.1 + i * 0.05 + math.sin(t * 2.2) * 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2) else HIDE)
		end
		table.insert(parts, circle.art)
		-- הפאה הקדמית פונה למעלה, וקריאה מכיוון היציע הדרומי
		table.insert(cfs, if show then CFrame.new(0, 3.36 + math.sin(t * 2.2) * 0.3, 0) * CFrame.Angles(math.pi / 2, 0, 0) else HIDE)
		for i, kid in circle.kids do
			local a = i / 16 * math.pi * 2
			local p = Vector3.new(math.cos(a) * 26, 0.05, math.sin(a) * 26)
			local cf = if show then CFrame.lookAt(p, Vector3.new(0, 0.05, 0)) else HIDE
			local sw = math.sin(t * 2.2) * 0.2
			Rig.pose(kid, cf, 1.5 + sw, 1.5 + sw, 0, 0, 0, 0, 0, parts, cfs)
		end
	end
end

return Tifo
