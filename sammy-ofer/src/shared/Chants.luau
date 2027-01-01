-- שירי האוהדים מתוך Config.FanSongs. beat = מספר פעימה בתוך לולאת הליווי
-- drums: מחרוזת של שמיניות. B = תוף גדול, t = תוף קטן, נקודה = שקט. claps: x = מחיאת כף
local Config = require(script.Parent.Config)
local Chants = {}

-- מקצבי ליווי לתופים. המילים לא כתובות במשחק, ועל המסך מופיע שם השיר
local RHYTHMS = {
	{ bpm = 116, mode = "jump", drums = "B.t.B.tt", claps = "..x...x." },
	{ bpm = 100, mode = "clap", drums = "B...B...B.B.B...", claps = "........x.x.x..." },
	{ bpm = 126, mode = "jump", drums = "B.BtB.tt", claps = "x...x..." },
	{ bpm = 120, mode = "clap", drums = "B.B.ttt.B.B.ttt.", claps = "....xxx.....xxx." },
}

Chants.List = {}
for i, song in Config.FanSongs do
	local y = RHYTHMS[(i - 1) % #RHYTHMS + 1]
	table.insert(Chants.List, {
		id = "fan" .. i, name = song.name, audio = if song.audio ~= 0 then song.audio else nil,
		seconds = if song.audio ~= 0 and song.seconds then song.seconds else 34, -- אורך ההשמעה
		bpm = y.bpm, beats = 32, mode = y.mode, drums = y.drums, claps = y.claps, lines = { { 0, song.name } },
	})
end

-- מה שהיציע שר לבד: אם יש הקלטות אמיתיות, רק אותן
Chants.Auto = {}
for _, c in Chants.List do
	if c.audio then
		table.insert(Chants.Auto, c)
	end
end
if #Chants.Auto == 0 then
	Chants.Auto = Chants.List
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
