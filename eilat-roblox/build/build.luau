-- בונה את Eilat.rbxl. הרצה מתיקיית eilat-roblox:  lune run build/build
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local B = require("./parts")
local buildMap = require("./map")
local Instance, Enum, Color3, Vector3, CFrame = roblox.Instance, roblox.Enum, roblox.Color3, roblox.Vector3, roblox.CFrame
local UDim, UDim2, ColorSequence, ColorSequenceKeypoint = roblox.UDim, roblox.UDim2, roblox.ColorSequence, roblox.ColorSequenceKeypoint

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
local Suit = require("./suit")
local uniform, outfits = Suit.police(serverStorage), Suit.build(storage)
local wear = require("./wear").build(serverStorage)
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
	-- המסך פונה לשחקן (+Z), המצלמות החוצה (-Z). מסגרת טיטניום, גב זכוכית ובליטת מצלמות
	local metal, back, dark = 0xb9b2a8, 0x23415c, 0x07080b
	local Metal, Glass, turn, up = Enum.Material.Metal, Enum.Material.Glass, CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2)
	local function slab(name, w, h, t, r, at, color, material) -- לוח עם פינות עגולות
		add(name, V(w - 2 * r, h, t), at, color, material)
		add(name, V(w, h - 2 * r, t), at, color, material)
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				add(name, V(t, 2 * r, 2 * r), at * C(x * (w / 2 - r), y * (h / 2 - r), 0) * turn, color, material, "Cylinder")
			end
		end
	end
	local mid = C(0, 0.35, 0)
	slab("Handle", 0.78, 1.6, 0.075, 0.13, mid, metal, Metal)
	slab("Back", 0.74, 1.56, 0.02, 0.115, mid * C(0, 0, -0.036), back, Glass)
	slab("Glass", 0.75, 1.57, 0.02, 0.12, mid * C(0, 0, 0.034), dark, Enum.Material.SmoothPlastic)
	add("Screen", V(0.7, 1.52, 0.012), mid * C(0, 0, 0.042), dark, Enum.Material.SmoothPlastic)
	-- מדף מצלמות לכל הרוחב, שלוש עדשות, פלאש וחיישן
	slab("Camera", 0.7, 0.46, 0.05, 0.12, mid * C(0, 0.51, -0.06), 0x2b4d6b, Metal)
	for _, at in { { 0.2, 0.62 }, { 0.2, 0.4 }, { 0.0, 0.51 } } do
		add("LensRing", V(0.05, 0.19, 0.19), mid * C(at[1], at[2], -0.095) * turn, 0xd8d1c7, Metal, "Cylinder")
		add("LensBody", V(0.055, 0.165, 0.165), mid * C(at[1], at[2], -0.096) * turn, dark, nil, "Cylinder")
		add("Lens", V(0.057, 0.1, 0.1), mid * C(at[1], at[2], -0.097) * turn, 0x1c2f66, Glass, "Cylinder")
		add("LensDot", V(0.059, 0.026, 0.026), mid * C(at[1] - 0.02, at[2] + 0.022, -0.097) * turn, 0xa9c8ff, Enum.Material.Neon, "Cylinder")
	end
	add("Flash", V(0.02, 0.075, 0.075), mid * C(-0.22, 0.62, -0.086) * turn, 0xfff2cf, Enum.Material.Neon, "Cylinder")
	add("Sensor", V(0.02, 0.07, 0.07), mid * C(-0.22, 0.4, -0.086) * turn, dark, nil, "Cylinder")
	-- סמל מקורי: שמש וגל
	add("Logo", V(0.012, 0.13, 0.13), mid * C(0, -0.08, -0.043) * turn, 0xd8d1c7, Metal, "Cylinder")
	for i = -1, 1 do
		add("Logo", V(0.09, 0.022, 0.012), mid * C(i * 0.075, -0.19, -0.043) * CFrame.Angles(0, 0, i % 2 == 0 and 0.3 or -0.3), 0xd8d1c7, Metal)
	end
	for _, key in { { -0.395, 0.5, 0.09 }, { -0.395, 0.33, 0.16 }, { -0.395, 0.13, 0.16 }, { 0.395, 0.28, 0.24 } } do
		add("Key", V(key[3], 0.03, 0.03), mid * C(key[1], key[2], 0) * up, 0x9c958b, Metal, "Cylinder")
	end
	for i = -2, 2 do -- רמקול ושקע טעינה למטה
		add("Port", V(i == 0 and 0.12 or 0.03, 0.01, 0.026), mid * C(i * 0.09 + (i == 0 and 0 or math.sign(i) * 0.03), -0.8, 0), dark)
	end
end)
phone:SetAttribute("Title", "טלפון")
do -- מסך הבית נראה גם על המכשיר עצמו, לכל השחקנים
	local face = Instance.new("SurfaceGui")
	face.Name, face.Face, face.LightInfluence = "Face", Enum.NormalId.Back, 0
	face.SizingMode, face.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 200
	face.Parent = phone.Screen
	local function frame(x, y, w, h, color, radius, parent)
		local f = Instance.new("Frame")
		f.Position, f.Size, f.BackgroundColor3, f.BorderSizePixel = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), B.rgb(color), 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = f
		f.Parent = parent or face
		return f
	end
	local wall = frame(0, 0, 140, 304, 0xffffff, 20)
	local blend = Instance.new("UIGradient")
	blend.Rotation = 90
	blend.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, B.rgb(0x12688f)), ColorSequenceKeypoint.new(0.55, B.rgb(0xe2577a)), ColorSequenceKeypoint.new(1, B.rgb(0xffb25c)) })
	blend.Parent = wall
	frame(50, 7, 40, 12, 0x000000, 6)
	frame(8, 28, 59, 46, 0x2b2f45, 11).BackgroundTransparency = 0.45
	frame(73, 28, 59, 46, 0x2b2f45, 11).BackgroundTransparency = 0.45
	for i, color in { 0x3cb371, 0x5a7cf0, 0x2b3142, 0xc8304a, 0xf78b4d, 0x2aa3d8, 0xf0862e, 0x8a3cd8, 0x4aa8e6, 0x6b7482, 0x8f98a4, 0x252a36 } do
		frame(9 + (i - 1) % 4 * 32, 84 + (i - 1) // 4 * 38, 26, 26, color, 8)
	end
	frame(7, 258, 126, 38, 0xffffff, 14).BackgroundTransparency = 0.65
	for i, color in { 0x3cb371, 0x34c26a, 0xf26a4d } do
		frame(20 + (i - 1) * 38, 264, 26, 26, color, 8)
	end
end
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
	for _, id in { "bat", "pistol", "rifle", "shotgun", "smg", "sniper", "Phone" } do -- תצוגה מקדימה של הנשקים והטלפון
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
	local looks = { uniform = uniform, o_street = outfits.o_street, o_suit = outfits.o_suit, o_biker = outfits.o_biker, o_astro = outfits.o_astro }
	for _, model in wear:GetChildren() do
		looks[model.Name] = model
	end
	for id, model in looks do
		local suit = {}
		for _, p in model:GetChildren() do
			local gui = p:FindFirstChildOfClass("SurfaceGui")
			table.insert(suit, {
				n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = p.Shape.Name, limb = p:GetAttribute("Limb"), t = p.Transparency,
				col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, text = gui and gui:FindFirstChildOfClass("TextLabel").Text, face = gui and gui.Face.Name,
				tc = gui and "#" .. gui:FindFirstChildOfClass("TextLabel").TextColor3:ToHex(),
			})
		end
		fs.writeFile(process.args[1] .. "." .. id, serde.encode("json", suit))
		print(id, #suit)
	end
	print("parts:", #out)
end
print("built Eilat.rbxl")
