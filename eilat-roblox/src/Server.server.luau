-- אילת: כל הלוגיקה של השרת. הלקוח רק מבקש, השרת מחליט.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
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
local lastMessage, lastReport, lastSave = {}, {}, {}
local lastFine, lastCrime = {}, {}
local dirty = {} -- [player] = true כשקרה משהו חשוב שצריך לשמור בקרוב
local giftTries = {} -- [player] = { count, at }
local games -- המשחקים והעבודות (Games), נטען למטה
local restored = {} -- [player] = true אחרי שהוחזר למקום שבו עצר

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
	-- הים ממשיך עד האופק, מעבר לגבול המשחק
	workspace.Terrain:FillBlock(CFrame.new(0, -9, 1000), Vector3.new(2000, 14, 880), Enum.Material.Water)
	workspace.Terrain.WaterColor = Color3.fromRGB(12, 104, 132)
	workspace.Terrain.WaterTransparency = 0.7
	workspace.Terrain.WaterReflectance = 1
	workspace.Terrain.WaterWaveSize = 0.18
	workspace.Terrain.WaterWaveSpeed = 9

	-- הרים חלקים מ-Terrain. אם משהו נכשל נשארים ההרים הפשוטים שבקובץ
	task.spawn(function()
		local done, problem = pcall(function()
			(require :: any)(ServerScriptService:WaitForChild("Land")).build(workspace.Terrain, task.wait)
		end)
		local hills = Map:FindFirstChild("Hills")
		if done and hills then
			hills:Destroy()
		elseif not done then
			warn("[אילת] בניית ההרים נכשלה, נשארים עם ההרים הפשוטים: " .. tostring(problem))
		end
	end)

	-- מחירים ושמות על השלטים והכפתורים מגיעים תמיד מ-Config
	for _, item in Map:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			local kind, id = item:GetAttribute("Kind"), item:GetAttribute("Item")
			local info = (kind == "vehicle" and Config.Vehicles[id]) or (kind == "weapon" and Config.Weapons[id])
				or (kind == "item" and Config.Items[id]) or (kind == "food" and Config.Foods[id])
			if info then
				item.ObjectText = info.Name
				item.ActionText = "קנייה: ₪" .. info.Price
				local label = (item.Parent :: Instance):FindFirstChild("PriceLabel", true)
				if label and label:IsA("TextLabel") then
					label.Text = info.Name .. "\n₪" .. info.Price
						.. (kind == "weapon" and "\nנזק " .. info.Damage * (info.Pellets or 1) .. (info.Mag and " · " .. info.Mag .. " כדורים" or "") or "")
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
	return {
		money = Config.StartMoney, vehicles = {}, weapons = {}, police = false, jail = 0,
		ammo = {}, inbox = {}, log = {}, wallpaper = 1, upgrades = {}, record = {}, settings = {}, skins = {}, -- skins: סקינים שנקנו, skin: מה על הדמות
		items = {}, worn = {}, bag = {}, rockets = 0, -- פריטים מהחנות, מה לובשים, ירקות בשק, זיקוקים
		-- at = המקום והבריאות, car = הרכב שהיה בחוץ
	}
end

-- כל כניסה מקבלת מפתח משלה. רק מי שמחזיק במפתח יכול לכתוב, כך שמעבר בין שרתים לא דורס נתונים
local serverId = game.JobId .. "-" .. math.random(1, 1e9)
local tokens, tokenCount = {}, 0
local LOCK_SECONDS = 300

local function loadProfile(player)
	local data = newProfile()
	if not store then
		return data, false
	end
	tokenCount += 1
	local token = serverId .. ":" .. tokenCount
	tokens[player] = token
	local errors, waits = 0, 0
	while errors < 3 do
		local blocked = false
		local ok, saved = pcall(function()
			return store:UpdateAsync("p_" .. player.UserId, function(old)
				old = type(old) == "table" and old or {}
				local lock = old.lock
				-- השרת הקודם עוד לא סיים לשמור: מחכים לו עד 24 שניות
				blocked = lock ~= nil and lock.id ~= token and os.time() - lock.at < LOCK_SECONDS and waits < 8
				if blocked then
					return nil
				end
				old.lock = { id = token, at = os.time() }
				return old
			end)
		end)
		if not ok then
			errors += 1
			task.wait(errors)
		elseif blocked then
			waits += 1
			task.wait(3)
		else
			for key, value in saved do
				data[key] = value
			end
			data.lock = nil
			return data, true
		end
	end
	return data, false -- הטעינה נכשלה: משחקים בלי לשמור, כדי לא למחוק התקדמות
end

-- final: שמירה אחרונה ביציאה, שגם משחררת את המפתח
local function writeProfile(player, data, final): boolean
	local token = tokens[player]
	if not store or not token then
		return false
	end
	for attempt = 1, final and 4 or 1 do
		local stolen = false
		local ok, err = pcall(function()
			store:UpdateAsync("p_" .. player.UserId, function(old)
				stolen = type(old) ~= "table" or old.lock == nil or old.lock.id ~= token
				if stolen then
					return nil
				end
				local copy = table.clone(data)
				copy.lock = not final and { id = token, at = os.time() } or nil
				return copy
			end)
		end)
		if ok then
			if stolen then
				canSave[player] = nil
				warn("[אילת] השחקן כבר נטען בשרת אחר, מפסיקים לשמור כאן:", player.Name)
			end
			return not stolen
		end
		warn("[אילת] שמירה נכשלה:", player.Name, err)
		if final then
			task.wait(attempt)
		end
	end
	return false
end

local saving = {}
local function saveProfile(player): boolean
	local data = profiles[player]
	if not data or not canSave[player] or saving[player] then
		return false
	end
	saving[player], dirty[player], lastSave[player] = true, nil, os.clock()
	local ok = writeProfile(player, data, false)
	saving[player] = nil
	if profiles[player] then
		if ok then
			player:SetAttribute("SavedAt", os.time())
		else
			dirty[player] = true
		end
	end
	return ok
end

local function addTo(list, entry, limit)
	table.insert(list, entry)
	while #list > limit do
		table.remove(list, 1)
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
	return table.find(Config.Admins, player.UserId) ~= nil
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
	return data ~= nil and data.jail <= 0 and not arrests[player] and not player:GetAttribute("Frozen") and humanoid ~= nil and humanoid.Health > 0
end

local function near(a, b, range)
	local ra, rb = rootOf(a), rootOf(b)
	return ra ~= nil and rb ~= nil and (ra.Position - rb.Position).Magnitude <= range
end

-- השדרוגים של רכב כטקסט קצר: מנוע,האצה,בלמים,צמיגים,צבע,תאורה
local function upgradeText(data, id)
	local owned = data.upgrades[id] or {}
	local list = {}
	for _, kind in Config.Upgrades.Order do
		table.insert(list, owned[kind] or 0)
	end
	table.insert(list, owned.paint or 0)
	table.insert(list, owned.glow or 0)
	return table.concat(list, ",")
end

-- מעתיק את מצב השחקן ל-Attributes, ומשם הלקוח קורא
-- קוד המתנה מחושב ממספר השחקן, לכן לכל שחקן קוד אחר והוא לא עובד אצל אף אחד אחר
local Codes = (require :: any)(ServerScriptService:WaitForChild("Codes"))
local giftCodes = {}
local function giftCode(player): string
	local key = ServerScriptService:WaitForChild("CodeKey").Value
	giftCodes[player] = giftCodes[player] or Codes.make(key ~= "" and key or "eilat-city", player.UserId)
	return giftCodes[player]
end

local function publish(player)
	local data = profiles[player]
	if not data then
		return
	end
	player:SetAttribute("Money", data.money)
	player:SetAttribute("Vehicles", table.concat(data.vehicles, ","))
	player:SetAttribute("Weapons", table.concat(data.weapons, ","))
	for _, id in data.vehicles do
		player:SetAttribute("Up_" .. id, upgradeText(data, id))
	end
	player:SetAttribute("Items", table.concat(data.items, ","))
	player:SetAttribute("Worn", table.concat(data.worn, ","))
	player:SetAttribute("Skins", table.concat(data.skins, ","))
	player:SetAttribute("Skin", data.skin or "")
	player:SetAttribute("Rockets", data.rockets)
	player:SetAttribute("Gift", data.gift == true)
	player:SetAttribute("GiftCode", data.gift and "" or giftCode(player))
	local carried = 0
	for _, amount in data.bag do
		carried += amount
	end
	player:SetAttribute("Bag", carried)
	player:SetAttribute("IsPolice", data.police)
	player:SetAttribute("Jail", data.jail)
	player:SetAttribute("Cuffed", arrests[player] ~= nil)
	player:SetAttribute("Wallpaper", data.wallpaper)
	for _, item in Config.Settings do
		player:SetAttribute("Set_" .. item.Key, item.Options[data.settings[item.Key]] and data.settings[item.Key] or item.Default)
	end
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
		table.insert(names, "Phone")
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
				tool:SetAttribute("Ammo", weapon.Mag and (data.ammo[name] or weapon.Mag) or 0)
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

local wearUniform -- מוגדר למטה

---- קסדה
-- כשיש קסדה מסתירים כובע, שיער ואביזרי פנים כדי שלא יבלטו החוצה, ומחזירים כשמורידים
local function hideHeadwear(character, hidden)
	local parts = {}
	for _, item in character:GetChildren() do
		if item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			if handle then
				for _, spot in { "HatAttachment", "HairAttachment", "FaceFrontAttachment", "FaceCenterAttachment" } do
					if handle:FindFirstChild(spot) then
						table.insert(parts, handle)
						break
					end
				end
			end
		end
	end
	local gear = character:FindFirstChild("RoleGear")
	for _, part in gear and gear:GetChildren() or {} do
		if part:GetAttribute("Limb") == "Head" then
			table.insert(parts, part)
		end
	end
	for _, part in parts do
		if hidden and part:GetAttribute("Shown") == nil then
			part:SetAttribute("Shown", part.Transparency)
			part.Transparency = 1
		elseif not hidden and part:GetAttribute("Shown") ~= nil then
			part.Transparency = part:GetAttribute("Shown")
			part:SetAttribute("Shown", nil)
		end
	end
end

local function rgb(hex)
	return Color3.fromRGB(hex // 65536, hex // 256 % 256, hex % 256)
end

-- model: הרכב שרוכבים עליו (קובע את הצבע), או nil
local function setHelmet(player, on, model)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return false
	end
	local old = character:FindFirstChild("Helmet")
	if old then
		old:Destroy()
	end
	player:SetAttribute("Helmet", on)
	if on then
		local colors = Config.Helmet.Colors
		local pair = model and colors[model.Name] or profiles[player] and profiles[player].police and colors.police or colors.default
		local tune = string.split(model and model:GetAttribute("Tune") or "", ",")
		local paint = Config.Upgrades.Colors[tonumber(tune[5]) or 0]
		local helmet = ServerStorage.Helmet:Clone()
		local scale = math.clamp(math.max(head.Size.X, head.Size.Y, head.Size.Z) / 1.2, 0.8, 1.6)
		for _, part in helmet:GetChildren() do
			local offset = part.CFrame
			part.Size *= scale
			weldTo(part, head, offset - offset.Position + offset.Position * scale)
			part.CanTouch = false
			if part.Name == "Paint" then
				part.Color = rgb(paint and paint.Hex or pair[1])
			elseif part.Name == "Accent" then
				part.Color = rgb(pair[2])
			end
		end
		helmet.Parent = character
	end
	hideHeadwear(character, on)
	return true
end

---- מדים ודמויות מוכנות: מסתירים את האיברים, מלבישים גוף מצויר במקומם, ומחזירים הכול כשמורידים
-- { איבר ב-R15, איבר ב-R6, מרכז וגובה החלק בתוך האיבר של R6 }
local LIMBS = {
	{ "Head", "Head", 0, 1 },
	{ "UpperTorso", "Torso", 0.1, 0.8 },
	{ "LowerTorso", "Torso", -0.4, 0.2 },
}
for _, side in { "Left", "Right" } do
	for _, limb in {
		{ "UpperArm", " Arm", 0.21, 0.58 }, { "LowerArm", " Arm", -0.2, 0.52 }, { "Hand", " Arm", -0.42, 0.15 },
		{ "UpperLeg", " Leg", 0.2, 0.6 }, { "LowerLeg", " Leg", -0.2, 0.6 }, { "Foot", " Leg", -0.43, 0.15 },
	} do
		table.insert(LIMBS, { side .. limb[1], side .. limb[2], limb[3], limb[4] })
	end
end
local LIMB_SIZE = { -- המידות שבהן המדים צוירו (build/parts.luau)
	Head = Vector3.new(1.2, 1.2, 1.2), UpperTorso = Vector3.new(2, 1.6, 1), LowerTorso = Vector3.new(2, 0.4, 1), UpperArm = Vector3.new(1, 1.17, 1),
	LowerArm = Vector3.new(1, 1.05, 1), Hand = Vector3.new(1, 0.3, 1), UpperLeg = Vector3.new(1, 1.22, 1), LowerLeg = Vector3.new(1, 1.19, 1), Foot = Vector3.new(1, 0.3, 1),
}
local civil = setmetatable({}, { __mode = "k" }) -- [character] = { items, looks }
local KEEP = { "HairAttachment", "FaceFrontAttachment", "FaceCenterAttachment" }

local function isClothing(item)
	if item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then
		return true
	elseif not item:IsA("Accessory") then
		return false
	end
	local handle = item:FindFirstChild("Handle") -- משאירים רק שיער ואביזרי פנים
	for _, spot in KEEP do
		if handle and handle:FindFirstChild(spot) then
			return false
		end
	end
	return true
end

-- look: תיקיית החלקים של הגוף, או nil כדי להחזיר את הבגדים
function wearUniform(character, gear, look)
	local own = civil[character]
	if not look then
		if own then
			civil[character] = nil
			for part, before in own.hidden do
				part.Transparency = before
			end
			for _, item in own.items do
				item.Parent = character
			end
		end
		return
	end
	if not own then
		own = { items = {}, hidden = {} }
		civil[character] = own
	end
	for _, item in character:GetChildren() do
		if isClothing(item) then
			item.Parent = nil
			table.insert(own.items, item)
		end
	end
	local r6 = character:FindFirstChild("Torso") ~= nil
	local spots = {}
	for _, limb in LIMBS do
		local part = character:FindFirstChild(r6 and limb[2] or limb[1])
		if part then
			local size, middle = part.Size, CFrame.new()
			if r6 and limb[1] ~= "Head" then
				middle = CFrame.new(0, size.Y * limb[3], 0)
				size = Vector3.new(size.X, size.Y * limb[4], size.Z)
			end
			spots[limb[1]] = { part = part, size = size, middle = middle }
			if limb[1] ~= "Head" and own.hidden[part] == nil then
				own.hidden[part] = part.Transparency
				part.Transparency = 1
			end
		end
	end
	for _, template in look:GetChildren() do
		local name = template:GetAttribute("Limb")
		local spot = spots[name]
		if spot then
			local part, offset = template:Clone(), template.CFrame
			local drawn = LIMB_SIZE[name] or LIMB_SIZE[string.gsub(string.gsub(name, "^Left", ""), "^Right", "")]
			local grow = spot.size / drawn
			if template:GetAttribute("Skin") then
				part.Color = spot.part.Color
			end
			if name == "Head" then -- הכובע נשאר עגול
				local g = math.clamp(math.max(spot.size.X, spot.size.Y, spot.size.Z) / 1.2, 0.8, 1.6)
				grow = Vector3.new(g, g, g)
			end
			local x, y, z = (offset.RightVector * grow).Magnitude, (offset.UpVector * grow).Magnitude, (offset.LookVector * grow).Magnitude
			if part.Shape == Enum.PartType.Cylinder then -- רובלוקס מצייר גליל לפי הצד הקטן, ואז נשאר חור
				y = math.max(y, z)
				z = y
			elseif part.Shape == Enum.PartType.Ball then
				x = math.max(x, y, z)
				y, z = x, x
			end
			part.Size *= Vector3.new(x, y, z)
			weldTo(part, spot.part, spot.middle * (offset - offset.Position + offset.Position * grow))
			part.CanTouch = false
			part.Parent = gear
		end
	end
end

-- פריט מהחנות: אותם חלקים שהבובה לובשת, בגודל של הדמות
local function wearItem(character, gear, id, police)
	local look = ServerStorage.Wear:FindFirstChild(id)
	if not look or police and Config.Items[id].Slot == "head" then -- לשוטר כבר יש כובע
		return
	end
	for _, template in look:GetChildren() do
		local name = template:GetAttribute("Limb")
		local limb = character:FindFirstChild(name) or name ~= "Head" and character:FindFirstChild("Torso")
		if limb then
			local grow = name == "Head" and Vector3.new(1, 1, 1) * math.clamp(math.max(limb.Size.X, limb.Size.Y, limb.Size.Z) / 1.2, 0.8, 1.6)
				or Vector3.new(1, 1, 1) * math.clamp(limb.Size.X / 2, 0.7, 1.4)
			local part, offset = template:Clone(), template.CFrame
			part.Size *= grow.X
			weldTo(part, limb, offset - offset.Position + offset.Position * grow)
			part.CanTouch = false
			part.Parent = gear
		end
	end
	if id == "trail" then
		local root = character:FindFirstChild("HumanoidRootPart")
		local top, low = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, low.Position = Vector3.new(0, 0.8, 0.4), Vector3.new(0, -1.6, 0.4)
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission = top, low, 0.7, 0.8
		trail.Color = ColorSequence.new(rgb(0x26d9ff), rgb(0xff3f8e))
		trail.Transparency = NumberSequence.new(0.2, 1)
		for _, old in root and root:GetChildren() or {} do
			if old.Name == "TrailEnd" then
				old:Destroy()
			end
		end
		top.Name, low.Name = "TrailEnd", "TrailEnd"
		top.Parent, low.Parent = root, root
		trail.Parent = gear
	end
end

---- סקין לדמות: צובע את האיברים ומסתיר את הבגדים, ומחזיר הכול כשמורידים
local skinned = setmetatable({}, { __mode = "k" }) -- [character] = { items, looks, extra }
local function takeSkin(character)
	local own = skinned[character]
	if not own then
		return
	end
	skinned[character] = nil
	for part, look in own.looks do
		part.Color, part.Material, part.Reflectance = look.color, look.material, look.shine
		if look.texture then
			part.TextureID = look.texture
		end
	end
	for _, item in own.items do
		item.Parent = character
	end
	for _, item in own.extra do
		item:Destroy()
	end
end
local function putSkin(character, info)
	local own = { items = {}, looks = {}, extra = {} }
	skinned[character] = own
	for _, item in character:GetChildren() do
		if item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then
			table.insert(own.items, item)
			item.Parent = nil
		end
	end
	for _, limb in LIMBS do
		for n, name in { limb[1], limb[2] } do
			local part = name ~= "Head" and character:FindFirstChild(name)
			if part and not own.looks[part] then
				local mesh = part:IsA("MeshPart")
				own.looks[part] = { color = part.Color, material = part.Material, shine = part.Reflectance, texture = mesh and part.TextureID or nil }
				local low = string.find(name, "Lower") or string.find(name, "Hand") or string.find(name, "Foot")
				local shade = n == 2 and (string.find(name, "Leg") and 2 or 1) or string.find(name, "Foot") and 3 or low and 2 or 1
				part.Color = rgb(info.Colors[(shade - 1) % #info.Colors + 1])
				part.Material = Enum.Material[info.Material]
				part.Reflectance = info.Shine or 0
				if mesh then
					part.TextureID = ""
				end
			end
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and info.Spark then
		local spark = Instance.new("ParticleEmitter")
		spark.Name, spark.Texture = "SkinSpark", "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color, spark.LightEmission, spark.Rate = ColorSequence.new(rgb(info.Spark)), 1, 9
		spark.Size, spark.Lifetime, spark.Speed = NumberSequence.new(0.28, 0), NumberRange.new(0.6, 1.2), NumberRange.new(0.3, 1.2)
		spark.SpreadAngle = Vector2.new(180, 180)
		spark.Parent = root
		table.insert(own.extra, spark)
	end
	if root and info.Light then
		local light = Instance.new("PointLight")
		light.Name, light.Color, light.Range, light.Brightness = "SkinLight", rgb(info.Light), 9, 1.4
		light.Parent = root
		table.insert(own.extra, light)
	end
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

	gear.Parent = character
	takeSkin(character) -- קודם מחזירים את המקור, כדי שהמדים ישמרו את הבגדים האמיתיים
	local skin = not data.police and Config.Skins[data.skin] or nil
	wearUniform(character, gear, data.police and ServerStorage.PoliceUniform or skin and skin.Outfit and ReplicatedStorage.Outfits[data.skin])
	if skin and not skin.Outfit then
		putSkin(character, Config.Skins[data.skin])
	end
	for _, id in data.worn do
		wearItem(character, gear, id, data.police)
	end
	hideHeadwear(character, character:FindFirstChild("Helmet") ~= nil)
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
	local still = cuffed or player:GetAttribute("Frozen") == true
	humanoid.WalkSpeed = still and 0 or player:GetAttribute("Boost") and Config.AdminSpeed or 16
	humanoid.JumpHeight = still and 0 or 7.2
	giveTools(player)
	dress(player)
end

------------------------------------------------------------------ דמות
local restorePlace -- מוגדר אחרי הרכבים

-- נקרא כל שנייה: איפה השחקן, מה מצבו ואיזה רכב נמצא בחוץ
local function recordState(player)
	local data, root, humanoid = profiles[player], rootOf(player), humanoidOf(player)
	if not data or not root or not humanoid or humanoid.Health <= 0 or not restored[player] then
		return
	end
	local model = vehicles[player]
	data.car = nil
	if model and model.Parent and model.PrimaryPart then
		local pivot = model:GetPivot()
		local _, yaw = pivot:ToOrientation()
		data.car = { id = model.Name, x = pivot.Position.X, y = pivot.Position.Y, z = pivot.Position.Z, yaw = yaw }
	end
	if data.jail > 0 or arrests[player] then
		data.at = nil
	elseif root.Position.Y > -1 then
		local _, yaw = root.CFrame:ToOrientation()
		data.at = {
			x = root.Position.X, y = root.Position.Y, z = root.Position.Z, yaw = yaw, health = humanoid.Health,
			driving = model ~= nil and model:FindFirstChild("DriverSeat") ~= nil and model.DriverSeat.Occupant == humanoid,
		}
	end
end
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
	player:SetAttribute("Helmet", false)
	humanoid.Died:Once(function()
		local data = profiles[player]
		if data then
			data.at, data.ammo = nil, {}
		end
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
	if not restored[player] and profiles[player] then
		restorePlace(player, character)
		restored[player] = true
	end
end

------------------------------------------------------------------ קריאות למשטרה
local calls, callCount = {}, 0

-- שולח לכל השוטרים את הרשימה. new = מספר הקריאה שרק נפתחה, כדי שיקפוץ באנר
local function callList()
	local list = {}
	for i, call in calls do
		local units = {}
		for officer in call.units do
			table.insert(units, officer.UserId)
		end
		list[i] = { id = call.id, text = call.text, by = call.by, x = call.x, z = call.z, at = call.at, units = units }
	end
	return list
end
local function pushCalls(new, except)
	local list = callList()
	for player, data in profiles do
		if data.police then
			Push:FireClient(player, "calls", { list = list, new = player ~= except and new or nil })
		end
	end
end
local function officersOnline(except)
	local count = 0
	for player, data in profiles do
		if data.police and player ~= except then
			count += 1
		end
	end
	return count
end
-- loud: גם מי שדיווח מקבל התראה, אם הוא שוטר
local function addCall(text, by, position, caller, loud)
	callCount += 1
	table.insert(calls, { id = callCount, text = text, by = by, x = position.X, z = position.Z, at = workspace:GetServerTimeNow(), caller = caller, units = {} })
	while #calls > Config.Calls.Max do
		table.remove(calls, 1)
	end
	pushCalls(callCount, not loud and caller or nil)
end
-- ירי או פגיעה באדם: עוברי אורח מתקשרים למשטרה
local function crime(player, text, urgent)
	local root, last = rootOf(player), lastCrime[player]
	if not root or profiles[player].police or (last and os.clock() - last.at < Config.Calls.AutoEvery and not (urgent and not last.urgent)) then
		return
	end
	lastCrime[player] = { at = os.clock(), urgent = urgent }
	addCall(text, "עוברי אורח", root.Position)
end
local function leaveCalls(player) -- שוטר שיצא או הפסיק להיות שוטר
	local changed = false
	for _, call in calls do
		if call.units[player] then
			call.units[player], changed = nil, true
		end
		if call.caller == player then
			call.caller = nil
		end
	end
	if changed then
		pushCalls()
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
	if arrest.charge.Text then
		addTo(data.record, { text = "מעצר: " .. arrest.charge.Text, minutes = arrest.charge.Minutes, at = os.time() }, 20)
	end
	dirty[player] = true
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
	dirty[player] = true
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
			local owner = Players:GetPlayerFromCharacter(rider)
			if owner and Config.Helmet.Auto and not model:GetAttribute("Car") then
				setHelmet(owner, true, model)
			end
			return
		end
		local left = rider
		rider = nil
		if seat:IsA("VehicleSeat") then
			-- שהרכב יישאר עם הפנים לכיוון שבו עצרו אותו
			local _, yaw = model.Chassis.CFrame:ToOrientation()
			model.Chassis.Align.CFrame = CFrame.Angles(0, yaw, 0)
			model:SetAttribute("Siren", false)
			model:SetAttribute("Horn", false)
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
					local owner = Players:GetPlayerFromCharacter(left)
					if owner and owner:GetAttribute("Helmet") and not model:GetAttribute("Car") then
						setHelmet(owner, false)
					end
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
	if profiles[player] then
		model:SetAttribute("Tune", upgradeText(profiles[player], id))
		model:SetAttribute("Springs", player:GetAttribute("Set_springs"))
	end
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

local function mayDrive(data, id)
	local info = Config.Vehicles[id]
	return info ~= nil and ((info.PoliceOnly and data.police) or table.find(data.vehicles, id) ~= nil)
end

local function isClear(cframe, size, character)
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { character }
	for _, part in workspace:GetPartBoundsInBox(cframe, size, overlap) do
		if part.CanCollide then
			return false
		end
	end
	return true
end

-- חוזרים למשחק: אותו מקום, אותה בריאות ואותו רכב
function restorePlace(player, character)
	local data = profiles[player]
	local at, car = data.at, data.car
	local model
	if car and data.jail <= 0 and mayDrive(data, car.id) then
		local spot = CFrame.new(car.x, car.y, car.z) * CFrame.Angles(0, car.yaw, 0)
		if isClear(spot * CFrame.new(0, 3.4, 0), VehicleFolder[car.id]:GetAttribute("Space"), character) then
			model = spawnVehicle(player, car.id, spot)
		end
	end
	if not at or data.jail > 0 then
		return
	end
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.Health = math.clamp(at.health, 1, humanoid.MaxHealth or 100)
	end
	if at.driving then
		if model then
			character:PivotTo(model:GetPivot() * CFrame.new(-5, 3.2, 0))
			seatPlayer(player, model.DriverSeat)
		end
		return
	end
	local spot = CFrame.new(at.x, at.y + 0.2, at.z) * CFrame.Angles(0, at.yaw, 0)
	if isClear(spot, Vector3.new(2, 3.4, 2), character) then
		character:PivotTo(spot)
	end
end

------------------------------------------------------------------ קניות וכפתורים בעולם
-- לובש פריט, או מוריד אותו אם הוא כבר עליו. פריט אחד בכל מקום בגוף
local function wear(player, id)
	local data = profiles[player]
	local at = table.find(data.worn, id)
	if at then
		table.remove(data.worn, at)
	else
		for i = #data.worn, 1, -1 do
			local other = Config.Items[data.worn[i]]
			if not other or other.Slot == Config.Items[id].Slot then
				table.remove(data.worn, i)
			end
		end
		table.insert(data.worn, id)
	end
	dirty[player] = true
	publish(player)
	dress(player)
end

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
	addTo(data.log, { text = info.Name, amount = -info.Price, at = os.time() }, 20)
	dirty[player] = true
	table.insert(data[listName], id)
	publish(player)
	notify(player, "קנית: " .. info.Name)
	return true
end

PromptService.PromptTriggered:Connect(function(prompt, player)
	if not profiles[player] or not prompt.Enabled then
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
			if not Config.Weapons[id].Melee then
				notify(player, "קליק ימני מכוון · R טוען · Shift רץ")
			end
		end
	elseif kind == "item" then
		if id == "fireworks" then
			games.buyRockets(player)
		elseif buy(player, "items", Config.Items, id) then
			wear(player, id)
			notify(player, Config.Items[id].About or "כבר עליך. מחליפים ומורידים ב'הדברים שלי' (B)")
		end
	elseif kind == "food" or kind == "crop" or kind == "sell" or kind == "game" then
		games.prompt(player, prompt, kind, id)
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
	if not mayDrive(data, id) then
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

-- סירנה: רק שוטר שנוהג עכשיו ברכב משטרה
-- mode: מצב מהרשימה, "horn" לצופר קצר, או כלום כדי להדליק ולכבות
local sirenNames = {}
for _, siren in Config.Sirens do
	sirenNames[siren.Id] = true
end
function actions.siren(player, payload)
	local humanoid = humanoidOf(player)
	local seat = humanoid and humanoid.SeatPart
	local model = seat and seat.Name == "DriverSeat" and seat.Parent
	if not model or model.Parent ~= ActiveVehicles or not Config.Engines[model.Name].Siren then
		return { ok = false, message = "הסירנה עובדת רק כשנוהגים ברכב משטרה" }
	elseif not profiles[player].police then
		return { ok = false, message = "רק שוטר יכול להפעיל סירנה. מנהל ממנה שוטרים בפאנל הניהול" }
	end
	local mode = type(payload) == "table" and payload.mode
	if mode == "horn" then
		local press = (model:GetAttribute("HornPress") or 0) + 1
		model:SetAttribute("HornPress", press)
		model:SetAttribute("Horn", true)
		task.delay(0.7, function()
			if model:GetAttribute("HornPress") == press then -- לא לקטוע לחיצה חדשה
				model:SetAttribute("Horn", false)
			end
		end)
	elseif type(mode) == "string" and sirenNames[mode] then
		model:SetAttribute("Siren", mode)
	elseif model:GetAttribute("Siren") then
		model:SetAttribute("Siren", false)
	else
		model:SetAttribute("Siren", Config.Sirens[1].Id)
	end
	return { ok = true }
end

-- לשים ולהוריד קסדה בכפתור
function actions.helmet(player)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return { ok = false }
	end
	local seat = humanoid.SeatPart
	local model = seat and seat.Parent
	local on = not player:GetAttribute("Helmet")
	return { ok = setHelmet(player, on, model and model.Parent == ActiveVehicles and model or vehicles[player]), message = on and "שמת קסדה" or "הורדת את הקסדה" }
end

-- שדרוג לרכב שקנית. kind: engine/accel/brakes/tires, או paint/glow עם color (0 = להחזיר למקור, בחינם)
function actions.upgrade(player, payload)
	local data, shop = profiles[player], Config.Upgrades
	local id, kind = type(payload) == "table" and payload.id, type(payload) == "table" and payload.kind
	if type(id) ~= "string" or not table.find(data.vehicles, id) or not isFree(player) then
		return { ok = false, message = "אי אפשר לשדרג עכשיו" }
	end
	local info, owned = Config.Vehicles[id], data.upgrades[id] or {}
	local value, price, label, skin
	if kind == "paint" or kind == "glow" then
		value = payload.color
		if type(value) ~= "number" or (value ~= 0 and not shop.Colors[value]) or (kind == "glow" and value ~= 0 and shop.Colors[value].NoGlow) then
			return { ok = false }
		end
		if value == (owned[kind] or 0) then
			return { ok = false, message = "זה כבר הצבע שלך" }
		end
		local color = shop.Colors[value]
		skin = color and color.Skin
		price = (value == 0 or skin and table.find(data.skins, skin)) and 0 or skin and color.Price or shop.Colors[value].Special and shop.SpecialPrice or kind == "paint" and shop.PaintPrice or shop.GlowPrice
		label = skin and "סקין " .. color.Name or kind == "paint" and "צבע" or "תאורה"
	elseif type(kind) == "string" and table.find(shop.Order, kind) then
		value = (owned[kind] or 0) + 1
		if not shop.Levels[value] then
			return { ok = false, message = "זו כבר הרמה הכי גבוהה" }
		end
		price = math.floor(info.Price * shop.Levels[value])
		label = shop[kind].Name .. " רמה " .. value
	else
		return { ok = false }
	end
	if data.money < price then
		return { ok = false, message = "חסרים לך ₪" .. (price - data.money) }
	end
	data.money -= price
	owned[kind] = value
	if skin and price > 0 then
		table.insert(data.skins, skin)
	end
	data.upgrades[id] = owned
	if price > 0 then
		addTo(data.log, { text = info.Name .. ": " .. label, amount = -price, at = os.time() }, 20)
	end
	dirty[player] = true
	publish(player)
	local model = vehicles[player]
	if model and model.Name == id then
		model:SetAttribute("Tune", upgradeText(data, id)) -- הרכב שבחוץ משתדרג מיד
	end
	return { ok = true, message = info.Name .. ": " .. label .. " ✓" }
end

function actions.setPolice(player, payload)
	local target = targetFrom(payload)
	if not isAdmin(player) or not target or not profiles[target] then
		return { ok = false, message = "אין הרשאה" }
	end
	profiles[target].police = payload.value == true
	dirty[target] = true
	if not profiles[target].police and vehicles[target] and Config.Vehicles[vehicles[target].Name].PoliceOnly then
		vehicles[target]:Destroy()
		vehicles[target] = nil
	end
	if not profiles[target].police then
		leaveCalls(target)
	end
	applyState(target)
	notify(target, payload.value == true and "מונית לשוטר! פאנל המשטרה נפתח במקש K" or "אתה כבר לא שוטר")
	return { ok = true }
end

-- אדמין מוסיף כסף לשחקן (גם לעצמו)
function actions.giveMoney(player, payload)
	local target = targetFrom(payload)
	if not isAdmin(player) or not target or not profiles[target] then
		return { ok = false, message = "אין הרשאה" }
	end
	local amount, limits = payload.amount, Config.AdminMoney
	if type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > limits.MaxGift then
		return { ok = false, message = "הסכום צריך להיות בין 1 ל-" .. limits.MaxGift }
	end
	local data = profiles[target]
	amount = math.min(amount, limits.MaxBalance - data.money)
	if amount < 1 then
		return { ok = false, message = "לשחקן כבר יש את הסכום המקסימלי" }
	end
	data.money += amount
	addTo(data.log, { text = "כסף מההנהלה", amount = amount, at = os.time() }, 20)
	dirty[target] = true
	publish(target)
	if target ~= player then
		notify(target, "קיבלת ₪" .. amount .. " מההנהלה")
	end
	Push:FireClient(target, "phone")
	print("[אילת] " .. player.Name .. " הוסיף ₪" .. amount .. " ל-" .. target.Name)
	return { ok = true, message = "הוספת ₪" .. amount .. " ל-" .. target.Name }
end

---- פאנל הניהול: פעולות על שחקן אחד
local function pull(player, spot) -- מעבירים דמות למקום אחר, גם אם היא יושבת ברכב
	local humanoid = humanoidOf(player)
	if humanoid and humanoid.SeatPart then
		humanoid.Sit = false
		task.wait(0.15)
	end
	if player.Character then
		player.Character:PivotTo(spot)
	end
end

local manage = {}
function manage.takeMoney(_, target, data, payload)
	local amount = payload.amount
	if type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > Config.AdminMoney.MaxBalance then
		return false, "הסכום לא תקין"
	end
	amount = math.min(amount, data.money)
	if amount < 1 then
		return false, "אין לשחקן כסף"
	end
	data.money -= amount
	addTo(data.log, { text = "ההנהלה הורידה", amount = -amount, at = os.time() }, 20)
	dirty[target] = true
	publish(target)
	Push:FireClient(target, "phone")
	return true, "הורדת ₪" .. amount .. " ל-" .. target.Name
end
function manage.bring(player, target, data)
	local root = rootOf(player)
	if target == player or not root or not rootOf(target) then
		return false, "אי אפשר להביא עכשיו"
	elseif data.jail > 0 then
		return false, "השחקן במעצר. קודם לשחרר אותו"
	end
	pull(target, root.CFrame * CFrame.new(0, 0, -5))
	return true, target.Name .. " הגיע אליך"
end
function manage.goto(player, target)
	local root = rootOf(target)
	if target == player or not root or not rootOf(player) then
		return false, "אי אפשר ללכת אליו עכשיו"
	elseif profiles[player].jail > 0 then
		return false, "קודם צריך להשתחרר מהמעצר"
	end
	pull(player, root.CFrame * CFrame.new(0, 0, 5))
	return true
end
function manage.heal(_, target)
	local humanoid = humanoidOf(target)
	if not humanoid or humanoid.Health <= 0 then
		return false, "השחקן לא בחיים כרגע"
	end
	humanoid.Health = humanoid.MaxHealth
	return true, target.Name .. " בריא"
end
function manage.freeze(_, target)
	local on = not target:GetAttribute("Frozen")
	local humanoid = humanoidOf(target)
	if on and humanoid then
		humanoid.Sit = false
	end
	target:SetAttribute("Frozen", on)
	applyState(target)
	notify(target, on and "ההנהלה הקפיאה אותך" or "אפשר לזוז שוב", on)
	return true
end
function manage.speed(_, target)
	target:SetAttribute("Boost", not target:GetAttribute("Boost"))
	applyState(target)
	return true
end
function manage.jail(_, target, data)
	if data.jail > 0 then
		finishJail(target)
		return true, target.Name .. " שוחרר"
	elseif arrests[target] then
		release(target)
		return true, target.Name .. " שוחרר"
	end
	local humanoid = humanoidOf(target)
	if not humanoid then
		return false, "אי אפשר עכשיו"
	end
	arrests[target] = { charge = { Minutes = Config.AdminJailMinutes } }
	sendToJail(target)
	notify(target, "ההנהלה שלחה אותך למעצר", true)
	return true, target.Name .. " במעצר ל-" .. Config.AdminJailMinutes .. " דקות"
end
function manage.respawn(_, target)
	if not target:GetAttribute("IdNumber") then
		return false, "עוד אין לו תעודה"
	end
	task.spawn(spawnCharacter, target)
	return true, target.Name .. " חזר להתחלה"
end
function manage.vehicle(_, target, data, payload)
	local info = type(payload.id) == "string" and Config.Vehicles[payload.id]
	if not info or info.PoliceOnly then
		return false, "אין רכב כזה"
	elseif table.find(data.vehicles, payload.id) then
		return false, "כבר יש לו " .. info.Name
	end
	table.insert(data.vehicles, payload.id)
	dirty[target] = true
	publish(target)
	notify(target, "קיבלת מההנהלה: " .. info.Name)
	return true, "נתת " .. info.Name .. " ל-" .. target.Name
end
function manage.weapons(_, target, data)
	for id in Config.Weapons do
		if not table.find(data.weapons, id) then
			table.insert(data.weapons, id)
		end
	end
	dirty[target] = true
	publish(target)
	giveTools(target)
	notify(target, "קיבלת מההנהלה את כל הנשקים")
	return true, target.Name .. " קיבל את כל הנשקים"
end
function manage.kick(_, target)
	if isAdmin(target) then
		return false, "אי אפשר להוציא מנהל"
	end
	target:Kick("הוצאת מהשרת על ידי ההנהלה")
	return true, target.Name .. " יצא מהשרת"
end

function actions.manage(player, payload)
	local target = targetFrom(payload)
	local handler = type(payload) == "table" and type(payload.act) == "string" and manage[payload.act]
	if not isAdmin(player) or not handler or not target or not profiles[target] then
		return { ok = false, message = "אין הרשאה" }
	end
	local ok, message = handler(player, target, profiles[target], payload)
	print("[אילת] " .. player.Name .. ": " .. payload.act .. " על " .. target.Name .. (ok and "" or " (לא בוצע)"))
	return { ok = ok, message = message }
end

---- פאנל הניהול: פעולות על כל השרת
local PARTS_OF_DAY = { auto = true, day = true, sunset = true, night = true }
function actions.server(player, payload)
	if not isAdmin(player) or type(payload) ~= "table" then
		return { ok = false, message = "אין הרשאה" }
	end
	local act = payload.act
	if act == "time" and PARTS_OF_DAY[payload.value] then
		workspace:SetAttribute("DayPart", payload.value)
		return { ok = true }
	elseif act == "healAll" then
		for target in profiles do
			manage.heal(player, target)
		end
		return { ok = true, message = "כולם בריאים" }
	elseif act == "clearCars" then
		local count = 0
		for target, model in table.clone(vehicles) do
			local passenger, driver = model:FindFirstChild("PassengerSeat"), model:FindFirstChild("DriverSeat")
			if not (driver and driver.Occupant or passenger and passenger.Occupant) then
				model:Destroy()
				vehicles[target] = nil
				count += 1
			end
		end
		return { ok = true, message = "נוקו " .. count .. " רכבים ריקים" }
	elseif act == "announce" then
		local words = type(payload.text) == "string" and #payload.text <= 400 and string.gsub(string.gsub(payload.text, "%c", " "), "^%s*(.-)%s*$", "%1") or ""
		if words == "" or (utf8.len(words) or 999) > 120 then
			return { ok = false, message = "כותבים הודעה עד 120 אותיות" }
		end
		local ok, filtered = pcall(function() -- חובה ברובלוקס: כל טקסט שאחרים רואים עובר סינון
			return TextService:FilterStringAsync(words, player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if not ok then
			return { ok = false, message = "לא הצלחנו לבדוק את ההודעה, נסה שוב" }
		end
		Push:FireAllClients("announce", { text = filtered })
		return { ok = true }
	end
	return { ok = false }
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

------------------------------------------------------------------ טלפון
local function deliver(player, entry)
	addTo(profiles[player].inbox, entry, 30)
	dirty[player] = true
	Push:FireClient(player, "phone", entry)
end

function actions.phoneData(player)
	local data = profiles[player]
	return { ok = true, inbox = data.inbox, log = data.log }
end

function actions.setWallpaper(player, payload)
	local index = type(payload) == "table" and payload.index
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 12 then
		return { ok = false }
	end
	profiles[player].wallpaper = index
	dirty[player] = true
	publish(player)
	return { ok = true }
end

-- הגדרה מהחלון. הקפיצים נשמרים גם על הרכב, כי כולם רואים אותם
function actions.setting(player, payload)
	local key, index = type(payload) == "table" and payload.key, type(payload) == "table" and payload.index
	for _, item in Config.Settings do
		if item.Key == key and type(index) == "number" and item.Options[index] then
			profiles[player].settings[key] = index
			dirty[player] = true
			publish(player)
			if key == "springs" and vehicles[player] then
				vehicles[player]:SetAttribute("Springs", index)
			end
			return { ok = true }
		end
	end
	return { ok = false }
end

function actions.saveNow(player)
	if not canSave[player] then
		return { ok = false, message = "השמירה לא זמינה כרגע" }
	end
	if os.clock() - (lastSave[player] or -100) < 10 then
		return { ok = true, message = "כבר נשמר ממש עכשיו" }
	end
	recordState(player)
	local ok = saveProfile(player)
	return { ok = ok, message = ok and "הכול נשמר" or "השמירה נכשלה, ננסה שוב לבד" }
end

function actions.transfer(player, payload)
	local target = targetFrom(payload)
	local amount = type(payload) == "table" and payload.amount
	local data = profiles[player]
	if not isFree(player) or not target or target == player or not profiles[target] or not profiles[target].first then
		return { ok = false, message = "אי אפשר להעביר עכשיו" }
	end
	if not table.find(Config.Phone.Transfers, amount) then
		return { ok = false }
	end
	if data.money < amount then
		return { ok = false, message = "אין מספיק כסף בחשבון" }
	end
	local other = profiles[target]
	data.money -= amount
	other.money += amount
	addTo(data.log, { text = "העברה ל" .. fullName(target), amount = -amount, at = os.time() }, 20)
	addTo(other.log, { text = "העברה מ" .. fullName(player), amount = amount, at = os.time() }, 20)
	dirty[player], dirty[target] = true, true
	publish(player)
	publish(target)
	notify(target, fullName(player) .. " העביר לך ₪" .. amount)
	Push:FireClient(target, "phone")
	return { ok = true, message = "העברת ₪" .. amount .. " ל" .. fullName(target) }
end

function actions.message(player, payload)
	local target = targetFrom(payload)
	local text = type(payload) == "table" and Config.Phone.Messages[payload.index]
	local root = rootOf(player)
	if not isFree(player) or not target or target == player or not profiles[target] or not root then
		return { ok = false, message = "אי אפשר לשלוח עכשיו" }
	end
	local place = payload.location == true
	if not text and not place then
		return { ok = false }
	end
	if os.clock() - (lastMessage[player] or -10) < 1.5 then
		return { ok = false, message = "לאט לאט" }
	end
	lastMessage[player] = os.clock()
	text = place and "📍 המיקום שלי" or text
	local x, z = place and root.Position.X or nil, place and root.Position.Z or nil
	deliver(target, { id = player.UserId, name = fullName(player), text = text, at = os.time(), x = x, z = z })
	addTo(profiles[player].inbox, { id = target.UserId, name = fullName(target), mine = true, text = text, at = os.time(), x = x, z = z }, 30)
	dirty[player] = true
	return { ok = true }
end

function actions.report(player, payload)
	local text = type(payload) == "table" and Config.Phone.Reports[payload.index]
	local root = rootOf(player)
	if not text or not root or not isFree(player) then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	if os.clock() - (lastReport[player] or -1000) < Config.Phone.ReportEvery then
		return { ok = false, message = "כבר פנית למוקד, חכה קצת" }
	end
	lastReport[player] = os.clock()
	addCall(text, fullName(player), root.Position, player, true)
	if officersOnline() == 0 then
		return { ok = true, message = "הקריאה נרשמה. כרגע אין שוטרים בעיר, היא תחכה להם" }
	end
	return { ok = true, message = "הקריאה נשלחה לשוטרים עם המיקום שלך" }
end

------------------------------------------------------------------ פריטים וקוד מתנה
function actions.wear(player, payload)
	local id = type(payload) == "table" and payload.id
	if type(id) ~= "string" or not table.find(profiles[player].items, id) or not isFree(player) then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	wear(player, id)
	return { ok = true }
end

-- סקין לדמות: קונה אם אין, ואם יש שם או מוריד
function actions.skin(player, payload)
	local data = profiles[player]
	local id = type(payload) == "table" and payload.id
	local info = type(id) == "string" and Config.Skins[id]
	if not info or not isFree(player) then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	if not table.find(data.skins, id) then
		if data.money < info.Price then
			return { ok = false, message = "חסרים לך ₪" .. (info.Price - data.money) }
		end
		data.money -= info.Price
		table.insert(data.skins, id)
		addTo(data.log, { text = "סקין " .. info.Name, amount = -info.Price, at = os.time() }, 20)
		data.skin = id
	else
		data.skin = data.skin ~= id and id or nil
	end
	dirty[player] = true
	publish(player)
	dress(player)
	return { ok = true }
end

function actions.gift(player, payload)
	local data, gift = profiles[player], Config.Gift
	local text = type(payload) == "table" and payload.code
	if type(text) ~= "string" or #text > 40 or not data.first then
		return { ok = false, message = "הקוד לא תקין" }
	elseif data.gift then
		return { ok = false, message = "כבר קיבלת את המתנה" }
	elseif not canSave[player] then
		return { ok = false, message = "השמירה לא זמינה כרגע, נסה אחר כך" }
	end
	local tries = giftTries[player]
	if not tries or os.clock() - tries.at > gift.TryEvery then
		tries = { count = 0, at = os.clock() }
		giftTries[player] = tries
	end
	tries.count += 1
	if tries.count > gift.Tries then
		return { ok = false, message = "יותר מדי ניסיונות, חכה דקה" }
	elseif Codes.clean(text) ~= Codes.clean(giftCode(player)) then
		return { ok = false, message = "הקוד לא נכון. כל קוד עובד רק אצל השחקן שקיבל אותו" }
	end
	data.gift = true
	data.money = math.min(data.money + gift.Amount, Config.AdminMoney.MaxBalance)
	addTo(data.log, { text = "קוד מתנה", amount = gift.Amount, at = os.time() }, 20)
	dirty[player] = true
	publish(player)
	Push:FireClient(player, "phone")
	task.spawn(saveProfile, player)
	return { ok = true, message = "🎁 קיבלת ₪" .. gift.Amount }
end

------------------------------------------------------------------ פאנל המשטרה
local function onDuty(player)
	return profiles[player].police and isFree(player)
end

function actions.policeData(player)
	if not profiles[player].police then
		return { ok = false, message = "הפאנל לשוטרים בלבד" }
	end
	return { ok = true, calls = callList() }
end

-- act: take = אני בדרך, leave = ביטול, done = הקריאה טופלה
function actions.call(player, payload)
	if type(payload) ~= "table" or not onDuty(player) then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	for i, call in calls do
		if call.id == payload.id then
			if payload.act == "take" and not call.units[player] then
				for _, other in calls do -- שוטר מטפל בקריאה אחת בכל פעם
					other.units[player] = nil
				end
				call.units[player] = true
				if call.caller and call.caller ~= player and profiles[call.caller] then
					notify(call.caller, fullName(player) .. " בדרך אליך")
				end
			elseif payload.act == "leave" and call.units[player] then
				call.units[player] = nil
			elseif payload.act == "done" and call.units[player] then
				table.remove(calls, i)
				if call.caller and call.caller ~= player and profiles[call.caller] then
					notify(call.caller, "המשטרה סיימה לטפל בקריאה שלך")
				end
			else
				return { ok = false }
			end
			pushCalls()
			return { ok = true }
		end
	end
	return { ok = false, message = "הקריאה כבר נסגרה" }
end

function actions.backup(player)
	local root = rootOf(player)
	if not onDuty(player) or not root then
		return { ok = false, message = "אי אפשר עכשיו" }
	end
	if os.clock() - (lastReport[player] or -1000) < 15 then
		return { ok = false, message = "כבר קראת לתגבורת" }
	end
	lastReport[player] = os.clock()
	addCall(Config.Calls.Backup, fullName(player), root.Position, player)
	return { ok = true, message = officersOnline(player) > 0 and "כל השוטרים קיבלו את המיקום שלך" or "אין עוד שוטרים מחוברים כרגע" }
end

-- התיק של אזרח: דוחות ומעצרים קודמים
function actions.record(player, payload)
	local target = targetFrom(payload)
	if not profiles[player].police or not target or not profiles[target] then
		return { ok = false }
	end
	return { ok = true, record = profiles[target].record }
end

function actions.fine(player, payload)
	local target = targetFrom(payload)
	local fine = type(payload) == "table" and Config.Fines[payload.fine]
	if not onDuty(player) then
		return { ok = false, message = "רק שוטר יכול לתת דוח" }
	elseif not target or target == player or not fine or not profiles[target] or not profiles[target].first then
		return { ok = false, message = "בוחרים שחקן קרוב" }
	elseif profiles[target].police then
		return { ok = false, message = "אי אפשר לתת דוח לשוטר" }
	elseif not near(player, target, Config.FineRange) then
		return { ok = false, message = "השחקן רחוק מדי" }
	elseif profiles[target].jail > 0 then
		return { ok = false, message = "הוא כבר במעצר" }
	elseif os.clock() - (lastFine[target] or -1000) < Config.FineEvery then
		return { ok = false, message = "הוא קיבל דוח ממש עכשיו, חכה קצת" }
	end
	lastFine[target] = os.clock()
	local data = profiles[target]
	local paid = math.min(fine.Amount, data.money) -- אף פעם לא יורדים מתחת לאפס
	data.money -= paid
	addTo(data.log, { text = "דוח: " .. fine.Text, amount = -paid, at = os.time() }, 20)
	addTo(data.record, { text = "דוח: " .. fine.Text, amount = fine.Amount, at = os.time() }, 20)
	dirty[target] = true
	publish(target)
	Push:FireClient(target, "ticket", {
		name = fullName(target), idNumber = target:GetAttribute("IdNumber"), officer = fullName(player), text = fine.Text, amount = fine.Amount, paid = paid,
	})
	Push:FireClient(target, "phone")
	return { ok = true, message = fullName(target) .. " קיבל דוח: ₪" .. paid }
end

function actions.torch(player, payload)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("Kind") ~= "phone" or type(payload) ~= "table" then
		return { ok = false, message = "קודם מוציאים את הטלפון" }
	end
	local light = tool.Handle:FindFirstChild("Torch")
	if light then
		light.Enabled = payload.value == true
	end
	tool:SetAttribute("Torch", payload.value == true)
	return { ok = true }
end

games = (require :: any)(ServerScriptService:WaitForChild("Games"))({
	Config = Config, Map = Map, Points = Points, Push = Push, profiles = profiles, vehicles = vehicles, dirty = dirty, actions = actions, tools = ToolFolder,
	notify = notify, publish = publish, addTo = addTo, isFree = isFree, rootOf = rootOf, humanoidOf = humanoidOf,
})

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

local function reload(player, tool, weapon)
	if weapon.Melee or tool:GetAttribute("Reloading") or tool:GetAttribute("Ammo") == weapon.Mag then
		return
	end
	tool:SetAttribute("Reloading", true)
	task.delay(weapon.Reload, function()
		tool:SetAttribute("Ammo", weapon.Mag)
		if tool.Parent and profiles[player] and not tool:GetAttribute("Loan") then
			profiles[player].ammo[tool:GetAttribute("Weapon")] = weapon.Mag
		end
		tool:SetAttribute("Reloading", false)
	end)
end

-- הכיוון אחרי פיזור אקראי. השרת מגריל, כדי שאי אפשר יהיה לרמות
local function scatter(direction, degrees)
	local side = direction:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.01 then
		side = Vector3.new(1, 0, 0)
	end
	side = side.Unit
	local turn, off = math.random() * 2 * math.pi, math.tan(math.rad(degrees)) * math.sqrt(math.random())
	return (direction + side * (math.cos(turn) * off) + side:Cross(direction) * (math.sin(turn) * off)).Unit
end

-- כמה נזק עושה הפגיעה: פחות מרחוק, יותר בראש
local function damageOf(weapon, hit, character, distance)
	local far = math.clamp((distance - weapon.Near) / math.max(weapon.Range - weapon.Near, 1), 0, 1)
	local owner = Players:GetPlayerFromCharacter(character)
	local inHead = hit.Instance.Name == "Head" and not (owner and owner:GetAttribute("Helmet"))
	return weapon.Damage * (1 - far * 0.5) * (inHead and Config.HeadShot or 1), inHead
end

local function hurt(player, victim, damage, inHead, weapon, spot)
	local target = Players:GetPlayerFromCharacter(victim.Parent)
	if victim.Health <= 0 or target and (arrests[target] or (profiles[target] and profiles[target].jail > 0)) then
		return -- לא פוגעים במי שאזוק או בתא
	end
	damage = math.floor(damage + 0.5)
	victim:TakeDamage(damage)
	Push:FireClient(player, "hit", { damage = damage, head = inHead, at = spot, kill = victim.Health <= 0 })
	if not target then
		return
	end
	local root = rootOf(player)
	Push:FireClient(target, "hurt", { from = root and root.Position })
	if victim.Health <= 0 then
		notify(player, "הרגת את " .. fullName(target))
		notify(target, fullName(player) .. " הרג אותך", true)
		crime(player, "אדם נפגע, צריך משטרה דחוף", true)
		for other in profiles do
			Push:FireClient(other, "kill", { by = fullName(player), who = fullName(target), weapon = weapon.Name, head = inHead })
		end
	end
end

Shoot.OnServerEvent:Connect(function(player, aim, aiming)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("Weapon")
	local weapon = id and Config.Weapons[id]
	local head = character and character:FindFirstChild("Head")
	if not weapon or not head or not isFree(player) then
		return
	end
	if aim == "reload" then
		reload(player, tool, weapon)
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
			reload(player, tool, weapon)
			return
		end
		tool:SetAttribute("Ammo", ammo - 1)
		if not tool:GetAttribute("Loan") then
			profiles[player].ammo[id] = ammo - 1
		end
	end
	lastShot[player] = now

	if weapon.Melee then
		local look = character.HumanoidRootPart.CFrame.LookVector
		local best, victim = weapon.Range, nil :: Humanoid?
		for _, other in Players:GetPlayers() do
			local root = other ~= player and rootOf(other)
			if root then
				local offset = root.Position - head.Position
				if offset.Magnitude < best and offset.Unit:Dot(look) > 0.3 then
					best, victim = offset.Magnitude, humanoidOf(other)
				end
			end
		end
		Effect:FireAllClients("swing", tool, victim ~= nil)
		if victim then
			hurt(player, victim, weapon.Damage, false, weapon, (victim.Parent :: any).HumanoidRootPart.Position)
		end
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local seat = (humanoidOf(player) :: Humanoid).SeatPart -- לא לפגוע ברכב שיושבים בו, גם כנוסע
	params.FilterDescendantsInstances = { character, vehicles[player] or seat and seat.Parent, seat and seat.Parent }
	local spread = weapon.Spread * (aiming == true and not weapon.Pellets and Config.AimSpread * (weapon.Scope and 0.1 or 1) or 1)
	local shots, hits = {}, {}
	for _ = 1, weapon.Pellets or 1 do
		local reach = scatter(delta.Unit, spread) * weapon.Range
		local hit = workspace:Raycast(head.Position, reach, params)
		local victim = hit and not tool:GetAttribute("Loan") and humanoidFromPart(hit.Instance) -- באקדח של המטווח לא פוצעים
		if hit then
			games.hit(player, tool, hit.Instance)
		end
		table.insert(shots, { at = hit and hit.Position or head.Position + reach, normal = hit and hit.Normal, body = victim ~= nil, hit = hit ~= nil })
		if hit and victim then
			local damage, inHead = damageOf(weapon, hit, victim.Parent, (hit.Position - head.Position).Magnitude)
			local sum = hits[victim] or { damage = 0, head = false, spot = hit.Position }
			sum.damage += damage
			sum.head = sum.head or inHead
			hits[victim] = sum
		end
	end
	if not games.atRange(player) then
		crime(player, "ירי באזור")
	end
	Effect:FireAllClients("shot", tool, shots)
	for victim, sum in hits do
		hurt(player, victim, sum.damage, sum.head, weapon, sum.spot)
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
	player.CharacterAppearanceLoaded:Connect(function() -- הבגדים של השחקן נטענו אחרי המדים
		if profiles[player] and profiles[player].police then
			dress(player)
		end
	end)
	local data, loaded = loadProfile(player)
	if player.Parent ~= Players then
		if loaded then
			writeProfile(player, data, true) -- יצא בזמן הטעינה: משחררים את המפתח
		end
		tokens[player] = nil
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

local pending = 0
local function closeProfile(player)
	local arrest, data = arrests[player], profiles[player]
	if not data then
		return
	end
	recordState(player)
	leaveCalls(player)
	games.leave(player)
	if arrest and arrest.charge then
		data.jail = arrest.charge.Minutes * 60 -- יציאה באמצע מעצר לא עוזרת
	end
	if vehicles[player] then
		vehicles[player]:Destroy()
	end
	local save = canSave[player]
	for _, map in { profiles, arrests, vehicles, lastSpawn, lastShot, requestCount, lastMessage, lastReport, lastSave, lastFine, lastCrime, giftTries, giftCodes, dirty, restored } do
		map[player] = nil
	end
	if save then
		pending += 1
		writeProfile(player, data, true)
		pending -= 1
	end
	canSave[player], tokens[player] = nil, nil
end

Players.PlayerRemoving:Connect(closeProfile)

game:BindToClose(function()
	for player in table.clone(profiles) do
		task.spawn(closeProfile, player)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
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
	if calls[1] and workspace:GetServerTimeNow() - calls[1].at > Config.Calls.Seconds then
		table.remove(calls, 1)
		pushCalls()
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
	for player in table.clone(profiles) do
		recordState(player)
		-- אחרי קנייה, העברה או מעצר שומרים תוך שניות. חוץ מזה פעם בדקה וחצי
		local since = os.clock() - (lastSave[player] or -1000)
		if (dirty[player] and since > 15) or since > 90 then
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
