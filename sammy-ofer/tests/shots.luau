-- צילומי מצב להדמיה: lune run tests/shots.luau <scene> <outdir>
local Emu = require("./emu")
local process = require("@lune/process")
local rb = require("@lune/roblox")
local V, look = rb.Vector3.new, require("../build/cframe").lookAt
local scene, out = process.args[1], process.args[2]
Emu.load("SammyOfer.rbxl")
Emu.start({ mobile = scene == "phone", viewport = if scene == "phone" then rb.Vector2.new(844, 390) else nil })
local cam = Emu.workspace.CurrentCamera
local function shot(name, eye, at, fov, ui) cam.CFrame = look(eye, at) Emu.run(1.2, 1 / 20) cam.CFrame = look(eye, at) Emu.snapshot(out .. "/" .. name .. ".json", cam.CFrame, fov, ui) end
Emu.run(6, 1 / 10)
if scene == "name" then
	cam.CFrame = look(V(60, 40, -110), V(-60, 20, 124)) Emu.run(9, 1 / 10)
	shot("name", V(0, 45, -100), V(0, 24, 124), 60)
elseif scene == "giant" then
	cam.CFrame = look(V(-60, 20, 0), V(-200, 16, 0)) Emu.run(1) Emu.click("תפאורות") Emu.click("יריעת הקוף הענקית") Emu.run(8, 1 / 10)
	shot("giant", V(-70, 24, 20), V(-200, 20, 0), 70)
elseif scene == "ui" then
	Emu.click("דגל") Emu.click("GREEN APES ON TOUR") Emu.run(1) Emu.run(3, 1/10)
	shot("flags", V(-162, 14, 6), V(-200, 16, -2), 75)
	Emu.click("שירים")
	shot("ui", V(-145, 9, 6), V(-200, 13, 0), 70, true)
elseif scene == "phone" then
	Emu.click("תופים") Emu.run(1)
	shot("phone", V(-158, 12, 8), V(-200, 12, 0), 70, true)
elseif scene == "match" then
	Emu.run(100, 1 / 5)
	shot("goal", V(128, 14, 34), V(150, 4, 0), 60)
	shot("match", V(-10, 52, -128), V(10, 0, 10), 65)
elseif scene == "out" then
	shot("out", V(470, 34, 90), V(260, 42, -10), 70)
	shot("fans", V(-176, 14, 20), V(-205, 15, -14), 70)
elseif scene == "day" then
	Emu.click("יום/לילה") Emu.run(34, 1 / 5) 
	shot("day", V(150, 75, -110), V(-90, 5, 40), 80)
end
local TIFO = { mercy = "NO MERCY", uncle = "בונבוני", crew = "חמשת הפנים", nidlak = "רואה ירוק אני נדלק", cowa = "קוואבנגה", big = "חיפה על כל היציע", memory = "לזכר נדב סלימן ז״ל" }
if TIFO[scene] then
	cam.CFrame = look(V(-60, 20, 0), V(-200, 16, 0)) Emu.run(1)
	Emu.click("תפאורות") Emu.click(TIFO[scene]) Emu.run(9, 1 / 10)
	shot(scene, V(-60, 26, 0), V(-200, 30, 0), 62)
end
if #Emu.errors > 0 then process.exit(1) end
