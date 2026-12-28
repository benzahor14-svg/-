-- lune run build/build.luau  ->  SammyOfer.rbxl
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local buildMap = require("./map")
local Instance, Enum, Color3, BrickColor = roblox.Instance, roblox.Enum, roblox.Color3, roblox.BrickColor

local function read(p) return fs.readFile("src/" .. p) end
local Config = luau.load(luau.compile(read("shared/Config.luau")), { environment = { Color3 = Color3 }, injectGlobals = true })()

local Art = luau.load(luau.compile(read("shared/Art.luau")), {
	environment = { Color3 = Color3, Vector2 = roblox.Vector2, UDim2 = roblox.UDim2, UDim = roblox.UDim, Enum = Enum, Instance = Instance, Font = roblox.Font },
	injectGlobals = true,
})()

local game = Instance.new("DataModel")
local function svc(n) return game:GetService(n) end
local function set(inst, props)
	for k, v in props do inst[k] = v end
	return inst
end
local function add(class, name, parent, props)
	local i = set(Instance.new(class), props or {})
	i.Name = name
	i.Parent = parent
	return i
end

local workspace = svc("Workspace")
set(workspace, { StreamingEnabled = false, FallenPartsDestroyHeight = -200 })
buildMap(Config, Art, workspace)

set(svc("Players"), { CharacterAutoLoads = false, RespawnTime = 3 })
set(svc("VoiceChatService"), { EnableDefaultVoice = true, UseAudioApi = Enum.AudioApiRollout.Enabled })
set(svc("TextChatService"), { ChatVersion = Enum.ChatVersion.TextChatService })
set(svc("StarterPlayer"), { CharacterWalkSpeed = 20 })

local lighting = svc("Lighting")
set(lighting, {
	ClockTime = 16.9, Brightness = 2.4, GlobalShadows = true, GeographicLatitude = 32,
	Ambient = Color3.fromRGB(96, 98, 110), OutdoorAmbient = Color3.fromRGB(138, 140, 152),
	EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.4,
	Technology = Enum.Technology.ShadowMap,
})
add("Atmosphere", "Atmosphere", lighting, { Density = 0.22, Haze = 1.2, Color = Color3.fromRGB(214, 206, 204), Decay = Color3.fromRGB(120, 110, 130) })
add("BloomEffect", "Bloom", lighting, { Intensity = 0.5, Size = 22, Threshold = 1.6 })
add("SunRaysEffect", "Sun", lighting, { Intensity = 0.06, Spread = 0.7 })
add("ColorCorrectionEffect", "Color", lighting, { Saturation = 0.12, Contrast = 0.06 })

local rs = svc("ReplicatedStorage")
add("ModuleScript", "Config", rs, { Source = read("shared/Config.luau") })
add("ModuleScript", "Art", rs, { Source = read("shared/Art.luau") })
local data = add("Folder", "LogoData", rs)
for _, f in fs.readDir("src/shared/logos") do
	add("ModuleScript", string.gsub(f, "%.luau$", ""), data, { Source = read("shared/logos/" .. f) })
end
local remotes = add("Folder", "Remotes", rs)
for _, n in { "Choose", "Chant", "Admin", "Notice", "Sticker", "Code", "MicScope" } do add("RemoteEvent", n, remotes) end

local sss = svc("ServerScriptService")
add("Script", "Main", sss, { Source = read("server/Main.server.luau") })
add("ModuleScript", "Gear", sss, { Source = read("server/Gear.luau") })

local sps = add("StarterPlayerScripts", "StarterPlayerScripts", svc("StarterPlayer"))
add("LocalScript", "Main", sps, { Source = read("client/Main.client.luau") })
add("LocalScript", "Logos", sps, { Source = read("client/Logos.client.luau") })
add("LocalScript", "Effects", sps, { Source = read("client/Effects.client.luau") })
add("LocalScript", "Crowd", sps, { Source = read("client/Crowd.client.luau") })
add("LocalScript", "Loading", svc("ReplicatedFirst"), { Source = read("client/Loading.client.luau") })

local usedColors = {}
for _, id in Config.ClubOrder do
	local c = Config.Clubs[id]
	local color = BrickColor.new(c.TeamColor)
	assert(color.Name == c.TeamColor and not usedColors[color.Name], "TeamColor: " .. id)
	usedColors[color.Name] = true
	add("Team", c.Name, svc("Teams"), { AutoAssignable = false, TeamColor = BrickColor.new(c.TeamColor) })
end

fs.writeFile("SammyOfer.rbxl", roblox.serializePlace(game))
local n = 0
for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
print("SammyOfer.rbxl", n .. " parts")
