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

local frame = 0
RunService.RenderStepped:Connect(function()
	frame += 1
	local t = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	for _, tool in CollectionService:GetTagged("WavingFlag") do
		local handle = tool:FindFirstChild("Handle") :: BasePart?
		if handle and tool:IsDescendantOf(workspace) then
			-- דגלים רחוקים מתעדכנים לאט יותר כדי לא להעמיס על טלפונים
			local distance = (handle.Position - camera.CFrame.Position).Magnitude
			if distance < 90 or (distance < MAX_DISTANCE and frame % 4 == 0) then
				wave(tool, t)
			end
		end
	end
end)

-------------------------------------------------------------------- פסיפס
-- המושבים של הקבוצה מתחלפים בין צבעי הקבוצה בגל שעובר ביציע
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local NoticeEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notice") :: RemoteEvent
local original: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local runs: { [string]: number } = {}

local function mosaic(clubId: string)
	local club = Config.Clubs[clubId]
	local run = (runs[clubId] or 0) + 1
	runs[clubId] = run
	local seats: { BasePart } = {}
	for _, folder in CollectionService:GetTagged("ClubSeats") do
		if folder:GetAttribute("Club") == clubId then
			for _, seat in folder:GetDescendants() do
				if seat:IsA("BasePart") then
					original[seat] = original[seat] or seat.Color
					table.insert(seats, seat)
				end
			end
		end
	end
	local start = os.clock()
	while os.clock() - start < Config.MosaicSeconds and runs[clubId] == run do
		local t = os.clock() - start
		for _, seat in seats do
			local p = seat.Position
			local value = math.sin((p.X + p.Z) * 0.14 + p.Y * 0.2 - t * 5)
			local color = if value > 0 then club.Primary else club.Secondary
			if seat.Color ~= color then
				seat.Color = color
			end
		end
		task.wait(0.12)
	end
	if runs[clubId] == run then
		for _, seat in seats do
			seat.Color = original[seat]
		end
	end
end

NoticeEvent.OnClientEvent:Connect(function(data: any)
	if data.Kind == "mosaic" then
		for _, id in Config.ClubOrder do
			if data.Club == nil or data.Club == id then
				task.spawn(mosaic, id)
			end
		end
	end
end)

-------------------------------------------------------------------- שלטי לדים
-- פס רץ מעל כל יציע, ושלטים מתחלפים סביב הדשא
RunService.Heartbeat:Connect(function()
	local x = (os.clock() * 0.12) % 2 - 1
	for _, line in CollectionService:GetTagged("RibbonText") do
		(line :: TextLabel).Position = UDim2.fromScale(x, 0.1)
	end
end)
task.spawn(function()
	local words: { string } = {}
	for _, id in Config.ClubOrder do
		table.insert(words, Config.Clubs[id].Name)
	end
	local ads: { [Instance]: string } = {}
	for _, l in CollectionService:GetTagged("AdvertText") do
		ads[l] = (l :: TextLabel).Text
	end
	local turn = 0
	while true do
		task.wait(7)
		turn += 1
		for l, text in ads do
			local i = l:GetAttribute("Index") :: number
			(l :: TextLabel).Text = if turn % 2 == 1 then words[(i + turn) % #words + 1] else text
		end
	end
end)
