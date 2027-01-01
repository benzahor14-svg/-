-- יציע הקופים: דגלי ענק, ומה שכל שחקן מחזיק ביד
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Art = require(Shared.Art)
local Config = require(Shared.Config)
local Ctx = require(script.Parent.Ctx)
local Flag = require(script.Parent.Flag)
local Crowd = require(script.Parent.Crowd)
local Effects = require(script.Parent.Effects)

local Stage = {}
local flags = {}
local heldBy = {}
local GREEN, WHITE = Color3.fromRGB(0, 132, 68), Color3.fromRGB(240, 244, 240)

function Stage.build()
	local m = Instance.new("Model")
	m.Name = "StageFlags"
	m.Parent = Ctx.World
	for _, p in CollectionService:GetTagged("PhotoBanner") do
		Art.surface(p, Enum.NormalId.Front, "gaBanner", 2.5)
	end
	for _, p in CollectionService:GetTagged("FlagPoint") do
		local f = Flag.new(p:GetAttribute("Design"), p:GetAttribute("Size"), m)
		-- הבד מתנופף על מישור הפאה הקדמית, כך שהוא נראה מהמגרש
		task.wait()
		table.insert(flags, { flag = f, point = p, cf = (p :: BasePart).CFrame, amount = 1 })
	end
end

---------------------------------------------------------------- חפצים ביד
local function ik(hum: Humanoid, hand: Instance?, arm: Instance?, target: Instance): IKControl?
	if not hand or not arm then
		return nil
	end
	local c = Instance.new("IKControl")
	c.Name = "FanGrip"
	c.Type = Enum.IKControlType.Position
	c.EndEffector = hand
	c.ChainRoot = arm
	c.Target = target
	c.SmoothTime = 0.05
	c.Parent = hum
	return c
end

local function drop(player)
	local h = heldBy[player]
	if h then
		if h.flag then
			h.flag:destroy()
		end
		for _, c in h.iks do
			c:Destroy()
		end
		h.model:Destroy()
		heldBy[player] = nil
	end
end

local function pickup(player, item: string, char: Model, root: BasePart)
	local m = Instance.new("Model")
	m.Name = "Held"
	m.Parent = Ctx.World
	local h: any = { item = item, design = player:GetAttribute("FlagDesign") or "roar", model = m, iks = {}, char = char, root = root, amount = 0 }
	h.grip = Ctx.part(Vector3.one * 0.2, root.CFrame, WHITE, nil, m)
	h.grip.Transparency = 1
	h.grip2 = h.grip:Clone()
	h.grip2.Parent = m
	if item == "flag" then
		h.flag = Flag.new(h.design, 7, m)
	elseif item == "flare" then
		h.stick = Ctx.part(Vector3.new(0.3, 1.5, 0.3), root.CFrame, Color3.fromRGB(190, 40, 40), nil, m)
		h.tip = Ctx.part(Vector3.new(0.5, 0.5, 0.5), root.CFrame, Color3.fromRGB(225, 255, 235), Enum.Material.Neon, m)
		Effects.attachFlare(h.tip, Effects.Green, true)
	elseif item == "scarf" then
		h.scarf = Ctx.part(Vector3.new(5.6, 0.8, 0.1), root.CFrame, GREEN, Enum.Material.Fabric, m)
		Art.surface(h.scarf, Enum.NormalId.Front, "scarf", 1)
		Art.surface(h.scarf, Enum.NormalId.Back, "scarf", 1)
	elseif item == "phone" then
		h.phone = Ctx.part(Vector3.new(0.5, 0.9, 0.1), root.CFrame, Color3.fromRGB(255, 250, 230), Enum.Material.Neon, m)
		local l = Instance.new("PointLight")
		l.Range = 16
		l.Brightness = 2
		l.Parent = h.phone
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		local function add(side, target)
			local c = ik(hum, char:FindFirstChild(side .. "Hand"), char:FindFirstChild(side .. "UpperArm"), target)
			if c then
				table.insert(h.iks, c)
			end
		end
		add("Right", h.grip)
		if item == "flag" or item == "scarf" then
			add("Left", h.grip2)
		end
	end
	heldBy[player] = h
	return h
end

local function put(part, cf, parts, cfs)
	table.insert(parts, part)
	table.insert(cfs, cf)
end

function Stage.stepHeld(dt: number, t: number, parts, cfs)
	for _, player in Players:GetPlayers() do
		local item = player:GetAttribute("Held") or ""
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local h = heldBy[player]
		if h and (h.item ~= item or h.char ~= char or not root or (item == "flag" and h.design ~= (player:GetAttribute("FlagDesign") or "roar"))) then
			drop(player)
			h = nil
		end
		if item ~= "" and char and root then
			h = h or pickup(player, item, char, root :: BasePart)
			local waving = player:GetAttribute("Waving")
			h.amount += ((if waving then 1 else 0.15) - h.amount) * math.min(1, dt * 5)
			local cf = (root :: BasePart).CFrame
			local s = math.sin(t * 5) * h.amount
			if item == "flag" then
				local base = cf * CFrame.new(0.2, -0.9, -1.15) * CFrame.Angles(math.rad(-8), 0, 0)
				h.flag:update(base, t, 0.25 + h.amount * 0.75, parts, cfs)
				local grip = cfs[#cfs - h.flag.N] -- מסגרת המוט
				local low = grip * CFrame.new(-h.flag.h * 0.975 + 1.1, 0, 0)
				put(h.grip, low * CFrame.new(0.9, 0, 0), parts, cfs)
				put(h.grip2, low, parts, cfs)
			elseif item == "scarf" then
				local b = cf * CFrame.new(s * 0.7, 3.2 + math.abs(s) * 0.2, -0.4)
				put(h.scarf, b * CFrame.Angles(0, 0, s * 0.12), parts, cfs)
				put(h.grip, b * CFrame.new(1.9, -0.2, 0), parts, cfs)
				put(h.grip2, b * CFrame.new(-1.9, -0.2, 0), parts, cfs)
			else
				local b = cf * CFrame.new(1.4 + s * 0.6, 2.9, -0.5) * CFrame.Angles(0, 0, -s * 0.3)
				put(h.grip, b, parts, cfs)
				if h.stick then
					put(h.stick, b * CFrame.new(0, 0.5, 0), parts, cfs)
					put(h.tip, b * CFrame.new(0, 1.4, 0), parts, cfs)
				else
					put(h.phone, b * CFrame.new(0, 0.5, 0), parts, cfs)
				end
			end
		end
	end
	for player in heldBy do
		if player.Parent == nil then
			drop(player)
		end
	end
end

function Stage.step(dt: number, t: number, parts, cfs)
	local tifo = Config.TifoById[Ctx.get("Tifo")]
	local clear = tifo ~= nil and (tifo.cloth ~= nil or tifo.mid ~= nil or tifo.low ~= nil)
	for _, f in flags do
		-- כשיריעה או באנר פתוחים, הדגלים שלפניהם יורדים כדי לא להסתיר
		local hidden = clear and f.cf.X < -170 and math.abs(f.cf.Z) < 72
		local on = f.point:GetAttribute("Active") and not hidden
		f.amount += ((if on then 1 else 0) - f.amount) * math.min(1, dt * 2)
		local hot = if Crowd.excite > 0 then 1 else 0.55 + Ctx.get("Atmos") / 250
		local fixed = f.point:GetAttribute("Fixed")
		if fixed then
			hot = 0.3
		end
		-- דגל שהורד שוכב על המושבים
		local base = f.cf * CFrame.Angles((1 - f.amount) * -1.35, if fixed then math.pi / 2 else 0, 0)
		if hidden and f.amount < 0.08 then
			base = CFrame.new(0, -80, 0)
		end
		f.flag:update(base * CFrame.new(-f.flag.w * 0.25, 0, 0), t, hot * f.amount, parts, cfs)
	end
	Stage.stepHeld(dt, t, parts, cfs)
end

return Stage
