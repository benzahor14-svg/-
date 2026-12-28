-- Script ב-ServerScriptService: יום ולילה
local MINUTES_PER_DAY = 8
local Lighting = game:GetService("Lighting")
while true do
	local delta = task.wait(0.1)
	Lighting.ClockTime = (Lighting.ClockTime + delta * 24 / (MINUTES_PER_DAY * 60)) % 24
end
