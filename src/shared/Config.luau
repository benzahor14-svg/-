--!strict
-- כל ההגדרות של המשחק במקום אחד
local Config = {}

-- מנהלים נוספים. בעל המשחק הוא מנהל אוטומטית, וכך גם כל מי שמריץ ב-Studio.
Config.AdminNames = {} :: { string } -- לדוגמה: { "MyFriend123" }
Config.AdminUserIds = {} :: { number }

Config.MaxOrganizers = 5 -- כמה אנשי ארגון מותר בכל קבוצה
Config.FlareSeconds = 45 -- כמה זמן אבוקה בוערת
Config.ChantCooldown = 3

Config.ClubOrder = { "Haifa", "BeerSheva", "Beitar" }

-- ShirtId / PantsId: אפשר לשים מזהה של Shirt/Pants שהעליתם לרובלוקס. 0 = מדים מובנים.
Config.Clubs = {
	Haifa = {
		Name = "מכבי חיפה",
		Short = "חיפה",
		Primary = Color3.fromRGB(0, 122, 61),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Dark green",
		ShirtId = 0,
		PantsId = 0,
	},
	BeerSheva = {
		Name = "הפועל באר שבע",
		Short = "באר שבע",
		Primary = Color3.fromRGB(208, 22, 32),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(208, 22, 32),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Bright red",
		ShirtId = 0,
		PantsId = 0,
	},
	Beitar = {
		Name = 'בית"ר ירושלים',
		Short = 'בית"ר',
		Primary = Color3.fromRGB(255, 205, 0),
		Secondary = Color3.fromRGB(20, 20, 20),
		Shorts = Color3.fromRGB(20, 20, 20),
		OnPrimary = Color3.fromRGB(20, 20, 20),
		TeamColor = "Bright yellow",
		ShirtId = 0,
		PantsId = 0,
	},
} :: { [string]: any }

-- הקריאות שאיש ארגון שולח מהמיקרופון. %s מוחלף בשם הקבוצה.
Config.Chants = {
	{ Label = "קדימה!", Text = "קדימה %s!", Cheer = true },
	{ Label = "כולם לקפוץ", Text = "כל היציע קופץ!", Jump = true },
	{ Label = "דגלים למעלה", Text = "דגלים וצעיפים למעלה!", Cheer = true },
	{ Label = "כפיים", Text = "כפיים, כל היציע ביחד!", Cheer = true },
	{ Label = "לא שומעים אתכם", Text = "לא שומעים אתכם! יותר חזק!", Cheer = true },
}

Config.Items = {
	{ Id = "Flag", Label = "דגלים" },
	{ Id = "Flare", Label = "אבוקות" },
	{ Id = "Clothes", Label = "בגדי קבוצה" },
	{ Id = "BigFlag", Label = "דגלי ענק" },
	{ Id = "Mic", Label = "מיקרופון" },
}

return Config
