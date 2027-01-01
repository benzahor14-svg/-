-- שירים מקוריים שנכתבו למשחק. beat = מספר פעימה בתוך לולאת השיר
-- drums: מחרוזת של שמיניות. B = תוף גדול, t = תוף קטן, נקודה = שקט. claps: x = מחיאת כף
local Config = require(script.Parent.Config)
local Chants = {}

Chants.List = {
	{
		id = "green", name = "ירוק עולה", bpm = 116, beats = 32, mode = "jump",
		drums = "B.t.B.tt", claps = "..x...x.",
		lines = {
			{ 0, "הו-הו-הו, ירוק עולה!" }, { 8, "מהכרמל ועד הים" },
			{ 16, "חיפה שלי, את בלב" }, { 24, "איתך לעולם!" },
		},
	},
	{
		id = "apes", name = "קופים ביציע", bpm = 132, beats = 32, mode = "jump",
		drums = "B.BtB.tt", claps = "x...x...",
		lines = {
			{ 0, "קופים ירוקים קופצים ביציע" }, { 8, "מי שלא קופץ, לא מגיע!" },
			{ 16, "תנו בתוף, תרימו קול" }, { 24, "ירוק-לבן מעל הכול!" },
		},
	},
	{
		id = "call", name = "מכבי! חיפה!", bpm = 100, beats = 16, mode = "clap",
		drums = "B...B...B.B.B...", claps = "........x.x.x...",
		lines = { { 0, "מכבי!" }, { 4, "חיפה!" }, { 8, "מכבי!" }, { 12, "חיפה!" } },
	},
	{
		id = "carmel", name = "אור על הכרמל", bpm = 84, beats = 32, mode = "lights",
		drums = "B.....t.", claps = "........",
		lines = {
			{ 0, "אור על הכרמל, הים שר לנו" }, { 8, "תשעים דקות הלב שלנו" },
			{ 16, "גם בגשם, גם ברוח" }, { 24, "ירוק-לבן זה כל הכוח" },
		},
	},
	{
		id = "yalla", name = "יאללה ירוקים", bpm = 120, beats = 16, mode = "clap",
		drums = "B.B.ttt.B.B.ttt.", claps = "....xxx.....xxx.",
		lines = { { 0, "יאללה ירוקים, יאללה!" }, { 8, "עוד גול אחד ועוד אחד!" } },
	},
	{
		id = "nidlak", name = "רואה ירוק אני נדלק", bpm = 126, beats = 32, mode = "jump",
		drums = "B.BtB.tt", claps = "..x...x.",
		lines = {
			{ 0, "רואה ירוק, אני נדלק!" }, { 8, "הלב דופק חזק, חזק!" },
			{ 16, "רואה ירוק, אני נדלק!" }, { 24, "מכבי חיפה עד הסוף!" },
		},
	},
	{
		id = "ole", name = "אולה חיפה", bpm = 108, beats = 16, mode = "clap",
		drums = "B...B.t.B...B.tt", claps = "..x...x...x.x.x.",
		lines = { { 0, "אולה, אולה, אולה, חיפה!" }, { 8, "אולה, אולה, ירוק עולה!" } },
	},
}

Chants.Duration = 34

-- הקלטות של אוהדים שהוגדרו ב-Config. המילים נשמעות בהקלטה, ולכן על המסך מופיע רק שם השיר
for i, song in Config.FanSongs do
	if song.audio ~= 0 then
		table.insert(Chants.List, {
			id = "fan" .. i, name = song.name, bpm = 120, beats = 32, mode = "jump", audio = song.audio,
			drums = "........", claps = "........", lines = { { 0, song.name } },
		})
	end
end

Chants.ById = {}
for _, c in Chants.List do
	Chants.ById[c.id] = c
end

-- פעימה נוכחית (שבר) מתחילת השיר
function Chants.beat(chant, startTime: number, now: number): number
	return (now - startTime) * chant.bpm / 60
end

function Chants.line(chant, beat: number): string
	local b = beat % chant.beats
	local text = ""
	for _, l in chant.lines do
		if b >= l[1] then
			text = l[2]
		end
	end
	return text
end

return Chants
