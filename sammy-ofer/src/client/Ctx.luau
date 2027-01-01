-- הקשר משותף לכל מודולי הלקוח
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Ctx = {}
Ctx.Remotes = ReplicatedStorage:WaitForChild("Remotes")
Ctx.State = ReplicatedStorage:WaitForChild("State")
Ctx.Map = workspace:WaitForChild("SammyOfer")
Ctx.Mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Ctx.Player = game:GetService("Players").LocalPlayer

Ctx.World = Instance.new("Folder")
Ctx.World.Name = "ClientWorld"
Ctx.World.Parent = workspace

function Ctx.now(): number
	return workspace:GetServerTimeNow()
end

function Ctx.get(name: string): any
	return Ctx.State:GetAttribute(name)
end

function Ctx.act(name: string, a: any?, b: any?)
	Ctx.Remotes.Action:FireServer(name, a, b)
end

-- חלק דקורטיבי בלי פיזיקה
function Ctx.part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent or Ctx.World
	return p
end

return Ctx
