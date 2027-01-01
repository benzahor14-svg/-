-- שיר עם הקלטה: מתנגן עד סוף ההקלטה, ואז נעצר. מריצים אחרי שיש מספר audio לשיר "כולם לקפוץ"
local Emu = require("./emu")
Emu.load("SammyOfer.rbxl") Emu.start({ mobile = true }) Emu.run(5, 1 / 10)
local S = Emu.game:GetService("ReplicatedStorage").State
local function sound() for _, c in Emu.game:GetService("SoundService"):GetDescendants() do if c.Name == "Chant" then return c.SoundId end end end
Emu.click("שירים") Emu.click("כולם לקפוץ") Emu.run(2, 1 / 10)
local id = S:GetAttribute("Chant")
print("start", id, sound())
Emu.run(48, 1 / 6) print("50s still playing", S:GetAttribute("Chant") == id)
Emu.run(8, 1 / 6) print("58s stopped", S:GetAttribute("Chant") ~= id, #Emu.errors, "errors")
