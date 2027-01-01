-- גאומטריית האצטדיון. משמש גם את בונה המפה וגם את הקהל, כדי שכל אוהד יעמוד בדיוק במקומו.
local Geo = {}

Geo.A = 180 -- חצי אורך של קו היציע
Geo.B = 124
Geo.R = 40
Geo.SEAT = 2.6
Geo.AISLE = 1.8

Geo.Lower = { rows = 18, d0 = 4, y0 = 3, rise = 1.5, depth = 3 }
Geo.Upper = { rows = 14, d0 = 52, y0 = 40, rise = 2.1, depth = 3 }
Geo.ConcourseY = 30
Geo.TopY = 40 + 13 * 2.1

local function v(x, z)
	return Vector3.new(x, 0, z)
end

-- הסדר הוא משמאל לימין כפי שרואים מהמגרש
Geo.Sections = {
	{ id = "N", n = v(0, 1), half = Geo.B, len = 280, blocks = 8, vr = v(-1, 0) },
	{ id = "NW", corner = true, c = v(-140, 84), n0 = v(0, 1), n1 = v(-1, 0) },
	{ id = "W", n = v(-1, 0), half = Geo.A, len = 168, blocks = 5, vr = v(0, -1) },
	{ id = "SW", corner = true, c = v(-140, -84), n0 = v(-1, 0), n1 = v(0, -1) },
	{ id = "S", n = v(0, -1), half = Geo.B, len = 280, blocks = 8, vr = v(1, 0) },
	{ id = "SE", corner = true, c = v(140, -84), n0 = v(0, -1), n1 = v(1, 0) },
	{ id = "E", n = v(1, 0), half = Geo.A, len = 168, blocks = 5, vr = v(0, 1) },
	{ id = "NE", corner = true, c = v(140, 84), n0 = v(1, 0), n1 = v(0, 1) },
}
Geo.ById = {}
for i, s in Geo.Sections do
	s.index = i
	Geo.ById[s.id] = s
end

-- מסגרת בנקודה על היציע. הכיוון קדימה הוא אל המגרש. u = סטאדים בצלע ישרה, רדיאנים בפינה
function Geo.at(sec, u: number, d: number, y: number): CFrame
	if sec.corner then
		local c, s = math.cos(u), math.sin(u)
		local n = sec.n0 * c + sec.n1 * s
		local vr = sec.n1 * c - sec.n0 * s
		local p = sec.c + n * (Geo.R + d)
		return CFrame.fromMatrix(Vector3.new(p.X, y, p.Z), -vr, Vector3.yAxis, n)
	end
	local p = sec.n * (sec.half + d) + sec.vr * u
	return CFrame.fromMatrix(Vector3.new(p.X, y, p.Z), -sec.vr, Vector3.yAxis, sec.n)
end

-- גושי ישיבה בין מעברים: {u0, u1}
function Geo.blocks(sec)
	local out = {}
	if sec.corner then
		for i = 0, 1 do
			table.insert(out, { i * math.pi / 4, (i + 1) * math.pi / 4 })
		end
	else
		local w = sec.len / sec.blocks
		for i = 0, sec.blocks - 1 do
			table.insert(out, { -sec.len / 2 + i * w, -sec.len / 2 + (i + 1) * w })
		end
	end
	return out
end

function Geo.isGate(sec, tierName: string, blockIndex: number): boolean
	return sec.id == "E" and tierName == "Lower" and blockIndex == 3
end

-- עובר על כל מקומות העמידה ביציעים
function Geo.eachSeat(fn)
	for _, tierName in { "Lower", "Upper" } do
		local tier = Geo[tierName]
		for _, sec in Geo.Sections do
			for bi, b in Geo.blocks(sec) do
				if Geo.isGate(sec, tierName, bi) then
					continue
				end
				for r = 0, tier.rows - 1 do
					local d = tier.d0 + r * tier.depth + 1.5
					local y = tier.y0 + r * tier.rise
					local scale = if sec.corner then Geo.R + d else 1
					local len = (b[2] - b[1]) * scale - 2 * Geo.AISLE
					local n = math.floor(len / Geo.SEAT)
					local start = b[1] * scale + Geo.AISLE + (len - (n - 1) * Geo.SEAT) / 2
					for i = 0, n - 1 do
						fn(sec, tierName, r, (start + i * Geo.SEAT) / scale, d, y)
					end
				end
			end
		end
	end
end

-- מיקום יחסי סביב האצטדיון 0..1 (לגל)
function Geo.ring(sec, u: number): number
	local f = if sec.corner then u / (math.pi / 2) else u / sec.len + 0.5
	return (sec.index - 1 + f) / 8
end

return Geo
