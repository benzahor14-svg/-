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
	{ Id = "Sign", Label = "שלטים" },
}

-- הכיתוב על התפאורה ועל השלטים הגדולים. Signs משמש גם לשלטים שמחזיקים ביד.
Config.Decor = {
	Haifa = { Tifo = "העיר בירוק", Signs = { "הירוקים של הכרמל", "תמיד איתכם", "ירוק בלב", "חיפה שלנו" } },
	BeerSheva = { Tifo = "גאוות הנגב", Signs = { "המדבר באדום", "תמיד איתכם", "אדום בלב", "הדרום פה" } },
	Beitar = { Tifo = "העיר בצהוב שחור", Signs = { "ירושלים שלנו", "תמיד איתכם", "צהוב בלב", "הבירה פה" } },
} :: { [string]: any }

-- שירים. SoundId: מזהה של שיר שהעליתם לרובלוקס. 0 = קצב תופים מובנה.
-- Beat: ‏x תוף חזק, o תוף גבוה, - שקט. המילים מתחלפות על המסך.
Config.LineSeconds = 3.2
Config.Songs = {
	Haifa = {
		{ Name = "ירוק עולה", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "מהכרמל ועד הים", "כל היציע ירוק, כולם פה קמים", "חיפה, חיפה, תני עוד גול", "אנחנו איתך, שרים בקול!" } },
		{ Name = "כפיים חיפה", SoundId = 0, Beat = "x-x-ooo-", Lines = { "ידיים למעלה, כפיים ביחד", "מכבי חיפה, בלי טיפת פחד", "עוד התקפה, עוד מסירה", "היציע הירוק נותן שירה!" } },
	},
	BeerSheva = {
		{ Name = "אדום מהדרום", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "מהמדבר הגענו לכאן", "אדום על הצוואר, תוף וגם דגלן", "באר שבע, קדימה, אל השער", "כל הדרום שר עד אור השחר!" } },
		{ Name = "הנגב קופץ", SoundId = 0, Beat = "x-o-x-oo", Lines = { "הנגב קופץ, הרצפה רועדת", "הפועל באר שבע, הרוח עומדת", "שמאלה, ימינה, צעיף באוויר", "היציע האדום נותן עוד שיר!" } },
	},
	Beitar = {
		{ Name = "צהוב שחור", SoundId = 0, Beat = "x-x-xxx-x-o-ooo-", Lines = { "צהוב ושחור על כל היציע", "ירושלים שרה, הרגע הגיע", "בית\"ר, קדימה, תנו עוד אחד", "אנחנו פה, ביחד, יד ביד!" } },
		{ Name = "על החומות", SoundId = 0, Beat = "x--xo--o", Lines = { "על החומות מתנוסס הדגל", "כל העיר באה לראות כדורגל", "תוף ועוד תוף, קול ועוד קול", "ירושלים מחכה לגול!" } },
	},
} :: { [string]: any }

return Config
