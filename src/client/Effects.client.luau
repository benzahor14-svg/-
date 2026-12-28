--!strict
-- תנועת הדגלים. רץ רק במסך של כל שחקן ולכן לא מעמיס על השרת
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local MAX_DISTANCE = 260

local function wave(tool: Instance, t: number)
	local swing = tool:GetAttribute("Swing") == true
	for _, d in tool:GetDescendants() do
		if d:IsA("Weld") then
			local base = d:GetAttribute("Base") :: CFrame?
			local along = d:GetAttribute("Along") :: number?
			if base and along then
				local phase = t * 6 - along * 5
				d.C0 = base * CFrame.new(0, 0, math.sin(phase) * 0.55 * along) * CFrame.Angles(0, math.cos(phase) * 0.35 * along, 0)
			elseif base and d.Part1 and d.Part1.Name == "Pole" then
				local angle = if swing then math.sin(t * 3.2) * 0.6 else math.sin(t * 1.4) * 0.06
				d.C0 = CFrame.Angles(0, 0, angle) * base
			end
		end
	end
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	for _, tool in CollectionService:GetTagged("WavingFlag") do
		local handle = tool:FindFirstChild("Handle") :: BasePart?
		if handle and tool:IsDescendantOf(workspace) and (handle.Position - camera.CFrame.Position).Magnitude < MAX_DISTANCE then
			wave(tool, t)
		end
	end
end)
