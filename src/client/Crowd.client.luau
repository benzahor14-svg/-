--!strict
-- מושבים בודדים וקהל. נבנים אצל כל שחקן לפי האיכות שבחר, ולכן לא מורידים אותם מהאינטרנט ולא מעמיסים על השרת
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config")) :: any
local NoticeEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notice") :: RemoteEvent
local player = Players.LocalPlayer
workspace:WaitForChild("Stadium"):WaitForChild("Seats")

-- Wide: פי כמה המושבים רחבים. Upper: האם גם היציע העליון. Fans: כמה אוהדים בקהל
local QUALITY = {
	{ Wide = 0, Upper = false, Fans = 0 },
	{ Wide = 1.5, Upper = false, Fans = 450 },
	{ Wide = 1, Upper = true, Fans = 1300 },
}
if not player:GetAttribute("Quality") then
	player:SetAttribute("Quality", if UserInputService.TouchEnabled then 2 else 3)
end

local rng = Random.new(1948)
local WHITE = Color3.fromRGB(240, 242, 245)
local SKIN = { Color3.fromRGB(241, 200, 165), Color3.fromRGB(214, 160, 118), Color3.fromRGB(166, 112, 76), Color3.fromRGB(110, 72, 50) }
local CASUAL = { Color3.fromRGB(38, 44, 58), Color3.fromRGB(230, 232, 236), Color3.fromRGB(70, 110, 170), Color3.fromRGB(120, 124, 132) }

local function block(size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local rows: { { Part: BasePart, Club: string?, CF: CFrame, Size: Vector3, Color: Color3 } } = {}
for _, folder in CollectionService:GetTagged("ClubSeats") do
	for _, part in folder:GetChildren() do
		if part.Name == "SeatRow" then
			local bar = part :: BasePart
			table.insert(rows, { Part = bar, Club = folder:GetAttribute("Club") :: string?, CF = bar.CFrame, Size = bar.Size, Color = bar.Color })
		end
	end
end

type Fan = { Body: Part, Head: Part, CF: CFrame, Phase: number, Club: string? }
local fans: { Fan } = {}
local built: { Instance } = {} -- תיקיות שנוצרו כאן, לניקוי כשמחליפים איכות
local version = 0

-- העיצוב של היציע: פסים אנכיים, פסים אופקיים או שני גושים, לפי מדי הקבוצה
local function seatColor(club: any, row: number, u: number): Color3
	local second
	if club.Pattern == "V" then
		second = math.floor((u + 400) / 8) % 4 == 0
	elseif club.Pattern == "H" then
		second = row % 5 < 1
	else
		second = (u > 0) == (row % 12 < 6) and row % 6 < 2
	end
	return if second then club.Secondary else club.Primary
end

local function build(level: number)
	version += 1
	local run = version
	for _, f in built do
		f:Destroy()
	end
	table.clear(built)
	table.clear(fans)
	for _, row in rows do
		row.Part.Size = row.Size
		row.Part.CFrame = row.CF
		row.Part.Color = row.Color
		row.Part:ClearAllChildren()
	end
	local q = QUALITY[level]
	if q.Wide == 0 then
		player:SetAttribute("SeatsReady", 1)
		return
	end
	local total = 0
	for _, row in rows do
		total += row.Size.X
	end
	local fanFolder = Instance.new("Folder")
	fanFolder.Name = "Fans"
	fanFolder.Parent = workspace
	table.insert(built, fanFolder)
	local made = 0
	for index, row in rows do
		local upper = row.Part:GetAttribute("Upper") == true
		local club = if row.Club then Config.Clubs[row.Club] else nil
		local number = row.Part:GetAttribute("Row") :: number
		local center = row.Part:GetAttribute("U") :: number
		local pitch = (if upper then 5.2 else 4.4) * q.Wide
		local n = math.max(1, math.floor(row.Size.X / pitch))
		local w = row.Size.X / n
		if not upper or q.Upper then
			-- הפס נהפך למושב עצמו, והגבים נבנים אחד אחד
			row.Part.Size = Vector3.new(row.Size.X, 0.35, 1.7)
			row.Part.CFrame = row.CF * CFrame.new(0, 0.1, -0.9)
			for i = 1, n do
				local x = (i - 0.5) * w - row.Size.X / 2
				local color
				if club then
					color = seatColor(club, number, center + x)
				else
					color = row.Color:Lerp(WHITE, rng:NextNumber(0, 0.22)) -- גוונים שונים של כחול
				end
				local back = block(Vector3.new(w - 0.7, 1.9, 0.35), color)
				back.Name = "SeatBack"
				back.CFrame = row.CF * CFrame.new(x, 0.6, 0) * CFrame.Angles(math.rad(-8), 0, 0)
				back.Parent = row.Part
				made += 1
			end
		end
		-- קהל: מפוזר באקראי, צפוף יותר קרוב לדשא
		for i = 1, n do
			local chance = q.Fans * w / total * (if upper then 0.7 else 1.4)
			if rng:NextNumber() < chance then
				local x = (i - 0.5) * w - row.Size.X / 2
				local cf = row.CF * CFrame.new(x, 0.75, -1.1) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0)
				local shirt = CASUAL[rng:NextInteger(1, #CASUAL)]
				if club and rng:NextNumber() < 0.85 then
					shirt = if rng:NextNumber() < 0.7 then club.Primary else club.Secondary
				end
				local body = block(Vector3.new(1.8, 3.2, 1), shirt, Enum.Material.Fabric)
				body.CFrame = cf
				body.Parent = fanFolder
				local head = block(Vector3.new(1.2, 1.2, 1.2), SKIN[rng:NextInteger(1, #SKIN)])
				head.Shape = Enum.PartType.Ball
				head.CFrame = cf * CFrame.new(0, 2.2, 0)
				head.Parent = fanFolder
				table.insert(fans, { Body = body, Head = head, CF = cf, Phase = rng:NextNumber(0, 6.28), Club = row.Club })
			end
		end
		if index % 60 == 0 then
			player:SetAttribute("SeatsReady", index / #rows)
			task.wait()
			if version ~= run then
				return
			end
		end
	end
	player:SetAttribute("SeatsReady", 1)
end

local current = 0
local function applyQuality()
	local level = player:GetAttribute("Quality") :: number
	if level ~= current and QUALITY[level] then
		current = level
		build(level)
	end
end
player.AttributeChanged:Connect(function(name)
	if name == "Quality" then
		applyQuality()
	end
end)
task.spawn(applyQuality)

-------------------------------------------------------------------- הקהל זז
local excited: { [string]: number } = {} -- עד מתי הקהל של כל קבוצה קופץ
NoticeEvent.OnClientEvent:Connect(function(data: any)
	local seconds = if data.Kind == "party" then 8 elseif data.Kind == "chant" then 5 elseif data.Kind == "song" then 20 else 0
	if seconds > 0 and data.Club then
		excited[data.Club] = os.clock() + seconds
	elseif data.Kind == "songStop" then
		table.clear(excited)
	end
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt: number)
	elapsed += dt
	local camera = workspace.CurrentCamera
	if elapsed < 1 / 20 or #fans == 0 or not camera then
		return
	end
	elapsed = 0
	local now = os.clock()
	local eye = camera.CFrame.Position
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	for _, fan in fans do
		local jumping = fan.Club ~= nil and (excited[fan.Club] or 0) > now
		-- אוהדים רחוקים שלא קופצים לא מתעדכנים בכלל
		if jumping or (fan.CF.Position - eye).Magnitude < 110 then
			local cf
			if jumping then
				cf = fan.CF * CFrame.new(0, math.abs(math.sin(now * 6 + fan.Phase * 0.25)) * 1.5, 0)
			else
				cf = fan.CF * CFrame.Angles(0, math.sin(now * 0.8 + fan.Phase) * 0.35, math.sin(now * 1.6 + fan.Phase) * 0.04)
			end
			table.insert(parts, fan.Body)
			table.insert(frames, cf)
			table.insert(parts, fan.Head)
			table.insert(frames, cf * CFrame.new(0, 2.2, 0))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-------------------------------------------------------------------- רעש קהל
local ambience = Instance.new("Sound")
ambience.Name = "CrowdLoop"
ambience.SoundId = "rbxassetid://" .. string.format("%d", Config.CrowdLoop)
ambience.Looped = true
ambience.Volume = 0.16
ambience.Parent = SoundService
ambience:Play()
