-- כל ההגדרות של המשחק במקום אחד. אפשר לשנות כאן שמות, מחירים ואדמנים.
local Config = {}

-- רק מי שמספר המשתמש (User ID) שלו כאן רואה את פאנל הניהול ויכול להשתמש בו. אף אחד אחר, גם לא בתוך Studio.
Config.Admins = { 8575753551, 10341326641 }

Config.StartMoney = 5000
Config.Paycheck = 250 -- משכורת
Config.PaycheckEvery = 60 -- כל כמה שניות
Config.PolicePaycheck = 400
-- פאנל אדמין: סכומים מהירים, הכי הרבה בפעם אחת, והכי הרבה כסף שיכול להיות לשחקן
Config.AdminMoney = { Quick = { 1000, 10000, 100000 }, MaxGift = 1000000, MaxBalance = 1000000000 }
Config.AdminJailMinutes = 3 -- כליאה מהפאנל
Config.AdminSpeed = 45 -- מהירות ריצה מהפאנל (רגיל: 16)

-- השמות כאן מופיעים בחנות, בתפריט ובשלטים.
-- (אחרי שינוי שם כאן, השלטים בחנות מתעדכנים לבד בתחילת המשחק)
Config.Vehicles = {
	inoko = { Name = "אינוקו", Price = 1500, Speed = 45, Accel = 30, Turn = 2.6, Standing = true, Order = 1 },
	nami = { Name = "נמי קליימר", Price = 4000, Speed = 68, Accel = 45, Turn = 2.5, Standing = true, Order = 2 },
	soron = { Name = "סורון", Price = 8000, Speed = 85, Accel = 55, Turn = 2.3, Order = 3 },
	tmaxa = { Name = "טי-מקסה", Price = 15000, Speed = 110, Accel = 60, Turn = 2.0, Order = 4 },
	police = { Name = "אופנוע משטרה", Price = 0, Speed = 120, Accel = 70, Turn = 2.1, PoliceOnly = true, Order = 5 },
	policecar = { Name = "ניידת משטרה", Price = 0, Speed = 125, Accel = 60, Turn = 1.7, PoliceOnly = true, NoLean = true, Order = 6 },
}

-- חלון ההגדרות. Default: מה שנבחר בהתחלה. נשמר לכל שחקן
Config.Settings = {
	{ Key = "springs", Name = "קפיצים", About = "איך הרכב יושב על הכביש", Icon = "🌀", Move = "bounce", Default = 3, Options = {
		{ Name = "בלי", Off = true }, { Name = "רכים", Stiff = 90, Damp = 4.6, Load = 1.7 }, { Name = "רגיל", Stiff = 190, Damp = 8.5, Load = 1 }, { Name = "ספורט", Stiff = 340, Damp = 17, Load = 0.55 } } },
	{ Key = "wheelie", Name = "הרמת גלגל", About = "מחזיקים Q או את הכפתור", Icon = "🏍️", Move = "wiggle", Default = 3, Options = {
		{ Name = "כבוי", Angle = 0 }, { Name = "נמוך", Angle = 20 }, { Name = "רגיל", Angle = 34 }, { Name = "מטורף", Angle = 50 } } },
	{ Key = "steer", Name = "היגוי", About = "כמה חד הרכב פונה", Icon = "🎮", Move = "wiggle", Default = 2, Options = {
		{ Name = "עדין", Value = 0.75 }, { Name = "רגיל", Value = 1 }, { Name = "חד", Value = 1.25 } } },
	{ Key = "lean", Name = "הטיה בסיבוב", About = "כמה נשכבים הצידה", Icon = "🌊", Move = "float", Default = 2, Options = {
		{ Name = "קצת", Value = 0.5 }, { Name = "רגיל", Value = 1 }, { Name = "הרבה", Value = 1.5 } } },
	{ Key = "camera", Name = "מצלמה", About = "תחושת המהירות", Icon = "🎥", Move = "pulse", Default = 2, Options = {
		{ Name = "יציבה", Value = 0 }, { Name = "רגילה", Value = 1 }, { Name = "מהירה", Value = 1.9 } } },
	{ Key = "theme", Name = "צבעי הכפתורים", About = "הכפתורים שבצד", Icon = "🎨", Move = "wiggle", Default = 1, Options = {
		{ Name = "אילת" }, { Name = "נאון" }, { Name = "זהב" }, { Name = "לילה" } } },
	{ Key = "motion", Name = "סמיילים", About = "זזים או עומדים", Icon = "😎", Move = "bounce", Default = 1, Options = { { Name = "זזים" }, { Name = "עומדים" } } },
}
-- צבעי הכפתורים שבצד, לפי הסדר ב"צבעי הכפתורים". כל זוג: מאיפה לאיפה הצבע עובר
Config.Themes = {
	{ Colors = { { 0x14b8c4, 0x1466b8 }, { 0x7b5cff, 0xc04bff }, { 0xff9a3c, 0xf2426b }, { 0x1fbf83, 0x0f7f8c }, { 0xff5fa2, 0x9a3cff }, { 0xff3f8e, 0x3d4bff }, { 0x5865f2, 0x8a3cff }, { 0x3d6bff, 0x1b2f9e }, { 0xff4b4b, 0xa3102f } } },
	{ Colors = { { 0x00b8ff, 0x7a00ff }, { 0xff00c8, 0x7a00ff }, { 0xff2f7e, 0xff8a00 }, { 0x00c987, 0x00a2ff }, { 0xb400ff, 0xff0084 }, { 0x2a5bff, 0x00c2ff }, { 0x5865f2, 0xff3fd0 }, { 0x00c2ff, 0x2a5bff }, { 0xff0040, 0xff6a00 } } },
	{ Colors = { { 0xd9a02a, 0x8f5a12 }, { 0xc98a1e, 0x6e430e } } },
	{ Colors = { { 0x33405e, 0x141a2b }, { 0x3b3560, 0x171429 } } },
}

-- קסדה: עולה לבד על הראש כשרוכבים (לא בניידת) ויורדת כשיורדים. הצבע לפי הצבע שקנית לרכב, ואם אין, לפי הרשימה
Config.Helmet = {
	Auto = true,
	Colors = { -- { קסדה, פס }
		default = { 0x15171b, 0xd8dce0 }, inoko = { 0x15171b, 0xd4e62a }, nami = { 0x1a1b1f, 0x9aa1aa }, soron = { 0x15171b, 0xf0702a },
		tmaxa = { 0x98a1a7, 0x131417 }, police = { 0xeef1f4, 0x1f55c8 },
	},
}

-- שדרוגים לרכבים שקנית (לא לרכבי משטרה). Step = כמה כל רמה מוסיפה, למשל 0.07 = 7%
Config.Upgrades = {
	Order = { "engine", "accel", "brakes", "tires" },
	engine = { Name = "מנוע", About = "מהירות מרבית", Step = 0.07 },
	accel = { Name = "האצה", About = "יוצא מהר מהמקום", Step = 0.15 },
	brakes = { Name = "בלמים", About = "עוצר מהר יותר", Step = 0.25 },
	tires = { Name = "צמיגים", About = "פונה חד יותר", Step = 0.08 },
	Levels = { 0.2, 0.4, 0.7 }, -- מחיר כל רמה, כחלק ממחיר הרכב
	PaintPrice = 800,
	SpecialPrice = 2500, -- צבע מיוחד, לרכב או לתאורה
	GlowPrice = 1500,
	Colors = {
		{ Name = "אדום", Hex = 0xb3161b }, { Name = "כתום", Hex = 0xe2641c }, { Name = "צהוב", Hex = 0xe0b31a }, { Name = "ירוק", Hex = 0x1f7a3d },
		{ Name = "כחול", Hex = 0x1746a8 }, { Name = "סגול", Hex = 0x5b2a9c }, { Name = "לבן", Hex = 0xe9ebec }, { Name = "שחור", Hex = 0x0d0e10, NoGlow = true },
		-- צבעים מיוחדים (SpecialPrice). Finish: metal מתכתי, neon זוהר, rainbow מתחלף לבד
		{ Name = "טורקיז אילת", Hex = 0x12c2c9, Special = true }, { Name = "ורוד", Hex = 0xff4f9a, Special = true }, { Name = "ליים", Hex = 0x9be12d, Special = true },
		{ Name = "זהב", Hex = 0xe8b02a, Finish = "metal", Special = true }, { Name = "כרום", Hex = 0xd3dae0, Finish = "metal", Special = true }, { Name = "סגול מתכתי", Hex = 0x7a3cff, Finish = "metal", Special = true },
		{ Name = "נאון", Hex = 0x39e6ff, Finish = "neon", Special = true }, { Name = "קשת", Hex = 0xff3f8e, Finish = "rainbow", Special = true },
		-- סקינים: קונים פעם אחת, ושמים על כל הרכבים. הציור עצמו: style.skin ב-Style
		{ Name = "פסיפס", Icon = "🔺", Hex = 0x7a3cff, Skin = "mosaic", Price = 4000, NoGlow = true, Palette = { 0xff2f4e, 0xff9a1f, 0xffe02e, 0x2fd35a, 0x1fb8ff, 0x3d4bff, 0xa03cff, 0xff4fb8 } },
		{ Name = "גלקסיה", Icon = "🌌", Hex = 0x4b2fae, Skin = "galaxy", Price = 6000, NoGlow = true, Moves = true, Palette = { 0x0c0a2e, 0x2a1a7a, 0x6a2bd0, 0xc03cf0, 0x1f4bd8 } },
		{ Name = "להבות", Icon = "🔥", Hex = 0xff5a1f, Skin = "fire", Price = 6000, NoGlow = true, Moves = true, Palette = { 0xffe14a, 0xff9a1f, 0xf2421f, 0x8a0f12, 0x1a0c0e } },
		{ Name = "ים סוף", Icon = "🌊", Hex = 0x12a5c9, Skin = "sea", Price = 5000, NoGlow = true, Moves = true, Palette = { 0x053b66, 0x0a7fb0, 0x19c8d0, 0xa6f5e4 } },
		{ Name = "הסוואה מדברית", Icon = "🏜️", Hex = 0xb08d57, Skin = "camo", Price = 3000, NoGlow = true, Palette = { 0xc9a873, 0x8f6d43, 0x5d4a30, 0xe0cfa4 } },
		{ Name = "מירוץ", Icon = "🏁", Hex = 0x1a1c20, Skin = "check", Price = 3000, NoGlow = true, Palette = { 0xf4f5f7, 0x14161a } },
		{ Name = "סוכריה", Icon = "🍭", Hex = 0xff8ac8, Skin = "candy", Price = 4000, NoGlow = true, Palette = { 0xff8ac8, 0xffffff, 0x8adfff, 0xffe28a } },
		{ Name = "נאון זז", Icon = "⚡", Hex = 0x35e0ff, Skin = "neon", Price = 9000, NoGlow = true, Moves = true, Glow = true, Palette = { 0x35e0ff, 0x3d4bff, 0xff3fd0, 0x7a00ff } },
	},
}

-- Near: עד המרחק הזה הנזק מלא, ומשם יורד עד חצי בקצה הטווח. Spread: פיזור במעלות. Kick: רתיעה. Zoom: שדה הראייה בכיוון.
-- Pellets: כמה כדורונים בכל ירייה. Damage הוא הנזק של כל אחד מהם
Config.Weapons = {
	bat = { Name = "אלה", Price = 300, Damage = 25, Range = 9, Rate = 0.6, Melee = true, Order = 1 },
	pistol = { Name = "אקדח", Price = 1000, Damage = 22, Range = 250, Near = 70, Rate = 0.25, Mag = 12, Reload = 1.5, Spread = 0.8, Kick = 0.9, Zoom = 52, Order = 2 },
	smg = { Name = "תת-מקלע", Price = 4000, Damage = 13, Range = 220, Near = 60, Rate = 0.1, Mag = 30, Reload = 2, Spread = 1.9, Kick = 0.45, Zoom = 52, Auto = true, Order = 3 },
	shotgun = { Name = "רובה ציד", Price = 6000, Damage = 11, Pellets = 8, Range = 110, Near = 25, Rate = 0.9, Mag = 6, Reload = 2.8, Spread = 3.4, Kick = 3, Zoom = 56, Order = 4 },
	rifle = { Name = "רובה", Price = 9000, Damage = 24, Range = 450, Near = 180, Rate = 0.14, Mag = 30, Reload = 2.4, Spread = 1.1, Kick = 0.6, Zoom = 40, Auto = true, Order = 5 },
	sniper = { Name = "רובה צלפים", Price = 15000, Damage = 70, Range = 900, Near = 900, Rate = 1.5, Mag = 5, Reload = 3, Spread = 4, Kick = 3.5, Zoom = 14, Scope = true, Order = 6 },
}
Config.HeadShot = 1.6 -- פגיעה בראש. קסדה מבטלת את התוספת
Config.AimSpread = 0.3 -- כמה מהפיזור נשאר כשמכוונים
Config.RunSpeed = 24 -- ריצה עם Shift. הליכה רגילה: 16

-- הקלטות ציבוריות מהחנות של רובלוקס. From ו-To הם הקטע שמתנגן, בשניות
Config.WeaponSounds = {
	bat = { Id = 9120972321, From = 0, To = 0.4, Speed = 0.9, Gain = 1.6 },
	pistol = { Id = 9114717159, From = 0, To = 0.5, Speed = 1.05, Gain = 0.8 },
	smg = { Id = 9114695075, From = 0, To = 0.4, Speed = 1.15, Gain = 0.7 },
	shotgun = { Id = 9112912106, From = 0, To = 1, Speed = 0.9, Gain = 1.1 },
	rifle = { Id = 9113195242, From = 0, To = 0.95, Speed = 1, Gain = 1.2 },
	sniper = { Id = 9114725315, From = 0, To = 1.6, Speed = 0.9, Gain = 1.1 },
	mag = { Id = 9113104176, From = 0, To = 0.55, Speed = 1, Gain = 1.3 },
	bolt = { Id = 9116357621, From = 0.05, To = 0.35, Speed = 1, Gain = 0.6 },
	pump = { Id = 9112910245, From = 0.03, To = 0.2, Speed = 1, Gain = 1.6 },
	impact = { Id = 9113632382, From = 0, To = 0.3, Speed = 1, Gain = 0.5 },
	body = { Id = 9113506634, From = 0, To = 0.25, Speed = 1, Gain = 0.7 },
}

-- סיבות מעצר שהשוטר בוחר מהן, וזמן המאסר בדקות
Config.Charges = {
	{ Text = "נהיגה מסוכנת", Minutes = 1 },
	{ Text = "הפרעה לשוטר", Minutes = 1 },
	{ Text = "תקיפה", Minutes = 2 },
	{ Text = "ירי באזור ציבורי", Minutes = 3 },
	{ Text = "רצח", Minutes = 5 },
}

-- דוחות ששוטר נותן בפאנל המשטרה, והסכום של כל אחד
Config.Fines = {
	{ Text = "מהירות מופרזת", Amount = 250 },
	{ Text = "נהיגה מסוכנת", Amount = 500 },
	{ Text = "נסיעה בלי קסדה", Amount = 150 },
	{ Text = "נסיעה על המדרכה", Amount = 150 },
	{ Text = "חניה במקום אסור", Amount = 100 },
	{ Text = "רעש והפרעה לציבור", Amount = 100 },
	{ Text = "אי ציות לשוטר", Amount = 400 },
	{ Text = "נשק שלוף ברחוב", Amount = 600 },
}
Config.FineRange = 30 -- כמה קרוב השוטר צריך להיות
Config.FineEvery = 20 -- שניות בין דוח לדוח לאותו שחקן

-- קריאות לשוטרים. חוץ מהדיווחים בטלפון, ירי ופגיעה באדם פותחים קריאה לבד
Config.Calls = {
	Max = 12, Seconds = 300, -- קריאה שאף אחד לא סגר נעלמת אחרי 5 דקות
	AutoEvery = 45, -- שניות בין קריאות אוטומטיות על אותו שחקן
	Backup = "שוטר צריך תגבורת",
}

-- מזג אוויר: המשחק מתחיל בגשם, ואז מתחלף לבד. אדמין יכול להחליף בפאנל.
Config.Rain = {
	StartWithRain = true,
	RainSeconds = 180,
	ClearSeconds = 300,
	Drops = 170, -- כמה פסי גשם במחשב
	DropsMobile = 80, -- כמה בטלפון
}

-- כמה דקות נמשך כל חלק של היום
Config.Day = { DayMinutes = 9, SunsetMinutes = 3, NightMinutes = 6 }

-- הטלפון שכל שחקן מקבל
Config.Phone = {
	Name = "REEF 18 Pro",
	Transfers = { 100, 500, 1000, 5000 }, -- סכומים להעברה לשחקן אחר
	-- הודעות מוכנות (רובלוקס לא מרשה הודעות חופשיות מחוץ לצ'אט הרגיל)
	Messages = { "היי, מה קורה?", "איפה אתה?", "בוא לחוף", "אני בדרך", "צריך עזרה!", "תודה אחי", "בוא נעשה סיבוב", "לא עכשיו" },
	Reports = { "נהיגה מסוכנת", "ירי באזור", "תקיפה", "צריך שוטר במקום" },
	ReportEvery = 30, -- שניות בין פניות למוקד
}

-- יעדים באפליקציית המפה (X = מזרח, Z = דרום)
Config.Places = {
	{ Name = "חנות הרכבים", Icon = "🛵", X = 90, Z = -4 },
	{ Name = "חנות הנשקים", Icon = "🎯", X = -43, Z = -10 },
	{ Name = "תחנת המשטרה", Icon = "🚓", X = -125, Z = 6 },
	{ Name = "קניון אילת", Icon = "🛍️", X = 76, Z = -82 },
	{ Name = "הגלגל הענק", Icon = "🎡", X = 80, Z = 128 },
	{ Name = "בר החוף", Icon = "🍹", X = -188, Z = 97 },
	{ Name = "המצפה התת-ימי", Icon = "🐠", X = -230, Z = 101 },
	{ Name = "המרינה", Icon = "⛵", X = 184, Z = 101 },
	{ Name = "תחנת דלק", Icon = "⛽", X = 231, Z = -12 },
	{ Name = "מגרש כדורסל", Icon = "🏀", X = -246, Z = -26 },
	{ Name = "החווה", Icon = "🚜", X = -246, Z = -230 },
	{ Name = "שוק אילת", Icon = "🍅", X = -90, Z = -230 },
	{ Name = "מגה אילת", Icon = "🛒", X = 90, Z = -250 },
	{ Name = "המטווח", Icon = "🔫", X = 246, Z = -234 },
	{ Name = "פארק הקפיצות", Icon = "🤸", X = -204, Z = -394 },
	{ Name = "האצטדיון", Icon = "⚽", X = 90, Z = -396 },
	{ Name = "מרוץ אילת", Icon = "🏁", X = 74, Z = -517 },
	{ Name = "מחנה המדבר", Icon = "🐪", X = -84, Z = -556 },
	{ Name = "דיג על המזח", Icon = "🎣", X = -230, Z = 150 },
}

-- חנות "מגה אילת": פריטים שלובשים. Slot: פריט אחד בכל מקום בגוף
Config.Items = {
	cap = { Name = "כובע אילת", Icon = "🧢", Price = 400, Slot = "head", Order = 1 },
	glasses = { Name = "משקפי שמש", Icon = "🕶️", Price = 600, Slot = "face", Order = 2 },
	bag = { Name = "תיק טיולים", Icon = "🎒", Price = 900, Slot = "back", Order = 3 },
	board = { Name = "גלשן", Icon = "🏄", Price = 1500, Slot = "back", Order = 4 },
	chain = { Name = "שרשרת זהב", Icon = "📿", Price = 3500, Slot = "neck", Order = 5 },
	glider = { Name = "רחפן כנפיים", Icon = "🪂", Price = 4000, Slot = "back", About = "מחזיקים קפיצה באוויר ודואים לאט", Order = 6 },
	halo = { Name = "הילה", Icon = "😇", Price = 5000, Slot = "head", Order = 7 },
	trail = { Name = "שובל נאון", Icon = "🌈", Price = 6000, Slot = "trail", Order = 8 },
	crown = { Name = "כתר מלכים", Icon = "👑", Price = 8000, Slot = "head", Order = 9 },
	wings = { Name = "כנפי מלאך", Icon = "🪽", Price = 12000, Slot = "back", Order = 10 },
	jet = { Name = "ג'טפק", Icon = "🚀", Price = 25000, Slot = "back", About = "מחזיקים קפיצה באוויר וטסים", Order = 11 },
	fireworks = { Name = "5 זיקוקים", Icon = "🎆", Price = 500, Pack = 5, Order = 12 },
}
Config.Jet = { Fuel = 5, Refill = 0.5, Rise = 30, MaxHeight = 90, GlideFall = 9 } -- שניות דלק, מילוי לשנייה על הקרקע, מהירות עלייה, גובה

-- סקינים לדמות. Colors: מתחלפים בין האיברים. Spark: נצנוצים, Light: אור מסביב
Config.Skins = {
	s_galaxy = { Name = "גלקסיה", Icon = "🌌", Price = 9000, Material = "Neon", Colors = { 0x3a1fb0, 0x8a2be2, 0xd03cf0 }, Spark = 0xffffff, Light = 0x9a4bff, Order = 5 },
	s_gold = { Name = "זהב", Icon = "🏆", Price = 12000, Material = "Metal", Shine = 0.35, Colors = { 0xf0b92e, 0xd99a1a }, Spark = 0xffe9a0, Order = 6 },
	s_ice = { Name = "קרח", Icon = "🧊", Price = 6000, Material = "Ice", Shine = 0.2, Colors = { 0xa6e6ff, 0x6cc4f2 }, Spark = 0xe8fbff, Order = 7 },
	s_lava = { Name = "לבה", Icon = "🌋", Price = 9000, Material = "CrackedLava", Colors = { 0xff4a12, 0xd12a0a }, Spark = 0xffa52e, Light = 0xff5a1f, Order = 8 },
	s_shadow = { Name = "צל", Icon = "🥷", Price = 5000, Material = "SmoothPlastic", Colors = { 0x0e0f14, 0x1a1c26 }, Order = 9 },
	s_neon = { Name = "נאון", Icon = "⚡", Price = 8000, Material = "Neon", Colors = { 0x1fe0ff, 0xff3fae }, Light = 0x35c8ff, Order = 10 },
	s_toxic = { Name = "רעיל", Icon = "☢️", Price = 7000, Material = "Neon", Colors = { 0x5fe01f, 0x2a7a14 }, Spark = 0xb8ff5a, Light = 0x6cff2e, Order = 11 },
	s_chrome = { Name = "כרום", Icon = "🤖", Price = 10000, Material = "Metal", Shine = 0.5, Colors = { 0xd3dae0, 0x9aa5b0 }, Order = 12 },
	-- דמויות מלאות, מצוירות ב-build/suit.luau
	o_street = { Name = "סטרייט", Icon = "🛹", Price = 5000, Outfit = true, Colors = { 0x7a3cf0, 0x35e0c8 }, Order = 1 },
	o_suit = { Name = "איש עסקים", Icon = "🤵", Price = 8000, Outfit = true, Colors = { 0x2b3452, 0x8a93b5 }, Order = 2 },
	o_biker = { Name = "רוכב מירוץ", Icon = "🏍️", Price = 10000, Outfit = true, Colors = { 0xe2263c, 0x3a0d14 }, Order = 3 },
	o_astro = { Name = "אסטרונאוט", Icon = "🧑‍🚀", Price = 20000, Outfit = true, Colors = { 0x1b2a6b, 0xff7a2e }, Order = 4 },
}

-- אוכל בשוק. Heal: כמה בריאות, Energy: כמה שניות רצים מהר יותר
Config.Foods = {
	juice = { Name = "מיץ רימונים", Price = 60, Energy = 60 },
	falafel = { Name = "פלאפל", Price = 50, Heal = 100 },
	watermelon = { Name = "אבטיח קר", Price = 25, Heal = 40 },
}
Config.EnergySpeed = 1.35

-- חווה: קוטפים ירקות ומוכרים בשוק
Config.Farm = {
	Bag = 15, Regrow = 25, -- כמה ירקות נכנסים לשק, וכמה שניות עד שהצמח גדל שוב
	Crops = {
		tomato = { Name = "עגבנייה", Price = 20 }, cucumber = { Name = "מלפפון", Price = 18 }, carrot = { Name = "גזר", Price = 16 },
		eggplant = { Name = "חציל", Price = 24 }, pepper = { Name = "פלפל", Price = 22 }, melon = { Name = "אבטיח", Price = 40 },
	},
}

-- משחקים ועבודות. Rest: שניות מנוחה עד שאפשר לקבל פרס שוב
Config.Games = {
	delivery = { Name = "משלוח", Base = 80, PerStud = 0.35, Rest = 5 },
	race = { Name = "מרוץ אילת", Rest = 60, Limit = 120, Medals = { { Name = "זהב", Time = 28, Pay = 600 }, { Name = "כסף", Time = 40, Pay = 400 }, { Name = "ארד", Time = 120, Pay = 250 } } },
	obby = { Name = "מסלול קפיצות", Pay = 500, Rest = 180, Limit = 300 },
	range = { Name = "אימון ירי", Seconds = 40, PayPerHit = 20, MaxPay = 400, Rest = 60 },
	fish = {
		Name = "דיג", Window = 1.5, Rest = 0,
		Fish = { { Name = "סרדין", Pay = 15, Chance = 45 }, { Name = "דניס", Pay = 35, Chance = 30 }, { Name = "טונה", Pay = 70, Chance = 18 }, { Name = "דג נפוליאון", Pay = 200, Chance = 5 }, { Name = "תיבת אוצר", Pay = 500, Chance = 2 } },
	},
}

-- הודעות שקופצות לשחקן, אחת בכל פעם. When: למי זה רלוונטי. מי שכבר יש לו, לא רואה
Config.Tips = {
	First = 8, Every = 150, Stay = 25, -- שניות: עד ההודעה הראשונה, בין הודעות, וכמה זמן היא נשארת
	List = {
		{ When = "noVoice", Icon = "🎙️", Title = "אפשר לדבר פה בקול!", Text = "מגיל 13 ועם אימות גיל, מדליקים מיקרופון בהגדרות החשבון ברובלוקס. אחר כך נכנסים שוב למשחק." },
		{ When = "noVehicle", Icon = "🛵", Title = "עוד אין לך רכב?", Text = "בחנות הרכבים קונים קורקינט, אופנוע ורכב. בטלפון פותחים מפה ולוחצים על החנות." },
		{ When = "poor", Icon = "💰", Title = "צריך כסף?", Text = "עושים משלוחים, דגים על המזח, או קוטפים ירקות בחווה ומוכרים בשוק." },
		{ When = "noItems", Icon = "🚀", Title = "היית כבר במגה אילת?", Text = "ג'טפק, כנפי מלאך, כתר וזיקוקים. החנות עם הנאון, צפונית לקניון." },
		{ When = "always", Icon = "👥", Title = "יש לנו שרת קהילה", Text = "עדכונים, הדלפות והגרלות. לוחצים על 💬 בצד ורואים איך נכנסים." },
	},
}

-- קוד מתנה: לכל שחקן קוד משלו, שעובד רק אצלו ופעם אחת
-- הקוד מוצג לשחקן על המסך בכל כניסה, עד שהוא מקליד אותו
Config.Gift = { Amount = 10000, Tries = 5, TryEvery = 60 }

-- הלוגו במסך הפתיחה ומעל הכיכר. ריק: המשחק מצייר אותו לבד מריבועים.
-- לתמונה חדה: מעלים את logo/logo.png לרובלוקס ומדביקים כאן את המספר שלה
Config.Logo = ""
Config.LogoSign = { X = 90, Y = 23.4, Z = 50.6, Width = 20 }

-- קולות הרכבים. מעלים את הקבצים מהתיקייה sounds לרובלוקס (הסבר ב-README),
-- ומדביקים כאן בין הגרשיים את המספר של כל קובץ. כל עוד המקום ריק, שומעים קול זמני ופשוט של רובלוקס.
Config.Sounds = {
	inoko_run = "",
	nami_run = "",
	soron_run = "",
	tmaxa_run = "",
	police_run = "",
	policecar_run = "",
	bike_idle = "",
	car_idle = "",
	start_petrol = "",
	start_electric = "",
	siren_wail = "",
	siren_yelp = "",
	siren_phaser = "",
	siren_horn = "",
	suspension = "",
	skid = "",
}
Config.SoundVolume = { Engine = 0.6, Siren = 0.85, Suspension = 0.5, Skid = 0.35 } -- 0 שקט, 1 חזק

-- הקלטות ציבוריות מהחנות של רובלוקס (ProSoundEffects), לסירנה שלא העלו לה קובץ.
-- From ו-To: השניות בהקלטה שחוזרות בלולאה. Speed: מהירות הנגינה
Config.SirenSounds = {
	wail = { Id = 9119165140, From = 20.19, To = 25.86 },
	yelp = { Id = 9119165419, From = 15.4, To = 18.2 },
	phaser = { Id = 9119165419, From = 15.4, To = 18.2, Speed = 2 },
	horn = { Id = 9114075938, From = 1.1, To = 2.09 },
}

-- הקלטות מנוע אמיתיות מאותו מקום, לרכב שלא העלו לו קובץ. Gain: כמה להגביר
do
	local bike = { Id = 9114895897, From = 38.09, To = 41.59, Speed = 1.15, Gain = 1.3 }
	local car = { Id = 9112734366, From = 15.99, To = 25.99, Speed = 1.7, Gain = 2.2 }
	local electric = { Id = 9125699768, From = 7.99, To = 10.49, Speed = 1.5, Gain = 1.8 }
	local function slower(sound, speed)
		local copy = table.clone(sound)
		copy.Speed = speed
		return copy
	end
	Config.EngineSounds = {
		inoko_run = slower(electric, 1.7), nami_run = electric, soron_run = slower(electric, 1.3),
		tmaxa_run = slower(bike, 0.95), police_run = bike, bike_idle = slower(bike, 0.36),
		policecar_run = car, car_idle = slower(car, 0.5),
		skid = { Id = 9120399191, From = 0.59, To = 2.19, Speed = 1, Gain = 1.8 },
	}
end

-- מצבי הסירנה, לפי סדר הכפתורים
Config.Sirens = {
	{ Id = "wail", Name = "יללה" },
	{ Id = "yelp", Name = "מהיר" },
	{ Id = "phaser", Name = "לייזר" },
}

-- איך הקול משתנה בנסיעה. Rpm הוא הסל"ד שבו הקובץ נוצר, Gears באיזה חלק מהמהירות המרבית מחליפים הילוך
Config.Engines = {
	inoko = { Electric = true },
	nami = { Electric = true },
	soron = { Electric = true },
	tmaxa = { Idle = "bike_idle", IdleRpm = 1250, Rpm = 5000, Top = 7000 }, -- בלי הילוכים
	police = { Idle = "bike_idle", IdleRpm = 1250, Rpm = 5600, Top = 8600, Gears = { 0.26, 0.43, 0.62, 0.82, 1.1 }, Siren = true },
	policecar = { Idle = "car_idle", IdleRpm = 780, Rpm = 3600, Top = 5400, Gears = { 0.19, 0.33, 0.52, 0.76, 1.1 }, Siren = true },
}

Config.CuffRange = 12
Config.CardRange = 15
Config.SignSeconds = 60 -- כמה זמן יש לחתום לפני שהמעצר מתבצע לבד
Config.RespawnSeconds = 5

-- רכבים מפורטים רק מקרוב. אם המשחק כבד: להקטין את המרחק או את הכמות
Config.Detail = {
	Range = 80, Max = 8, -- מחשב
	RangeMobile = 50, MaxMobile = 4, -- טלפון
}

return Config
