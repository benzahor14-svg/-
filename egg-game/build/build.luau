-- lune run build/build.luau : turns the Rojo output into the finished place with the map inside.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local input, output = process.args[1], process.args[2]
local game = roblox.deserializePlace(fs.readFile(input))
local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")

local env = {
	Instance = roblox.Instance, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Color3 = roblox.Color3,
	UDim2 = roblox.UDim2, UDim = roblox.UDim, Enum = roblox.Enum, Font = roblox.Font, Random = nil,
	script = { Parent = { Config = "Config", Models = "Models" } },
}
-- small deterministic stand-in for Roblox's Random
env.Random = {
	new = function(seed: number)
		local state = seed
		return {
			NextNumber = function(_, low: number?, high: number?)
				state = (state * 1103515245 + 12345) % 2147483648
				local t = state / 2147483648
				return (low or 0) + t * ((high or 1) - (low or 0))
			end,
		}
	end,
}
local cache = {}
env.require = function(name: string)
	if not cache[name] then
		cache[name] = luau.load(shared:FindFirstChild(name).Source, { debugName = name, environment = env })()
	end
	return cache[name]
end
local build = luau.load(fs.readFile("build/MapBuilder.luau"), { debugName = "MapBuilder", environment = env })()
build(game:GetService("Workspace"), game:GetService("Lighting"))
fs.writeFile(output, roblox.serializePlace(game))
print("wrote " .. output)
