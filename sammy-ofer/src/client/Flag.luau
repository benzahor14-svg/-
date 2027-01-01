-- דגל בד מתנופף: פסים דקים עם ציור פרוס עליהם, שנעים בגל
local Shared = game:GetService("ReplicatedStorage").Shared
local Art = require(Shared.Art)
local Ctx = require(script.Parent.Ctx)

local Flag = {}
Flag.__index = Flag

function Flag.new(design: string, size: number, parent: Instance?)
	local self = setmetatable({}, Flag)
	local art = Art.Designs[design] or Art.Designs.club
	self.N = if Ctx.Mobile then 7 else 12
	self.h = size
	self.w = size * art.w / 100
	self.sw = self.w / self.N
	self.model = Instance.new("Model")
	self.model.Name = "WavingFlag"
	self.pole = Ctx.part(Vector3.new(size * 1.95, 0.22, 0.22), CFrame.new(), Color3.fromRGB(226, 228, 220), Enum.Material.Metal, self.model)
	self.pole.Shape = Enum.PartType.Cylinder
	self.strips = {}
	local u = art.w / self.N
	for i = 1, self.N do
		local s = Ctx.part(Vector3.new(self.sw + 0.05, size, 0.05), CFrame.new(), art.bg, Enum.Material.Fabric, self.model)
		-- פאה קדמית נראית במראה, לכן סדר הפרוסות הפוך
		Art.surface(s, Enum.NormalId.Front, design, 3, (self.N - i) * u, 0, u, 100)
		Art.surface(s, Enum.NormalId.Back, design, 3, (i - 1) * u, 0, u, 100)
		self.strips[i] = s
	end
	self.phase = math.random() * 6
	self.model.Parent = parent or Ctx.World
	return self
end

-- base = תחתית המוט. amount = עוצמת הנפנוף 0..1
function Flag:update(base: CFrame, t: number, amount: number, parts, cfs)
	local p = t + self.phase
	local sway = CFrame.Angles(math.sin(p * 1.9) * 0.3 * amount, 0, math.sin(p * 1.35) * 0.55 * amount)
	local pole = base * sway
	local len = self.h * 1.95
	table.insert(parts, self.pole)
	table.insert(cfs, pole * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, 0, math.pi / 2))
	local cur = pole * CFrame.new(0.1, len - self.h / 2 - 0.1, 0)
	local droop = 0.05 * (1 - amount)
	for i, s in self.strips do
		local f = i / self.N
		local speed = p * (3 + amount * 2.4)
		local k = 7.5 / self.N
		local a = (math.sin(speed - i * k) * (0.14 + f * 0.3) + math.sin(speed * 1.7 - i * k * 2.1) * 0.09 * f) * (0.5 + amount * 0.5)
		local turned = cur * CFrame.Angles(0, a, -droop)
		table.insert(parts, s)
		table.insert(cfs, turned * CFrame.new(self.sw / 2, 0, 0))
		cur = turned * CFrame.new(self.sw, 0, 0) * CFrame.Angles(0, -a * 0.35, 0)
	end
end

function Flag:destroy()
	self.model:Destroy()
end

return Flag
