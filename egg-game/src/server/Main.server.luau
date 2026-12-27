-- EGG EMPIRE - server. Everything that matters (money, eggs, speed, admin) is decided here.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local Data = require(script.Parent.Data)

local Remotes = ReplicatedStorage.Remotes
local Map = workspace:WaitForChild("Map")
local IS_STUDIO = RunService:IsStudio()

local chasers = Instance.new("Folder")
chasers.Name = "Chasers"
chasers.Parent = workspace

type Chase = { stage: number, part: Part, startAt: number }
type State = {
	player: Player,
	data: Data.Profile,
	canSave: boolean,
	loaded: boolean,
	base: Model,
	baseIndex: number,
	models: { [number]: Model },
	labels: { [number]: TextLabel },
	carrying: { stage: number, variant: string, model: Model }?,
	chase: Chase?,
	lastFullNotice: number,
	lastAction: number,
}

local states: { [Player]: State } = {}
local usedBases: { [number]: boolean } = {}
local closing = false

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
end

-- ===== stats =====

local function totalSpeed(st: State): number
	return st.data.Speed + (if st.player:GetAttribute("FastLegs") then 10 else 0)
end

local function income(st: State): number
	local sum = 0
	for _, egg in st.data.Eggs do
		sum += Config.eggIncome(egg.Stage, egg.Variant, egg.Left <= 0)
	end
	return sum * (if st.player:GetAttribute("DoubleCash") then 2 else 1)
end

local function publish(st: State)
	local player, data = st.player, st.data
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("Speed", math.floor(totalSpeed(st) * 10) / 10)
	player:SetAttribute("TrainMax", Config.Treadmills[data.Tread].Max)
	player:SetAttribute("AtMax", data.Speed >= Config.Treadmills[data.Tread].Max)
	player:SetAttribute("Tread", data.Tread)
	player:SetAttribute("Shields", data.Shields)
	player:SetAttribute("Income", income(st))
	player:SetAttribute("EggCount", #data.Eggs)
	player:SetAttribute("Carrying", st.carrying ~= nil)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("כסף") :: IntValue).Value = math.floor(data.Cash);
		(stats:FindFirstChild("מהירות") :: IntValue).Value = math.floor(totalSpeed(st))
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = totalSpeed(st)
	end
end

local function addCash(st: State, amount: number)
	st.data.Cash = math.clamp(st.data.Cash + amount, 0, Config.MaxCash)
end

-- ===== base =====

local function slotPad(st: State, n: number): BasePart
	return ((st.base :: any).Slots :: Folder):FindFirstChild("Slot" .. n) :: BasePart
end

local function promptOn(part: BasePart): ProximityPrompt
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		return prompt
	end
	local new = Instance.new("ProximityPrompt")
	new.RequiresLineOfSight = false
	new.MaxActivationDistance = 8
	new.Enabled = false
	new.Parent = part
	return new
end

local function eggAt(st: State, n: number): (Data.Egg?, number?)
	for i, egg in st.data.Eggs do
		if egg.Slot == n then
			return egg, i
		end
	end
	return nil, nil
end

local function labelText(st: State, egg: Data.Egg): string
	local hatched = egg.Left <= 0
	local money = Config.eggIncome(egg.Stage, egg.Variant, hatched) * (if st.player:GetAttribute("DoubleCash") then 2 else 1)
	local text = Config.eggName(egg.Stage, egg.Variant) .. "\n💰 " .. Config.short(money) .. " לשנייה"
	return if hatched then text else text .. "\n🐣 " .. math.ceil(egg.Left)
end

local function drawSlot(st: State, n: number)
	if st.models[n] then
		st.models[n]:Destroy()
		st.models[n] = nil
		st.labels[n] = nil
	end
	local pad = slotPad(st, n)
	local prompt = promptOn(pad)
	local egg = eggAt(st, n)
	if egg then
		local at = pad.CFrame * CFrame.new(0, pad.Size.Y / 2, 0)
		local hatched = egg.Left <= 0
		local model = if hatched
			then Models.creature(egg.Stage, egg.Variant, at, 0.85, false)
			else Models.egg(egg.Stage, egg.Variant, at)
		model.Name = "SlotModel" .. n
		model:SetAttribute("Bob", hatched)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Info"
		gui.Size = UDim2.fromScale(8, 3.4)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
		gui.MaxDistance = 70
		gui.Adornee = model.PrimaryPart
		gui.Parent = model
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = if egg.Variant == "Gold"
			then Color3.fromRGB(255, 215, 70)
			elseif egg.Variant == "Rainbow" then Color3.fromRGB(255, 150, 255)
			else Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.3
		label.Text = labelText(st, egg)
		label.Parent = gui
		model.Parent = st.base
		st.models[n] = model
		st.labels[n] = label
	end

	local open = n <= st.data.Slots
	pad.Color = if open then Color3.fromRGB(245, 245, 250) else Color3.fromRGB(95, 95, 110)
	if egg then
		prompt.ObjectText = Config.eggName(egg.Stage, egg.Variant)
		prompt.ActionText = "מכור תמורת " .. Config.short(Config.eggIncome(egg.Stage, egg.Variant, egg.Left <= 0) * Config.SellSeconds)
		prompt.HoldDuration = 1.2
		prompt.Enabled = true
	elseif n == st.data.Slots + 1 then
		prompt.ObjectText = "מקום חדש לביצה"
		prompt.ActionText = "פתח תמורת " .. Config.short(Config.SlotCosts[n - Config.StartSlots])
		prompt.HoldDuration = 0.4
		prompt.Enabled = true
	else
		prompt.Enabled = false
	end
end

local function drawTreadmill(st: State)
	local tread = (st.base :: any).Treadmill
	local prompt = promptOn(tread.Upgrade)
	local level = st.data.Tread
	local following = Config.Treadmills[level + 1]
	local text = "🏃 הליכון רמה " .. level .. "\nעד מהירות " .. Config.Treadmills[level].Max
	for _, gui in tread.Screen:GetChildren() do
		(gui :: any).Label.Text = text
	end
	if following then
		prompt.ObjectText = "הליכון עד מהירות " .. following.Max
		prompt.ActionText = "שדרג תמורת " .. Config.short(following.Cost)
		prompt.HoldDuration = 0.4
		prompt.Enabled = true
	else
		prompt.Enabled = false
	end
	tread.Belt.Color = Color3.fromHSV((level - 1) / #Config.Treadmills, if level == 1 then 0 else 0.55, if level == 1 then 0.22 else 0.55)
end

local function freeSlot(st: State): number?
	for n = 1, st.data.Slots do
		if not eggAt(st, n) then
			return n
		end
	end
	return nil
end

local function placeEgg(st: State, stage: number, variant: string): boolean
	local n = freeSlot(st)
	if not n then
		return false
	end
	table.insert(st.data.Eggs, { Slot = n, Stage = stage, Variant = variant, Left = Config.Stages[stage].Hatch })
	drawSlot(st, n)
	return true
end

-- Gifts and purchases: never lost, they wait until there is room.
local function giveEgg(st: State, stage: number, variant: string)
	if placeEgg(st, stage, variant) then
		notify(st.player, "🎁 קיבלת " .. Config.eggName(stage, variant) .. "!", "good")
	else
		table.insert(st.data.Pending, { Stage = stage, Variant = variant })
		notify(st.player, "הבסיס מלא! הביצה מחכה לך עד שיתפנה מקום", "bad")
	end
end

local function goHome(st: State)
	local character = st.player.Character
	if character and character.PrimaryPart then
		local pad = (st.base :: any).SpawnPad :: BasePart
		character:PivotTo(pad.CFrame * CFrame.new(0, 3.5, 0))
		character.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
	end
end

local function inside(part: BasePart, point: Vector3, height: number): boolean
	local p = part.CFrame:PointToObjectSpace(point)
	return math.abs(p.X) <= part.Size.X / 2 and math.abs(p.Z) <= part.Size.Z / 2 and p.Y > -2 and p.Y < height
end

-- ===== carrying and the chase =====

local function endChase(st: State)
	local chase = st.chase
	if chase then
		st.chase = nil
		chase.part:Destroy()
		local guard = Map.Stages["Stage" .. chase.stage].Guardian
		guard:SetAttribute("Awake", math.max(0, (guard:GetAttribute("Awake") or 0) - 1))
	end
end

local function dropEgg(st: State)
	endChase(st)
	if st.carrying then
		st.carrying.model:Destroy()
		st.carrying = nil
		publish(st)
	end
end

local function startChase(st: State, root: BasePart)
	local stage = (st.carrying :: any).stage
	local part = Instance.new("Part")
	part.Name = "Chaser"
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local from = Vector3.new(root.Position.X, 0, root.Position.Z + Config.ChaseGap)
	part.CFrame = CFrame.lookAt(from, Vector3.new(root.Position.X, 0, root.Position.Z))
	part:SetAttribute("Stage", stage)
	part:SetAttribute("Target", st.player.UserId)
	part.Parent = chasers
	st.chase = { stage = stage, part = part, startAt = os.clock() + Config.ChaseDelay }
	local guard = Map.Stages["Stage" .. stage].Guardian
	guard:SetAttribute("Awake", (guard:GetAttribute("Awake") or 0) + 1)
end

local function pickUp(st: State, stage: number, variant: string): boolean
	local root = rootOf(st.player)
	local character = st.player.Character
	if not root or not character or st.carrying then
		return false
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	local anchor = head or root
	local model = Models.egg(stage, variant, anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2 + 0.1, 0), 0.8)
	model.Name = "CarriedEgg"
	Models.unanchor(model)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = model.PrimaryPart
	weld.Parent = model.PrimaryPart
	model.Parent = character
	st.carrying = { stage = stage, variant = variant, model = model }
	startChase(st, root)
	publish(st)
	notify(st.player, "🏃 " .. Config.Stages[stage].Monster .. " רודף אחריך! רוץ לבסיס!", "danger")
	return true
end

local function stepChase(st: State, dt: number)
	local chase = st.chase
	if not chase then
		return
	end
	local root = rootOf(st.player)
	if not root then
		return
	end
	if root.Position.Z < 0 then
		endChase(st)
		notify(st.player, "✅ ניצלת! שים את הביצה בבסיס שלך", "good")
		return
	end
	if os.clock() < chase.startAt then
		return
	end
	local at = chase.part.Position
	local goal = Vector3.new(root.Position.X, 0, root.Position.Z)
	local offset = goal - at
	local distance = offset.Magnitude
	if distance > Config.CatchRadius then
		local step = math.min(distance, Config.Stages[chase.stage].MonsterSpeed * dt)
		local to = at + offset.Unit * step
		chase.part.CFrame = CFrame.lookAt(to, to + offset)
		distance -= step
	end
	if distance > Config.CatchRadius then
		return
	end
	if st.data.Shields > 0 then
		st.data.Shields -= 1
		local back = Vector3.new(goal.X, 0, goal.Z + Config.ChaseGap)
		chase.part.CFrame = CFrame.lookAt(back, goal)
		chase.startAt = os.clock() + 1.5
		publish(st)
		notify(st.player, "🛡️ המגן הציל אותך! תמשיך לרוץ!", "good")
	else
		dropEgg(st)
		goHome(st)
		notify(st.player, "😅 נתפסת! הביצה ברחה. תתאמן בהליכון ונסה שוב", "bad")
	end
end

-- ===== nests =====

local function setupNest(stage: number, nest: BasePart)
	local prompt = promptOn(nest)
	prompt.ActionText = "קח ביצה"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	local variant, model = "Normal", nil :: Model?

	local function fill()
		local roll = math.random()
		variant = if roll < Config.Variants.Rainbow.Chance
			then "Rainbow"
			elseif roll < Config.Variants.Rainbow.Chance + Config.Variants.Gold.Chance then "Gold"
			else "Normal"
		local new = Models.egg(stage, variant, CFrame.new(nest.Position + Vector3.new(0, 0.5, 0)))
		new.Name = "NestEgg"
		new.Parent = nest
		model = new
		prompt.ObjectText = Config.eggName(stage, variant)
		prompt.Enabled = true
	end

	prompt.Triggered:Connect(function(player)
		local st = states[player]
		if not st or not st.loaded or not model then
			return
		end
		if st.carrying then
			notify(player, "אפשר לסחוב רק ביצה אחת", "bad")
			return
		end
		if not pickUp(st, stage, variant) then
			return
		end
		model:Destroy()
		model = nil
		prompt.Enabled = false
		task.delay(Config.NestRespawn, fill)
	end)
	fill()
end

for stage = 1, #Config.Stages do
	for _, nest in Map.Stages["Stage" .. stage].Nests:GetChildren() do
		setupNest(stage, nest :: BasePart)
	end
end

-- ===== base prompts (connected once, they act for whoever owns the base) =====

local function ownerState(player: Player, index: number): State?
	local st = states[player]
	return if st and st.loaded and st.baseIndex == index then st else nil
end

for index = 1, Config.MaxPlayers do
	local base = Map.Bases["Base" .. index]
	for n = 1, Config.MaxSlots do
		promptOn(base.Slots["Slot" .. n]).Triggered:Connect(function(player)
			local st = ownerState(player, index)
			if not st then
				return
			end
			local egg, at = eggAt(st, n)
			if egg and at then
				local price = Config.eggIncome(egg.Stage, egg.Variant, egg.Left <= 0) * Config.SellSeconds
				table.remove(st.data.Eggs, at)
				addCash(st, price)
				notify(player, "💰 מכרת תמורת " .. Config.short(price), "good")
			elseif n == st.data.Slots + 1 and Config.SlotCosts[n - Config.StartSlots] then
				local cost = Config.SlotCosts[n - Config.StartSlots]
				if st.data.Cash < cost then
					notify(player, "חסר לך עוד " .. Config.short(math.ceil(cost - st.data.Cash)) .. " כסף", "bad")
					return
				end
				addCash(st, -cost)
				st.data.Slots += 1
				notify(player, "🎉 נפתח מקום חדש לביצה!", "good")
				if n < Config.MaxSlots then
					drawSlot(st, n + 1)
				end
			end
			drawSlot(st, n)
			publish(st)
		end)
	end
	promptOn(base.Treadmill.Upgrade).Triggered:Connect(function(player)
		local st = ownerState(player, index)
		local following = st and Config.Treadmills[st.data.Tread + 1]
		if not st or not following then
			return
		end
		if st.data.Cash < following.Cost then
			notify(player, "חסר לך עוד " .. Config.short(math.ceil(following.Cost - st.data.Cash)) .. " כסף", "bad")
			return
		end
		addCash(st, -following.Cost)
		st.data.Tread += 1
		drawTreadmill(st)
		publish(st)
		notify(player, "⚡ ההליכון שודרג! עכשיו אפשר להגיע למהירות " .. following.Max, "good")
	end)
end

-- ===== Robux =====

local function grantProduct(st: State, product: any)
	if product.Cash then
		addCash(st, product.Cash)
		notify(st.player, "💰 קיבלת " .. Config.short(product.Cash) .. " כסף!", "good")
	elseif product.Shields then
		st.data.Shields += product.Shields
		notify(st.player, "🛡️ קיבלת " .. product.Shields .. " מגנים!", "good")
	elseif product.Egg then
		giveEgg(st, product.Egg.Stage, product.Egg.Variant)
	end
	publish(st)
end

local function findByKey(list: { any }, key: any): any
	for _, item in list do
		if item.Key == key then
			return item
		end
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(receipt)
	local retry = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local st = player and states[player]
	if not st or not st.loaded or not st.canSave then
		return retry
	end
	local product
	for _, item in Config.Products do
		if item.Id ~= 0 and item.Id == receipt.ProductId then
			product = item
		end
	end
	if not product then
		warn("[EggEmpire] Unknown product id", receipt.ProductId)
		return retry
	end
	if not table.find(st.data.Receipts, receipt.PurchaseId) then
		table.insert(st.data.Receipts, receipt.PurchaseId)
		while #st.data.Receipts > 50 do
			table.remove(st.data.Receipts, 1)
		end
		grantProduct(st, product)
	end
	-- only tell Roblox "done" once the purchase is safely stored
	return if Data.save(receipt.PlayerId, st.data) then Enum.ProductPurchaseDecision.PurchaseGranted else retry
end

local function ownsPass(player: Player, id: number): boolean
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and owns
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if not bought then
		return
	end
	for _, pass in Config.Passes do
		if pass.Id ~= 0 and pass.Id == passId then
			-- ask Roblox instead of trusting the event, which a cheater's client can fake
			for _ = 1, 8 do
				if ownsPass(player, passId) then
					player:SetAttribute(pass.Key, true)
					local st = states[player]
					if st and st.loaded then
						publish(st)
						notify(player, "🎉 קיבלת " .. pass.Name .. "!", "good")
					end
					return
				end
				task.wait(3)
			end
		end
	end
end)

-- ===== remotes =====

local function isAdmin(player: Player): boolean
	if IS_STUDIO or table.find(Config.AdminUserIds, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroupAsync(game.CreatorId)
	end)
	return ok and rank == 255
end

local function cleanNumber(value: any, low: number, high: number): number?
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(value, low, high)
end

Remotes.Action.OnServerEvent:Connect(function(player, action: any, arg: any)
	local st = states[player]
	if not st or not st.loaded or os.clock() - st.lastAction < 0.2 then
		return
	end
	st.lastAction = os.clock()
	if action == "home" then
		if st.carrying then
			notify(player, "אי אפשר להשתגר עם ביצה. רוץ!", "bad")
		elseif rootOf(player) then
			goHome(st)
		end
	elseif action == "testbuy" and IS_STUDIO then
		-- free purchases for testing, only inside Roblox Studio
		local pass, product = findByKey(Config.Passes, arg), findByKey(Config.Products, arg)
		if pass then
			player:SetAttribute(pass.Key, true)
			notify(player, "🧪 בדיקה: " .. pass.Name, "good")
			publish(st)
		elseif product then
			grantProduct(st, product)
		end
	end
end)

Remotes.Admin.OnServerEvent:Connect(function(player, request: any)
	if not player:GetAttribute("IsAdmin") or not isAdmin(player) or type(request) ~= "table" then
		return
	end
	local targets: { State } = {}
	for other, st in states do
		if st.loaded and (request.Target == "all" or request.Target == other.UserId) then
			table.insert(targets, st)
		end
	end
	if #targets == 0 then
		notify(player, "השחקן כבר לא כאן", "bad")
		return
	end
	local op = request.Op
	for _, st in targets do
		if op == "cash" then
			local amount = cleanNumber(request.Amount, 0, Config.MaxCash)
			if not amount then
				return
			end
			addCash(st, math.floor(amount))
			notify(st.player, "🎁 קיבלת מהאדמין " .. Config.short(amount) .. " כסף!", "good")
		elseif op == "speed" then
			local amount = cleanNumber(request.Amount, Config.StartSpeed, Config.AdminMaxSpeed)
			if not amount then
				return
			end
			st.data.Speed = amount
			notify(st.player, "⚡ האדמין שינה לך את המהירות ל-" .. math.floor(amount), "good")
		elseif op == "shield" then
			st.data.Shields += 1
			notify(st.player, "🛡️ קיבלת מגן מהאדמין!", "good")
		elseif op == "egg" then
			local stage = request.Stage
			if type(stage) ~= "number" or not Config.Stages[stage] or type(request.Variant) ~= "string" or not Config.Variants[request.Variant] then
				return
			end
			giveEgg(st, stage, request.Variant)
		elseif op == "fly" then
			local can = not st.player:GetAttribute("CanFly")
			st.player:SetAttribute("CanFly", can)
			notify(st.player, if can then "🕊️ קיבלת תעופה! לחץ על כפתור התעופה" else "התעופה כובתה", "good")
		else
			return
		end
		publish(st)
	end
	notify(player, "✅ בוצע", "good")
end)

-- ===== joining and leaving =====

local function onCharacter(st: State, character: Model)
	-- the old character took its egg with it
	dropEgg(st)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root then
		return
	end
	humanoid.Died:Connect(function()
		dropEgg(st)
	end)
	task.wait(0.15) -- let Roblox finish its own spawn placement first
	if st.player.Character == character then
		goHome(st)
		publish(st)
	end
end

local function setSign(st: State?, base: any)
	base.Sign.Gui.Label.Text = if st then "🥚 " .. st.player.DisplayName else "בסיס פנוי"
end

local function onJoin(player: Player)
	local index
	for i = 1, Config.MaxPlayers do
		if not usedBases[i] then
			index = i
			break
		end
	end
	if not index then
		player:Kick("השרת מלא, נסו שוב עוד רגע 🥚")
		return
	end
	usedBases[index] = true

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "כסף", "מהירות" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local data, canSave = Data.load(player.UserId)
	if player.Parent ~= Players then -- left while loading
		usedBases[index] = nil
		return
	end
	local st: State = {
		player = player,
		data = data,
		canSave = canSave,
		loaded = false,
		base = Map.Bases["Base" .. index],
		baseIndex = index,
		models = {},
		labels = {},
		carrying = nil,
		chase = nil,
		lastFullNotice = 0,
		lastAction = 0,
	}
	states[player] = st
	player:SetAttribute("BaseIndex", index)
	setSign(st, st.base)
	for n = 1, Config.MaxSlots do
		drawSlot(st, n)
	end
	drawTreadmill(st)
	st.loaded = true
	publish(st)
	player:SetAttribute("Loaded", true)
	player.CharacterAdded:Connect(function(character)
		onCharacter(st, character)
	end)
	if player.Character then
		task.spawn(onCharacter, st, player.Character)
	end
	if not canSave and not IS_STUDIO then
		notify(player, "⚠️ השמירה לא זמינה כרגע. נסו להיכנס שוב", "bad")
	end

	-- slower lookups last, so nobody waits for them
	player:SetAttribute("IsAdmin", isAdmin(player))
	if isAdmin(player) then
		player:SetAttribute("CanFly", true)
	end
	for _, pass in Config.Passes do
		if pass.Id ~= 0 and ownsPass(player, pass.Id) then
			player:SetAttribute(pass.Key, true)
		end
	end
	if states[player] == st then
		publish(st)
	end
end

local function onLeave(player: Player)
	local st = states[player]
	if not st then
		return
	end
	dropEgg(st)
	states[player] = nil
	for _, model in st.models do
		model:Destroy()
	end
	for n = 1, Config.MaxSlots do
		promptOn(slotPad(st, n)).Enabled = false
	end
	promptOn((st.base :: any).Treadmill.Upgrade).Enabled = false
	setSign(nil, st.base)
	usedBases[st.baseIndex] = nil
	if st.canSave and not closing then
		Data.save(player.UserId, st.data)
		Data.saveTop(player.UserId, st.data.Cash)
	end
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

game:BindToClose(function()
	closing = true
	local waiting = 0
	for player, st in states do
		if st.canSave then
			waiting += 1
			task.spawn(function()
				Data.save(player.UserId, st.data)
				Data.saveTop(player.UserId, st.data.Cash)
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait(0.1)
	end
end)

-- ===== loops =====

RunService.Heartbeat:Connect(function(dt)
	for _, st in states do
		stepChase(st, dt)
	end
end)

local TICK = 0.25
task.spawn(function()
	while true do
		task.wait(TICK)
		for player, st in states do
			local root = rootOf(player)
			if not st.loaded or not root then
				continue
			end
			-- treadmill
			local mill = Config.Treadmills[st.data.Tread]
			local training = inside((st.base :: any).Treadmill.Belt, root.Position, 9)
			player:SetAttribute("Training", training)
			if training and st.data.Speed < mill.Max then
				st.data.Speed = math.min(mill.Max, st.data.Speed + mill.Gain * TICK)
				publish(st)
			end
			-- bringing an egg home
			local carrying = st.carrying
			if carrying then
				if inside((st.base :: any).Floor, root.Position, 14) then
					if placeEgg(st, carrying.stage, carrying.variant) then
						dropEgg(st)
						publish(st)
						notify(player, "🥚 " .. Config.eggName(carrying.stage, carrying.variant) .. " בבסיס! היא מכניסה לך כסף", "good")
					elseif os.clock() - st.lastFullNotice > 4 then
						st.lastFullNotice = os.clock()
						notify(player, "הבסיס מלא! מכור ביצה או פתח מקום חדש", "bad")
					end
				elseif not st.chase and root.Position.Z > 4 then
					startChase(st, root) -- walked back out with the egg
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		for _, st in states do
			if not st.loaded then
				continue
			end
			addCash(st, income(st))
			for _, egg in st.data.Eggs do
				if egg.Left > 0 then
					egg.Left = math.max(0, egg.Left - 1)
					if egg.Left == 0 then
						drawSlot(st, egg.Slot)
						notify(st.player, "🐣 " .. Config.eggName(egg.Stage, egg.Variant) .. " בקעה! עכשיו היא מכניסה פי 2", "good")
					end
				end
				if st.labels[egg.Slot] then
					st.labels[egg.Slot].Text = labelText(st, egg)
				end
			end
			local pending = st.data.Pending[1]
			if pending and placeEgg(st, pending.Stage, pending.Variant) then
				table.remove(st.data.Pending, 1)
			end
			publish(st)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(90)
		for player, st in states do
			if st.canSave and states[player] == st then
				Data.save(player.UserId, st.data)
				Data.saveTop(player.UserId, st.data.Cash)
			end
		end
	end
end)

-- ===== top money board =====

local names: { [number]: string } = {}
local function nameOf(userId: number): string
	local online = Players:GetPlayerByUserId(userId)
	if online then
		return online.DisplayName
	end
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then name else "שחקן"
	end
	return names[userId]
end

task.spawn(function()
	local board = Map.Lobby.TopBoard.Gui
	local saved: { [number]: number } = {}
	local round = 0
	while true do
		if round % 12 == 0 then
			saved = Data.readTop() or saved
		end
		round += 1
		local merged = table.clone(saved)
		for player, st in states do
			if st.loaded then
				merged[player.UserId] = math.floor(st.data.Cash)
			end
		end
		local list = {}
		for userId, cash in merged do
			table.insert(list, { id = userId, cash = cash })
		end
		table.sort(list, function(a, b)
			return if a.cash == b.cash then a.id < b.id else a.cash > b.cash
		end)
		for i = 1, 10 do
			local entry = list[i]
			local medal = if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else i .. "."
			board["Row" .. i].Text = if entry then medal .. " " .. nameOf(entry.id) .. " - " .. Config.short(entry.cash) else ""
		end
		task.wait(5)
	end
end)
