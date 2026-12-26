-- בונה את Eilat.rbxl. הרצה מתיקיית eilat-roblox:  lune run build/build
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local B = require("./parts")
local buildMap = require("./map")
local Instance, Enum, Color3, Vector3, CFrame = roblox.Instance, roblox.Enum, roblox.Color3, roblox.Vector3, roblox.CFrame

local game = Instance.new("DataModel")
local function service(name)
	return game:GetService(name)
end

local workspace = service("Workspace")
workspace.StreamingEnabled = false
workspace.FallenPartsDestroyHeight = -100
workspace.Gravity = 196.2
Instance.new("Terrain").Parent = workspace
buildMap(workspace)
local camera = Instance.new("Camera")
camera.CFrame = B.lookAt(Vector3.new(90, 70, 190), Vector3.new(60, 10, 0))
camera.Parent = workspace
workspace.CurrentCamera = camera

local lighting = service("Lighting")
lighting.ClockTime = 15.7
lighting.GeographicLatitude = 29.5
lighting.Brightness = 2.9
lighting.Ambient = Color3.fromRGB(92, 92, 98)
lighting.OutdoorAmbient = Color3.fromRGB(122, 126, 134)
lighting.GlobalShadows = true
-- תאורה מציאותית: צבע ומתכת משקפים את השמיים. בטלפון חלש רובלוקס מורידה את האיכות לבד
lighting.Technology = Enum.Technology.Future
lighting.LightingStyle = Enum.LightingStyle.Realistic
lighting.EnvironmentDiffuseScale = 0.6
lighting.EnvironmentSpecularScale = 1
lighting.ShadowSoftness = 0.15
local rays = Instance.new("SunRaysEffect")
rays.Intensity = 0.05
rays.Spread = 0.7
rays.Parent = lighting
local sky = Instance.new("Atmosphere")
sky.Density = 0.3
sky.Color = Color3.fromRGB(204, 210, 218)
sky.Decay = Color3.fromRGB(222, 184, 150)
sky.Haze = 1.2
sky.Parent = lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.5
bloom.Size = 20
bloom.Threshold = 1.6
bloom.Parent = lighting

local starter = service("StarterPlayer")
starter.CharacterUseJumpPower = false
starter.CharacterJumpHeight = 7.2
starter.CharacterWalkSpeed = 16
local starterScripts = Instance.new("StarterPlayerScripts")
starterScripts.Parent = starter

local teams = service("Teams")
for name, color in { ["אזרחים"] = roblox.BrickColor.new("Bright yellow"), ["משטרה"] = roblox.BrickColor.new("Bright blue") } do
	local team = Instance.new("Team")
	team.Name = name
	team.TeamColor = color
	team.AutoAssignable = name == "אזרחים"
	team.Parent = teams
end

local storage = service("ReplicatedStorage")
local function scriptFile(class, name, path, parent)
	local s = Instance.new(class)
	s.Name = name
	s.Source = fs.readFile(path)
	s.Parent = parent
end
scriptFile("ModuleScript", "Config", "src/Config.luau", storage)
scriptFile("ModuleScript", "Phone", "src/Phone.luau", storage)
scriptFile("ModuleScript", "Style", "src/Style.luau", storage)
scriptFile("ModuleScript", "Ride", "src/Ride.luau", storage)
scriptFile("ModuleScript", "Skins", "src/Skins.luau", storage)
scriptFile("ModuleScript", "Play", "src/Play.luau", storage)
scriptFile("ModuleScript", "Logo", "src/Logo.luau", storage)
local remotes = B.folder(storage, "Remotes")
B.folder(remotes, "Request", "RemoteFunction")
for _, name in { "Push", "Shoot", "Effect" } do
	B.folder(remotes, name, "RemoteEvent")
end
scriptFile("ModuleScript", "Land", "src/Land.luau", service("ServerScriptService"))
scriptFile("ModuleScript", "Games", "src/Games.luau", service("ServerScriptService"))
scriptFile("ModuleScript", "Codes", "src/Codes.luau", service("ServerScriptService"))
local codeKey = Instance.new("StringValue")
codeKey.Name = "CodeKey"
codeKey.Parent = service("ServerScriptService")
scriptFile("Script", "Server", "src/Server.server.luau", service("ServerScriptService"))
scriptFile("LocalScript", "Client", "src/Client.client.luau", starterScripts)

local serverStorage = service("ServerStorage")
local vehicles = B.folder(serverStorage, "Vehicles")
local details = B.folder(storage, "VehicleDetails")
for id in B.vehicles do
	B.vehicleDetails(details, id, B.driveVehicle(vehicles, id))
end
local helmet = B.helmet(serverStorage)
local uniform = B.uniform(serverStorage)
require("./wear").build(serverStorage)
local tools = B.folder(serverStorage, "Tools")
local C, V = CFrame.new, Vector3.new
for id in B.weapons do
	B.gun(tools, id)
end
local function cardTool(name, title, card, color)
	local tool = B.tool(tools, name, "card", function(add)
		add("Handle", V(1.3, 0.8, 0.06), C(0, 0, 0), color)
		add("Photo", V(0.35, 0.45, 0.08), C(-0.4, 0, 0), 0xf2f4f7)
		add("Line", V(0.6, 0.1, 0.08), C(0.2, 0.12, 0), 0xf2f4f7)
		add("Line2", V(0.6, 0.1, 0.08), C(0.2, -0.1, 0), 0xf2f4f7)
	end)
	tool.Name = name
	tool.ToolTip = title
	tool:SetAttribute("Card", card)
	tool:SetAttribute("Title", title)
end
cardTool("IdCard", "תעודת זהות", "id", 0x14788c)
cardTool("License", "רישיון נהיגה", "license", 0xe0683c)
local phone = B.tool(tools, "Phone", "phone", function(add)
	-- המסך פונה לשחקן (+Z), המצלמות החוצה (-Z)
	local body, frame, glass = 0x2f3b45, 0x8f9aa3, 0x101216
	add("Handle", V(0.7, 1.46, 0.09), C(0, 0.35, 0), body)
	for _, s in { -1, 1 } do
		add("Side", V(1.4, 0.1, 0.1), C(s * 0.35, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2), frame, Enum.Material.Metal, "Cylinder")
		add("Edge", V(0.7, 0.1, 0.1), C(0, 0.35 + s * 0.71, 0), frame, Enum.Material.Metal, "Cylinder")
	end
	add("Glass", V(0.68, 1.4, 0.02), C(0, 0.35, 0.045), glass, Enum.Material.Glass)
	add("Screen", V(0.62, 1.34, 0.02), C(0, 0.35, 0.052), 0x2fb3c9, Enum.Material.Neon)
	add("Pill", V(0.16, 0.05, 0.02), C(0, 0.93, 0.06), glass)
	add("CameraBar", V(0.6, 0.3, 0.05), C(0, 0.84, -0.06), 0x3a4854)
	for i = -1, 1 do
		add("LensRing", V(0.05, 0.19, 0.19), C(i * 0.18, 0.84, -0.1) * CFrame.Angles(0, math.pi / 2, 0), frame, Enum.Material.Metal, "Cylinder")
		add("Lens", V(0.05, 0.14, 0.14), C(i * 0.18, 0.84, -0.11) * CFrame.Angles(0, math.pi / 2, 0), glass, Enum.Material.Glass, "Cylinder")
	end
end)
phone:SetAttribute("Title", "טלפון")
local torch = Instance.new("SpotLight")
torch.Name, torch.Enabled, torch.Range, torch.Angle, torch.Brightness = "Torch", false, 45, 60, 3
torch.Face = Enum.NormalId.Front
torch.Parent = phone.Handle
B.tool(tools, "Handcuffs", "cuffs", function(add)
	add("Handle", V(0.5, 0.12, 0.12), C(0, 0, 0), 0x8b9096, Enum.Material.Metal)
	for _, x in { -0.55, 0.55 } do
		for i = 0, 7 do
			local a = i * math.pi / 4
			add("Ring", V(0.12, 0.32, 0.12), C(x + math.cos(a) * 0.36, math.sin(a) * 0.36, 0) * CFrame.Angles(0, 0, a), 0xb9bec4, Enum.Material.Metal)
		end
	end
end):SetAttribute("Title", "אזיקים")

fs.writeFile("Eilat.rbxl", roblox.serializePlace(game)) -- בלי המפתח הסודי, כי הקובץ הזה ציבורי בגיטהאב
-- הקובץ לפרסום: עם המפתח של קודי המתנה, אותו מפתח שיש לבוט. לא עולה לגיטהאב
if fs.isFile("../eilat-discord/.env") then
	codeKey.Value = string.match(fs.readFile("../eilat-discord/.env"), "CODE_KEY=(%w+)") or ""
	if codeKey.Value ~= "" then
		fs.writeDir("private")
		fs.writeFile("private/Eilat.rbxl", roblox.serializePlace(game))
	end
end

-- נתונים לתצוגה מקדימה ולבדיקות (לא חלק מהמשחק)
local process = require("@lune/process")
if process.args[1] then
	local out = {}
	local workspace_ = game:GetService("Workspace")
	for _, p in game:GetDescendants() do
		if p:IsA("BasePart") and p.ClassName ~= "Terrain" and p:FindFirstAncestorOfClass("Workspace") then
			local c = { p.CFrame:GetComponents() }
			local gui = p:FindFirstChildOfClass("SurfaceGui")
			table.insert(out, {
				n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c, t = p.Transparency,
				g = p.Parent.Parent and p.Parent.Parent.Parent == workspace_.DisplayVehicles and "Display" or p.Parent.Name, cab = p:GetAttribute("Cabin"), drop = p:GetAttribute("Drop"), axis = p:GetAttribute("Axis"),
				k = p.ClassName == "WedgePart" and "Wedge" or p.ClassName == "Part" and p.Shape.Name or "Block",
				col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, r = p.Reflectance,
				tc = gui and "#" .. gui:FindFirstChildOfClass("TextLabel").TextColor3:ToHex(),
				text = gui and gui:FindFirstChildOfClass("TextLabel").Text, face = gui and gui.Face.Name,
			})
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
	local Land = require("../src/Land")
	local b, land = Land.Bounds, { x = {}, h = {}, c = {} }
	for x = b[1], b[2], 6 do
		for z = b[3], b[4], 6 do
			local h = Land.height(x, z)
			table.insert(land.h, math.round(h * 100) / 100)
			table.insert(land.c, (Land.isEast(x) and Land.Colors.East or Land.Colors.West)[Land.layer(x, h, z)])
		end
	end
	land.x = b
	fs.writeFile(process.args[1] .. ".land", serde.encode("json", land))
	local rigs = {}
	local function dump(list, model, parts)
		for _, p in parts do
			local weld = p:IsA("BasePart") and p:FindFirstChildOfClass("Weld")
			if weld then
				local mount, on = p:GetAttribute("Mount"), weld.Part0
				for _, base in model:GetChildren() do
					if mount and (base.Name == mount or base:GetAttribute("Wheel") == mount) then
						on = base
					end
				end
				local gui = p:FindFirstChildOfClass("SurfaceGui")
				table.insert(list, {
					n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, t = p.Transparency,
					k = p.ClassName == "Part" and p.Shape.Name or "Wedge", col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name,
					on = on.Name, flex = p:GetAttribute("Flex"), z = on.CFrame.Position.Z, x = on.CFrame.Position.X,
					text = gui and gui:FindFirstChildOfClass("TextLabel").Text, face = gui and gui.Face.Name,
					tc = gui and "#" .. gui:FindFirstChildOfClass("TextLabel").TextColor3:ToHex(),
				})
			end
		end
	end
	for _, model in vehicles:GetChildren() do
		for name, look in { [model.Name] = details[model.Name], [model.Name .. "_lite"] = model.Simple } do
			rigs[name] = {}
			dump(rigs[name], model, model:GetChildren())
			dump(rigs[name], model, look:GetChildren())
		end
	end
	for id in B.weapons do -- תצוגה מקדימה של הנשקים
		local list = {}
		for _, p in tools:FindFirstChild(id):GetChildren() do
			if p:IsA("BasePart") then
				table.insert(list, {
					n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { (C(0, 1, 0) * p.CFrame):GetComponents() }, t = p.Transparency,
					k = p.ClassName == "Part" and p.Shape.Name or "Wedge", col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name,
				})
			end
		end
		rigs["gun_" .. id] = list
	end
	fs.writeFile(process.args[1] .. ".rigs", serde.encode("json", rigs))
	local shell = {}
	for _, p in helmet:GetChildren() do
		table.insert(shell, {
			n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, t = 0, k = p.Shape.Name,
			col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, r = p.Reflectance,
		})
	end
	fs.writeFile(process.args[1] .. ".helmet", serde.encode("json", shell))
	local suit = {}
	for _, p in uniform:GetChildren() do
		local gui = p:FindFirstChildOfClass("SurfaceGui")
		table.insert(suit, {
			n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = p.Shape.Name, limb = p:GetAttribute("Limb"),
			col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, text = gui and gui:FindFirstChildOfClass("TextLabel").Text, face = gui and gui.Face.Name,
		})
	end
	fs.writeFile(process.args[1] .. ".uniform", serde.encode("json", suit))
	print("uniform:", #suit)
	print("parts:", #out)
end
print("built Eilat.rbxl")
