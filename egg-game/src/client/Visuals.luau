-- Moving things that only need to look good: monsters, pets, treadmill belt, whose prompts are visible.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Models = require(ReplicatedStorage.Shared.Models)

local player = Players.LocalPlayer
local Map = workspace:WaitForChild("Map")
local Visuals = {}

-- ===== chasing monsters: the server moves an invisible part, we draw a smooth monster on it =====
local monsters: { [BasePart]: { model: Model, cf: CFrame } } = {}
local chasers = workspace:WaitForChild("Chasers")

local function addMonster(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local stage = part:GetAttribute("Stage")
	if type(stage) ~= "number" then
		return
	end
	local model = Models.creature(stage, "Normal", part.CFrame, 2.2, true)
	model.Parent = workspace
	monsters[part] = { model = model, cf = part.CFrame }
end
chasers.ChildAdded:Connect(addMonster)
chasers.ChildRemoved:Connect(function(part)
	local m = monsters[part :: BasePart]
	if m then
		m.model:Destroy()
		monsters[part :: BasePart] = nil
	end
end)
for _, part in chasers:GetChildren() do
	addMonster(part)
end

-- distance from the monster that is after me, or nil
function Visuals.danger(): number?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	for part in monsters do
		if part:GetAttribute("Target") == player.UserId then
			return ((part.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		end
	end
	return nil
end

-- the sleeping guardian disappears while it is out chasing somebody
for _, stage in Map:WaitForChild("Stages"):GetChildren() do
	local guard = stage:FindFirstChild("Guardian")
	if guard then
		guard:GetAttributeChangedSignal("Awake"):Connect(function()
			local hidden = (guard:GetAttribute("Awake") or 0) > 0
			for _, d in guard:GetDescendants() do
				if d:IsA("BasePart") and d.Name ~= "Root" then
					d.Transparency = if hidden then 1 else 0
				end
			end
		end)
	end
end

-- ===== only my own base shows its prompts =====
for _, base in Map:WaitForChild("Bases"):GetChildren() do
	local function watch(prompt: Instance)
		if not prompt:IsA("ProximityPrompt") then
			return
		end
		local wanted = prompt.Enabled
		local function apply()
			local mine = base.Name == "Base" .. tostring(player:GetAttribute("BaseIndex"))
			if not mine and prompt.Enabled then
				prompt.Enabled = false
			end
		end
		prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
			if prompt.Enabled then
				wanted = true
			end
			apply()
		end)
		player:GetAttributeChangedSignal("BaseIndex"):Connect(function()
			if wanted and base.Name == "Base" .. tostring(player:GetAttribute("BaseIndex")) then
				prompt.Enabled = true
			end
			apply()
		end)
		apply()
	end
	base.DescendantAdded:Connect(watch)
	for _, d in base:GetDescendants() do
		watch(d)
	end
end

-- ===== treadmill: moving belt + running animation while training =====
local stripes: { { part: BasePart, belt: BasePart, k: number } } = {}
local runTrack: AnimationTrack? = nil

local function findStripes()
	table.clear(stripes)
	local base = Map.Bases:FindFirstChild("Base" .. tostring(player:GetAttribute("BaseIndex")))
	if base then
		for _, d in (base :: any).Treadmill:GetChildren() do
			if d.Name == "Stripe" then
				table.insert(stripes, { part = d, belt = (base :: any).Treadmill.Belt, k = d:GetAttribute("K") or 1 })
			end
		end
	end
end
player:GetAttributeChangedSignal("BaseIndex"):Connect(findStripes)
findStripes()

local function setTraining()
	if runTrack then
		runTrack:Stop(0.2)
		runTrack = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character and character:FindFirstChild("Animate")
	local run = animate and animate:FindFirstChild("run")
	local animation = run and run:FindFirstChildOfClass("Animation")
	if player:GetAttribute("Training") and animator and animation then
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Movement
			track.Looped = true
			track:Play(0.2, 1, 1.2)
			runTrack = track
		end
	end
end
player:GetAttributeChangedSignal("Training"):Connect(setTraining)

-- ===== per-frame =====
local pets: { [Model]: CFrame } = {}
local function petAdded(d: Instance)
	if d:IsA("Model") and d:GetAttribute("Bob") then
		pets[d] = d:GetPivot()
	end
end
Map.Bases.DescendantAdded:Connect(petAdded)
Map.Bases.DescendantRemoving:Connect(function(d)
	pets[d :: any] = nil
end)
for _, d in Map.Bases:GetDescendants() do
	petAdded(d)
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local blend = 1 - math.exp(-14 * dt)
	for part, m in monsters do
		m.cf = m.cf:Lerp(part.CFrame, blend)
		local hop = math.abs(math.sin(t * 11)) * 1.6
		m.model:PivotTo(m.cf * CFrame.new(0, hop, 0) * CFrame.Angles(-0.12, 0, math.sin(t * 11) * 0.12))
	end
	for model, home in pets do
		local phase = t * 3 + home.X + home.Z
		model:PivotTo(home * CFrame.new(0, math.abs(math.sin(phase)) * 0.5, 0) * CFrame.Angles(0, math.sin(phase * 0.4) * 0.5, 0))
	end
	local speed = if player:GetAttribute("Training") then 14 else 2
	Visuals.belt = ((Visuals.belt or 0) + dt * speed) % 16
	for _, s in stripes do
		local z = (s.k * 4 + Visuals.belt) % 16 - 8
		s.part.CFrame = s.belt.CFrame * CFrame.new(0, 0.51, z)
	end
end)

return Visuals
