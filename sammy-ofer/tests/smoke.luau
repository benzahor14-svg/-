-- בדיקת עשן: כניסה, לחיצה על כל הכפתורים, ומחזור משחק שלם בזמן מדומה
local Emu = require("./emu")
local process = require("@lune/process")
local rb = require("@lune/roblox")
local mobile = process.args[1] == "mobile"
local t0 = os.clock()
Emu.load("SammyOfer.rbxl")
print("loaded", os.clock() - t0)
Emu.start({ mobile = mobile, viewport = if mobile then rb.Vector2.new(844, 390) else nil })
Emu.run(6, 1 / 15)
print("crowd ready", os.clock() - t0, "live", Emu.live())
local S = Emu.game:GetService("ReplicatedStorage").State
local P = Emu.player
local function expect(c, msg) if not c then table.insert(Emu.errors, "FAILED: " .. msg) print("FAILED", msg) else print("ok  ", msg) end end
if not mobile then Emu.click("הגדרות") Emu.click("בלי בוטים") Emu.run(5, 1 / 10) Emu.click("הגדרות") Emu.click("בוטים ביציע") Emu.run(5, 1 / 10) end
Emu.click("הגדרות") Emu.click("כדורגלנים: הצגה/הסתרה") Emu.run(1) Emu.click("הגדרות") Emu.click("כדורגלנים: הצגה/הסתרה") Emu.run(1)

Emu.click("דגל") Emu.click("מכבי חיפה וישראל") Emu.run(1)
expect(P:GetAttribute("Held") == "flag" and P:GetAttribute("Waving") == true, "player holds and waves a flag")
Emu.click("לעצור") Emu.run(0.5)
expect(P:GetAttribute("Waving") == false, "wave toggle stops")
Emu.click("להניף!") Emu.run(22, 1 / 10)
expect(P:GetAttribute("Task_wave") == 20, "wave task completed")
Emu.click("צעיף") Emu.run(1) expect(P:GetAttribute("Held") == "scarf", "scarf")
Emu.click("אבוקה") Emu.run(1) expect(P:GetAttribute("Held") == "flare", "flare in hand")
Emu.click("עידוד") Emu.click("קונפטי") Emu.run(1)
for _, b in { "עשן ירוק", "צופר", "מחיאת כף", "ריקוד", "פנס טלפון" } do Emu.click("עידוד") Emu.click(b) Emu.run(1) end
Emu.run(4, 1 / 10)
Emu.click("עידוד") Emu.click("עשן לבן") Emu.run(1)
local night = S:GetAttribute("Night")
Emu.click("יום/לילה") Emu.run(7, 1 / 10)
expect(S:GetAttribute("Night") ~= night and math.abs(Emu.game:GetService("Lighting").ClockTime - 14) < 0.1, "day mode")
Emu.click("מצלמה") Emu.run(1) Emu.click("מצלמה") Emu.run(1) Emu.click("מצלמה") Emu.run(1)
Emu.run(3, 1 / 10)
Emu.click("יום/לילה") Emu.run(6, 1 / 10)
expect(S:GetAttribute("Night") == true, "back to night")
local root = P.Character.HumanoidRootPart
for _, p in { "מרכז המגרש", "היציע העליון", "המסדרון והמזנונים", "הרחבה שבחוץ", "יציע צפוני", "יציע הקופים הירוקים" } do
	local before = root.CFrame.Position
	Emu.click("מפה") Emu.click(p) Emu.run(2, 1 / 10)
	expect((root.CFrame.Position - before).Magnitude > 5, "teleport " .. p)
end
expect(P:GetAttribute("Task_upper") == 1, "upper stand task")
-- תיפוף: לוחצים בדיוק על התווים
Emu.click("תופים") Emu.run(1)
expect(Emu.action ~= nil, "drum game opened")
local Chants = Emu.module(Emu.game:GetService("ReplicatedStorage").Shared.Chants)
local drumsBefore = P:GetAttribute("Task_drum") or 0
for _ = 1, 20 * 24 do
	Emu.run(1 / 20, 1 / 20)
	local c = Chants.ById[S:GetAttribute("Chant")]
	if c and Emu.action then
		local beat = Chants.beat(c, S:GetAttribute("ChantStart"), Emu.time + 5e5)
		local k = math.floor(beat * 2 + 0.5)
		local i = k % #c.drums + 1
		if k >= 0 and math.abs(beat - k / 2) * 60 / c.bpm < 0.03 and c.drums:sub(i, i) ~= "." then
			Emu.action("FanDrum", rb.Enum.UserInputState.Begin)
		end
	end
end
expect((P:GetAttribute("Task_drum") or 0) > drumsBefore + 8, "drum hits scored: " .. tostring(P:GetAttribute("Task_drum")))
Emu.click("סיום") expect(Emu.action == nil, "drum game closed")
-- כל התפאורות והשירים
for _, t in { "מוזאיקת מכבי חיפה", "רואה ירוק אני נדלק", "קוואבנגה", "NO MERCY", "בונבוני", "חמשת הפנים", "חיפה על כל היציע", "לזכר נדב סלימן ז״ל", "השחקן ה-12", "פסים ירוק-לבן", "יריעת הקוף הענקית", "דגלי ענק נפתחים", "הגל", "המופע הגדול" } do
	for _ = 1, 80 do if S:GetAttribute("Tifo") == "" then break end Emu.run(1, 1 / 6) end
	Emu.run(5, 1 / 6)
	Emu.click("תפאורות") Emu.click(t) Emu.run(1, 1 / 10)
	expect(S:GetAttribute("Tifo") ~= "", "tifo " .. t)
	Emu.run(8, 1 / 10)
end
for _, c in { "כל החיים איתך מכבי", "כולם לקפוץ", "כל היציע צעיפים ודגלים", "בכל שעה ומקום", "רק בחיפה יש מכבי", "רואה ירוק אני נדלק", "הקופים הירוקים", "מכבי מכבי", "עד המוות לצידך", "ירוק תמיד בלב" } do
	Emu.run(15, 1 / 6)
	Emu.click("שירים") Emu.click(c) Emu.run(3, 1 / 15)
	expect(Chants.ById[S:GetAttribute("Chant")].name == c, "chant " .. c)
end
-- מחזור משחק מלא
local phases, leak0 = {}, Emu.live()
for _ = 1, 470 do Emu.run(1, 1 / 5) phases[S:GetAttribute("Phase")] = true end
local n = 0 for _ in phases do n += 1 end
expect(n == 5, "all 5 match phases reached")
expect(Emu.live() < leak0 + 900, string.format("no instance leak (%d -> %d)", leak0, Emu.live()))
-- קלט זדוני מהלקוח
local act = Emu.game:GetService("ReplicatedStorage").Remotes.Action
for _, a in { { "hold", {} }, { "drum", 0 / 0 }, { "drum", "x" }, { "tifo", 5 }, { "teleport", {} }, { "design", 1 }, { 7 }, { "chant", {} }, { "nope" } } do act:FireServer(table.unpack(a)) Emu.run(0.3) end
expect(P:GetAttribute("Held") ~= nil and type(P:GetAttribute("Held")) == "string", "bad remote input ignored")
print("points", P:GetAttribute("Points"), "score", S:GetAttribute("Home"), S:GetAttribute("Away"), "sounds", Emu.calls.sounds, "ticks", Emu.calls.Tick, "maxLive", Emu.maxLive)
print(string.format("%d errors, %.0fs", #Emu.errors, os.clock() - t0))
process.exit(if #Emu.errors == 0 then 0 else 1)
