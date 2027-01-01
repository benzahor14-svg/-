-- לוחץ על כל כפתור בממשק, ובודק שכל אחד באמת משנה משהו במשחק. lune run tests/buttons.luau [mobile]
local Emu = require("./emu")
local process = require("@lune/process")
Emu.load("SammyOfer.rbxl")
Emu.start({ mobile = process.args[1] == "mobile" })
Emu.run(12, 1 / 10)
local P, S = Emu.player, Emu.game:GetService("ReplicatedStorage").State
local ui = P.PlayerGui.FanUI
local bad, n = 0, 0
local function toasts() local o = {} for _, d in ui:GetDescendants() do if d.Name == "Toast" then for _, c in d:GetChildren() do if c.ClassName == "TextLabel" then table.insert(o, c.Text) end end end end return table.concat(o, "|") end
local function count(t) local c = 0 for _ in t do c += 1 end return c end
local function look()
	local o = { toasts(), tostring(Emu.calls.Fx), tostring(Emu.calls.server), tostring(Emu.workspace.CurrentCamera.CameraType), count(ui:GetDescendants()) }
	for _, a in { "Tifo", "TifoStart", "Chant", "ChantStart", "Night" } do table.insert(o, tostring(S:GetAttribute(a))) end
	for _, a in { "Held", "Waving", "FlagDesign", "Points" } do table.insert(o, tostring(P:GetAttribute(a))) end
	for _, d in ui:GetDescendants() do if d.ClassName == "Frame" then table.insert(o, d.Visible and "1" or "0") end end
	return table.concat(o, ";")
end
local function press(b, name)
	n += 1
	local before, errs = look(), #Emu.errors
	Emu.sig(b, "Activated"):Fire() Emu.run(0.9, 1 / 15)
	if look() == before or #Emu.errors > errs then bad += 1 print("DEAD BUTTON", name, Emu.errors[errs + 1]) end
end
local function label(b) local l = {} for _, c in b:GetChildren() do if c.ClassName == "TextLabel" then table.insert(l, c.Text) end end return table.concat(l, " ") end
-- החלפה מיידית: תפאורה ושיר חדשים נכנסים גם כשאחרים פעילים
for _, w in { { "תפאורות", "בונבוני", "Tifo", "uncle" }, { "תפאורות", "NO MERCY", "Tifo", "mercy" }, { "תפאורות", "לזכר נדב סלימן ז״ל", "Tifo", "memory" }, { "שירים", "מכבי מכבי", "Chant", "fan9" }, { "שירים", "הקופים הירוקים", "Chant", "fan8" } } do
	Emu.run(2.2, 1 / 10) Emu.click(w[1]) Emu.click(w[2]) Emu.run(0.5, 1 / 10)
	if S:GetAttribute(w[3]) ~= w[4] then bad += 1 print("NOT SWITCHED", w[2], S:GetAttribute(w[3])) end
end
for _, f in ui.Root:GetChildren() do
	if f.Name:sub(1, 6) == "Panel_" then
		for _, b in f:GetChildren() do
			if b.ClassName == "TextButton" and b.Name ~= "Close" and label(b) ~= "🏟️ בלי בוטים" then Emu.run(2.2, 1 / 8) press(b, f.Name .. " " .. label(b)) end
		end
	end
end
if not ui.Root.Visible then Emu.sig(ui.ShowUI, "Activated"):Fire() end
Emu.run(3, 1 / 10)
for _, b in ui.Root.Hotbar:GetChildren() do if b.ClassName == "TextButton" then Emu.run(3.2, 1 / 8) press(b, "bar " .. label(b)) end end
Emu.run(1) Emu.click("סיום") Emu.click("דגל") Emu.click("GREEN APES ON TOUR") Emu.run(1)
press(ui.Root.WaveButton, "wave") press(ui.Root.PutButton, "put")
print(n, "buttons pressed", bad, "bad", #Emu.errors, "errors")
process.exit(if bad + #Emu.errors == 0 then 0 else 1)
