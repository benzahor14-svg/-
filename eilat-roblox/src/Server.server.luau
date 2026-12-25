-- אילת: כל הלוגיקה של השרת. הלקוח רק מבקש, השרת מחליט.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local PromptService = game:GetService("ProximityPromptService")
local Teams = game:GetService("Teams")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request") :: RemoteFunction
local Push = Remotes:WaitForChild("Push") :: RemoteEvent
local Shoot = Remotes:WaitForChild("Shoot") :: RemoteEvent
local Effect = Remotes:WaitForChild("Effect") :: RemoteEvent

local Map = workspace:WaitForChild("Map")
local Points = Map:WaitForChild("Points")
local ToolFolder = ServerStorage:WaitForChild("Tools")
local VehicleFolder = ServerStorage:WaitForChild("Vehicles")

local ActiveVehicles = Instance.new("Folder")
ActiveVehicles.Name = "ActiveVehicles"
ActiveVehicles.Parent = workspace

Players.CharacterAutoLoads = false

local profiles = {} -- [player] = data
local canSave = {} -- [player] = true רק אם הטעינה הצליחה
local arrests = {} -- [player] = { officer, at, charge }
local vehicles = {} -- [player] = model
local lastSpawn, lastShot, requestCount = {}, {}, {}

------------------------------------------------------------------ עולם
PhysicsService:RegisterCollisionGroup("Riders")
PhysicsService:CollisionGroupSetCollidable("Riders", "Default", false)
PhysicsService:CollisionGroupSetCollidable("Riders", "Riders", false)

do
	-- הים: במצב עריכה רואים משטח כחול, במשחק מחליפים אותו במים אמיתיים
	local preview = Map:FindFirstChild("SeaPreview")
	if preview then
		preview:Destroy()
	end
	workspace.Terrain:FillBlock(CFrame.new(0, -9, 339), Vector3.new(660, 14, 442), Enum.Material.Water)
	workspace.Terrain.WaterColor = Color3.fromRGB(20, 140, 165)
	workspace.Terrain.WaterTransparency = 0.6
	workspace.Terrain.WaterWaveSize = 0.12

	-- מחירים ושמות על השלטים והכפתורים מגיעים תמיד מ-Config
	for _, item in Map:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			local kind, id = item:GetAttribute("Kind"), item:GetAttribute("Item")
			local info = (kind == "vehicle" and Config.Vehicles[id]) or (kind == "weapon" and Config.Weapons[id])
			if info then
				item.ObjectText = info.Name
				item.ActionText = "קנייה: ₪" .. info.Price
				local label = (item.Parent :: Instance):FindFirstChild("PriceLabel", true)
				if label and label:IsA("TextLabel") then
					label.Text = info.Name .. "\n₪" .. info.Price
				end
			end
		end
	end
end

------------------------------------------------------------------ שמירה
local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("EilatPlayers_v1")
	end)
	if ok then
		store = result
	else
		warn("[אילת] אין שמירה כרגע (צריך לפרסם את המשחק ולהפעיל API Services):", result)
	end
end

local function newProfile()
	return { money = Config.StartMoney, vehicles = {}, weapons = {}, police = false, jail = 0 }
end

local function loadProfile(player)
	local data = newProfile()
	if not store then
		return data, false
	end
	for attempt = 1, 3 do
		local ok, saved = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
		if ok then
			if type(saved) == "table" then
				for key, value in saved do
					data[key] = value
				end
			end
			return data, true
		end
		task.wait(attempt)
	end
	return data, false -- הטעינה נכשלה: משחקים בלי לשמור, כדי לא למחוק התקדמות
end

local function saveProfile(player)
	local data = profiles[player]
	if not data or not canSave[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, data)
	end)
	if not ok then
		warn("[אילת] שמירה נכשלה:", player.Name, err)
	end
end

------------------------------------------------------------------ עזר
local function notify(player, text, bad)
	Push:FireClient(player, "toast", { text = text, bad = bad == true })
end

local function fullName(player)
	return player:GetAttribute("RpName") or player.DisplayName
end

local function isAdmin(player)
	return player:GetAttribute("IsAdmin") == true
end

local function computeAdmin(player)
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		if ok and rank >= 254 then
			return true
		end
	end
	for _, name in Config.Admins do
		if string.lower(name) == string.lower(player.Name) then
			return true
		end
	end
	return false
end

local function rootOf(player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function humanoidOf(player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function isFree(player)
	local data, humanoid = profiles[player], humanoidOf(player)
	return data ~= nil and data.jail <= 0 and not arrests[player] and humanoid ~= nil and humanoid.Health > 0
end

local function near(a, b, range)
	local ra, rb = rootOf(a), rootOf(b)
	return ra ~= nil and rb ~= nil and (ra.Position - rb.Position).Magnitude <= range
end

-- מעתיק את מצב השחקן ל-Attributes, ומשם הלקוח קורא
local function publish(player)
	local data = profiles[player]
	if not data then
		return
	end
	player:SetAttribute("Money", data.money)
	player:SetAttribute("Vehicles", table.concat(data.vehicles, ","))
	player:SetAttribute("Weapons", table.concat(data.weapons, ","))
	player:SetAttribute("IsPolice", data.police)
	player:SetAttribute("Jail", data.jail)
	player:SetAttribute("Cuffed", arrests[player] ~= nil)
	if data.first then
		player:SetAttribute("RpName", data.first .. " " .. data.last)
		player:SetAttribute("First", data.first)
		player:SetAttribute("Last", data.last)
		player:SetAttribute("IdNumber", data.idNumber)
		player:SetAttribute("Issued", data.issued)
	end
	local stats = player:FindFirstChild("leaderstats")
	local money = stats and stats:FindFirstChild("כסף")
	if money then
		money.Value = data.money
	end
	player.Team = Teams:FindFirstChild(data.police and "משטרה" or "אזרחים")
end

------------------------------------------------------------------ ציוד ומראה
local function giveTools(player)
	local data = profiles[player]
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	if not data or not backpack or not character then
		return
	end
	for _, holder in { backpack, character } do
		for _, item in holder:GetChildren() do
			if item:IsA("Tool") then
				item:Destroy()
			end
		end
	end
	local names = { "IdCard", "License" }
	if data.jail <= 0 and not arrests[player] then
		if data.police then
			table.insert(names, "Handcuffs")
		end
		for _, id in data.weapons do
			table.insert(names, id)
		end
	end
	for _, name in names do
		local template = ToolFolder:FindFirstChild(name)
		if template then
			local tool = template:Clone()
			local weapon = Config.Weapons[name]
			if weapon then
				tool.Name = weapon.Name
				tool:SetAttribute("Ammo", weapon.Mag or 0)
			else
				tool.Name = template:GetAttribute("Title")
			end
			tool.Parent = backpack
		end
	end
end

local function weldTo(part, target, offset)
	part.CanCollide, part.CanQuery, part.Massless, part.Anchored = false, false, true, false
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = target, part, offset
	weld.Parent = part
end

local function dress(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local data = profiles[player]
	if not character or not head or not data then
		return
	end
	local old = character:FindFirstChild("RoleGear")
	if old then
		old:Destroy()
	end
	local gear = Instance.new("Model")
	gear.Name = "RoleGear"

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(200, 46)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 70
	tag.Adornee = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.TextStrokeTransparency = 0.4
	label.TextColor3 = data.police and Color3.fromRGB(120, 185, 255) or Color3.new(1, 1, 1)
	local role = data.jail > 0 and "עצור" or arrests[player] and "אזוק" or data.police and "שוטר" or nil
	label.Text = fullName(player) .. (role and ("\n" .. role) or "")
	label.Parent = tag
	tag.Parent = gear

	if data.police then
		local navy = Color3.fromRGB(22, 38, 84)
		local cap = Instance.new("Part")
		cap.Name, cap.Size, cap.Color = "Cap", Vector3.new(1.45, 0.45, 1.45), navy
		weldTo(cap, head, CFrame.new(0, 0.65, 0))
		cap.Parent = gear
		local brim = Instance.new("Part")
		brim.Name, brim.Size, brim.Color = "Brim", Vector3.new(1.3, 0.1, 0.55), Color3.fromRGB(15, 15, 20)
		weldTo(brim, head, CFrame.new(0, 0.48, -0.85))
		brim.Parent = gear
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if torso then
			local vest = Instance.new("Part")
			vest.Name, vest.Color = "Vest", navy
			vest.Size = torso.Size * Vector3.new(1.06, 0.8, 1.2)
			weldTo(vest, torso, CFrame.new())
			vest.Parent = gear
			local badge = Instance.new("Part")
			badge.Name, badge.Size, badge.Color = "Badge", Vector3.new(0.3, 0.35, 0.08), Color3.fromRGB(250, 200, 60)
			weldTo(badge, torso, CFrame.new(0.45, 0.3, -torso.Size.Z * 0.6 - 0.03))
			badge.Parent = gear
		end
	end
	gear.Parent = character
end

local function jailPoint(player): BasePart
	local cells = Points.Jail:GetChildren()
	return cells[player.UserId % #cells + 1] :: BasePart
end

local function applyState(player)
	publish(player)
	local humanoid, data = humanoidOf(player), profiles[player]
	if not humanoid or not data then
		return
	end
	local cuffed = arrests[player] ~= nil
	humanoid.WalkSpeed = cuffed and 0 or 16
	humanoid.JumpHeight = cuffed and 0 or 7.2
	giveTools(player)
	dress(player)
end

------------------------------------------------------------------ דמות
local function spawnCharacter(player)
	if player.Parent == Players then
		player:LoadCharacterAsync()
	end
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Head")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Died:Once(function()
		task.wait(Config.RespawnSeconds)
		if player.Character == character then
			spawnCharacter(player)
		end
	end)
	task.wait() -- מחכים שהדמות תמוקם בנקודת ההתחלה
	applyState(player)
	if profiles[player] and profiles[player].jail > 0 then
		character:PivotTo(jailPoint(player).CFrame)
	end
end

------------------------------------------------------------------ מעצר
local function release(player)
	arrests[player] = nil
	applyState(player)
	Push:FireClient(player, "closeDocument")
end

local function sendToJail(player)
	local arrest = arrests[player]
	local data = profiles[player]
	if not arrest or not arrest.charge or not data then
		return
	end
	arrests[player] = nil
	data.jail = arrest.charge.Minutes * 60
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.Sit = false
	end
	applyState(player)
	Push:FireClient(player, "closeDocument")
	if player.Character then
		player.Character:PivotTo(jailPoint(player).CFrame)
	end
end

local function finishJail(player)
	profiles[player].jail = 0
	applyState(player)
	if player.Character then
		player.Character:PivotTo(Points.Release.CFrame)
	end
	notify(player, "השתחררת מהמעצר. סע בזהירות!")
end

------------------------------------------------------------------ רכבים
local function seatPlayer(player, seat)
	local humanoid = humanoidOf(player)
	if humanoid and isFree(player) and not seat.Occupant then
		seat:Sit(humanoid)
	end
end

local function setRider(character, riding)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = riding and "Riders" or "Default"
		end
	end
end

local function watchSeat(model, seat)
	local rider
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		if humanoid then
			rider = humanoid.Parent
			setRider(rider, true)
			return
		end
		local left = rider
		rider = nil
		if seat:IsA("VehicleSeat") then
			-- שהרכב יישאר עם הפנים לכיוון שבו עצרו אותו
			local _, yaw = model.Chassis.CFrame:ToOrientation()
			model.Chassis.Align.CFrame = CFrame.Angles(0, yaw, 0)
		end
		if left and model:GetAttribute("Car") then
			-- יוצאים מהניידת דרך הדלת ולא דרך הגג
			task.delay(0.05, function()
				local h = left.Parent and left:FindFirstChildOfClass("Humanoid")
				local root = left.Parent and left:FindFirstChild("HumanoidRootPart")
				if h and root and h.Health > 0 and not h.SeatPart and model.Parent and (root.Position - seat.Position).Magnitude < 10 then
					left:PivotTo(model.Chassis.CFrame * CFrame.new(seat:IsA("VehicleSeat") and -5.5 or 5.5, 2, 0))
				end
			end)
		end
		if left then
			task.delay(0.4, function()
				local h = left.Parent and left:FindFirstChildOfClass("Humanoid")
				if h and not h.SeatPart then
					setRider(left, false)
				end
			end)
		end
	end)
end

local function spawnVehicle(player, id, cframe)
	if vehicles[player] then
		vehicles[player]:Destroy()
	end
	local model = VehicleFolder[id]:Clone()
	model:SetAttribute("OwnerId", player.UserId)
	local _, yaw = cframe:ToOrientation()
	model:PivotTo(CFrame.new(cframe.Position) * CFrame.Angles(0, yaw, 0))
	model.Chassis.Align.CFrame = CFrame.Angles(0, yaw, 0)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
	model.Parent = ActiveVehicles
	watchSeat(model, model.DriverSeat)
	if model:FindFirstChild("PassengerSeat") then
		watchSeat(model, model.PassengerSeat)
	end
	vehicles[player] = model
	return model
end

local function findSpace(player, space): CFrame?
	local root = rootOf(player)
	if not root then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character }
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { player.Character }
	local _, yaw = root.CFrame:ToOrientation()
	local facing = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local ahead, side = space.Z / 2 + 5, space.X / 2 + 6
	for _, offset in { Vector3.new(0, 0, -ahead), Vector3.new(side, 0, 0), Vector3.new(-side, 0, 0), Vector3.new(0, 0, ahead) } do
		local spot = facing * CFrame.new(offset)
		local hit = workspace:Raycast(spot.Position + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), params)
		if hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > -1 then
			local ground = CFrame.new(hit.Position) * CFrame.Angles(0, yaw, 0)
			if #workspace:GetPartBoundsInBox(ground * CFrame.new(0, 3.2, 0), space, overlap) == 0 then
				return ground
			end
		end
	end
	return nil
end

------------------------------------------------------------------ קניות וכפתורים בעולם
local function buy(player, listName, catalog, id)
	local data, info = profiles[player], catalog[id]
	if not data or not info or info.PoliceOnly or not isFree(player) then
		return false
	end
	if table.find(data[listName], id) then
		notify(player, "כבר יש לך " .. info.Name, true)
		return false
	end
	if data.money < info.Price then
		notify(player, "חסרים לך ₪" .. (info.Price - data.money), true)
		return false
	end
	data.money -= info.Price
	table.insert(data[listName], id)
	publish(player)
	notify(player, "קנית: " .. info.Name)
	return true
end

PromptService.PromptTriggered:Connect(function(prompt, player)
	if not profiles[player] then
		return
	end
	local kind, id = prompt:GetAttribute("Kind"), prompt:GetAttribute("Item")
	if kind == "vehicle" then
		if buy(player, "vehicles", Config.Vehicles, id) then
			local pads = Points.VehiclePads:GetChildren()
			spawnVehicle(player, id, pads[player.UserId % #pads + 1].CFrame)
			notify(player, "הרכב מחכה לך בחניה ליד החנות")
		end
	elseif kind == "weapon" then
		if buy(player, "weapons", Config.Weapons, id) then
			giveTools(player)
		end
	elseif kind == "ride" then
		local model = prompt:FindFirstAncestorOfClass("Model")
		if model then
			local passenger = model:FindFirstChild("PassengerSeat")
			if model:GetAttribute("OwnerId") == player.UserId then
				seatPlayer(player, model.DriverSeat)
			elseif passenger then
				seatPlayer(player, passenger)
			else
				notify(player, "זה לא הרכב שלך", true)
			end
		end
	end
end)

------------------------------------------------------------------ בקשות מהלקוח
local function cleanName(player, text)
	if type(text) ~= "string" or #text > 80 then
		return nil, "שם לא תקין"
	end
	text = string.gsub(string.gsub(text, "%c", ""), "^%s*(.-)%s*$", "%1")
	local length = utf8.len(text)
	if not length or length < 2 or length > 14 then
		return nil, "כל שם צריך להיות בין 2 ל-14 אותיות"
	end
	local ok, filtered = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return nil, "לא הצלחנו לבדוק את השם, נסה שוב"
	end
	if filtered ~= text then
		return nil, "השם הזה לא מאושר ברובלוקס, בחר שם אחר"
	end
	return text
end

local function targetFrom(payload)
	local id = type(payload) == "table" and payload.userId
	return type(id) == "number" and Players:GetPlayerByUserId(id) or nil
end

local actions = {}

function actions.createId(player, payload)
	local data = profiles[player]
	if data.first or type(payload) ~= "table" then
		return { ok = false, message = "כבר יש לך תעודה" }
	end
	local first, problem = cleanName(player, payload.first)
	if not first then
		return { ok = false, message = problem }
	end
	local last, problem2 = cleanName(player, payload.last)
	if not last then
		return { ok = false, message = problem2 }
	end
	if data.first or profiles[player] ~= data then -- נשלח פעמיים בזמן הסינון, או שהשחקן יצא
		return { ok = false, message = "כבר יש לך תעודה" }
	end
	data.first, data.last = first, last
	data.idNumber = string.format("EL-%06d", math.random(0, 999999))
	data.issued = os.date("!%d/%m/%Y")
	publish(player)
	task.spawn(spawnCharacter, player)
	task.spawn(saveProfile, player)
	return { ok = true }
end

function actions.showCard(player, payload)
	local target = targetFrom(payload)
	local card = payload and payload.card
	if not target or target == player or (card ~= "id" and card ~= "license") then
		return { ok = false }
	end
	if not near(player, target, Config.CardRange) then
		return { ok = false, message = "השחקן רחוק מדי" }
	end
	Push:FireClient(target, "card", { userId = player.UserId, card = card })
	return { ok = true, message = "הראית את התעודה ל" .. fullName(target) }
end

function actions.spawnVehicle(player, payload)
	local data = profiles[player]
	local id = type(payload) == "table" and payload.id
	local info = type(id) == "string" and Config.Vehicles[id]
	if not info or not isFree(player) then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	local allowed = info.PoliceOnly and data.police or table.find(data.vehicles, id) ~= nil
	if not allowed then
		return { ok = false, message = "אין לך את הרכב הזה" }
	end
	if os.clock() - (lastSpawn[player] or -10) < 3 then
		return { ok = false, message = "חכה רגע" }
	end
	local humanoid = humanoidOf(player)
	if humanoid and humanoid.SeatPart then
		return { ok = false, message = "קודם רד מהרכב" }
	end
	local spot = findSpace(player, VehicleFolder[id]:GetAttribute("Space"))
	if not spot then
		return { ok = false, message = "אין פה מקום לרכב, זוז למקום פתוח" }
	end
	lastSpawn[player] = os.clock()
	spawnVehicle(player, id, spot)
	return { ok = true, message = info.Name .. " הגיע" }
end

function actions.setPolice(player, payload)
	local target = targetFrom(payload)
	if not isAdmin(player) or not target or not profiles[target] then
		return { ok = false, message = "אין הרשאה" }
	end
	profiles[target].police = payload.value == true
	if not profiles[target].police and vehicles[target] and Config.Vehicles[vehicles[target].Name].PoliceOnly then
		vehicles[target]:Destroy()
		vehicles[target] = nil
	end
	applyState(target)
	notify(target, payload.value == true and "מונית לשוטר! האזיקים אצלך למטה" or "אתה כבר לא שוטר")
	return { ok = true }
end

local weatherLeft = 0
local function setRain(on)
	workspace:SetAttribute("Rain", on)
	weatherLeft = on and Config.Rain.RainSeconds or Config.Rain.ClearSeconds
end
setRain(Config.Rain.StartWithRain)

function actions.setRain(player, payload)
	if not isAdmin(player) or type(payload) ~= "table" then
		return { ok = false, message = "אין הרשאה" }
	end
	setRain(payload.value == true)
	return { ok = true }
end

function actions.cuff(player, payload)
	local target = targetFrom(payload)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not profiles[player].police or not isFree(player) or not tool or tool:GetAttribute("Kind") ~= "cuffs" then
		return { ok = false, message = "רק שוטר עם אזיקים ביד יכול לעצור" }
	end
	if not target or target == player or not profiles[target] then
		return { ok = false, message = "לחץ על שחקן קרוב" }
	end
	if not near(player, target, Config.CuffRange) then
		return { ok = false, message = "השחקן רחוק מדי" }
	end
	if profiles[target].police then
		return { ok = false, message = "אי אפשר לעצור שוטר" }
	end
	local current = arrests[target]
	if current then
		if current.officer ~= player then
			return { ok = false, message = "שוטר אחר מטפל בו" }
		end
		return { ok = not current.charge, message = current.charge and "ממתינים לחתימה שלו" or nil }
	end
	if not isFree(target) then
		return { ok = false, message = "אי אפשר לעצור אותו עכשיו" }
	end
	local humanoid = humanoidOf(target)
	if humanoid then
		humanoid.Sit = false
	end
	arrests[target] = { officer = player, at = os.clock() }
	applyState(target)
	notify(target, "נאזקת על ידי " .. fullName(player), true)
	return { ok = true }
end

function actions.uncuff(player, payload)
	local target = targetFrom(payload)
	local arrest = target and arrests[target]
	if not arrest or arrest.officer ~= player then
		return { ok = false }
	end
	release(target)
	notify(target, "השוטר שחרר אותך")
	return { ok = true, message = "שוחרר" }
end

function actions.sendDocument(player, payload)
	local target = targetFrom(payload)
	local arrest = target and arrests[target]
	local charge = type(payload) == "table" and Config.Charges[payload.charge]
	if not arrest or arrest.officer ~= player or arrest.charge or not charge or not profiles[player].police then
		return { ok = false, message = "אי אפשר לשלוח מסמך" }
	end
	arrest.charge = charge
	arrest.at = os.clock()
	Push:FireClient(target, "document", {
		name = fullName(target),
		idNumber = target:GetAttribute("IdNumber"),
		officer = fullName(player),
		charge = charge.Text,
		minutes = charge.Minutes,
		seconds = Config.SignSeconds,
	})
	return { ok = true, message = "המסמך נשלח לחתימה" }
end

function actions.sign(player)
	local arrest = arrests[player]
	if not arrest or not arrest.charge then
		return { ok = false }
	end
	if arrest.officer.Parent then
		notify(arrest.officer, fullName(player) .. " חתם על המסמך והועבר לתא")
	end
	sendToJail(player)
	return { ok = true }
end

Request.OnServerInvoke = function(player, action, payload)
	local handler = type(action) == "string" and actions[action]
	if not handler or not profiles[player] then
		return { ok = false }
	end
	requestCount[player] = (requestCount[player] or 0) + 1
	if requestCount[player] > 15 then -- מתאפס כל שנייה
		return { ok = false, message = "לאט לאט" }
	end
	return handler(player, payload)
end

------------------------------------------------------------------ ירי
local function humanoidFromPart(part): Humanoid?
	local node = part
	while node and node ~= workspace do
		if node:IsA("Model") then
			local humanoid = node:FindFirstChildOfClass("Humanoid")
			if humanoid then
				return humanoid
			end
		end
		node = node.Parent
	end
	return nil
end

local function reload(tool, weapon)
	if weapon.Melee or tool:GetAttribute("Reloading") or tool:GetAttribute("Ammo") == weapon.Mag then
		return
	end
	tool:SetAttribute("Reloading", true)
	task.delay(weapon.Reload, function()
		tool:SetAttribute("Ammo", weapon.Mag)
		tool:SetAttribute("Reloading", false)
	end)
end

Shoot.OnServerEvent:Connect(function(player, aim)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("Weapon")
	local weapon = id and Config.Weapons[id]
	local head = character and character:FindFirstChild("Head")
	if not weapon or not head or not isFree(player) then
		return
	end
	if aim == "reload" then
		reload(tool, weapon)
		return
	end
	if typeof(aim) ~= "Vector3" or aim ~= aim or aim.Magnitude > 1e5 then
		return
	end
	local now = os.clock()
	if now - (lastShot[player] or 0) < weapon.Rate * 0.85 or tool:GetAttribute("Reloading") then
		return
	end
	local delta = aim - head.Position
	if delta.Magnitude < 0.05 then
		return
	end
	if not weapon.Melee then
		local ammo = tool:GetAttribute("Ammo") or 0
		if ammo <= 0 then
			reload(tool, weapon)
			return
		end
		tool:SetAttribute("Ammo", ammo - 1)
	end
	lastShot[player] = now

	local victim: Humanoid?
	if weapon.Melee then
		local look = character.HumanoidRootPart.CFrame.LookVector
		local best = weapon.Range
		for _, other in Players:GetPlayers() do
			local root = other ~= player and rootOf(other)
			if root then
				local offset = root.Position - head.Position
				if offset.Magnitude < best and offset.Unit:Dot(look) > 0.3 then
					best, victim = offset.Magnitude, humanoidOf(other)
				end
			end
		end
		Effect:FireAllClients("swing", tool)
	else
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, vehicles[player] }
		local reach = delta.Unit * weapon.Range
		local hit = workspace:Raycast(head.Position, reach, params)
		victim = hit and humanoidFromPart(hit.Instance)
		Effect:FireAllClients("shot", tool, hit and hit.Position or head.Position + reach)
	end
	if victim and victim.Health > 0 then
		local target = Players:GetPlayerFromCharacter(victim.Parent)
		if target and (arrests[target] or (profiles[target] and profiles[target].jail > 0)) then
			return -- לא פוגעים במי שאזוק או בתא
		end
		victim:TakeDamage(weapon.Damage)
		Push:FireClient(player, "hit")
		if target and victim.Health <= 0 then
			notify(player, "הרגת את " .. fullName(target))
			notify(target, fullName(player) .. " הרג אותך", true)
		end
	end
end)

------------------------------------------------------------------ כניסה ויציאה
local function onPlayer(player)
	if profiles[player] or player:GetAttribute("Loading") then
		return
	end
	player:SetAttribute("Loading", true)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "כסף"
	money.Parent = stats
	stats.Parent = player

	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	local data, loaded = loadProfile(player)
	if player.Parent ~= Players then
		return
	end
	player:SetAttribute("IsAdmin", computeAdmin(player))
	profiles[player], canSave[player] = data, loaded
	publish(player)
	player:SetAttribute("NeedId", data.first == nil)
	player:SetAttribute("Ready", true)
	if store and not loaded then
		notify(player, "השמירה לא זמינה כרגע, ההתקדמות לא תישמר", true)
	end
	if data.first then
		spawnCharacter(player)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	local arrest, data = arrests[player], profiles[player]
	if arrest and arrest.charge and data then
		data.jail = arrest.charge.Minutes * 60 -- יציאה באמצע מעצר לא עוזרת
	end
	if vehicles[player] then
		vehicles[player]:Destroy()
	end
	saveProfile(player)
	for _, map in { profiles, canSave, arrests, vehicles, lastSpawn, lastShot, requestCount } do
		map[player] = nil
	end
end)

game:BindToClose(function()
	local waiting = 0
	for player in profiles do
		waiting += 1
		task.spawn(function()
			saveProfile(player)
			waiting -= 1
		end)
	end
	local start = os.clock()
	while waiting > 0 and os.clock() - start < 20 do
		task.wait(0.1)
	end
end)

------------------------------------------------------------------ שעון המשחק (פעם בשנייה)
local function tick1(second)
	table.clear(requestCount)
	weatherLeft -= 1
	if weatherLeft <= 0 then
		setRain(not workspace:GetAttribute("Rain"))
	end
	for player, data in profiles do
		if data.jail > 0 and player.Character then
			data.jail -= 1
			if data.jail <= 0 then
				finishJail(player)
			else
				player:SetAttribute("Jail", data.jail)
				local root = rootOf(player)
				if root and (root.Position - jailPoint(player).Position).Magnitude > 14 then
					player.Character:PivotTo(jailPoint(player).CFrame)
				end
			end
		end
		if data.first and second % Config.PaycheckEvery == 0 then
			data.money += data.police and Config.PolicePaycheck or Config.Paycheck
			publish(player)
		end
	end
	for player, arrest in table.clone(arrests) do
		if os.clock() - arrest.at > Config.SignSeconds then
			if arrest.charge then
				sendToJail(player)
			else
				release(player)
			end
		end
	end
	for player, model in table.clone(vehicles) do
		if not model.Parent or not model.PrimaryPart or model:GetPivot().Position.Y < -5 then
			model:Destroy()
			vehicles[player] = nil
		end
	end
	if second % 120 == 0 then
		for player in table.clone(profiles) do
			task.spawn(saveProfile, player)
		end
	end
end

local second = 0
while true do
	task.wait(1)
	second += 1
	local ok, err = pcall(tick1, second)
	if not ok then
		warn("[אילת] שגיאה בשעון המשחק:", err)
	end
end
