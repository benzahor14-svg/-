--!strict
-- כל ההגדרות של המשחק במקום אחד
local Config = {}

-- מנהלים נוספים. בעל המשחק הוא מנהל אוטומטית, וכך גם כל מי שמריץ ב-Studio.
Config.AdminNames = {} :: { string } -- לדוגמה: { "MyFriend123" }
Config.AdminUserIds = {} :: { number }
-- קוד האדמינים לא נשמר כאן! בעל המשחק קובע אותו מתוך המשחק: אדמין > קוד אדמינים.
Config.CodeMinLength = 6
Config.CodeTries = 5 -- כמה ניסיונות עד חסימה
Config.CodeLockSeconds = 120

Config.MaxOrganizers = 5 -- כמה אנשי ארגון מותר בכל קבוצה
Config.StickersPerPlayer = 12
Config.FlareSeconds = 45 -- כמה זמן אבוקה בוערת
Config.ChantCooldown = 3

-- הסמלים הרשמיים: מספר התמונה (Decal או Image) ברובלוקס. 0 = עדיין אין, ומוצג רק שם הקבוצה.
Config.Logos = {
	Haifa = 93704152117224,
	BeerSheva = 7258356448,
	Beitar = 17216281311,
	MaccabiTA = 77718460734897,
	HapoelTA = 0,
	Netanya = 98294630265073,
	HapoelHaifa = 0,
	Sakhnin = 0,
	KiryatShmona = 0,
	Tiberias = 0,
	HapoelPT = 0,
	MaccabiPT = 0,
	RamatGan = 0,
	HapoelJLM = 0,
} :: { [string]: number }

-- חיתוך (x, y, רוחב, גובה מתוך 420) לתמונה שיש בה רקע מסביב לסמל
Config.LogoCrop = {
	MaccabiTA = { 30, 14, 360, 384 },
} :: { [string]: { number } }

-- 14 קבוצות ליגת העל, עונת 2026/27. הסדר הוא הסדר בתפריט.
-- ShirtId / PantsId: מזהה של Shirt/Pants שהעליתם לרובלוקס. 0 = מדים מובנים.
-- Known: שיר מוכר של הקהל לפי כתבות. המזהה שלו ב-Config.RealSongs, או נשמר מתוך המשחק (אדמין > שירים > שמור).
-- Songs: מילים מקוריות. Beat: ‏x תוף חזק, o תוף גבוה, - שקט.
Config.ClubOrder = {
	"Haifa",
	"BeerSheva",
	"Beitar",
	"MaccabiTA",
	"HapoelTA",
	"Netanya",
	"HapoelHaifa",
	"Sakhnin",
	"KiryatShmona",
	"Tiberias",
	"HapoelPT",
	"MaccabiPT",
	"RamatGan",
	"HapoelJLM",
}

-- מזהי השירים האמיתיים ברובלוקס. 0 = עוד לא הועלה. מה שנשמר מתוך המשחק גובר על זה.
Config.RealSongs = {
	Haifa = 0,
	BeerSheva = 0,
	Beitar = 0,
	MaccabiTA = 0,
	HapoelTA = 0,
	Netanya = 0,
	HapoelHaifa = 0,
	Sakhnin = 0,
	KiryatShmona = 0,
	Tiberias = 0,
	HapoelPT = 1846418194, -- בטהובן, אודה לשמחה (הקלטת תזמורת)
	MaccabiPT = 0,
	RamatGan = 0,
	HapoelJLM = 0,
} :: { [string]: number }

-- הקלטות מהספרייה הרשמית של רובלוקס, לכל הקבוצות
Config.Music = {
	{ Name = "אולה אולה", SoundId = 1836352563 },
	{ Name = "כדורגל", SoundId = 1841782399 },
	{ Name = "תופים", SoundId = 1841234704 },
	{ Name = "הבה נגילה", SoundId = 1845924914 },
	{ Name = "קהל", SoundId = 9119562527 },
}

-- שם ארגון האוהדים. קבוצה שלא מופיעה כאן מקבלת "ארגון" ושם הקבוצה.
Config.OrgNames = {
	Haifa = "הקופים הירוקים",
	BeerSheva = "אולטרה סאות'",
	MaccabiTA = "מכבי פנאטיקס",
	HapoelTA = "אולטראס הפועל",
	Netanya = "דיימונדס ארמי",
	HapoelHaifa = "אולטראס גייט 5",
	Beitar = "גוב האריות",
	Sakhnin = "אולטראס סכנין 03",
	KiryatShmona = "בלו ליונס 07",
	Tiberias = "אולטראס טבריה",
	HapoelPT = "הכחולה",
	MaccabiPT = "מן אין בלו",
	HapoelJLM = "הבריגדה",
} :: { [string]: string }

Config.Clubs = {
	Haifa = {
		Name = "מכבי חיפה",
		Short = "מ. חיפה",
		Primary = Color3.fromRGB(0, 122, 61),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Dark green",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "הירוקים מהכרמל",
		Signs = { "ירוק בלב", "הכרמל פה", "תמיד איתכם" },
		Known = "מי לא יבוא",
		Songs = {
			{ Name = "ירוק עולה", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "מהכרמל ועד הים", "כל היציע ירוק, כולם פה קמים", "חיפה, חיפה, תני עוד גול", "אנחנו איתך, שרים בקול!" } },
			{ Name = "כפיים חיפה", SoundId = 0, Beat = "x-o-x-oo", Lines = { "ידיים למעלה, כפיים ביחד", "מכבי חיפה, בלי טיפת פחד", "עוד התקפה, עוד מסירה", "היציע הירוק נותן שירה!" } },
		},
	},
	BeerSheva = {
		Name = "הפועל באר שבע",
		Short = "באר שבע",
		Primary = Color3.fromRGB(208, 22, 32),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(208, 22, 32),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Bright red",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "גאוות הנגב",
		Signs = { "הדרום פה", "המדבר באדום", "תמיד איתכם" },
		Known = "כל היציע עכשיו משתולל",
		Songs = {
			{ Name = "אדום מהדרום", SoundId = 0, Beat = "x-x-ooo-", Lines = { "מהמדבר הגענו לכאן", "אדום על הצוואר, תוף וגם דגלן", "באר שבע, קדימה, אל השער", "כל הדרום שר עד אור השחר!" } },
			{ Name = "הנגב קופץ", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "הנגב קופץ, הרצפה רועדת", "הפועל באר שבע, הרוח עומדת", "שמאלה, ימינה, צעיף באוויר", "היציע האדום נותן עוד שיר!" } },
		},
	},
	Beitar = {
		Name = "בית\"ר ירושלים",
		Short = "בית\"ר",
		Primary = Color3.fromRGB(255, 205, 0),
		Secondary = Color3.fromRGB(20, 20, 20),
		Shorts = Color3.fromRGB(20, 20, 20),
		OnPrimary = Color3.fromRGB(20, 20, 20),
		TeamColor = "Bright yellow",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "העיר בצהוב שחור",
		Signs = { "ירושלים שלנו", "הבירה פה", "תמיד איתכם" },
		Known = "לעולם לא תיפלי",
		Songs = {
			{ Name = "צהוב שחור", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "צהוב ושחור על כל היציע", "ירושלים שרה, הרגע הגיע", "בית\"ר, קדימה, תנו עוד אחד", "אנחנו פה, ביחד, יד ביד!" } },
			{ Name = "על החומות", SoundId = 0, Beat = "x-x-ooo-", Lines = { "על החומות מתנוסס הדגל", "כל העיר באה לראות כדורגל", "תוף ועוד תוף, קול ועוד קול", "ירושלים מחכה לגול!" } },
		},
	},
	MaccabiTA = {
		Name = "מכבי תל אביב",
		Short = "מכבי ת\"א",
		Primary = Color3.fromRGB(255, 221, 0),
		Secondary = Color3.fromRGB(18, 52, 140),
		Shorts = Color3.fromRGB(18, 52, 140),
		OnPrimary = Color3.fromRGB(18, 52, 140),
		TeamColor = "New Yeller",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "צהוב כחול על העיר",
		Signs = { "העיר שלנו", "צהוב עד הסוף", "תמיד איתכם" },
		Known = "מכבי זה אצלי בלב",
		Songs = {
			{ Name = "העיר הצהובה", SoundId = 0, Beat = "x-o-x-oo", Lines = { "מהים ועד המגדלים", "צהוב וכחול, אנחנו גדולים", "מכבי, תני לנו עוד שער", "תל אביב ערה עד השחר!" } },
			{ Name = "עוד אחד", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "עוד אחד, ועוד אחד", "כל היציע שר כאחד", "צעיף צהוב עף באוויר", "מכבי תל אביב, זה השיר!" } },
		},
	},
	HapoelTA = {
		Name = "הפועל תל אביב",
		Short = "הפועל ת\"א",
		Primary = Color3.fromRGB(215, 25, 35),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Really red",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "אדום זורח",
		Signs = { "אדומים עד הסוף", "תל אביב אדומה", "תמיד איתכם" },
		Known = "אדום עולה בבלומפילד",
		Songs = {
			{ Name = "זריחה אדומה", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "השמש זורחת, צבעה אדום", "הפועל עולה, כמו בחלום", "יד על הלב ושיר ביציע", "תל אביב, הרגע הגיע!" } },
			{ Name = "לב אדום", SoundId = 0, Beat = "x-o-x-oo", Lines = { "לב אדום פועם חזק", "תוף מרעים, הקהל לא שתק", "הפועל, הפועל, עוד התקפה", "כל הגוש פה בתקופה יפה!" } },
		},
	},
	Netanya = {
		Name = "מכבי נתניה",
		Short = "נתניה",
		Primary = Color3.fromRGB(250, 184, 0),
		Secondary = Color3.fromRGB(20, 20, 20),
		Shorts = Color3.fromRGB(20, 20, 20),
		OnPrimary = Color3.fromRGB(20, 20, 20),
		TeamColor = "Deep orange",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "היהלומים",
		Signs = { "עיר היהלומים", "נוצצים בצהוב", "תמיד איתכם" },
		Known = "ברגעים",
		Songs = {
			{ Name = "יהלום בשמש", SoundId = 0, Beat = "x-x-ooo-", Lines = { "יהלום נוצץ מול הים", "נתניה באה, קמים כולם", "צהוב ושחור על כל הגלים", "היום מנצחים, היהלומים!" } },
			{ Name = "רוח מהים", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "רוח מהים, דגל בשמיים", "נתניה שרה, מכים כפיים", "מסירה, בעיטה, הרשת זזה", "איזו קבוצה, איזו עוצמה!" } },
		},
	},
	HapoelHaifa = {
		Name = "הפועל חיפה",
		Short = "ה. חיפה",
		Primary = Color3.fromRGB(200, 16, 40),
		Secondary = Color3.fromRGB(20, 20, 20),
		Shorts = Color3.fromRGB(200, 16, 40),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Crimson",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "הכרישים",
		Signs = { "כרישים במים", "חיפה באדום", "תמיד איתכם" },
		Known = "כשהיינו ילדים",
		Songs = {
			{ Name = "סנפיר", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "סנפיר עולה מתוך הגלים", "הפועל חיפה, הכרישים", "שומעים ת'תוף מתחת למים", "עוד רגע גול, מכים כפיים!" } },
			{ Name = "הנמל שר", SoundId = 0, Beat = "x-x-ooo-", Lines = { "הנמל שר והאורות דולקים", "אדום עולה, לא מוותרים", "חיפה, חיפה, קדימה אל השער", "הכרישים שרים עד השחר!" } },
		},
	},
	Sakhnin = {
		Name = "בני סכנין",
		Short = "סכנין",
		Primary = Color3.fromRGB(206, 28, 40),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Persimmon",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "גאוות הגליל",
		Signs = { "סכנין בלב", "הגליל פה", "תמיד איתכם" },
		Known = nil,
		Songs = {
			{ Name = "קול הגליל", SoundId = 0, Beat = "x-o-x-oo", Lines = { "מהגליל נשמע הקול", "סכנין, סכנין, תני עוד גול", "תוף ודרבוקה בלי הפסקה", "כל היציע בשמחה!" } },
			{ Name = "בין הזיתים", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "בין הזיתים מתנופף דגל", "כל העיר באה לכדורגל", "יד ביד, כתף אל כתף", "בני סכנין, הקהל עף!" } },
		},
	},
	KiryatShmona = {
		Name = "עירוני קריית שמונה",
		Short = "ק. שמונה",
		Primary = Color3.fromRGB(24, 78, 170),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Bright blue",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "גאוות הצפון",
		Signs = { "הצפון פה", "מהחרמון באהבה", "תמיד איתכם" },
		Known = "שיר האליפות (משה פרץ)",
		Songs = {
			{ Name = "מהחרמון", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "מהחרמון יורדת רוח", "קריית שמונה, איזה כוח", "כחול ולבן על כל הצפון", "עוד בעיטה ועוד ניצחון!" } },
			{ Name = "צפוניים", SoundId = 0, Beat = "x-o-x-oo", Lines = { "צפוניים, קר בחוץ וחם בלב", "שרים ביחד כשהמשחק קרב", "קרייה, קרייה, עוד התקפה", "הצפון כולו פה בתצוגה!" } },
		},
	},
	Tiberias = {
		Name = "עירוני טבריה",
		Short = "טבריה",
		Primary = Color3.fromRGB(20, 104, 196),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(20, 20, 20),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Really blue",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "גלים של כחול",
		Signs = { "טבריה שלנו", "הכינרת עולה", "תמיד איתכם" },
		Known = nil,
		Songs = {
			{ Name = "הכינרת עולה", SoundId = 0, Beat = "x-x-ooo-", Lines = { "הכינרת עולה, הגל מגיע", "טבריה שרה מתוך היציע", "כחול של מים, כחול של שמיים", "עוד שער אחד, מכים כפיים!" } },
			{ Name = "סירה כחולה", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "סירה כחולה עם דגל גדול", "עירוני טבריה, תני כבר גול", "חותרים ביחד, לא עוצרים", "על כל הגלים אנחנו שרים!" } },
		},
	},
	HapoelPT = {
		Name = "הפועל פתח תקווה",
		Short = "הפועל פ\"ת",
		Primary = Color3.fromRGB(14, 60, 150),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(14, 60, 150),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Navy blue",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "אם המושבות בכחול",
		Signs = { "כחול בלב", "המושבה שלנו", "תמיד איתכם" },
		Known = "בטהובן",
		Songs = {
			{ Name = "שער המושבה", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "פותחים את שער המושבה", "הפועל באה, איזו אהבה", "כחול כהה על כל המדרגות", "פתח תקווה, הזמן לעלות!" } },
			{ Name = "תוף כחול", SoundId = 0, Beat = "x-x-ooo-", Lines = { "תוף כחול נותן את הקצב", "כל היציע עומד במצב", "עוד מסירה, עוד כדרור", "הפועל שלנו, כחול זה האור!" } },
		},
	},
	MaccabiPT = {
		Name = "מכבי פתח תקווה",
		Short = "מכבי פ\"ת",
		Primary = Color3.fromRGB(96, 178, 230),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(255, 255, 255),
		OnPrimary = Color3.fromRGB(12, 40, 90),
		TeamColor = "Cyan",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "תכלת על הפרדסים",
		Signs = { "תכלת בלב", "הפרדס שלנו", "תמיד איתכם" },
		Known = nil,
		Songs = {
			{ Name = "פרדס של תכלת", SoundId = 0, Beat = "x-o-x-oo", Lines = { "ריח פרדס וצעיף של תכלת", "מכבי שלנו פותחת ת'דלת", "פתח תקווה, קדימה אל השער", "נשיר לך עד אור השחר!" } },
			{ Name = "שמיים תכולים", SoundId = 0, Beat = "x--x--x-o-o-ooo-", Lines = { "שמיים תכולים מעל היציע", "מכבי פתח תקווה, הרגע הגיע", "דגל למעלה, צעיף מסתובב", "כל מי שפה, זה מכל הלב!" } },
		},
	},
	RamatGan = {
		Name = "הפועל רמת גן",
		Short = "רמת גן",
		Primary = Color3.fromRGB(190, 20, 30),
		Secondary = Color3.fromRGB(255, 255, 255),
		Shorts = Color3.fromRGB(190, 20, 30),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Maroon",
		Pattern = "H",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "הגן האדום",
		Signs = { "חזרנו לליגה", "רמת גן באדום", "תמיד איתכם" },
		Known = nil,
		Songs = {
			{ Name = "חזרנו", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "חזרנו לליגה, תדליקו ת'אור", "הפועל רמת גן, אין דרך לאחור", "אדום בעיניים, אדום בצעיף", "כל היציע בקצב מקפיץ!" } },
			{ Name = "הגן פורח", SoundId = 0, Beat = "x-o-x-oo", Lines = { "הגן פורח באדום", "רמת גן קמה ליום", "תוף אחד ואלף קולות", "הגענו לפה כדי לעלות!" } },
		},
	},
	HapoelJLM = {
		Name = "הפועל ירושלים",
		Short = "ה. ירושלים",
		Primary = Color3.fromRGB(212, 30, 40),
		Secondary = Color3.fromRGB(20, 20, 20),
		Shorts = Color3.fromRGB(20, 20, 20),
		OnPrimary = Color3.fromRGB(255, 255, 255),
		TeamColor = "Dusty Rose",
		Pattern = "V",
		ShirtId = 0,
		PantsId = 0,
		Tifo = "הקבוצה של האוהדים",
		Signs = { "קטמון שלנו", "שייכת לקהל", "תמיד איתכם" },
		Known = nil,
		Songs = {
			{ Name = "מהשכונה", SoundId = 0, Beat = "x-x-ooo-", Lines = { "מהשכונה עד האצטדיון", "הולכים ביחד, איזה המון", "הפועל ירושלים, אדום ושחור", "קבוצה של אוהדים, זה הסיפור!" } },
			{ Name = "אבן ירושלמית", SoundId = 0, Beat = "x-x-xxx-o-o-ooo-", Lines = { "חזקים כמו אבן ירושלמית", "שרים מנגינה אמיתית", "תוף ברחוב, דגל בחלון", "הפועל שלנו, עוד ניצחון!" } },
		},
	},
} :: { [string]: any }

-- הגושים באצטדיון, לפי צד. 14 גושים = לכל קבוצה מקום קבוע.
Config.Sections = {
	West = { "Haifa", "HapoelHaifa" },
	East = { "BeerSheva", "Beitar" },
	North = { "MaccabiTA", "HapoelTA", "Netanya", "HapoelJLM", "KiryatShmona" },
	South = { "MaccabiPT", "Sakhnin", "HapoelPT", "RamatGan", "Tiberias" },
}

-- מה לוקחים לבד מדוכן הציוד ביציע
Config.StallItems = { "Flag", "Clothes" }

-- רמקול: כמה אנשים יכולים לדבר לכל האצטדיון ביחד, ועוצמות לבחירה בלוח האדמין
Config.StadiumSpeakers = 2
Config.PAVolumes = {
	{ Label = "חלש", Volume = 0.6 },
	{ Label = "רגיל", Volume = 1.2 },
	{ Label = "חזק", Volume = 2.2 },
}
Config.PADefault = 2

-- קולות אצטדיון מהספרייה הרשמית של רובלוקס (Pro Sound Effects)
Config.CrowdLoop = 9119562234
Config.CrowdCheer = 9120975216
Config.Whistle = 9118113825

Config.MatchMinutes = 5
Config.MosaicSeconds = 12
Config.LineSeconds = 3.2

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
	{ Id = "Sticker", Label = "מדבקות" },
}

for id, club in Config.Clubs do
	(club :: any).Id = id
	;(club :: any).Org = Config.OrgNames[id] or "ארגון " .. club.Name
end

return Config
