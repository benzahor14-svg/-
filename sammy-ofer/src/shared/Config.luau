-- הגדרות המשחק: כאן משנים זמנים, צלילים ומחירים
local Config = {}

Config.Phases = {
	{ id = "pre", name = "לפני המשחק", time = 80 },
	{ id = "first", name = "מחצית ראשונה", time = 150 },
	{ id = "half", name = "הפסקה", time = 35 },
	{ id = "second", name = "מחצית שנייה", time = 150 },
	{ id = "full", name = "סיום", time = 25 },
}

Config.HomeName = "מכבי חיפה"
Config.AwayName = "האורחים"

-- צלילים חינמיים מהספרייה הרשמית של Roblox (Pro Sound Effects)
Config.Sounds = {
	Ambience1 = 9112780027,
	Ambience2 = 9119562311,
	Excited = 9112780037,
	Cheer = 9120973904,
	Surge = 9120974125,
	Boo = 9120974976,
	Ooh = 9114013034,
	Clap = 9114677076,
	DrumBig = 9113343286,
	DrumTom = 9125514525,
	Whistle = 9118113825,
	WhistleLong = 9117259669,
	Horn = 9113071764,
	Kick = 9119329104,
	FlagFlap = 9113716663,
	Flare = 9112906867,
	Crickets = 9112764040,
}

-- השירים האמיתיים של אוהדי מכבי חיפה. אין במשחק שירים אחרים.
-- כדי לשמוע שיר: מעלים ל-Roblox הקלטה שיש לכם רשות להשתמש בה, ומדביקים את המספר שלה ב-audio.
-- כל עוד המספר 0, היציע מלווה את השיר בתופים ובמחיאות כפיים, והשחקנים שרים. אפשר לשנות שמות ולהוסיף שורות
Config.FanSongs = {
	-- seconds = אורך ההקלטה. כשיש מספר ב-audio השיר מתנגן עד הסוף
	{ name = "כל החיים איתך מכבי", audio = 0, seconds = 109 },
	{ name = "כולם לקפוץ", audio = 0, seconds = 55 },
	{ name = "כל היציע צעיפים ודגלים", audio = 0, seconds = 73 },
	{ name = "בכל שעה ומקום", audio = 0, seconds = 233 },
	{ name = "ירוק תמיד בלב", audio = 0 },
	{ name = "רק בחיפה יש מכבי", audio = 0 },
	{ name = "רואה ירוק אני נדלק", audio = 0 },
	{ name = "הקופים הירוקים", audio = 0 },
	{ name = "מכבי מכבי", audio = 0 },
	{ name = "עד המוות לצידך", audio = 0 },
}

Config.Ranks = {
	{ 0, "אוהד חדש" },
	{ 150, "אוהד שרוף" },
	{ 500, "קוף ירוק" },
	{ 1200, "מתופף ראשי" },
	{ 2500, "קאפו היציע" },
}

function Config.rank(points: number): string
	local name = ""
	for _, r in Config.Ranks do
		if points >= r[1] then
			name = r[2]
		end
	end
	return name
end

Config.Tasks = {
	{ id = "wave", text = "הניפו דגל במשך 20 שניות", goal = 20, reward = 40 },
	{ id = "drum", text = "פגעו ב-30 מכות תוף בקצב", goal = 30, reward = 60 },
	{ id = "chant", text = "הובילו 2 שירים ביציע", goal = 2, reward = 40 },
	{ id = "flare", text = "הדליקו אבוקה ירוקה", goal = 1, reward = 20 },
	{ id = "tifo", text = "הפעילו תפאורה", goal = 1, reward = 40 },
	{ id = "upper", text = "עלו ליציע העליון", goal = 1, reward = 30 },
}

-- cloth = יריעת ענק (rows = כמה שורות היא עולה). low = באנר בתחתית היציע. mid = באנר בין הקומות
-- cards = דוגמת השלטים סביב. pyro = מספר אבוקות, red = אבוקות אדומות
Config.Tifos = {
	{ id = "name", name = "מוזאיקת מכבי חיפה", icon = "🟩", time = 32 },
	{ id = "nidlak", name = "רואה ירוק אני נדלק", icon = "👀", time = 36, low = "nidlakLow", mid = "nidlakMid", cards = "none", pyro = 14, red = true },
	{ id = "cowa", name = "קוואבנגה", icon = "🐸", time = 36, mid = "cowaMid", cards = "cowa", pyro = 5 },
	{ id = "mercy", name = "NO MERCY", icon = "😎", time = 36, low = "mercyLow", cards = "white" },
	{ id = "uncle", name = "בונבוני", icon = "👍", time = 36, cloth = "uncle", low = "uncleLow", cards = "mix", pyro = 4 },
	{ id = "crew", name = "חמשת הפנים", icon = "🎭", time = 36, cloth = "crew", rows = 6, cards = "crew", pyro = 6 },
	{ id = "big", name = "חיפה על כל היציע", icon = "🔠", time = 34, cards = "big" },
	{ id = "memory", name = "לזכר נדב סלימן ז״ל", icon = "🕯️", time = 40, cloth = "memory", low = "memoryLow", cards = "none", quiet = true },
	{ id = "twelve", name = "השחקן ה-12", icon = "👑", time = 32 },
	{ id = "stripes", name = "פסים ירוק-לבן", icon = "🦓", time = 28 },
	{ id = "giant", name = "יריעת הקוף הענקית", icon = "🦍", time = 34, cloth = "giant", pyro = 7 },
	{ id = "drops", name = "דגלי ענק נפתחים", icon = "🎏", time = 34 },
	{ id = "wave", name = "הגל", icon = "🌊", time = 26 },
	{ id = "show", name = "המופע הגדול", icon = "🎆", time = 40, cloth = "giant", pyro = 14 },
}
Config.TifoById = {}
for _, t in Config.Tifos do
	Config.TifoById[t.id] = t
end

Config.Places = {
	{ id = "apes", name = "יציע הקופים הירוקים", icon = "🦍" },
	{ id = "drums", name = "עמדת התופים", icon = "🥁" },
	{ id = "pitch", name = "מרכז המגרש", icon = "⚽" },
	{ id = "north", name = "יציע צפוני", icon = "💺" },
	{ id = "upper", name = "היציע העליון", icon = "⬆️" },
	{ id = "concourse", name = "המסדרון והמזנונים", icon = "🌭" },
	{ id = "plaza", name = "הרחבה שבחוץ", icon = "🏟️" },
}

Config.FlagDesigns = {
	{ id = "roar", name = "GREEN APES ON TOUR" },
	{ id = "israel", name = "מכבי חיפה וישראל" },
	{ id = "star", name = "המגן הירוק" },
	{ id = "club", name = "זר הזהב הגדול" },
	{ id = "gold", name = "דגל הזר הירוק" },
	{ id = "ape2", name = "הגורילה השחורה" },
	{ id = "apes", name = "הגורילה הלבנה" },
	{ id = "bite", name = "הלשון האדומה" },
	{ id = "greek", name = "הפסל" },
}

return Config
