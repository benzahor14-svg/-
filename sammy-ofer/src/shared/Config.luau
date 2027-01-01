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

-- הקלטות אמיתיות של האוהדים: מעלים ל-Roblox הקלטה שיש לכם רשות להשתמש בה, ומדביקים את המספר שלה ב-audio.
-- כל שיר עם מספר מופיע מיד בתפריט השירים, והיציע שר אותו לבד. אפשר לשנות שם ולהוסיף שורות
Config.FanSongs = {
	{ name = "שיר אוהדים 1", audio = 0 },
	{ name = "שיר אוהדים 2", audio = 0 },
	{ name = "שיר אוהדים 3", audio = 0 },
	{ name = "שיר אוהדים 4", audio = 0 },
	{ name = "שיר אוהדים 5", audio = 0 },
	{ name = "שיר אוהדים 6", audio = 0 },
}

-- השירים המקוריים בעברית, מוקלטים בתיקיית audio. מעלים את הקבצים ל-Roblox ומדביקים כאן כל מספר במקום 0.
-- כל עוד המספר 0 מושמעת הקלטת שירת אוהדים מתוך ChantLibrary
Config.ChantAudio = {
	green = 0,
	apes = 0,
	call = 0,
	carmel = 0,
	yalla = 0,
	nidlak = 0,
	ole = 0,
}

-- הקלטות של שירי אוהדי כדורגל מהספרייה הרשמית של Roblox: {מספר, שנייה להתחלה}
Config.ChantLibrary = {
	green = { 1841782399, 4 },
	apes = { 1841782399, 72 },
	call = { 1841781876, 4 },
	carmel = { 1841782399, 150 },
	yalla = { 1841781876, 90 },
	nidlak = { 1841781876, 180 },
	ole = { 1841782399, 230 },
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
