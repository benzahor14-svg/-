--[[
	הגדרות המשחק - זה הקובץ היחיד שצריך לשנות בדרך כלל.
	All the game's tunable numbers live here.
]]
local Config = {}

-- ===== אדמינים =====
-- יוצר המשחק הוא אדמין אוטומטית. כדי להוסיף חברים: שימו כאן את ה-UserId שלהם, למשל { 123456, 789 }
Config.AdminUserIds = {} :: { number }

-- ===== רובקס =====
-- אחרי שיוצרים את המוצר באתר (Creator Dashboard > Monetization) מדביקים כאן את ה-Id במקום ה-0.
-- מוצר עם Id = 0 לא מוצג לשחקנים במשחק האמיתי. ב-Studio אפשר ללחוץ עליו ולבדוק בחינם.
-- Price הוא רק מחיר מוצע; המחיר האמיתי נקבע באתר ונטען משם.
Config.Passes = {
	{ Key = "DoubleCash", Id = 0, Price = 149, Icon = "💰", Name = "כסף כפול", Desc = "כל הביצים מכניסות פי 2 לתמיד" },
	{ Key = "FastLegs", Id = 0, Price = 99, Icon = "👟", Name = "נעלי טורבו", Desc = "+10 מהירות לתמיד" },
}
Config.Products = {
	{ Key = "Cash1", Id = 0, Price = 25, Icon = "💵", Name = "שק כסף", Desc = "5,000 כסף", Cash = 5_000 },
	{ Key = "Cash2", Id = 0, Price = 99, Icon = "💸", Name = "ארגז כסף", Desc = "100,000 כסף", Cash = 100_000 },
	{ Key = "Cash3", Id = 0, Price = 299, Icon = "🏦", Name = "כספת ענקית", Desc = "3 מיליון כסף", Cash = 3_000_000 },
	{ Key = "Shield3", Id = 0, Price = 35, Icon = "🛡️", Name = "3 מגנים", Desc = "מגן מציל אותך כשתופסים אותך", Shields = 3 },
	{ Key = "LavaEgg", Id = 0, Price = 79, Icon = "🥚", Name = "ביצת לבה זהובה", Desc = "ישר לבסיס שלך! צריך מקום פנוי", Egg = { Stage = 6, Variant = "Gold" } },
}

-- ===== שלבים =====
-- MonsterSpeed: כמה מהר המפלצת רצה. Income: כסף לשנייה מהביצה. Hatch: שניות עד בקיעה.
Config.Stages = {
	{ Name = "אחו", Egg = "ביצת אחו", Monster = "התרנגולת הזועפת", MonsterSpeed = 16, Income = 1, Hatch = 20,
		Ground = Color3.fromRGB(110, 200, 90), EggA = Color3.fromRGB(255, 250, 235), EggB = Color3.fromRGB(120, 210, 100), Body = Color3.fromRGB(250, 250, 245), Accent = Color3.fromRGB(230, 60, 50), Shape = "Bird" },
	{ Name = "חוף", Egg = "ביצת ים", Monster = "הסרטן הצובט", MonsterSpeed = 23, Income = 4, Hatch = 30,
		Ground = Color3.fromRGB(245, 220, 150), EggA = Color3.fromRGB(90, 200, 240), EggB = Color3.fromRGB(255, 240, 190), Body = Color3.fromRGB(240, 95, 65), Accent = Color3.fromRGB(255, 170, 110), Shape = "Crab" },
	{ Name = "ממתקים", Egg = "ביצת סוכרייה", Monster = "דובי גומי", MonsterSpeed = 31, Income = 15, Hatch = 45,
		Ground = Color3.fromRGB(255, 175, 215), EggA = Color3.fromRGB(255, 110, 180), EggB = Color3.fromRGB(255, 255, 255), Body = Color3.fromRGB(190, 90, 220), Accent = Color3.fromRGB(255, 200, 240), Shape = "Bear" },
	{ Name = "שלג", Egg = "ביצת קרח", Monster = "היטי", MonsterSpeed = 40, Income = 50, Hatch = 60,
		Ground = Color3.fromRGB(235, 245, 255), EggA = Color3.fromRGB(170, 230, 255), EggB = Color3.fromRGB(70, 130, 230), Body = Color3.fromRGB(215, 235, 250), Accent = Color3.fromRGB(80, 140, 220), Shape = "Horned" },
	{ Name = "ג'ונגל", Egg = "ביצת דינו", Monster = "דינו הרעב", MonsterSpeed = 50, Income = 180, Hatch = 80,
		Ground = Color3.fromRGB(50, 130, 70), EggA = Color3.fromRGB(150, 220, 80), EggB = Color3.fromRGB(110, 80, 50), Body = Color3.fromRGB(70, 170, 80), Accent = Color3.fromRGB(240, 200, 70), Shape = "Dino" },
	{ Name = "לבה", Egg = "ביצת לבה", Monster = "גולם הלבה", MonsterSpeed = 61, Income = 600, Hatch = 100,
		Ground = Color3.fromRGB(85, 55, 55), EggA = Color3.fromRGB(70, 45, 45), EggB = Color3.fromRGB(255, 120, 30), Body = Color3.fromRGB(75, 60, 65), Accent = Color3.fromRGB(255, 130, 30), Shape = "Horned" },
	{ Name = "חלל", Egg = "ביצת חלל", Monster = "החייזר", MonsterSpeed = 73, Income = 2_000, Hatch = 120,
		Ground = Color3.fromRGB(60, 50, 120), EggA = Color3.fromRGB(100, 60, 210), EggB = Color3.fromRGB(90, 255, 200), Body = Color3.fromRGB(110, 235, 150), Accent = Color3.fromRGB(60, 40, 130), Shape = "Alien" },
	{ Name = "ארץ הדרקון", Egg = "ביצת דרקון", Monster = "הדרקון", MonsterSpeed = 86, Income = 7_000, Hatch = 150,
		Ground = Color3.fromRGB(130, 65, 130), EggA = Color3.fromRGB(200, 40, 70), EggB = Color3.fromRGB(255, 205, 60), Body = Color3.fromRGB(200, 45, 65), Accent = Color3.fromRGB(255, 205, 60), Shape = "Dragon" },
}

-- סוגי ביצים מיוחדים (סיכוי שמופיעים בקן)
Config.Variants = {
	Normal = { Name = "", Mult = 1 },
	Gold = { Name = "זהב", Mult = 3, Chance = 0.10 },
	Rainbow = { Name = "קשת", Mult = 10, Chance = 0.02 },
}
Config.VariantOrder = { "Normal", "Gold", "Rainbow" }

Config.HatchedMult = 2 -- חיה שבקעה מכניסה פי 2
Config.SellSeconds = 30 -- מכירה = 30 שניות של הכנסה
Config.NestRespawn = 10

-- ===== המרדף =====
Config.ChaseGap = 35 -- מאיזה מרחק המפלצת מתחילה
Config.ChaseDelay = 1.2 -- שניות עד שהיא מתחילה לרוץ
Config.CatchRadius = 5

-- ===== הליכון =====
Config.StartSpeed = 18
Config.Treadmills = {
	{ Cost = 0, Max = 24, Gain = 0.15 },
	{ Cost = 300, Max = 32, Gain = 0.20 },
	{ Cost = 4_000, Max = 41, Gain = 0.25 },
	{ Cost = 30_000, Max = 51, Gain = 0.30 },
	{ Cost = 200_000, Max = 62, Gain = 0.35 },
	{ Cost = 1_200_000, Max = 74, Gain = 0.40 },
	{ Cost = 7_000_000, Max = 87, Gain = 0.45 },
	{ Cost = 40_000_000, Max = 100, Gain = 0.50 },
}
Config.AdminMaxSpeed = 200
Config.FlySpeed = 80

-- ===== בסיס =====
Config.StartSlots = 6
Config.SlotCosts = { 500, 8_000, 100_000, 1_000_000, 10_000_000, 60_000_000 } -- מקומות 7 עד 12
Config.MaxSlots = Config.StartSlots + #Config.SlotCosts

Config.MaxCash = 9e15
Config.StageLength = 140
Config.LaneHalfWidth = 40
Config.MaxPlayers = 8

function Config.eggIncome(stage: number, variant: string, hatched: boolean): number
	return Config.Stages[stage].Income * Config.Variants[variant].Mult * (if hatched then Config.HatchedMult else 1)
end

function Config.eggName(stage: number, variant: string): string
	local suffix = Config.Variants[variant].Name
	return Config.Stages[stage].Egg .. (if suffix ~= "" then " " .. suffix else "")
end

function Config.short(n: number): string
	local units = { { 1e15, "Q" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if n >= u[1] :: number then
			local v = math.floor(n / (u[1] :: number) * 10) / 10
			return (if v % 1 == 0 then string.format("%d", v) else string.format("%.1f", v)) .. u[2] :: string
		end
	end
	return string.format("%d", math.floor(n))
end

return Config
