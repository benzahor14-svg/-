--!strict
-- הרי אילת: פונקציית גובה אחת. השרת הופך אותה ל-Terrain חלק, והבנייה מציירת ממנה הרים פשוטים לגיבוי
local Land = {}

local CELL = 4
local BOTTOM, TOP = -8, 168
Land.Bounds = { -552, 600, -520, 472 } -- x0, x1, z0, z1

-- כמה עמוק בתוך ההרים (0 ומטה: העיר והים)
local function depthAt(x: number, z: number): number
	return math.max(-338 - x, -308 - z, x - 372)
end

local function ridge(x: number, z: number, size: number, shift: number): number
	return 1 - math.min(math.abs(math.noise(x / size, z / size, shift)) * 2.2, 1)
end

function Land.height(x: number, z: number): number
	local depth = depthAt(x, z)
	depth += math.noise(x / 60, z / 60, 3.7) * 26 -- קו רגלי ההר לא ישר
	if depth <= 0 or depthAt(x, z) <= 0 then
		return -6
	end
	-- עולה מהעיר, ויורד בחזרה בצד הרחוק
	local rise = math.min(depth / 105, 1) ^ 0.85 * math.clamp((235 - depth) / 60, 0, 1)
	local big, mid = ridge(x, z, 190, 1.3), ridge(x + 40, z, 74, 8.1)
	local small = ridge(x, z + 90, 27, 5.5)
	local h = 26 + 74 * big ^ 1.5 + 36 * mid * big + 9 * small + 5 * math.noise(x / 11, z / 11, 2.2)
	return rise * h - 3
end

-- שכבות סלע: כמעט אופקיות, עם גליות. מחזיר מספר שכבה 1 עד 4, או 0 לחול ברגלי ההר
function Land.layer(x: number, y: number, z: number): number
	if y < 5 + math.noise(x / 24, z / 24, 9.4) * 7 then
		return 0
	end
	local band = y + x * 0.05 + math.noise(x / 90, z / 90, 4.4) * 26 + math.noise(x / 17, z / 17, y / 17) * 5
	local kinds = { 1, 2, 1, 3, 2, 4, 1, 3 }
	return kinds[math.floor(band / 8.5) % #kinds + 1]
end

function Land.isEast(x: number): boolean
	return x > 330
end

Land.Colors = {
	West = { [0] = 0xcda77a, 0xa9694a, 0x8b4f3b, 0xb97f58, 0xc99b74 },
	East = { [0] = 0xcda77a, 0x9a7a7b, 0x84686f, 0xa98a86, 0xb89d92 },
}

-- בונה את ההרים בחתיכות, עם הפסקה קצרה ביניהן כדי שהשרת לא ייתקע
function Land.build(terrain: any, pause: () -> ())
	local mats = Enum.Material
	local west: any = { [0] = mats.Sand, mats.Sandstone, mats.Rock, mats.Ground, mats.Limestone }
	local east: any = { [0] = mats.Sand, mats.Slate, mats.Basalt, mats.Mud, mats.Pavement }
	for _, side in { { west, Land.Colors.West }, { east, Land.Colors.East } } do
		for i, material in side[1] :: any do
			local c = (side[2] :: any)[i]
			terrain:SetMaterialColor(material, Color3.fromRGB(c // 65536, c // 256 % 256, c % 256))
		end
	end
	local b = Land.Bounds
	local levels = (TOP - BOTTOM) / CELL
	local step = 128
	for x0 = b[1], b[2] - CELL, step do
		for z0 = b[3], b[4] - CELL, step do
			local nx = math.min(step, b[2] - x0) // CELL
			local nz = math.min(step, b[4] - z0) // CELL
			local heights, found = {}, false
			for i = 1, nx do
				heights[i] = {}
				for k = 1, nz do
					local h = Land.height(x0 + (i - 0.5) * CELL, z0 + (k - 0.5) * CELL)
					heights[i][k] = h
					found = found or h > -3
				end
			end
			if found then
				local materials, amounts = {}, {}
				for i = 1, nx do
					local x = x0 + (i - 0.5) * CELL
					local kinds: any = Land.isEast(x) and east or west
					materials[i], amounts[i] = {}, {}
					for j = 1, levels do
						local y = BOTTOM + (j - 1) * CELL
						local row, fill = table.create(nz, mats.Air), table.create(nz, 0)
						for k = 1, nz do
							local amount = heights[i][k] > -3 and math.clamp((heights[i][k] - y) / CELL, 0, 1) or 0
							if amount > 0 then
								fill[k] = amount
								-- בפנים לא רואים, ולכן מחשבים שכבה רק ליד פני השטח
								row[k] = heights[i][k] - y < 28 and kinds[Land.layer(x, y, z0 + (k - 0.5) * CELL)] or kinds[2]
							end
						end
						materials[i][j], amounts[i][j] = row, fill
					end
				end
				terrain:WriteVoxels(Region3.new(Vector3.new(x0, BOTTOM, z0), Vector3.new(x0 + nx * CELL, TOP, z0 + nz * CELL)), CELL, materials, amounts)
				pause()
			end
		end
	end
end

return Land
