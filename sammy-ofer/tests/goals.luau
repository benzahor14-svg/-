-- משחק מלא: גולים מעדכנים את הלוח ומפעילים חגיגה
local Emu = require("./emu")
Emu.load("SammyOfer.rbxl")
Emu.start({ mobile = false })
local S = Emu.game:GetService("ReplicatedStorage").State
local seen, best, last, cheer, big = {}, 0, "", 0, false
for _ = 1, 436 do
	Emu.run(1, 1 / 5)
	local s = S:GetAttribute("Home") .. ":" .. S:GetAttribute("Away")
	if s ~= last then print(S:GetAttribute("Phase"), S:GetAttribute("Minute"), s) last = s end
	best = math.max(best, S:GetAttribute("Home") + S:GetAttribute("Away"))
	local root = Emu.player.PlayerGui.FanUI.Root
	if root.Big.Visible then big = true end
end
print("goals", best, "celebration shown", big, "errors", #Emu.errors)
require("@lune/process").exit(if #Emu.errors == 0 and best > 0 then 0 else 1)
