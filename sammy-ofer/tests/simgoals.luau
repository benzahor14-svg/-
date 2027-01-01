-- ממוצע גולים ב-40 משחקים
local fs, luau = require("@lune/fs"), require("@lune/luau")
local Random = { new = function(s) s = s * 7919 + 1 local function n() s = s * 48271 % 2147483647 return s / 2147483647 end
	return { NextNumber = function(_, a, b) return if a then a + n() * (b - a) else n() end } end }
local Sim = luau.load(luau.compile(fs.readFile("src/server/MatchSim.luau")), { injectGlobals = true, environment = { Random = Random } })()
local h, a, shots = 0, 0, 0
for g = 1, 40 do
	local m = Sim.new(g)
	for half = 1, 2 do
		m:startHalf(half)
		for _ = 1, 1500 do for _, e in m:step(0.1, 55) do
			if e[1] == "goal" then if e[2] == 1 then h += 1 else a += 1 end elseif e[1] == "shot" then shots += 1 end end
			for _, p in m.players do assert(p.x == p.x and math.abs(p.x) < 165 and math.abs(p.z) < 100, "player out of bounds") end
		end
	end
end
print("home", h / 40, "away", a / 40, "shots", shots / 40)
